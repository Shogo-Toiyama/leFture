import { useEffect, useState } from 'react';
import { GALAXY_STARS_CHANGED } from '../lib/galaxyStars';
import { supabase } from '../lib/supabase';

/** Returns null until the current account has a confirmed count. */
export function useGalaxyStarCount(userId: string | undefined): number | null {
  const [result, setResult] = useState<{ userId: string; count: number }>();

  useEffect(() => {
    if (!userId) return;
    let request: AbortController | undefined;

    const refresh = async () => {
      request?.abort();
      const controller = new AbortController();
      request = controller;
      try {
        const { data, error } = await supabase.rpc('get_my_galaxy_star_counts').abortSignal(controller.signal);
        const raw = data?.[0]?.total_stars;
        if (controller.signal.aborted || error || (typeof raw !== 'number' && typeof raw !== 'string')) return;
        const count = Number(raw);
        if (Number.isSafeInteger(count) && count >= 0) setResult({ userId, count });
      } catch {
        // Home can keep showing its last known count until the next refresh.
      }
    };

    const onVisible = () => {
      if (!document.hidden) void refresh();
    };

    void refresh();
    window.addEventListener(GALAXY_STARS_CHANGED, refresh);
    document.addEventListener('visibilitychange', onVisible);
    return () => {
      request?.abort();
      window.removeEventListener(GALAXY_STARS_CHANGED, refresh);
      document.removeEventListener('visibilitychange', onVisible);
    };
  }, [userId]);

  return result && result.userId === userId ? result.count : null;
}
