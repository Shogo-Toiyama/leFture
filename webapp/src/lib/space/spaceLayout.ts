import { hashStr, mix, rngFor, TAU, type RGB } from './starForgeCore';
import { lookFor, sizeRanks, type GalaxyStar, type StarLook } from './starLook';
import type { GalaxyGroup } from './galaxyGroups';

/**
 * 星空View の「どこに何があるか」(描画のない純粋な計算)。spaceEngine.setStars から切り出した(2026-12-15)。
 * Flutter(user_interface/lib/core/galaxy_space/space_layout.dart)も同じ計算をするので、ここを変えたら Dart も直す。
 * 一致は user_interface/test/core/galaxy_space/ のテスト(tools/galaxy_space/make_golden.mjs が作る値)で確かめる。
 */

export type V3 = [number, number, number];
export const v3 = {
  add: (a: V3, b: V3): V3 => [a[0] + b[0], a[1] + b[1], a[2] + b[2]],
  sub: (a: V3, b: V3): V3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]],
  mul: (a: V3, s: number): V3 => [a[0] * s, a[1] * s, a[2] * s],
  dot: (a: V3, b: V3) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross: (a: V3, b: V3): V3 => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]],
  len: (a: V3) => Math.hypot(a[0], a[1], a[2]),
  norm: (a: V3): V3 => {
    const l = Math.hypot(a[0], a[1], a[2]) || 1;
    return [a[0] / l, a[1] / l, a[2] / l];
  },
};

export const gauss = (r: () => number) => {
  let u = 0;
  let v = 0;
  while (u === 0) u = r();
  while (v === 0) v = r();
  return Math.sqrt(-2 * Math.log(u)) * Math.cos(TAU * v);
};

export const GROUP_POINTS = 64;
/** 星雲・星座の中心: 種類ごとの slot を、64点のフィボナッチ球の点に(星雲は偶数番、星座は奇数番) */
export function groupCenter(kind: GalaxyGroup['kind'], slot: number, id: string, WS: number): V3 {
  const i = (slot * 2 + (kind === 'constellation' ? 1 : 0)) % GROUP_POINTS;
  const k = i + 0.5;
  const phi = Math.acos(1 - (2 * k) / GROUP_POINTS);
  const th = Math.PI * (1 + Math.sqrt(5)) * k;
  const R = (kind === 'constellation' ? 62 : 50 + (hashStr(id) % 14)) * WS;
  return [Math.cos(th) * Math.sin(phi) * R, Math.cos(phi) * R * 0.55, Math.sin(th) * Math.sin(phi) * R];
}

export interface LayoutGroup {
  g: GalaxyGroup;
  center: V3;
  /** 星雲: 広がり / 星座: 板の大きさ */
  spread: number;
  puffs: { pos: V3; rad: number; col: RGB; a: number }[];
  normal: V3;
  right: V3;
  up: V3;
  S: number;
  /** 星座: 板の上の位置(-1..1、y 上向き) */
  uv: Map<string, [number, number]>;
  edges: [string, string][];
}

export interface LayoutStar {
  id: string;
  star: GalaxyStar;
  pos: V3;
  look: StarLook;
  worldR: number;
  strong: boolean;
  neb: LayoutGroup | null;
  con: LayoutGroup | null;
}

export function planePoint(g: LayoutGroup, u: number, v: number): V3 {
  return v3.add(g.center, v3.add(v3.mul(g.right, u * g.S), v3.mul(g.up, v * g.S)));
}

