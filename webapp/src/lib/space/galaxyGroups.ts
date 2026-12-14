import { supabase } from '../supabase';

/**
 * 星空View 用に、本人の星雲・星座を読む(設計 07 の 2)。星と一緒に、星空に入るときだけ読む。
 * テーブルがまだ無い(migration の前)ときは、星雲・星座なしとして扱う。
 */

export type GroupKind = 'nebula' | 'constellation';
export type MemberRole = 'member' | 'core' | 'turn';

export interface ConstellationArt {
  art: { d: string; w?: string; dash?: boolean; fill?: boolean }[];
  dots: { x: number; y: number; r?: number }[];
}

export interface ConstellationLayout {
  points: { star_id: string; name?: string; x: number; y: number }[];
  lines: { a: string; b: string; part?: string }[];
}

export interface GalaxyGroup {
  id: string;
  kind: GroupKind;
  slot: number;
  name: string;
  summary: string;
  story: string | null;
  shape: string | null;
  art: ConstellationArt | null;
  layout: ConstellationLayout | null;
  bornAt: string;
  /** 星の id と役割(core = 星座の主星 / turn = 転機の星)。読んだ星の一覧に無い星もそのまま入っている */
  members: { starId: string; role: MemberRole }[];
}

interface GroupRow {
  id: string;
  kind: GroupKind;
  slot: number;
  name: string;
  summary: string | null;
  story: string | null;
  shape: string | null;
  art: ConstellationArt | null;
  layout: ConstellationLayout | null;
  born_at: string;
}

const MISSING_TABLE = new Set(['PGRST205', '42P01']);

export async function fetchGalaxyGroups(userId: string): Promise<GalaxyGroup[]> {
  const g = await supabase
    .from('galaxy_groups')
    .select('id,kind,slot,name,summary,story,shape,art,layout,born_at')
    .eq('user_id', userId)
    .is('deleted_at', null)
    .order('born_at', { ascending: true });
  if (g.error) {
    if (MISSING_TABLE.has(g.error.code)) return [];
    throw g.error;
  }
  const rows = (g.data ?? []) as GroupRow[];
  if (!rows.length) return [];
  const m = await supabase.from('galaxy_group_members').select('group_id,star_id,role').eq('user_id', userId);
  if (m.error) throw m.error;
  const byGroup = new Map<string, GalaxyGroup['members']>();
  for (const r of (m.data ?? []) as { group_id: string; star_id: string; role: MemberRole }[]) {
    const list = byGroup.get(r.group_id) ?? [];
    list.push({ starId: r.star_id, role: r.role });
    byGroup.set(r.group_id, list);
  }
  return rows.map((r) => ({
    id: r.id,
    kind: r.kind,
    slot: r.slot,
    name: r.name,
    summary: r.summary ?? '',
    story: r.story,
    shape: r.shape,
    art: r.art,
    layout: r.layout,
    bornAt: r.born_at,
    members: byGroup.get(r.id) ?? [],
  }));
}

/**
 * 見せるまとまりだけにする(設計 07 の 2-3)。行は書き換えず、読むときに決める。
 * - 星雲: 見えない星(ゴミ箱など)をメンバーから外す。0個なら出さない。
 * - 星座: 見えない星が1つでもあれば出さない(線と絵がその星を前提にしているため)。配置が無いものも出さない。
 */
export function visibleGroups(groups: GalaxyGroup[], liveStarIds: Set<string>): GalaxyGroup[] {
  const out: GalaxyGroup[] = [];
  for (const g of groups) {
    if (g.kind === 'nebula') {
      const members = g.members.filter((m) => liveStarIds.has(m.starId));
      if (members.length) out.push({ ...g, members });
    } else if (g.layout && g.members.length && g.members.every((m) => liveStarIds.has(m.starId))) {
      out.push(g);
    }
  }
  return out;
}
