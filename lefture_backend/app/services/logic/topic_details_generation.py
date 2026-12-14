import json
import asyncio
from typing import Any, Dict, List
from app.core.r2_storage import storage_service
from app.services.helpers.llm_unified import LLMOptions, Message, UnifiedLLM
from app.services.helpers.helpers import (
    _load_prompt,
    TaskLogger,
    _sid_to_int,
    _build_bilingual_gloss_instruction,
    normalize_sid_citations,
)

class TopicDetailGenerationService:
    def __init__(self, llm: UnifiedLLM, logger: TaskLogger):
        self.llm = llm
        self.logger = logger
        # 2026-11-23 Google課題の提出期間だけ一時的にHydrogen(提出後にHaiku 5.5へ戻す)
        self.model_alias = "gemini/gemini-4-hydrogen"  # 戻すとき: "anthropic/claude-haiku-5-5"

    async def run_from_memory(
        self,
        role_classified_data: List[Dict[str, Any]],
        core_data: Dict[str, Any],
        uid: str,
        lecture_id: str,
        content_language: str = "English",
        transcript_language: str = "English",
        is_bilingual: bool = False,
        use_prompt_cache: bool = False,
    ) -> List[Dict[str, Any]]:
        """use_prompt_cache: systemプロンプト(固定、全トピック共通)を5分キャッシュに載せる。
        複数トピックを生成するとき(Lite以上)だけTrueにする。Freeは1トピックしか生成しないので、
        書き込み(通常入力の1.25倍)だけかかって読まれず割高になる。"""
        self.logger.log(f"   [Logic] Starting Topic Detail Generation")

        prompt_template = _load_prompt("topic_details_generation_prompt.txt")
        prompt_template = prompt_template.replace(
            "${LANGUAGE_INSTRUCTIONS}",
            _build_bilingual_gloss_instruction(content_language, transcript_language, is_bilingual),
        )
        # max_tokensは思考トークン込み。長いノートでも途中で切れないよう高めにとる。
        # Haiku 5.5はtemperature非対応(litellm.drop_paramsで捨てられる)ので指定しない。
        options_text = LLMOptions(output_type="text", reasoning_effort="low", max_tokens=32000)
        
        all_details = []

        # ACADEMIC なトピックだけを抽出
        academic_topics = [t for t in core_data.get("topics", []) if t.get("topic_type") == "ACADEMIC"]

        failed_topic_indices = []

        for topic in academic_topics:
            topic_idx = topic.get("idx")
            topic_title = topic.get("title")

            # ① R2キャッシュ確認 (リトライ時はここでスキップ)
            cache_path = f"{uid}/{lecture_id}/pipeline_cache/detail_contents_topic_{topic_idx}.json"
            cached = await asyncio.to_thread(storage_service.load_json_cache, cache_path)
            if cached is not None:
                self.logger.log(f"   [Cache] Topic {topic_idx}: loaded from R2 cache, skipping LLM.")
                all_details.append(cached)
                continue

            start_sid = topic.get("start_sid")
            end_sid = topic.get("end_sid")

            start_num = _sid_to_int(start_sid) if isinstance(start_sid, str) else None
            end_num = _sid_to_int(end_sid) if isinstance(end_sid, str) else None
            if start_num is None or end_num is None:
                continue

            # BUFFER = 20 の文脈付きで抽出する
            BUFFER = 20
            context_start_num = max(1, start_num - BUFFER)
            context_end_num = end_num + BUFFER

            segment_sentences = []
            for s in role_classified_data:
                sid = s.get("sid", "")
                sid_num = _sid_to_int(sid)
                if sid_num is None:
                    self.logger.log(f"⚠️ Invalid SID in role_classified_data: {sid}")
                    continue

                if context_start_num <= sid_num <= context_end_num:
                    segment_sentences.append({
                        **s,
                        "_sid_num": sid_num,
                        "_scope": "topic" if start_num <= sid_num <= end_num else "context"
                    })

            if not segment_sentences:
                empty_res = {"topic_idx": topic_idx, "content": ""}
                await asyncio.to_thread(storage_service.save_json_cache, cache_path, empty_res)
                all_details.append(empty_res)
                continue

            # 💡 確率ベースでフィルタリング (CONTENTS 10%以上 OR INTERACTION 50%以上)
            trimmed_lines = []
            for s in segment_sentences:
                probs = s.get("all_probabilities")
                
                if not probs:
                    if s.get("role") in ["CONTENT", "INTERACTION"]:
                        trimmed_lines.append(f"{s['sid']} [{s['_scope']}]: {s['text']}")
                    continue
                
                content_prob = probs.get("CONTENT", 0.0)
                interaction_prob = probs.get("INTERACTION", 0.0)
                
                if content_prob >= 0.10 or interaction_prob >= 0.50:
                    trimmed_lines.append(f"{s['sid']} [{s['_scope']}]: {s['text']}")

            if not trimmed_lines:
                self.logger.log(f"   [Logic] Skipping Topic Detail {topic_idx} (No valid sentences)")
                empty_res = {"topic_idx": topic_idx, "content": ""}
                await asyncio.to_thread(storage_service.save_json_cache, cache_path, empty_res)
                all_details.append(empty_res)
                continue

            trimmed_transcript = "\n".join(trimmed_lines)
            self.logger.log(f"   [Logic] Generating detail contents for Topic {topic_idx}: {topic_title}")

            # キーワードは名前だけ渡す。定義文(有料プランのみ生成)は「講義では…示された」のような
            # 書き方なので、DeepNotesにそのまま写り込んで授業への言及が増える(2026-12-05の実験で確認、
            # contents_generation/test_codes/deepnote_intuition)。
            topic_for_prompt = {
                **topic,
                "keywords": [
                    k.get("keyword") if isinstance(k, dict) else k
                    for k in (topic.get("keywords") or [])
                ],
            }

            messages = [
                Message(role="system", content=prompt_template,
                        cache_control={"type": "ephemeral"} if use_prompt_cache else None),
                Message(role="user", content=(
                    f"Topic segment:\n{json.dumps(topic_for_prompt, ensure_ascii=False)}\n\n"
                    f"Partial transcript with scope markers:\n{trimmed_transcript}\n\n"
                    "Use [topic] lines as the primary content. "
                    "Use [context] lines only when they clarify the topic."
                ))
            ]

            res = await self.llm.generate(model=self.model_alias, messages=messages, options=options_text)
            
            # Markdownのテキスト結果をリストに保存
            if res.output_text:
                detail = {
                    "topic_idx": topic_idx,
                    "content": normalize_sid_citations(res.output_text)
                }
                # ③ 成功したらR2にキャッシュ保存
                await asyncio.to_thread(storage_service.save_json_cache, cache_path, detail)
                all_details.append(detail)
            else:
                self.logger.log(
                    f"❌ Failed to generate detail contents for Topic {topic_idx}: {topic_title}. "
                    f"Output text was empty or failed."
                )
                failed_topic_indices.append(topic_idx)

        # ④ 失敗があれば例外を送出する
        if failed_topic_indices:
            raise ValueError(
                f"Detail Contents generation failed for {len(failed_topic_indices)} topic(s): "
                f"indices={failed_topic_indices}. "
                f"Successfully cached {len(all_details)} topic(s). "
                f"Retry will skip cached topics."
            )

        return all_details