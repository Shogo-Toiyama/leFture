// 検証用の偽物: 本物の通信・ログインを使わず、URL の ?stars=N&lang=ja から数を作る。
const q = new URLSearchParams(location.search);
const stars = Number(q.get('stars') ?? 540);
const fail = q.get('fail') === '1';

export const supabase = {
  rpc: async (name: string) => {
    if (fail) return { data: null, error: { message: 'offline' } };
    if (name === 'get_my_galaxy_star_counts') {
      return { data: [{ total_stars: stars, star_rows: 1, by_source: { lecture: Math.round(stars * 0.2), chat: Math.round(stars * 0.8) } }], error: null };
    }
    if (name === 'get_my_galaxy_activity_stats') {
      return { data: [{ lecture_count: Math.max(1, Math.round(stars / 30)), lecture_seconds: Math.round(stars * 150), chat_message_count: Math.round(stars * 0.45) }], error: null };
    }
    throw new Error(name);
  },
};

export const useAuth = () => ({ session: null, user: { id: '5be0566d-9b7a-499f-b7d2-f1c736fd5082' }, loading: false });
