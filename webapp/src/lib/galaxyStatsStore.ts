import { supabase } from './supabase';
import { onSessionReset } from './sessionCache';

export interface GalaxyStarsBreakdown {
  total: number;
  /** 出どころごとの集めた星の数({"lecture": 120, "chat": 30}) */
  bySource: Record<string, number>;
}

export interface GalaxyActivity {
  lectureCount: number;
  /** 授業の時間(秒)。音声の長さが分かっている講義だけの合計 */
  lectureSeconds: number;
  /** 自分が送ったチャットのメッセージの数 */
  chatMessageCount: number;
}

export interface GalaxyStatsSnapshot {
  userId: string | null;
  stars: GalaxyStarsBreakdown | null;
  activity: GalaxyActivity | null;
  /** 取っている最中 */
  reloading: boolean;
  /** 最後に取れた時刻(ms)。まだ取れていなければ null */
  fetchedAt: number | null;
}

/**
 * 銀河の Stats(集めた星・授業・チャット)を、アプリを開いているあいだ1つだけ持つ置き場。
 * Home も銀河ページも同じ値を見るので、画面を行き来しても取り直さない。取りに行くのは次のときだけ:
 *  - 最初に使ったとき(ページを開いたとき・ユーザーが変わったとき)
 *  - 更新ボタン(fetchGalaxyStats)
 *  - チャットで星が生まれたとき(notifyGalaxyStarsChanged → すでに取れているときだけ)
 *  - 最後に取ってから [STALE_AFTER_MS] 以上たって、画面が前面に戻ったとき・画面が開かれたとき
 * 保存はしない(オフラインでの利用は想定しない)。取れなかったときは、前に取れた値のまま。
 */
export const STALE_AFTER_MS = 3 * 60 * 60 * 1000;

let snapshot: GalaxyStatsSnapshot = { userId: null, stars: null, activity: null, reloading: false, fetchedAt: null };
const listeners = new Set<() => void>();
let requestId = 0;

function set(next: GalaxyStatsSnapshot) {
  snapshot = next;
  for (const listener of listeners) listener();
}

// ログアウト・ユーザーが変わったときは、前の人の値を捨てる(取りかけの結果も無効にする)
onSessionReset(() => {
  requestId++;
  set({ userId: null, stars: null, activity: null, reloading: false, fetchedAt: null });
});

export function subscribeGalaxyStats(listener: () => void): () => void {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

export function getGalaxyStatsSnapshot(): GalaxyStatsSnapshot {
  return snapshot;
}

function toCount(raw: unknown): number | null {
  if (typeof raw !== 'number' && typeof raw !== 'string') return null;
  const n = Number(raw);
  return Number.isFinite(n) && n >= 0 ? n : null;
}

/** サーバーに数えてもらい、置き場を更新する。新しい取得が始まっていたら、古い結果は捨てる。 */
export async function fetchGalaxyStats(userId: string): Promise<void> {
  const id = ++requestId;
  const same = snapshot.userId === userId ? snapshot : undefined;
  set({
    userId,
    stars: same?.stars ?? null,
    activity: same?.activity ?? null,
    reloading: true,
    fetchedAt: same?.fetchedAt ?? null,
  });
  try {
    const [starsRes, activityRes] = await Promise.all([
      supabase.rpc('get_my_galaxy_star_counts'),
      supabase.rpc('get_my_galaxy_activity_stats'),
    ]);
    if (id !== requestId) return;

    const starsRow = starsRes.error ? null : starsRes.data?.[0];
    const total = toCount(starsRow?.total_stars);
    const bySource: Record<string, number> = {};
    if (starsRow?.by_source && typeof starsRow.by_source === 'object') {
      for (const [k, v] of Object.entries(starsRow.by_source as Record<string, unknown>)) {
        const n = toCount(v);
        if (n !== null) bySource[k] = n;
      }
    }
    const actRow = activityRes.error ? null : activityRes.data?.[0];
    const lectureCount = toCount(actRow?.lecture_count);
    const lectureSeconds = toCount(actRow?.lecture_seconds);
    const chatMessageCount = toCount(actRow?.chat_message_count);

    const stars = total !== null ? { total, bySource } : snapshot.stars;
    const activity =
      lectureCount !== null && lectureSeconds !== null && chatMessageCount !== null
        ? { lectureCount, lectureSeconds, chatMessageCount }
        : snapshot.activity;
    set({
      userId,
      stars,
      activity,
      reloading: false,
      fetchedAt: total !== null || activity !== snapshot.activity ? Date.now() : snapshot.fetchedAt,
    });
  } catch {
    if (id === requestId) set({ ...snapshot, reloading: false });
  }
}

/** 画面が使い始めるときに呼ぶ。まだ取れていないとき(または古いとき)だけ取りに行く。 */
export function ensureGalaxyStats(userId: string): void {
  if (snapshot.userId !== userId) {
    // ユーザーが変わった: 前の人の値は捨てて、取り直す
    requestId++;
    snapshot = { userId, stars: null, activity: null, reloading: false, fetchedAt: null };
    set(snapshot);
  }
  if (snapshot.reloading) return;
  const stale = snapshot.fetchedAt === null || Date.now() - snapshot.fetchedAt >= STALE_AFTER_MS;
  if (stale) void fetchGalaxyStats(userId);
}

/** チャットで星が生まれたとき。すでに取れていれば、取り直す(まだなら、使い始めに取る)。 */
export function refreshGalaxyStatsIfLoaded(): void {
  if (snapshot.userId && snapshot.fetchedAt !== null) void fetchGalaxyStats(snapshot.userId);
}

if (typeof document !== 'undefined') {
  // 長く開いたままだった画面が前面に戻ったとき、古くなっていれば取り直す
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden && snapshot.userId) ensureGalaxyStats(snapshot.userId);
  });
}
