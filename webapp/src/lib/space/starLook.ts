import {
  DEF,
  P,
  PRESETS,
  clamp,
  enforceMotionLimits,
  hashStr,
  kelvin,
  mix,
  mulberry32,
  pickSpikes,
  type RGB,
  type StarParams,
} from './starForgeCore';

/**
 * 星1つの見た目(計画 06 の 5-1、2026-12-14 決定。工房の「実データ」タブと同じ対応)。
 * - 土台: id から決まるランダム(プリセットを重み付きで選び、つまみを揺らす。光条の向き・自転・模様の細かさもランダム)
 * - 明るさ・光条の本数 = 強さ。チャットはいちばん強い子、講義の星は強さがないので控えめ
 * - 大きさ = 子の数の、出どころの中での順位
 * - 色温度 = visual_attributes.color(0〜1、星が生まれたときに決めて保存する値)。まだ無い星は id から決める
 * - 伴星 = 子と1対1(大きさ = 子の強さ、色 = 子の種類。講義の子は親の色に近い)
 * - 7日以内は生まれたて(瞬き+うっすらリング、日がたつと消える)
 * 見た目の値はサーバーに保存しない。決め方を変えても、データの書き直しは要らない。
 */

export interface GalaxyStarChild {
  idx?: number;
  kind: string;
  title: string;
  description?: string;
  quote?: string;
  attributes?: { strength?: 'weak' | 'medium' | 'strong' };
}

export interface GalaxyStar {
  id: string;
  title: string;
  description: string;
  source: string;
  sourceId: string | null;
  occurredAt: string;
  children: GalaxyStarChild[];
  /** 0〜1。星が生まれたときに決める色の位置(まだ入っていないこともある) */
  color: number | null;
}

export interface Companion {
  col: RGB;
  size: number;
  orbit: number;
  ph: number;
  sp: number;
  incl: number;
}

export interface StarLook {
  p: StarParams;
  base: RGB;
  seed: number;
  comps: Companion[];
  newborn: boolean;
  /** 1 弱い / 2 中 / 3 強い / 0 講義(強さなし) */
  level: number;
}

const PRESET_WEIGHTS: [string, number][] = [
  ['sun', 0.28], ['blue', 0.14], ['red', 0.14], ['dwarf', 0.12], ['pulsar', 0.06],
  ['proto', 0.08], ['binary', 0.06], ['cluster', 0.04], ['neon', 0.08],
];
const JITTER: Record<string, number> = { size: 0.15, bright: 0.15, glow: 0.2, glowStr: 0.15, corona: 0.25, coronaLen: 0.25, gran: 0.3 };
const STRENGTH_LEVEL: Record<string, number> = { weak: 1, medium: 2, strong: 3 };
const LOOK_BY_LEVEL: Record<number, { bright: [number, number]; glowStr: number; spikes: number[] }> = {
  0: { bright: [0.72, 0.9], glowStr: 0.45, spikes: [0, 0, 2] },
  1: { bright: [0.72, 0.85], glowStr: 0.45, spikes: [0, 2, 2] },
  2: { bright: [0.98, 1.1], glowStr: 0.65, spikes: [4] },
  3: { bright: [1.3, 1.45], glowStr: 0.9, spikes: [6, 7, 8] },
};
const SIZE_LO = 0.6;
const SIZE_HI = 1.5;
const TEMP_LO = 2500;
const TEMP_HI = 44000;
/** 子の種類ごとの伴星の色(工房の色相と同じ並び) */
export const KIND_COLOR: Record<string, RGB> = {
  experience: [255, 186, 110],
  trait: [130, 196, 255],
  interest: [255, 140, 200],
  insight: [255, 232, 120],
  value: [140, 235, 160],
  aspiration: [196, 150, 255],
  idea: [120, 235, 225],
};
const COMP_SIZE: Record<string, number> = { weak: 0.6, medium: 1, strong: 1.45 };
const NEWBORN_DAYS = 7;

export function strengthLevel(star: GalaxyStar): number {
  if (star.source === 'lecture') return 0;
  let lv = 1;
  for (const c of star.children) lv = Math.max(lv, STRENGTH_LEVEL[c.attributes?.strength ?? ''] ?? 0);
  return lv;
}

