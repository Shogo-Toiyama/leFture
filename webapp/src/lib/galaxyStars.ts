import { refreshGalaxyStatsIfLoaded } from './galaxyStatsStore';

/** チャットで星が生まれたとき。銀河の Stats がすでに取れていれば、取り直す。 */
export function notifyGalaxyStarsChanged(): void {
  refreshGalaxyStatsIfLoaded();
}
