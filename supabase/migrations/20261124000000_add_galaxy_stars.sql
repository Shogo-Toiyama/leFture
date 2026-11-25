-- Learning Galaxy: 星(galaxy_stars)の保存基盤。
--
-- 設計: contents_generation/test_codes/learning_galaxy/03_design.md と 04_decisions.md(2026-11-24)
--
-- ・星1つ = 1行。講義のトピック1つ、またはチャットの「名前のある星」1つ。
--   小星(micro_stars)は持たない。名前のない星は行にせず、根拠の数(evidence_counts)として持つ。
-- ・講義・チャット・今後の日記など、どこから生まれた星も同じテーブルに入れる。出どころは text の source で区別する
--   (CHECK は付けない。出どころは今後増える)。
-- ・「集めた星の数」= 生きている行の star_count の合計。star_count = 1 + 名前のない星の数。
-- ・講義の星は、再分析のたびに replace_lecture_stars() でその講義の星を丸ごと作り直す(1つのトランザクション)。
--   更新ではなく作り直しなのは、再分析でトピック数が変わるため。
-- ・講義・コースをゴミ箱に入れたら、ゴミ箱の間は集めた星の数に入れず、戻すと戻る(案A)。
--   星の行は消さず、数えるときに lectures.deleted_at / courses.deleted_at を見る。完全削除(lectures の DELETE)で星も消える。
-- ・書き込みはバックエンド(service_role)だけ。本人は自分の星を読める。