/** 出どころごとに、子の数の順位(0〜1。同じ数は真ん中の順位)を出す。講義だけが大きくならないように。 */
export function sizeRanks(stars: GalaxyStar[]): Map<string, number> {
  const out = new Map<string, number>();
  const bySource = new Map<string, number[]>();
  for (const s of stars) {
    const list = bySource.get(s.source) ?? [];
    list.push(s.children.length);
    bySource.set(s.source, list);
  }
  const sorted = new Map([...bySource].map(([k, v]) => [k, [...v].sort((a, b) => a - b)]));
  for (const s of stars) {
    const list = sorted.get(s.source)!;
    const m = list.length;
    if (m <= 1) {
      out.set(s.id, 0.5);
      continue;
    }
    const n = s.children.length;
    let below = 0;
    let same = 0;
    for (const v of list) {
      if (v < n) below++;
      else if (v === n) same++;
    }
    out.set(s.id, (below + (same - 1) / 2) / (m - 1));
  }
  return out;
}

export function lookFor(star: GalaxyStar, sizeRank: number, now: number): StarLook {
  const seed = hashStr(star.id);
  const r = mulberry32(hashStr('base:' + star.id));
  let u = r();
  let presetId = 'sun';
  for (const [id, w] of PRESET_WEIGHTS) {
    u -= w;
    if (u <= 0) {
      presetId = id;
      break;
    }
  }
  const preset = PRESETS.find((x) => x.id === presetId) ?? PRESETS[0];
  const p: StarParams = { ...DEF, ...preset.o };
  for (const k of Object.keys(JITTER)) p[k] = clamp(p[k] * (1 + (r() * 2 - 1) * JITTER[k]), P[k].min, P[k].max);
  p.spikes = pickSpikes(r());
  p.spikeRot = Math.round(r() * 180);
  p.spin = +(r() * 0.6 - 0.3).toFixed(2);
  p.granScale = +(2 + r() * 8).toFixed(1);
  p.comp = 0; // 伴星は子ごとに色と大きさを変えるので、ここ(spaceEngine)で描く

  const colorPos = star.color ?? mulberry32(hashStr('color:' + star.id))();
  p.temp = Math.round(TEMP_LO + clamp(colorPos) * (TEMP_HI - TEMP_LO));

  const level = strengthLevel(star);
  const L = LOOK_BY_LEVEL[level];
  const rs = mulberry32(hashStr('strength:' + star.id));
  p.bright = L.bright[0] + rs() * (L.bright[1] - L.bright[0]);
  p.glowStr = L.glowStr;
  p.spikes = L.spikes[Math.floor(rs() * L.spikes.length)];
  p.size = SIZE_LO + clamp(sizeRank) * (SIZE_HI - SIZE_LO);

  const ageDays = (now - Date.parse(star.occurredAt)) / 86400000;
  const newborn = ageDays >= 0 && ageDays <= NEWBORN_DAYS;
  if (newborn) {
    const f = clamp(1 - ageDays / NEWBORN_DAYS);
    p.twinkle = Math.max(p.twinkle, 0.3 + 0.45 * f);
    if (p.ring < 0.05 && f > 0) Object.assign(p, { ring: 0.55 * f, ringTone: 0.15, ringWidth: 0.9, ringSize: 2.6, ringTilt: 76 });
    enforceMotionLimits(p, 'twinkle');
  }
  enforceMotionLimits(p);

  const base = kelvin(p.temp);
  const comps = star.children.map((ch, i) => {
    const cr = mulberry32((seed ^ Math.imul(40 + i, 2654435761)) >>> 0);
    const col = KIND_COLOR[ch.kind] ?? mix(base, [255, 255, 255], 0.2 + cr() * 0.3);
    return {
      col,
      size: COMP_SIZE[ch.attributes?.strength ?? ''] ?? 1,
      orbit: 2.3 + i * 0.55 + cr() * 0.4,
      ph: cr() * Math.PI * 2,
      sp: (0.25 + cr() * 0.35) * (cr() < 0.5 ? 1 : -1),
      incl: 0.35 + cr() * 0.5,
    };
  });
  return { p, base, seed, comps, newborn, level };
}
