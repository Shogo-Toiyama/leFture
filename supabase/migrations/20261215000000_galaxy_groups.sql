-- Learning Galaxy: 星雲・星座(galaxy_groups)の保存基盤。
--
-- 設計: contents_generation/test_codes/learning_galaxy/07_groups_storage_display_plan.md(2026-12-14)
--
-- ・星雲・星座 1つ = galaxy_groups の1行。どの星が入っているかは galaxy_group_members。galaxy_stars は変えない。
-- ・slot = その人の中で、種類ごとに生まれた順(0, 1, 2, …)。星空View の場所はここから決める(後から増えても前のものが動かない)。
-- ・星座の星がゴミ箱に入っても行は書き換えない。読むとき(クライアント)に、見えない星を含む星座を隠す。
-- ・origin = 'manual' は、処理ではなく手で作ったもの(開発者のアカウントの例外など)。表示は同じ。
-- ・書き込みはバックエンド(service_role)だけ。本人は自分の星雲・星座を読める。処理の記録(galaxy_group_runs)は本人も読めない。


-- ------------------------------------------------------------
-- 1. galaxy_groups
-- ------------------------------------------------------------
CREATE TABLE public.galaxy_groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    kind text NOT NULL,
    slot integer NOT NULL,

    -- 星雲: 名前と一文 / 星座: 名前(〜座)と、見つける段の一文(動き方)
    name text NOT NULL,
    summary text DEFAULT ''::text NOT NULL,
    -- 星座だけ: 物語(本人に見せる)、形、作画への指示
    story text,
    shape text,
    motif_en text,
    -- 星座だけ: 作画 {"art": [{"d", "w", "dash", "fill"}], "dots": [{"x", "y", "r"}]}(1000×1000、y 下向き)
    art jsonb,
    -- 星座だけ: 配置 {"points": [{"star_id", "name", "x", "y"}], "lines": [{"a", "b", "part"}]}(a, b は star_id)
    layout jsonb,
    -- 星が増えて配置をやり直すたびに +1
    layout_version integer DEFAULT 1 NOT NULL,
    -- 種類ごとの細かい値。星座: {"kind": "how", "center": "love_of_thing", "distance": 2, "scenes": [...]} / 星雲: {"color": 0..1}(任意)
    attrs jsonb DEFAULT '{}'::jsonb NOT NULL,

    origin text DEFAULT 'pipeline'::text NOT NULL,
    born_at timestamp with time zone NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE ONLY public.galaxy_groups
    ADD CONSTRAINT galaxy_groups_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.galaxy_groups
    ADD CONSTRAINT galaxy_groups_user_id_fkey
    FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.galaxy_groups
    ADD CONSTRAINT galaxy_groups_kind_check CHECK (kind IN ('nebula', 'constellation'));
ALTER TABLE ONLY public.galaxy_groups
    ADD CONSTRAINT galaxy_groups_origin_check CHECK (origin IN ('pipeline', 'manual'));
ALTER TABLE ONLY public.galaxy_groups
    ADD CONSTRAINT galaxy_groups_slot_check CHECK (slot >= 0);
-- 下の galaxy_group_members の複合外部キー(星の種類を写すため)の相手
ALTER TABLE ONLY public.galaxy_groups
    ADD CONSTRAINT galaxy_groups_id_kind_user_key UNIQUE (id, kind, user_id);

CREATE UNIQUE INDEX uq_galaxy_groups_user_kind_slot
    ON public.galaxy_groups (user_id, kind, slot);
CREATE INDEX idx_galaxy_groups_user_live
    ON public.galaxy_groups (user_id)
    WHERE deleted_at IS NULL;

CREATE TRIGGER trg_set_updated_at
    BEFORE UPDATE ON public.galaxy_groups
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.galaxy_groups ENABLE ROW LEVEL SECURITY;
CREATE POLICY "select own galaxy groups"
    ON public.galaxy_groups FOR SELECT TO authenticated
    USING (user_id = auth.uid());


-- ------------------------------------------------------------
-- 2. galaxy_group_members
--    1つの星は星雲1つ・星座1つまで(星雲と星座の両方には入れる)。
--    kind と user_id は galaxy_groups の写し。複合外部キーで、写しがずれないようにする。
-- ------------------------------------------------------------
CREATE TABLE public.galaxy_group_members (
    group_id uuid NOT NULL,
    star_id uuid NOT NULL,
    kind text NOT NULL,
    user_id uuid NOT NULL,
    -- core = 星座の主星 / turn = 転機の星 / member = それ以外
    role text DEFAULT 'member'::text NOT NULL,
    joined_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.galaxy_group_members
    ADD CONSTRAINT galaxy_group_members_pkey PRIMARY KEY (group_id, star_id);
ALTER TABLE ONLY public.galaxy_group_members
    ADD CONSTRAINT galaxy_group_members_group_fkey
    FOREIGN KEY (group_id, kind, user_id) REFERENCES public.galaxy_groups (id, kind, user_id) ON DELETE CASCADE;
ALTER TABLE ONLY public.galaxy_group_members
    ADD CONSTRAINT galaxy_group_members_star_id_fkey
    FOREIGN KEY (star_id) REFERENCES public.galaxy_stars(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.galaxy_group_members
    ADD CONSTRAINT galaxy_group_members_role_check CHECK (role IN ('member', 'core', 'turn'));

CREATE UNIQUE INDEX uq_galaxy_group_members_star_kind
    ON public.galaxy_group_members (star_id, kind);
CREATE INDEX idx_galaxy_group_members_user
    ON public.galaxy_group_members (user_id);

ALTER TABLE public.galaxy_group_members ENABLE ROW LEVEL SECURITY;
CREATE POLICY "select own galaxy group members"
    ON public.galaxy_group_members FOR SELECT TO authenticated
    USING (user_id = auth.uid());


-- ------------------------------------------------------------
-- 3. galaxy_group_runs(処理の記録。いつ・どのモデル・費用・結果)
-- ------------------------------------------------------------
CREATE TABLE public.galaxy_group_runs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    -- 'nebula_step' | 'constellation_find' | 'constellation_shape' | 'constellation_draw' | 'constellation_place' | 'manual_import'
    kind text NOT NULL,
    group_id uuid,
    model text,
    prompt_version text,
    cost_usd numeric,
    result jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.galaxy_group_runs
    ADD CONSTRAINT galaxy_group_runs_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.galaxy_group_runs
    ADD CONSTRAINT galaxy_group_runs_user_id_fkey
    FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.galaxy_group_runs
    ADD CONSTRAINT galaxy_group_runs_group_id_fkey
    FOREIGN KEY (group_id) REFERENCES public.galaxy_groups(id) ON DELETE SET NULL;

CREATE INDEX idx_galaxy_group_runs_user ON public.galaxy_group_runs (user_id, created_at);

-- 本人にも見せない(policy なし = service_role だけ)
ALTER TABLE public.galaxy_group_runs ENABLE ROW LEVEL SECURITY;
