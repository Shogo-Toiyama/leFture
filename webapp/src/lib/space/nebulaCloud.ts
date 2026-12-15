import { hashStr, mix, mulberry32, TAU, type RGB } from './starForgeCore';
import { gauss, v3, type V3 } from './spaceLayout';

/**
 * 星空の中の星雲の「描くモヤ」と「暗黒帯」。レイアウトが決めたモヤ(spaceLayout の puffs: 中心のまわりに丸く散らした大きな円)を
 * そのまま描くと球に見えるので、描画のときだけ雲らしく作り直す。
 *   1. 星雲ごとに決まった向きへ引き伸ばして、細長くちぎれた形にする
 *   2. 大きなモヤ1つを、広い霞(うすい)と、小さな濃いかたまり数個に分ける(濃淡のムラと縁のちぎれ)
 *   3. 長い向きに沿って、少し曲がりながら横切る暗い筋(暗黒帯)を置く
 * puffs は Flutter(space_layout.dart)と値を合わせる対象なので、ここでは puffs を変えず、結果は別に持つ。
 * 形は星雲のIDで決まる(同じ星雲はいつも同じ)。見た目の確認は Artifact「星雲プレビュー」で行った。
 */
export interface NebulaLobe {
  pos: V3;
  rad: number;
  col: RGB;
  a: number;
  /** 中心からの距離(星雲の広がりを1としたもの)。中心ほどモヤが重なるので、そこを弱くするのに使う */
  t: number;
  /** 引き伸ばした向きからのずれ(ラジアン) */
  jit: number;
  /** モヤの絵(nebulaSprites の 0〜5) */
  sp: number;
}

export interface NebulaLane {
  pos: V3;
  rad: number;
  a: number;
  sp: number;
}

export interface NebulaCloud {
  lobes: NebulaLobe[];
  lanes: NebulaLane[];
  /** 星雲の長い向き(単位ベクトル) */
  axis: V3;
}

interface PuffLike {
  pos: V3;
  rad: number;
  col: RGB;
  a: number;
}

const STRETCH = 1.75;
const SQUEEZE = 0.7;
const SUB_LOBES = 6;
const SHAPES = 6;
/** 星雲の広がり(spread=1のとき)。t を 0〜1 付近にそろえる */
const EXTENT = 17;
const LANES = 3;
const LANE_STEPS = 7;
const WARM: RGB = [255, 238, 214];
const COOL: RGB = [170, 200, 255];

const cache = new WeakMap<object, NebulaCloud>();

/** puffs の配列ごとに1回だけ作って覚える(レイアウトを作り直すと puffs も新しい配列になる)。 */
export function nebulaCloud(id: string, center: V3, puffs: PuffLike[], spread: number): NebulaCloud {
  const hit = cache.get(puffs);
  if (hit) return hit;
  const r = mulberry32(hashStr('nebula-cloud:' + id));
  // 引き伸ばす向き: 水平寄りの、ランダムな向き
  const th = r() * TAU;
  const tilt = (r() - 0.5) * 0.9;
  const axis = v3.norm([Math.cos(th), tilt, Math.sin(th)]);
  const ext = EXTENT * spread;

  const lobes: NebulaLobe[] = [];
  for (const p of puffs) {
    const d = v3.sub(p.pos, center);
    const along = v3.dot(d, axis);
    const par = v3.mul(axis, along);
    const perp = v3.sub(d, par);
    const base = v3.add(center, v3.add(v3.mul(par, STRETCH), v3.mul(perp, SQUEEZE)));
    const tOf = (q: V3) => v3.len(v3.sub(q, center)) / ext;
    // 霞: 元の大きさで、うすく
    lobes.push({ pos: base, rad: p.rad, col: p.col, a: p.a * 0.9, t: tOf(base), jit: gauss(r) * 0.5, sp: Math.floor(r() * SHAPES) });
    // 小さな濃いかたまり: 霞の中の、少し色のずれた塊
    for (let j = 0; j < SUB_LOBES; j++) {
      const dir = v3.norm([r() - 0.5, (r() - 0.5) * 0.7, r() - 0.5]);
      const off = p.rad * (0.1 + 0.6 * r());
      const col = mix(p.col, r() < 0.5 ? WARM : COOL, 0.12 + 0.3 * r());
      const pos = v3.add(base, v3.mul(dir, off));
      lobes.push({
        pos,
        rad: p.rad * (0.28 + 0.35 * r()),
        col,
        a: p.a * (0.5 + 0.9 * r()),
        t: tOf(pos),
        jit: gauss(r) * 0.5,
        sp: Math.floor(r() * SHAPES),
      });
    }
  }

  // 暗黒帯: 長い向きに沿って、少し曲がりながら横切る
  const side = v3.norm(v3.cross(axis, [0, 1, 0]));
  const lanes: NebulaLane[] = [];
  for (let L = 0; L < LANES; L++) {
    const off = ((L - (LANES - 1) / 2) * 5.5 + (r() - 0.5) * 2.5) * spread;
    const ph = r() * TAU;
    const amp = (2 + r() * 3) * spread;
    for (let k = 0; k < LANE_STEPS; k++) {
      const s = (k / (LANE_STEPS - 1)) * 2 - 1;
      const along = s * (15 + r() * 3) * spread;
      const bend = Math.sin(s * 2.4 + ph) * amp + off;
      const pos = v3.add(v3.add(center, v3.mul(axis, along)), v3.add(v3.mul(side, bend), [0, (r() - 0.5) * 2.5 * spread, 0]));
      lanes.push({ pos, rad: (3.4 + r() * 2.6) * spread, a: 0.2 + r() * 0.16, sp: Math.floor(r() * SHAPES) });
    }
  }

  const out = { lobes, lanes, axis };
  cache.set(puffs, out);
  return out;
}
