# app/services/galaxy_stars.py
#
# Learning Galaxy の「講義の星」を作って保存する。
# 設計: contents_generation/test_codes/learning_galaxy/04_decisions.md / 03_design.md
#
# ・講義1つ = 親の星1つ(galaxy_stars の1行)。子の星 = ACADEMIC のトピック(children の jsonb)。
# ・星の数 = 1 + 子の数(DB の star_count 列が計算する)。
# ・LLM は使わない。講義の名前・要約と、トピックの名前・要約をそのまま使う。
# ・embedding は親だけ1回(「title: タイトル | text: 講義要約」)。
# ・FINALIZE_JOB の中で、講義の完了後に「失敗しても講義は完了のまま」の一手として呼ばれる。
#   再分析(/retry-task のカスケード)で FINALIZE_JOB が走り直せば、ここも走り直して行を作り直す。
#   作り直しでも earned_at(銀河に加わった日時)は最初の値を保つ。

import asyncio
import time

from app.services.knowledge_index import KNOWLEDGE_EMBEDDING_MODEL, _embed

STAR_TOPIC_TYPES = {"ACADEMIC"}


def lecture_star_title(lecture: dict) -> str:
    """星の名前。手動で付けた title を優先し、無ければ AI が付けた title_generated(push 通知と同じ順)。"""
    return (lecture.get("title") or "").strip() or (lecture.get("title_generated") or "").strip()


def build_lecture_star(lecture: dict, topics: list[dict]) -> dict | None:
    """講義1つ = 親の星1つ。子は ACADEMIC のトピック(番号順)。名前が無い講義は星にしない(None)。"""
    title = lecture_star_title(lecture)
    if not title:
        return None
    children = []
    for t in sorted((t for t in topics if (t.get("topic_type") or "ACADEMIC") in STAR_TOPIC_TYPES),
                    key=lambda t: t["index"]):
        children.append({
            "idx": t["index"],
            "kind": "topic",
            "title": (t.get("topic_title") or "").strip(),
            "description": (t.get("summary") or "").strip(),
            "source_ref": {"topic_idx": t["index"]},
            "attributes": {},
            "visual_attributes": {},
        })
    description = (lecture.get("summary") or "").strip()
    return {
        "title": title,
        "description": description,
        "occurred_at": lecture.get("lecture_datetime") or lecture["created_at"],
        "children": children,
        # 親の embedding の元の文(knowledge_index の文書側と同じ「title | text」の形)
        "embedding_text": f"title: {title} | text: {description or 'none'}",
    }


def _load_lecture_sync(supabase, lecture_id: str) -> tuple[dict, list[dict], str | None]:
    lecture = (supabase.table("lectures")
               .select("id, user_id, title, title_generated, summary, lecture_datetime, created_at")
               .eq("id", lecture_id).single().execute().data)
    topics = (supabase.table("lecture_topics")
              .select("index, topic_title, summary, topic_type")
              .eq("lecture_id", lecture_id).is_("deleted_at", "null").execute().data) or []
    existing = (supabase.table("galaxy_stars")
                .select("earned_at")
                .eq("source", "lecture").eq("source_id", lecture_id).is_("deleted_at", "null")
                .limit(1).execute().data) or []
    earned_at = existing[0].get("earned_at") if existing else None
    return lecture, topics, earned_at


async def rebuild_lecture_star(supabase, uid: str, lecture_id: str, billing=None) -> dict:
    """
    講義の星を作り直す(無ければ作る)。名前が無い講義は、前の星があれば消して終わる。
    戻り値: ログ用の {"star_count", "children", "embedding_tokens", "seconds", "skipped"}。
    billing(BillingEngine)を渡すと embedding の原価を足す。
    """
    started = time.perf_counter()
    lecture, topics, earned_at = await asyncio.to_thread(_load_lecture_sync, supabase, lecture_id)
    star = build_lecture_star(lecture, topics)

    if star is None:
        n = await asyncio.to_thread(
            lambda: supabase.rpc("replace_lecture_star",
                                 {"p_user_id": uid, "p_lecture_id": lecture_id, "p_star": None}).execute().data
        )
        return {"star_count": n or 0, "children": 0, "embedding_tokens": 0,
                "seconds": round(time.perf_counter() - started, 2), "skipped": "no_title"}

    vectors, tokens = await _embed([star["embedding_text"]])
    if billing is not None:
        billing.add_token_cost(KNOWLEDGE_EMBEDDING_MODEL, tokens, 0)

    payload = {k: v for k, v in star.items() if k != "embedding_text"}
    payload["embedding"] = vectors[0]
    payload["embedding_model"] = KNOWLEDGE_EMBEDDING_MODEL
    if earned_at:
        payload["earned_at"] = earned_at  # 再分析でも、銀河に加わった日時は最初のまま

    n = await asyncio.to_thread(
        lambda: supabase.rpc("replace_lecture_star",
                             {"p_user_id": uid, "p_lecture_id": lecture_id, "p_star": payload}).execute().data
    )
    return {"star_count": n, "children": len(star["children"]), "embedding_tokens": tokens,
            "seconds": round(time.perf_counter() - started, 2), "skipped": None}
