-- Learning Galaxy: チャットの星を保存できるようにする。使わなくなった列を消す。
--
-- 設計: contents_generation/test_codes/learning_galaxy/04_decisions.md(2026-11-29)
--
-- ・galaxy_stars から kind / tags / source_quote を消す。親子モデル(2026-11-28)では親に種類を持たず(source と重なる)、
--   tags は使い道がなく、本人の言葉は子の quote が持つ。
-- ・replace_lecture_star は kind / tags を書かないように作り直す(中身は同じ)。
-- ・save_chat_stars: チャットの1メッセージから生まれた星(親が1〜3個)を1つのトランザクションで保存する。
--   回答が完了したときだけ保存する(返答の行が complete であることをここで確かめる)。編集などでメッセージが
--   消えていたら何もしない。同じメッセージ＋話題の番号はすでにあれば飛ばす(送り直しで二重にならない)。
-- ・chat_messages.galaxy_stars: 返答の行に、その往復で生まれた星のまとめを入れる(回答の詳細に「星生成: X個」を出す)。
--   星が生まれなかった往復は NULL。


-- ------------------------------------------------------------
-- 1. 使わなくなった列
-- ------------------------------------------------------------
ALTER TABLE public.galaxy_stars
    DROP COLUMN kind,
    DROP COLUMN tags,
    DROP COLUMN source_quote;


-- ------------------------------------------------------------
-- 2. 講義の星の作り直し(kind / tags を書かないだけで、ほかは 20261128000000 と同じ)
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.replace_lecture_star(
    p_user_id uuid,
    p_lecture_id uuid,
    p_star jsonb
)
    RETURNS integer
    LANGUAGE plpgsql
    SET search_path = ''
    AS $$
DECLARE
    n integer := 0;
BEGIN
    DELETE FROM public.galaxy_stars
    WHERE user_id = p_user_id AND source = 'lecture' AND source_id = p_lecture_id;

    IF p_star IS NULL OR jsonb_typeof(p_star) <> 'object' THEN
        RETURN 0;
    END IF;

    INSERT INTO public.galaxy_stars (
        user_id, title, description,
        source, source_id, source_ref, occurred_at, earned_at,
        children, embedding, embedding_model
    )
    VALUES (
        p_user_id,
        p_star ->> 'title',
        coalesce(p_star ->> 'description', ''),
        'lecture',
        p_lecture_id,
        '{}'::jsonb,
        (p_star ->> 'occurred_at')::timestamp with time zone,
        coalesce((p_star ->> 'earned_at')::timestamp with time zone, now()),
        coalesce(p_star -> 'children', '[]'::jsonb),
        (p_star ->> 'embedding')::extensions.vector(768),
        p_star ->> 'embedding_model'
    )
    RETURNING star_count INTO n;

    RETURN n;
END;
$$;


-- ------------------------------------------------------------
-- 3. chat_messages に、その往復で生まれた星のまとめ
--    {"count": 星の数(親＋子), "stars": [{"id": "...", "title": "...", "star_count": 3}, ...]}
-- ------------------------------------------------------------
ALTER TABLE public.chat_messages
    ADD COLUMN galaxy_stars jsonb;

COMMENT ON COLUMN public.chat_messages.galaxy_stars IS
    '返答の行だけに入る。その往復の本人の発言から生まれた星のまとめ {"count", "stars": [{"id", "title", "star_count"}]}。星が生まれなければ NULL。';


-- ------------------------------------------------------------
-- 4. チャットの星の保存
--
-- p_stars: [{"title": "...", "description": "...",
--            "children": [{"idx": 1, "kind": "experience", "title": "...", "description": "...", "quote": "...",
--                          "attributes": {"strength": "medium"}, "visual_attributes": {}}, ...],
--            "embedding": [0.1, ...] または null, "embedding_model": "..." または null}, ...]
--   配列の順番が話題の番号(topic_idx = 1, 2, ...)になる。
-- 戻り値: このメッセージの生きている星の数(親＋子)。保存できる状態でなければ 0(何も書かない)。
-- ------------------------------------------------------------
CREATE FUNCTION public.save_chat_stars(
    p_user_id uuid,
    p_thread_id uuid,
    p_user_message_id uuid,
    p_assistant_message_id uuid,
    p_stars jsonb
)
    RETURNS integer
    LANGUAGE plpgsql
    SET search_path = ''
    AS $$
DECLARE
    v_occurred_at timestamp with time zone;
    v_star jsonb;
    v_idx bigint;
    v_total integer;
    v_summary jsonb;
BEGIN
    IF p_stars IS NULL OR jsonb_typeof(p_stars) <> 'array' OR jsonb_array_length(p_stars) = 0 THEN
        RETURN 0;
    END IF;

    -- 本人のスレッドの、消えていない本人の発言であること
    SELECT m.created_at INTO v_occurred_at
    FROM public.chat_messages m
    JOIN public.chat_threads t ON t.id = m.thread_id
    WHERE m.id = p_user_message_id
      AND m.thread_id = p_thread_id
      AND m.role = 'user'
      AND m.deleted_at IS NULL
      AND t.user_id = p_user_id
      AND t.deleted_at IS NULL;
    IF v_occurred_at IS NULL THEN
        RETURN 0;
    END IF;

    -- 回答が完了していること(途中停止・エラー・断った返答では星を作らない)
    PERFORM 1
    FROM public.chat_messages
    WHERE id = p_assistant_message_id
      AND thread_id = p_thread_id
      AND role = 'assistant'
      AND status = 'complete'
      AND deleted_at IS NULL;
    IF NOT FOUND THEN
        RETURN 0;
    END IF;

    FOR v_star, v_idx IN SELECT value, ordinality FROM jsonb_array_elements(p_stars) WITH ORDINALITY LOOP
        INSERT INTO public.galaxy_stars (
            user_id, title, description,
            source, source_id, source_ref, occurred_at,
            children, embedding, embedding_model
        )
        VALUES (
            p_user_id,
            v_star ->> 'title',
            coalesce(v_star ->> 'description', ''),
            'chat',
            p_thread_id,
            jsonb_build_object('message_id', p_user_message_id::text, 'topic_idx', v_idx),
            v_occurred_at,
            coalesce(v_star -> 'children', '[]'::jsonb),
            (v_star ->> 'embedding')::extensions.vector(768),
            v_star ->> 'embedding_model'
        )
        ON CONFLICT ((source_ref ->> 'message_id'), (source_ref ->> 'topic_idx'))
            WHERE source = 'chat' AND deleted_at IS NULL
        DO NOTHING;
    END LOOP;

    SELECT coalesce(sum(star_count), 0)::integer,
           coalesce(jsonb_agg(jsonb_build_object('id', id, 'title', title, 'star_count', star_count)
                              ORDER BY (source_ref ->> 'topic_idx')::integer), '[]'::jsonb)
    INTO v_total, v_summary
    FROM public.galaxy_stars
    WHERE source = 'chat'
      AND (source_ref ->> 'message_id') = p_user_message_id::text
      AND deleted_at IS NULL;

    UPDATE public.chat_messages
    SET galaxy_stars = jsonb_build_object('count', v_total, 'stars', v_summary)
    WHERE id = p_assistant_message_id;

    RETURN v_total;
END;
$$;

REVOKE ALL ON FUNCTION public.save_chat_stars(uuid, uuid, uuid, uuid, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.save_chat_stars(uuid, uuid, uuid, uuid, jsonb) TO service_role;
-- replace_lecture_star は CREATE OR REPLACE なので、20261128000000 の権限(service_role のみ)がそのまま残る。