-- ------------------------------------------------------------
-- 1. galaxy_stars
-- ------------------------------------------------------------
CREATE TABLE public.galaxy_stars (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,

    -- 星の基本情報
    title text NOT NULL,
    description text DEFAULT ''::text NOT NULL,
    -- 'learning'(講義のトピック) / チャットは 'thought' 'desire' 'idea' 'curiosity' 'insight' 'experience' 'feeling' 'value' など。
    -- 種類は今後増えるので CHECK は付けない。
    kind text NOT NULL,
    tags text[] DEFAULT '{}'::text[] NOT NULL,

    -- 出どころ: 'lecture' | 'chat' | 'diary' | ...
    source text NOT NULL,
    -- lecture: lectures.id / chat: chat_threads.id など。出どころによって参照先が違うので外部キーは張らない。
    source_id uuid,
    -- 出どころの中での位置。lecture: {"topic_idx": 2} / chat: {"message_ids": ["..."]}
    source_ref jsonb DEFAULT '{}'::jsonb NOT NULL,
    -- 本人の言葉(チャット)
    source_quote text,
    -- 星が生まれた元の出来事の日時(講義の日時 / 発言の日時)。1日あたりの獲得数の集計はこちらを使う。
    -- (講義の星は作り直すと created_at が変わるため)
    occurred_at timestamp with time zone NOT NULL,

    -- 名前のない星(根拠)。例: {"own_words": 4, "emotion": 2, "experience": 1, "future": 1, "revisit": 1}
    evidence_counts jsonb DEFAULT '{}'::jsonb NOT NULL,
    -- 根拠の参照。例: [{"type": "revisit", "star_id": "..."}]
    evidence_refs jsonb DEFAULT '[]'::jsonb NOT NULL,
    -- この星が銀河に加える星の数 = 1 + 名前のない星の数。講義の星は常に 1。
    star_count integer DEFAULT 1 NOT NULL,

    -- 恒星View用の見た目(今は使わない)
    visual_attributes jsonb DEFAULT '{}'::jsonb NOT NULL,

    -- 星雲・星座・「過去/未来とのつながり」用。title(+keywords)を埋め込む。作るときに埋めるが、失敗しても星は作る(NULLのまま後で埋める)。
    embedding extensions.vector(768),
    embedding_model text,

    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    -- 論理削除(チャットのスレッド削除に合わせるなど)。講義の星はここでは消さず、数えるときに講義のゴミ箱を見る。
    deleted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE ONLY public.galaxy_stars
    ADD CONSTRAINT galaxy_stars_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.galaxy_stars
    ADD CONSTRAINT galaxy_stars_user_id_fkey
    FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.galaxy_stars
    ADD CONSTRAINT galaxy_stars_source_check CHECK (source <> ''::text);
ALTER TABLE ONLY public.galaxy_stars
    ADD CONSTRAINT galaxy_stars_star_count_check CHECK (star_count >= 1);

-- 講義の星は「講義 + トピック番号」で一意(作り直しの途中経過や二重実行で同じトピックの星が重ならないようにする)
CREATE UNIQUE INDEX uq_galaxy_stars_lecture_topic
    ON public.galaxy_stars (source_id, ((source_ref ->> 'topic_idx')))
    WHERE source = 'lecture' AND deleted_at IS NULL;

CREATE INDEX idx_galaxy_stars_user_live
    ON public.galaxy_stars (user_id, occurred_at)
    WHERE deleted_at IS NULL;
CREATE INDEX idx_galaxy_stars_source ON public.galaxy_stars (source, source_id);
CREATE INDEX idx_galaxy_stars_embedding
    ON public.galaxy_stars
    USING hnsw (embedding extensions.vector_cosine_ops)
    WHERE deleted_at IS NULL AND embedding IS NOT NULL;

CREATE TRIGGER trg_set_updated_at
    BEFORE UPDATE ON public.galaxy_stars
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.galaxy_stars ENABLE ROW LEVEL SECURITY;
-- 書き込みはバックエンド(service_role)だけ。本人は自分の星を読める。
CREATE POLICY "select own galaxy stars"
    ON public.galaxy_stars FOR SELECT TO authenticated
    USING (user_id = auth.uid());


-- ------------------------------------------------------------
-- 2. 講義の完全削除で、その講義の星も消す
--    講義の削除はゴミ箱(deleted_at)→30日後の完全削除。コースの完全削除も lectures へのカスケードで
--    行ごとにこのトリガーが走る。ゴミ箱の間の扱いは get_galaxy_star_counts で行う。
-- ------------------------------------------------------------
CREATE FUNCTION public.delete_lecture_galaxy_stars()
    RETURNS trigger
    LANGUAGE plpgsql
    SECURITY DEFINER
    SET search_path = ''
    AS $$
BEGIN
    DELETE FROM public.galaxy_stars
    WHERE source = 'lecture' AND source_id = OLD.id;
    RETURN OLD;
END;
$$;

CREATE TRIGGER trg_delete_lecture_galaxy_stars
    AFTER DELETE ON public.lectures
    FOR EACH ROW EXECUTE FUNCTION public.delete_lecture_galaxy_stars();


-- ------------------------------------------------------------
-- 3. 講義の星の作り直し(再分析のたびに、その講義の星を丸ごと入れ替える。1つのトランザクション)
--
-- p_stars: [{"topic_idx": 1, "title": "...", "description": "...", "tags": ["..."],
--            "embedding": [0.1, ...] または null, "embedding_model": "..."}, ...]
-- 新しい分析が成功した後で呼ぶ。p_stars が空なら、その講義の星を全部消す。
-- 戻り値: 作った星の数。
-- ------------------------------------------------------------
CREATE FUNCTION public.replace_lecture_stars(
    p_user_id uuid,
    p_lecture_id uuid,
    p_occurred_at timestamp with time zone,
    p_stars jsonb
)
    RETURNS integer
    LANGUAGE plpgsql
    SET search_path = ''
    AS $$
DECLARE
    n integer;
BEGIN
    DELETE FROM public.galaxy_stars
    WHERE user_id = p_user_id AND source = 'lecture' AND source_id = p_lecture_id;

    INSERT INTO public.galaxy_stars (
        user_id, title, description, kind, tags,
        source, source_id, source_ref, occurred_at,
        star_count, embedding, embedding_model
    )
    SELECT
        p_user_id,
        e ->> 'title',
        coalesce(e ->> 'description', ''),
        'learning',
        CASE WHEN jsonb_typeof(e -> 'tags') = 'array'
             THEN ARRAY(SELECT jsonb_array_elements_text(e -> 'tags'))
             ELSE '{}'::text[]
        END,
        'lecture',
        p_lecture_id,
        jsonb_build_object('topic_idx', e -> 'topic_idx'),
        p_occurred_at,
        1,
        (e ->> 'embedding')::extensions.vector(768),
        e ->> 'embedding_model'
    FROM jsonb_array_elements(coalesce(p_stars, '[]'::jsonb)) AS e;

    GET DIAGNOSTICS n = ROW_COUNT;
    RETURN n;
END;
$$;


-- ------------------------------------------------------------
-- 4. 集めた星の数
--    生きている星の star_count の合計。講義の星は、講義がゴミ箱に入っている間と、
--    そのコースがゴミ箱に入っている間は数えない(戻すと戻る)。
--    galaxy_star_counts_for: バックエンド用(user_id を引数に取る)。service_role だけが呼べる。
--    get_my_galaxy_star_counts: アプリ用(本人のJWTの auth.uid())。
--    返す値: total_stars = 集めた星の数 / star_rows = 星の行の数(名前のある星と講義の星の数) / by_source = 出どころごとの集めた星の数
-- ------------------------------------------------------------
CREATE FUNCTION public.galaxy_star_counts_for(p_user_id uuid)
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

CREATE FUNCTION public.get_my_galaxy_star_counts()
    RETURNS TABLE (total_stars bigint, star_rows bigint, by_source jsonb)
    LANGUAGE sql
    STABLE
    SECURITY DEFINER
    SET search_path = ''
    AS $$
    SELECT * FROM public.galaxy_star_counts_for(auth.uid());
$$;


-- ------------------------------------------------------------
-- 5. 関数の権限(20261110000000 以降、public の関数は明示的に GRANT しないと呼べない)
-- ------------------------------------------------------------
REVOKE ALL ON FUNCTION public.delete_lecture_galaxy_stars() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.replace_lecture_stars(uuid, uuid, timestamp with time zone, jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.galaxy_star_counts_for(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_my_galaxy_star_counts() FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.replace_lecture_stars(uuid, uuid, timestamp with time zone, jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.galaxy_star_counts_for(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_my_galaxy_star_counts() TO authenticated, service_role;
