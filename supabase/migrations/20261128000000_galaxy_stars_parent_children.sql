-- Learning Galaxy: galaxy_stars を「1行 = 親の星、子の星は children(jsonb の配列)」に変える。
--
-- 設計: contents_generation/test_codes/learning_galaxy/04_decisions.md(2026-11-28)
--
-- ・親も子も、それぞれ1個の星として数える。star_count = 1 + 子の数(DB が計算する列)。
--   講義: 親 = 講義、子 = トピック。チャット: 親 = メッセージの中の話題1つ、子 = その話題の要素(気持ち・経験など)。
-- ・星は一度生まれたら変わらない。子を後から足したり、星同士をまとめたりしない。
--   例外は講義の再分析で、そのときはその講義の行を丸ごと作り直す(replace_lecture_star)。
-- ・earned_at = 銀河に加わった日時。NULL の星はまだ銀河に入っていない(数えない)。今は作ったときに入れる。
--   将来「ReviewCards をめくり終えたら銀河に加わる」にするときのために、今から持つ。
-- ・チャットの星は、元のメッセージの deleted_at に合わせて消える・戻る(トリガー)。
--   メッセージの編集(truncate_chat_thread_from)で消えたメッセージの星は消えたまま。
--   スレッドをゴミ箱に入れると中のメッセージと一緒に消え、スレッドを戻すと一緒に戻る(restore_chat_thread は
--   スレッドと同じ deleted_at のメッセージだけを戻すので、星も「メッセージと同じ deleted_at の星」だけを戻す)。
--   スレッドの完全削除で星も消える。
-- ・講義の星は今までどおり、行は消さずに、数えるときにゴミ箱の講義・コースを除く。
--
-- 2026-11-24 の db_check で作ったテスト用の星(開発者の1講義、7行)は形が違うので消す。
-- この migration の時点で galaxy_stars にあるのは、そのテスト用の行だけ。


-- ------------------------------------------------------------
-- 0. 古い形のテスト用の行を消す
-- ------------------------------------------------------------
DELETE FROM public.galaxy_stars WHERE source = 'lecture';


-- ------------------------------------------------------------
-- 1. 列
-- ------------------------------------------------------------
DROP INDEX IF EXISTS public.uq_galaxy_stars_lecture_topic;

ALTER TABLE public.galaxy_stars
    DROP CONSTRAINT IF EXISTS galaxy_stars_star_count_check,
    DROP COLUMN star_count,
    DROP COLUMN evidence_counts,
    DROP COLUMN evidence_refs,
    ADD COLUMN children jsonb DEFAULT '[]'::jsonb NOT NULL,
    ADD COLUMN earned_at timestamp with time zone DEFAULT now();

ALTER TABLE public.galaxy_stars
    ADD CONSTRAINT galaxy_stars_children_is_array CHECK (jsonb_typeof(children) = 'array');

-- この行が銀河に加える星の数 = 親1 + 子の数。DB が計算するので、子の数とずれない。
ALTER TABLE public.galaxy_stars
    ADD COLUMN star_count integer GENERATED ALWAYS AS (1 + jsonb_array_length(children)) STORED;

COMMENT ON COLUMN public.galaxy_stars.children IS
    '子の星の配列。1つ分: {"idx": 1, "kind": "topic" | "experience" | ..., "title": "...", "description": "...", '
    '"quote": "本人の言葉(チャット)", "source_ref": {"topic_idx": 3}, "attributes": {...見た目を決める条件...}, '
    '"visual_attributes": {...}}。idx は親の中での番号で、変わらない(親の id + idx で子を指せる)。';
COMMENT ON COLUMN public.galaxy_stars.earned_at IS
    '銀河に加わった日時。NULL ならまだ銀河に入っていない(星の数に入れない)。今は作ったときに入れる。';
COMMENT ON COLUMN public.galaxy_stars.star_count IS '銀河に加える星の数 = 1(親) + 子の数。';


-- ------------------------------------------------------------
-- 2. index
-- ------------------------------------------------------------
-- 講義の星は講義1つにつき1行(作り直しの途中経過や二重実行で重ならないようにする)
CREATE UNIQUE INDEX uq_galaxy_stars_lecture
    ON public.galaxy_stars (source_id)
    WHERE source = 'lecture' AND deleted_at IS NULL;

-- チャットの星は「メッセージ + その中の話題の番号」で1行(星を作る役の送り直しで重ならないようにする)
CREATE UNIQUE INDEX uq_galaxy_stars_chat_topic
    ON public.galaxy_stars ((source_ref ->> 'message_id'), (source_ref ->> 'topic_idx'))
    WHERE source = 'chat' AND deleted_at IS NULL;

-- メッセージの削除・復元に合わせるとき、メッセージの ID で星を引く
CREATE INDEX idx_galaxy_stars_chat_message
    ON public.galaxy_stars ((source_ref ->> 'message_id'))
    WHERE source = 'chat';


-- ------------------------------------------------------------
-- 3. チャットの星を、元のメッセージの deleted_at に合わせる
-- ------------------------------------------------------------
CREATE FUNCTION public.sync_chat_galaxy_stars_with_message()
    RETURNS trigger
    LANGUAGE plpgsql
    SECURITY DEFINER
    SET search_path = ''
    AS $$
