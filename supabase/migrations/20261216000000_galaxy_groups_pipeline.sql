-- Learning Galaxy: 星雲・星座を自動で作る処理(フェーズ11・12)のための関数。
--
-- 設計: contents_generation/test_codes/learning_galaxy/07_groups_storage_display_plan.md の 8 章(2026-12-14〜15)
--
-- ・patrol が「回す人」を選ぶ: 前回の実行(galaxy_group_runs の kind = 'nebula_step')から p_interval_days 日以上たち、
--   まだ星雲の処理を通っていないチャットの星が1個以上あり、作り始める条件(内面の子を持つチャットの星が
--   p_min_inner_stars 個以上、p_min_days 日以上)を満たす人。前回の実行が古い順(初回が先)に p_max_count 人まで。
-- ・星ごとの判定は galaxy_stars.metadata.galaxy_groups に書く(galaxy_mark_stars)。
--   {"nebula": {"verdict": "member" | "not_inner" | "waiting", "at": "...", "prompt": "..."}}
--   星雲の処理を通っていない星 = metadata.galaxy_groups.nebula が無く、どの星雲にも入っていない星。
-- ・どちらも service_role(バックエンド)だけが呼ぶ。


CREATE OR REPLACE FUNCTION public.list_users_due_galaxy_groups(
    p_interval_days integer,
    p_min_inner_stars integer,
    p_min_days integer,
    p_max_count integer
)
RETURNS TABLE (user_id uuid, last_run_at timestamp with time zone)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    WITH unseen AS (
        SELECT DISTINCT s.user_id
        FROM public.galaxy_stars s
        WHERE s.source = 'chat'
          AND s.deleted_at IS NULL
          AND (s.metadata -> 'galaxy_groups' -> 'nebula') IS NULL
          AND NOT EXISTS (
              SELECT 1 FROM public.galaxy_group_members m
              WHERE m.star_id = s.id AND m.kind = 'nebula'
          )
    ),
    last_run AS (
        SELECT r.user_id, max(r.created_at) AS at
        FROM public.galaxy_group_runs r
        WHERE r.kind = 'nebula_step'
          AND r.user_id IN (SELECT u.user_id FROM unseen u)
        GROUP BY r.user_id
    ),
    due AS (
        SELECT u.user_id, lr.at
        FROM unseen u
        LEFT JOIN last_run lr ON lr.user_id = u.user_id
        WHERE lr.at IS NULL OR lr.at <= now() - make_interval(days => p_interval_days)
    ),
    started AS (
        SELECT s.user_id
        FROM public.galaxy_stars s
        WHERE s.user_id IN (SELECT d.user_id FROM due d)
          AND s.source = 'chat'
          AND s.deleted_at IS NULL
          AND EXISTS (
              SELECT 1 FROM jsonb_array_elements(coalesce(s.children, '[]'::jsonb)) c
              WHERE c ->> 'kind' IN ('trait', 'value', 'insight', 'aspiration')
          )
        GROUP BY s.user_id
        HAVING count(*) >= p_min_inner_stars
           AND count(DISTINCT (s.occurred_at AT TIME ZONE 'UTC')::date) >= p_min_days
    )
    SELECT d.user_id, d.at
    FROM due d
    JOIN started st ON st.user_id = d.user_id
    ORDER BY d.at ASC NULLS FIRST
    LIMIT p_max_count;
$$;

REVOKE ALL ON FUNCTION public.list_users_due_galaxy_groups(integer, integer, integer, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.list_users_due_galaxy_groups(integer, integer, integer, integer) TO service_role;


-- p_marks: [{"star_id": "...", "key": "nebula", "value": {...}}, ...]
-- 本人の星だけ書き換える。metadata の他のキーは残す。書いた行数を返す。
CREATE OR REPLACE FUNCTION public.galaxy_mark_stars(p_user_id uuid, p_marks jsonb)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_mark jsonb;
    v_count integer := 0;
    v_n integer;
BEGIN
    FOR v_mark IN SELECT * FROM jsonb_array_elements(coalesce(p_marks, '[]'::jsonb)) LOOP
        UPDATE public.galaxy_stars
        SET metadata = jsonb_set(
                CASE WHEN jsonb_typeof(metadata -> 'galaxy_groups') = 'object' THEN metadata
                     ELSE coalesce(metadata, '{}'::jsonb) || '{"galaxy_groups": {}}'::jsonb END,
                ARRAY['galaxy_groups', v_mark ->> 'key'],
                v_mark -> 'value',
                true)
        WHERE id = (v_mark ->> 'star_id')::uuid
          AND user_id = p_user_id;
        GET DIAGNOSTICS v_n = ROW_COUNT;
        v_count := v_count + v_n;
    END LOOP;
    RETURN v_count;
END;
$$;

REVOKE ALL ON FUNCTION public.galaxy_mark_stars(uuid, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.galaxy_mark_stars(uuid, jsonb) TO service_role;