/** 星と、見せる星雲・星座(visibleGroups を通したもの)から、空間の配置を作る */
export function layoutSpace(list: GalaxyStar[], groupList: GalaxyGroup[], now: number) {
  const ranks = sizeRanks(list);
  const WS = Math.max(1, Math.cbrt(list.length / 500));

  // まとまり: 中心・板の向き
  const groups: LayoutGroup[] = groupList.map((g) => {
    const center = groupCenter(g.kind, g.slot, g.id, WS);
    const sg: LayoutGroup = {
      g, center, spread: Math.max(1, Math.cbrt(g.members.length / 18)), puffs: [],
      normal: [0, 0, 1], right: [1, 0, 0], up: [0, 1, 0], S: 13, uv: new Map(), edges: [],
    };
    if (g.kind === 'constellation' && g.layout) {
      // 板は中心を向く向きから 25〜70°、星座ごとに別の方向へ傾ける(計画 06 の 7-4)
      const r = rngFor(hashStr(g.id), 7);
      const inward = v3.norm(v3.mul(center, -1));
      const ax = v3.norm(v3.cross(inward, Math.abs(inward[1]) > 0.9 ? [1, 0, 0] : [0, 1, 0]));
      const ay = v3.cross(inward, ax);
      const tilt = ((25 + r() * 45) * Math.PI) / 180;
      const spin = r() * TAU;
      const side = v3.add(v3.mul(ax, Math.cos(spin)), v3.mul(ay, Math.sin(spin)));
      const n = v3.norm(v3.add(v3.mul(inward, Math.cos(tilt)), v3.mul(side, Math.sin(tilt))));
      const f = v3.mul(n, -1);
      const right = v3.norm(v3.cross(f, Math.abs(f[1]) > 0.95 ? [1, 0, 0] : [0, 1, 0]));
      sg.normal = n;
      sg.right = right;
      sg.up = v3.cross(right, f);
      for (const p of g.layout.points) sg.uv.set(p.star_id, [(p.x - 500) / 500, (500 - p.y) / 500]);
      sg.edges = g.layout.lines.filter((l) => sg.uv.has(l.a) && sg.uv.has(l.b)).map((l) => [l.a, l.b]);
    }
    return sg;
  });
  const memNeb = new Map<string, LayoutGroup>();
  const memCon = new Map<string, LayoutGroup>();
  for (const sg of groups) for (const m of sg.g.members) (sg.g.kind === 'nebula' ? memNeb : memCon).set(m.starId, sg);

  // 星雲・星座に入っていない星: 空間全体に薄く散らす。新しい星ほどカメラに近い側
  const loose = list.filter((s) => !memNeb.has(s.id) && !memCon.has(s.id)).sort((a, b) => b.occurredAt.localeCompare(a.occurredAt));
  const rankOf = new Map(loose.map((s, i) => [s.id, loose.length > 1 ? i / (loose.length - 1) : 0]));
  const stars: LayoutStar[] = list.map((s) => {
    const r = rngFor(hashStr(s.id), 2);
    const neb = memNeb.get(s.id) ?? null;
    const con = memCon.get(s.id) ?? null;
    let pos: V3;
    const uv = con?.uv.get(s.id);
    if (con && uv) pos = planePoint(con, uv[0], uv[1]);
    else if (neb) {
      const k = neb.spread;
      pos = v3.add(neb.center, [gauss(r) * 7 * k, gauss(r) * 5 * k, gauss(r) * 7 * k]);
    } else {
      const dir = v3.norm([gauss(r), gauss(r) * 0.6, gauss(r)]);
      pos = v3.mul(dir, (22 + (rankOf.get(s.id) ?? 0) * 85 + r() * 10) * WS);
    }
    const look = lookFor(s, ranks.get(s.id) ?? 0.5, now);
    // まとまりの星は少し明るく(試作と同じ。星座は光条を最低4本)
    const p = look.p;
    if (con) {
      p.bright *= 1.3;
      p.glowStr = Math.min(1.5, (p.glowStr || 0) + 0.3);
      p.spikes = Math.max(p.spikes || 0, 4);
      p.spikeLen = Math.max(p.spikeLen || 0, 1.1);
    } else if (neb) {
      p.bright *= 1.1;
      p.glowStr = Math.min(1.5, (p.glowStr || 0) + 0.12);
    }
    return {
      id: s.id, star: s, pos, look, worldR: 0.22 * look.p.size,
      strong: s.children.some((c) => c.attributes?.strength === 'strong'), neb, con,
    };
  });
  const byId = new Map(stars.map((s) => [s.id, s]));

  // 星雲のモヤ: 色はメンバーの星の色から
  for (const sg of groups) {
    if (sg.g.kind !== 'nebula') continue;
    const r = rngFor(hashStr(sg.g.id), 5);
    const k = sg.spread;
    const cols = sg.g.members.map((m) => byId.get(m.starId)?.look.base).filter((c): c is RGB => !!c);
    const palette = cols.length ? cols.map((c) => mix(c, [150, 170, 255], 0.35)) : [[150, 170, 255] as RGB];
    sg.puffs = Array.from({ length: Math.round(16 * k) }, (_, i) => ({
      pos: v3.add(sg.center, [gauss(r) * 7 * k, gauss(r) * 4.5 * k, gauss(r) * 7 * k]),
      rad: (6 + r() * 7) * k,
      col: palette[i % palette.length],
      a: 0.05 + r() * 0.05,
    }));
  }
  return { WS, groups, stars };
}
