import { useCallback, useEffect, useSyncExternalStore } from 'react';
import {
  ensureGalaxyStats,
  fetchGalaxyStats,
  getGalaxyStatsSnapshot,
  subscribeGalaxyStats,
} from '../lib/galaxyStatsStore';

export type { GalaxyActivity, GalaxyStarsBreakdown } from '../lib/galaxyStatsStore';

/**
 * 銀河の Stats(集めた星・授業・チャット)。値はアプリ全体で1つ(lib/galaxyStatsStore.ts)。
 * 使い始めに、まだ取れていなければ1回だけ取る。画面を行き来しても取り直さない。reload() で取り直す。
 * 取れるまでは null。
 */
export function useGalaxyStats(userId: string | undefined) {
  const snap = useSyncExternalStore(subscribeGalaxyStats, getGalaxyStatsSnapshot);

  useEffect(() => {
    if (userId) ensureGalaxyStats(userId);
  }, [userId]);

  const reload = useCallback(async () => {
    if (userId) await fetchGalaxyStats(userId);
  }, [userId]);

  const mine = userId && snap.userId === userId ? snap : undefined;
  return { stars: mine?.stars ?? null, activity: mine?.activity ?? null, reloading: !!mine?.reloading, reload };
}
