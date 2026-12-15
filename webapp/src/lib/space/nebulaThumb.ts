import { hashStr, mulberry32, rgba } from './starForgeCore';

type RGB = [number, number, number];

const TAU = Math.PI * 2;

/**
 * 星雲の一覧・詳細のサムネイル。球ではなく、ちぎれた雲に見えるよう、
 * 長めの楕円の上に色違いのモヤを不規則に重ねる(星空の中の星雲と同じ「モヤの重なり」)。
 * 同じ星雲はいつも同じ形になるよう、形は星雲のIDだけで決まる(乱数は固定のシード)。
 * 色は星の色(メンバーの色)で、足りない分は近い色を少しずらして補う。
 */
export function drawNebulaThumb(cv: HTMLCanvasElement, seedKey: string, cols: RGB[], size: number) {
  const dpr = Math.min(2, window.devicePixelRatio || 1);
  const S = Math.round(size * dpr);
  if (cv.width !== S) cv.width = cv.height = S;
  const ctx = cv.getContext('2d');
  if (!ctx) return;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, S, S);

  const rnd = mulberry32(hashStr('nebula-thumb:' + seedKey));
  const base: RGB[] = cols.length ? cols : [[150, 170, 255]];
  // 色は2〜4色: 星の色 + ずらした色(同じ色だけだと平らに見える)
  const palette: RGB[] = [];
  for (let i = 0; i < 4; i++) {
    const c = base[i % base.length];
    const shift = i < base.length ? 0 : 38;
    palette.push([0, 1, 2].map((k) => Math.max(0, Math.min(255, c[k] + (rnd() - 0.5) * 2 * shift + (k === 2 ? shift * 0.4 : 0)))) as RGB);
  }

  const rot = rnd() * Math.PI;
  const cos = Math.cos(rot);
  const sin = Math.sin(rot);
  const rx = 0.34 * S;
  const ry = 0.19 * S;
  const puffN = 22;

  ctx.globalCompositeOperation = 'lighter';
  for (let i = 0; i < puffN; i++) {
    // 楕円の中、中心寄りに多く
    const ang = rnd() * TAU;
    const rr = Math.sqrt(rnd()) * (0.55 + 0.45 * rnd());
    const lx = Math.cos(ang) * rr * rx;
    const ly = Math.sin(ang) * rr * ry;
    const x = S / 2 + lx * cos - ly * sin;
    const y = S / 2 + lx * sin + ly * cos;
    const rad = S * (0.09 + rnd() * 0.13);
    const a = 0.07 + rnd() * 0.12;
    const col = palette[Math.floor(rnd() * palette.length)];
    const g = ctx.createRadialGradient(x, y, 0, x, y, rad);
    g.addColorStop(0, rgba(col, a));
    g.addColorStop(0.45, rgba(col, a * 0.4));
    g.addColorStop(1, rgba(col, 0));
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(x, y, rad, 0, TAU);
    ctx.fill();
  }

  // 細かいモヤ(ちぎれた縁・ムラ): 小さく、少し外側にも散らす
  for (let i = 0; i < 14; i++) {
    const ang = rnd() * TAU;
    const rr = 0.4 + rnd() * 0.75;
    const lx = Math.cos(ang) * rr * rx;
    const ly = Math.sin(ang) * rr * ry;
    const x = S / 2 + lx * cos - ly * sin;
    const y = S / 2 + lx * sin + ly * cos;
    const rad = S * (0.04 + rnd() * 0.06);
    const col = palette[Math.floor(rnd() * palette.length)];
    const g = ctx.createRadialGradient(x, y, 0, x, y, rad);
    g.addColorStop(0, rgba(col, 0.2));
    g.addColorStop(1, rgba(col, 0));
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(x, y, rad, 0, TAU);
    ctx.fill();
  }

  // まわりの小さな星(数個だけ。雲の外にも星があるように)
  ctx.globalCompositeOperation = 'source-over';
  for (let i = 0; i < 9; i++) {
    const x = rnd() * S;
    const y = rnd() * S;
    const big = rnd() < 0.25;
    ctx.fillStyle = `rgba(235,242,255,${(big ? 0.9 : 0.45 + rnd() * 0.3).toFixed(2)})`;
    ctx.beginPath();
    ctx.arc(x, y, (big ? 1.1 : 0.7) * dpr, 0, TAU);
    ctx.fill();
  }
}
