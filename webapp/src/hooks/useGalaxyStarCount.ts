import { useGalaxyStats } from './useGalaxyStats';

/** Returns null until the current account has a confirmed count. */
export function useGalaxyStarCount(userId: string | undefined): number | null {
  return useGalaxyStats(userId).stars?.total ?? null;
}