BEGIN
    IF NEW.deleted_at IS NOT NULL AND OLD.deleted_at IS NULL THEN
        -- 編集で消えた / スレッドごとゴミ箱へ: 星も同じ時刻で消す
        UPDATE public.galaxy_stars
        SET deleted_at = NEW.deleted_at
        WHERE source = 'chat'
          AND (source_ref ->> 'message_id') = NEW.id::text
          AND deleted_at IS NULL;
    ELSIF NEW.deleted_at IS NULL AND OLD.deleted_at IS NOT NULL THEN
        -- スレッドの復元でメッセージが戻った: メッセージと一緒に消えた星だけを戻す
        UPDATE public.galaxy_stars
        SET deleted_at = NULL
        WHERE source = 'chat'
          AND (source_ref ->> 'message_id') = NEW.id::text
          AND deleted_at = OLD.deleted_at;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_sync_chat_galaxy_stars
    AFTER UPDATE OF deleted_at ON public.chat_messages
    FOR EACH ROW
    WHEN (OLD.deleted_at IS DISTINCT FROM NEW.deleted_at)
    EXECUTE FUNCTION public.sync_chat_galaxy_stars_with_message();


-- ------------------------------------------------------------
-- 4. スレッドの完全削除で、そのスレッドの星も消す
-- ------------------------------------------------------------
CREATE FUNCTION public.delete_chat_thread_galaxy_stars()
    RETURNS trigger
    LANGUAGE plpgsql
    SECURITY DEFINER
    SET search_path = ''
    AS $$
BEGIN
    DELETE FROM public.galaxy_stars
    WHERE source = 'chat' AND source_id = OLD.id;
    RETURN OLD;
END;
$$;

CREATE TRIGGER trg_delete_chat_thread_galaxy_stars
    AFTER DELETE ON public.chat_threads
    FOR EACH ROW EXECUTE FUNCTION public.delete_chat_thread_galaxy_stars();


-- ------------------------------------------------------------
-- 5. 講義の星の作り直し(1講義 = 親1行。再分析のたびに丸ごと入れ替える。1つのトランザクション)
--
-- p_star: {"title": "...", "description": "...", "occurred_at": "...",
--          "embedding": [0.1, ...] または null, "embedding_model": "...",
--          "children": [{"idx": 1, "kind": "topic", "title": "...", "description": "...",
--                        "source_ref": {"topic_idx": 1}, "attributes": {}, "visual_attributes": {}}, ...]}
-- p_star が null なら、その講義の星を消すだけ。
-- 戻り値: 銀河に加えた星の数(1 + 子の数)。消しただけなら 0。
-- ------------------------------------------------------------
DROP FUNCTION public.replace_lecture_stars(uuid, uuid, timestamp with time zone, jsonb);

CREATE FUNCTION public.replace_lecture_star(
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
        user_id, title, description, kind, tags,
        source, source_id, source_ref, occurred_at, earned_at,
        children, embedding, embedding_model
    )
    VALUES (
        p_user_id,
        p_star ->> 'title',
        coalesce(p_star ->> 'description', ''),
        'learning',
        '{}'::text[],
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
-- 6. 集めた星の数
--    生きていて、銀河に加わっている(earned_at がある)行の star_count の合計。
--    講義の星は、講義かそのコースがゴミ箱にある間は数えない(戻すと戻る)。
--    チャットの星は、メッセージと一緒に deleted_at が付くので、ここでは星の deleted_at だけを見ればよい。
--    返す値: total_stars = 集めた星の数 / star_rows = 親の星の数 / by_source = 出どころごとの集めた星の数
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.galaxy_star_counts_for(p_user_id uuid)
    RETURNS TABLE (total_stars bigint, star_rows bigint, by_source jsonb)
    LANGUAGE sql
    STABLE
    SECURITY DEFINER
    SET search_path = ''
    AS $$
    WITH live AS (
        SELECT s.source, s.star_count
        FROM public.galaxy_stars s
        LEFT JOIN public.lectures l ON s.source = 'lecture' AND l.id = s.source_id
        LEFT JOIN public.courses c ON c.id = l.course_id
        WHERE s.user_id = p_user_id
          AND s.deleted_at IS NULL
          AND s.earned_at IS NOT NULL
          AND (
              s.source <> 'lecture'
              OR (l.id IS NOT NULL AND l.deleted_at IS NULL AND (c.id IS NULL OR c.deleted_at IS NULL))
          )
    ),
    per AS (
        SELECT source, sum(star_count)::bigint AS n, count(*)::bigint AS rows_n
        FROM live
        GROUP BY source
    )
    SELECT
        coalesce(sum(n), 0)::bigint,
        coalesce(sum(rows_n), 0)::bigint,
        coalesce(jsonb_object_agg(source, n), '{}'::jsonb)
    FROM per;
$$;


-- ------------------------------------------------------------
-- 7. 関数の権限(20261110000000 以降、public の関数は明示的に GRANT しないと呼べない)
-- ------------------------------------------------------------
REVOKE ALL ON FUNCTION public.sync_chat_galaxy_stars_with_message() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.delete_chat_thread_galaxy_stars() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.replace_lecture_star(uuid, uuid, jsonb) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.replace_lecture_star(uuid, uuid, jsonb) TO service_role;
-- galaxy_star_counts_for / get_my_galaxy_star_counts は CREATE OR REPLACE なので、20261124000000 の権限がそのまま残る。
