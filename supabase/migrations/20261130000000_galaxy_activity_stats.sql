-- Learning Galaxy: 銀河ページの Stats(アプリ内の活動の数)。
--
-- get_my_galaxy_activity_stats(): 本人(auth.uid())の活動を1行で返す。
--   lecture_count      = 受けた授業の数。講義かそのコースがゴミ箱にある間は数えない(星の数と同じ数え方)。
--   lecture_seconds    = 授業の時間(秒)。音声の長さ(lectures.audio_duration_seconds)が分かっている講義だけの合計。
--                        長さが空の講義は 0 秒として足す(2026-11-29 の決定: 今ある長さだけ)。
--   chat_message_count = 自分が送ったチャットのメッセージの数。メッセージを編集で消した・スレッドごとゴミ箱に入れたぶんは
--                        数えない(deleted_at が付く。チャットの星と同じ)。
-- 日記・星座・星雲は、機能ができたら項目を足す。

CREATE FUNCTION public.get_my_galaxy_activity_stats()
    RETURNS TABLE (lecture_count bigint, lecture_seconds double precision, chat_message_count bigint)
    LANGUAGE sql
    STABLE
    SECURITY DEFINER
    SET search_path = ''
    AS $$
    SELECT
        (SELECT count(*)
           FROM public.lectures l
           LEFT JOIN public.courses c ON c.id = l.course_id
          WHERE l.user_id = auth.uid()
            AND l.deleted_at IS NULL
            AND (c.id IS NULL OR c.deleted_at IS NULL))::bigint,
        (SELECT coalesce(sum(l.audio_duration_seconds), 0)::double precision
           FROM public.lectures l
           LEFT JOIN public.courses c ON c.id = l.course_id
          WHERE l.user_id = auth.uid()
            AND l.deleted_at IS NULL
            AND (c.id IS NULL OR c.deleted_at IS NULL)),
        (SELECT count(*)
           FROM public.chat_messages m
          WHERE m.user_id = auth.uid()
            AND m.role = 'user'
            AND m.deleted_at IS NULL)::bigint;
$$;

REVOKE ALL ON FUNCTION public.get_my_galaxy_activity_stats() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_galaxy_activity_stats() TO authenticated, service_role;
