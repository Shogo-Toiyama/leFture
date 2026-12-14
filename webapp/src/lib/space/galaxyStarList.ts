import { supabase } from '../supabase';
import type { GalaxyStar, GalaxyStarChild } from './starLook';

/**
 * 星空View 用に、本人の星を全部読む(星空に入るときだけ。保存はしない)。
 * 数え方は集めた星の数(galaxy_star_counts_for)と同じ: 生きていて銀河に加わっている星だけ。
 * 講義の星は、講義かそのコースがゴミ箱にある間は出さない。embedding は読まない(重いので)。
 */
const PAGE = 1000;

interface StarRow {
  id: string;
  title: string;
  description: string | null;
  source: string;
  source_id: string | null;
  occurred_at: string;
  children: unknown;
  visual_attributes: Record<string, unknown> | null;
}

function toChildren(raw: unknown): GalaxyStarChild[] {
  if (!Array.isArray(raw)) return [];
  return raw
    .filter((c): c is Record<string, unknown> => !!c && typeof c === 'object')
    .map((c) => ({
      idx: typeof c.idx === 'number' ? c.idx : undefined,
      kind: typeof c.kind === 'string' ? c.kind : 'topic',
      title: typeof c.title === 'string' ? c.title : '',
      description: typeof c.description === 'string' ? c.description : '',
      quote: typeof c.quote === 'string' ? c.quote : undefined,
      attributes: (c.attributes && typeof c.attributes === 'object' ? c.attributes : {}) as GalaxyStarChild['attributes'],
    }));
}

export async function fetchGalaxyStarList(userId: string): Promise<GalaxyStar[]> {
  const rows: StarRow[] = [];
  for (let from = 0; ; from += PAGE) {
    const { data, error } = await supabase
      .from('galaxy_stars')
      .select('id,title,description,source,source_id,occurred_at,children,visual_attributes')
      .eq('user_id', userId)
      .is('deleted_at', null)
      .not('earned_at', 'is', null)
      .order('occurred_at', { ascending: true })
      .range(from, from + PAGE - 1);
    if (error) throw error;
    rows.push(...((data ?? []) as StarRow[]));
    if (!data || data.length < PAGE) break;
  }

  // 講義の星: 講義・コースがゴミ箱にあるものは外す(数え方と同じ)
  const lectureIds = [...new Set(rows.filter((r) => r.source === 'lecture' && r.source_id).map((r) => r.source_id as string))];
  const liveLectures = new Set<string>();
  for (let i = 0; i < lectureIds.length; i += 200) {
    const ids = lectureIds.slice(i, i + 200);
    const { data, error } = await supabase.from('lectures').select('id,deleted_at,course_id').in('id', ids);
    if (error) throw error;
    const lectures = (data ?? []) as { id: string; deleted_at: string | null; course_id: string | null }[];
    const courseIds = [...new Set(lectures.map((l) => l.course_id).filter((c): c is string => !!c))];
    const deadCourses = new Set<string>();
    if (courseIds.length) {
      const res = await supabase.from('courses').select('id,deleted_at').in('id', courseIds);
      if (res.error) throw res.error;
      for (const c of (res.data ?? []) as { id: string; deleted_at: string | null }[]) if (c.deleted_at) deadCourses.add(c.id);
    }
    for (const l of lectures) if (!l.deleted_at && !(l.course_id && deadCourses.has(l.course_id))) liveLectures.add(l.id);
  }

  return rows
    .filter((r) => r.source !== 'lecture' || (r.source_id !== null && liveLectures.has(r.source_id)))
    .map((r) => {
      const color = r.visual_attributes?.color;
      return {
        id: r.id,
        title: r.title,
        description: r.description ?? '',
        source: r.source,
        sourceId: r.source_id,
        occurredAt: r.occurred_at,
        children: toChildren(r.children),
        color: typeof color === 'number' && color >= 0 && color <= 1 ? color : null,
      };
    });
}
