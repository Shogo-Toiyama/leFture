import type { RGB } from './starForgeCore';

/**
 * 星雲のモヤの絵。円形のぼかしではなく、ちぎれた筋のあるモヤ(明るいガス)と、細い暗い筋(暗黒帯)。
 * ノイズから最初に使うときに1回だけ作り、色ごとに染めたものを覚えておく。
 */

const N = 112;
const SHAPES = 6;

const clamp = (x: number, a: number, b: number) => Math.min(b, Math.max(a, x));
const smooth = (a: number, b: number, x: number) => {
  const t = clamp((x - a) / (b - a), 0, 1);
  return t * t * (3 - 2 * t);
};

function hash2(ix: number, iy: number, s: number): number {
  let h = (Math.imul(ix, 374761393) + Math.imul(iy, 668265263) + Math.imul(s, 2147483647)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
function vnoise(x: number, y: number, s: number): number {
  const ix = Math.floor(x);
  const iy = Math.floor(y);
  const fx = x - ix;
  const fy = y - iy;
  const u = fx * fx * (3 - 2 * fx);
  const v = fy * fy * (3 - 2 * fy);
  const a = hash2(ix, iy, s);
  const b = hash2(ix + 1, iy, s);
  const c = hash2(ix, iy + 1, s);
  const d = hash2(ix + 1, iy + 1, s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
function fbm(x: number, y: number, s: number): number {
  let a = 0.5;
  let f = 1;
  let t = 0;
  for (let i = 0; i < 5; i++) {
    t += a * vnoise(x * f, y * f, s + i);
    f *= 2.03;
    a *= 0.5;
  }
  return t;
}

/**
 * モヤの絵の、(u, v)(どちらも -1〜1、円の中心が 0)での濃さ(0〜1)。Flutter(nebula_masks.dart)も同じ式で、
 * 一致は golden.json の nebulaMask で確かめる。
 */
export function nebulaMaskAt(shape: number, dust: boolean, u: number, v: number): number {
  const r = Math.hypot(u, v);
  if (r >= 1) return 0;
  const base = Math.pow(1 - r, dust ? 1.0 : 1.35);
  const wx = fbm(u * 1.8 + 3.1, v * 1.8 - 1.7, shape * 5) - 0.5;
  const wy = fbm(u * 1.8 - 2.3, v * 1.8 + 4.4, shape * 5 + 2) - 0.5;
  const n = fbm(u * 2.7 + wx * 2.2, v * 2.7 + wy * 2.2, shape * 5 + 11);
  const ridge = 1 - Math.abs(2 * n - 1);
  return clamp(dust ? base * smooth(0.58, 1.0, ridge) : base * (0.2 + 1.15 * ridge * ridge), 0, 1);
}

function makeMask(shape: number, dust: boolean): Float32Array {
  const m = new Float32Array(N * N);
  for (let py = 0; py < N; py++) {
    for (let px = 0; px < N; px++) {
      m[py * N + px] = nebulaMaskAt(shape, dust, (px / (N - 1)) * 2 - 1, (py / (N - 1)) * 2 - 1);
    }
  }
  return m;
}

let masks: { bright: Float32Array[]; dust: Float32Array[] } | null = null;
function getMasks() {
  if (!masks) {
    masks = { bright: [], dust: [] };
    for (let s = 0; s < SHAPES; s++) {
      masks.bright.push(makeMask(s, false));
      masks.dust.push(makeMask(s, true));
    }
  }
  return masks;
}

const spriteCache = new Map<string, HTMLCanvasElement>();
const STEP = 20;
const q = (x: number) => Math.round(x / STEP) * STEP;

/** shape(0〜5)の絵を、colで染めたもの。色は20刻みにまとめて覚える。 */
export function nebulaSprite(shape: number, col: RGB, dust: boolean): HTMLCanvasElement {
  const key = `${dust ? 'd' : 'b'}${shape}|${q(col[0])},${q(col[1])},${q(col[2])}`;
  const hit = spriteCache.get(key);
  if (hit) return hit;
  const c = document.createElement('canvas');
  c.width = c.height = N;
  const g = c.getContext('2d')!;
  const img = g.createImageData(N, N);
  const m = (dust ? getMasks().dust : getMasks().bright)[shape];
  const r = q(col[0]);
  const gr = q(col[1]);
  const b = q(col[2]);
  for (let i = 0; i < N * N; i++) {
    img.data[i * 4] = r;
    img.data[i * 4 + 1] = gr;
    img.data[i * 4 + 2] = b;
    img.data[i * 4 + 3] = Math.round(m[i] * 255);
  }
  g.putImageData(img, 0, 0);
  spriteCache.set(key, c);
  return c;
}

/** 絵を、中心(x, y)・半径rad・向きang・横の伸びaspect・濃さalphaで描く。 */
export function drawNebulaSprite(
  ctx: CanvasRenderingContext2D,
  spr: HTMLCanvasElement,
  x: number,
  y: number,
  rad: number,
  ang: number,
  aspect: number,
  alpha: number,
) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(ang);
  ctx.globalAlpha = clamp(alpha, 0, 1);
  ctx.drawImage(spr, -rad * aspect, -rad, rad * 2 * aspect, rad * 2);
  ctx.restore();
}
