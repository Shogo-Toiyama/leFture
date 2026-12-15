import { clamp, drawStar, mix, rgba, rngFor, TAU, type RGB } from './starForgeCore';
import type { GalaxyStar, StarLook } from './starLook';
import type { GalaxyGroup } from './galaxyGroups';
import { gauss, layoutSpace, planePoint, v3, type LayoutGroup, type LayoutStar, type V3 } from './spaceLayout';
import { nebulaCloud } from './nebulaCloud';
import { drawNebulaSprite, nebulaSprite } from './nebulaSprites';

/**
 * 星空View の描画と操作(計画 06 の 4。試作 experiments/2026-12-12_space_view/index.html を移したもの)。
 * 星・星雲(モヤ)・星座(正面からだけ絵と線)。React からは canvas と、画面の空いている所・UI の四角を渡す。
 *  - 星雲・星座の場所: 生まれた順の番号(slot)から、64点のフィボナッチ球の点を使う(設計 07 の 4-1。後から増えても前のものは動かない)
 *  - ワープ: 銀河ページの星(投影した位置)を受け取り、放射状の線にして流す(1.1秒。動きを減らす設定では0.3秒のフェード)
 *  - カメラ: ドラッグでいま見ている所を中心に回る、ホイール・ピンチでカーソルの方へ進む/戻る、何もしないとゆっくり漂う
 *  - 星: 近い数個だけ工房の描き方(drawStar)、ほかは光の画像、画面で小さすぎる星は点
 *  - 名札: 折れ線で最大5個(スマホ)/7個(PC)、0.3秒ごとに選び直し、一度出したら最低2秒
 */

export interface WarpPoint {
  x: number;
  y: number;
  col: RGB;
  a: number;
  s: number;
}

export interface Rect {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

export interface SpaceEngineOptions {
  /** 星を選んだ / 空をタップして選択をやめた */
  onSelect: (id: string | null) => void;
  /** 引き切った(逆ワープを始める) */
  onRequestExit: () => void;
  /** 逆ワープが終わった */
  onExited: () => void;
  /** ワープが終わって星空になった */
  onEntered: () => void;
  /** 星空のうち、図鑑・詳細カードに隠れていない所(canvas の座標) */
  viewRect: () => Rect;
  /** 名札を置かない四角(図鑑・詳細カード・上のボタン。canvas の座標) */
  blockedRects: () => Rect[];
  /** 今の時刻(生まれたての判定に使う) */
  now?: () => number;
}

interface SpaceStar extends LayoutStar {
  title: string;
  pr: [number, number, number] | null;
  px: number;
  neb: SpaceGroup | null;
  con: SpaceGroup | null;
}

interface SpaceGroup extends LayoutGroup {
  art: {
    bold: Path2D;
    medium: Path2D;
    thin: Path2D;
    dash: Path2D;
    fill: Path2D;
    dots: { x: number; y: number; r?: number }[];
    /** 絵の線を細かい折れ線にしたもの(絵の単位で 15 ごと)。名札が絵に被らないように避けるのに使う */
    lines: [number, number][][];
  } | null;
  vis: number;
}

function artPaths(art: GalaxyGroup['art']): SpaceGroup['art'] {
  if (!art || !Array.isArray(art.art)) return null;
  const out = { bold: new Path2D(), medium: new Path2D(), thin: new Path2D(), dash: new Path2D(), fill: new Path2D(), dots: art.dots || [], lines: [] as [number, number][][] };
  for (const a of art.art) {
    let path: Path2D;
    try {
      path = new Path2D(a.d);
    } catch {
      continue;
    }
    const w = a.w === 'bold' || a.w === 'thin' ? a.w : 'medium';
    out[a.dash ? 'dash' : w].addPath(path);
    if (a.fill) out.fill.addPath(path);
    out.lines.push(...sampleSvgPath(a.d, 15));
  }
  return out;
}

/** SVG の path を step ごとの点の折れ線にする(M で飛ぶ所では折れ線を分ける)。DOM が無ければ空 */
function sampleSvgPath(d: string, step: number): [number, number][][] {
  if (typeof document === 'undefined') return [];
  const el = document.createElementNS('http://www.w3.org/2000/svg', 'path');
  el.setAttribute('d', d);
  let len = 0;
  try {
    len = el.getTotalLength();
  } catch {
    return [];
  }
  const out: [number, number][][] = [];
  let cur: [number, number][] = [];
  let prev: [number, number] | null = null;
  const add = (l: number) => {
    const p = el.getPointAtLength(l);
    const q: [number, number] = [p.x, p.y];
    if (prev && Math.hypot(q[0] - prev[0], q[1] - prev[1]) > step * 1.5) {
      if (cur.length > 1) out.push(cur);
      cur = [];
    }
    cur.push(q);
    prev = q;
  };
  for (let l = 0; l < len; l += step) add(l);
  add(len);
  if (cur.length > 1) out.push(cur);
  return out;
}

/** 線分 p-q が四角 b([x, y, w, h])に掛かるか(Liang–Barsky の切り取り) */
function segHit(p: number[], q: number[], b: number[]) {
  let t0 = 0;
  let t1 = 1;
  const dx = q[0] - p[0];
  const dy = q[1] - p[1];
  const sides: [number, number][] = [
    [-dx, p[0] - b[0]],
    [dx, b[0] + b[2] - p[0]],
    [-dy, p[1] - b[1]],
    [dy, b[1] + b[3] - p[1]],
  ];
  for (const [pp, qq] of sides) {
    if (pp === 0) {
      if (qq < 0) return false;
    } else {
      const t = qq / pp;
      if (pp < 0) {
        if (t > t1) return false;
        if (t > t0) t0 = t;
      } else {
        if (t < t0) return false;
        if (t < t1) t1 = t;
      }
    }
  }
  return true;
}

/** 四角 b([x, y, w, h])が円に掛かるか */
function circleHit(b: number[], cx: number, cy: number, r: number) {
  const dx = cx - clamp(cx, b[0], b[0] + b[2]);
  const dy = cy - clamp(cy, b[1], b[1] + b[3]);
  return dx * dx + dy * dy < r * r;
}

const lerp = (a: number, b: number, t: number) => a + (b - a) * t;
const ease = (t: number) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
const smooth = (e0: number, e1: number, x: number) => {
  const t = clamp((x - e0) / (e1 - e0));
  return t * t * (3 - 2 * t);
};
const truncate = (s: string, n = 18) => (s.length > n ? s.slice(0, n) + '…' : s);
const hit = (a: number[], b: number[]) => a[0] < b[0] + b[2] && b[0] < a[0] + a[2] && a[1] < b[1] + b[3] && b[1] < a[1] + a[3];

const WARP_IN = 1.1;
const WARP_OUT = 1.1;
const FADE = 0.3;
// 星が「光の玉」から「工房と同じ見た目(光条つき)」へ移り変わる大きさ(px)の範囲
const DETAIL_FROM = 5;
const DETAIL_TO = 14;
const OVER_THRESHOLD = Math.log(1.35);
const LABEL_FONT = "12px 'Hiragino Sans', 'Noto Sans JP', system-ui, sans-serif";
/** 暗黒帯の色(宇宙の背景より暗い藍) */
const NEBULA_DUST: RGB = [3, 4, 12];

const GROUP_FONT = "600 15px 'Hiragino Sans', 'Noto Sans JP', system-ui, sans-serif";

/** 星座の絵を描く(太さごとに淡く)。w: 画面の px を絵の単位に直す */
function paintArt(ctx: CanvasRenderingContext2D, A: NonNullable<SpaceGroup['art']>, a: number, w: (v: number) => number) {
  ctx.fillStyle = `rgba(150,195,255,${(0.06 * a).toFixed(3)})`;
  ctx.fill(A.fill);
  ctx.strokeStyle = `rgba(150,195,255,${(0.09 * a).toFixed(3)})`;
  ctx.lineWidth = w(6);
  ctx.stroke(A.bold);
  ctx.strokeStyle = `rgba(185,215,255,${(0.42 * a).toFixed(3)})`;
  ctx.lineWidth = w(1.4);
  ctx.stroke(A.bold);
  ctx.strokeStyle = `rgba(185,215,255,${(0.3 * a).toFixed(3)})`;
  ctx.lineWidth = w(1.0);
  ctx.stroke(A.medium);
  ctx.strokeStyle = `rgba(185,215,255,${(0.18 * a).toFixed(3)})`;
  ctx.lineWidth = w(0.7);
  ctx.stroke(A.thin);
  ctx.setLineDash([w(4), w(4)]);
  ctx.strokeStyle = `rgba(185,215,255,${(0.25 * a).toFixed(3)})`;
  ctx.lineWidth = w(0.9);
  ctx.stroke(A.dash);
  ctx.setLineDash([]);
  ctx.fillStyle = `rgba(185,215,255,${(0.35 * a).toFixed(3)})`;
  for (const d of A.dots) {
    ctx.beginPath();
    ctx.arc(d.x, d.y, Math.max(d.r || 2, w(1)), 0, TAU);
    ctx.fill();
  }
}

/** 図鑑・詳細カード用: 星座の絵と星と線を小さな canvas に描く(css の大きさ size px) */
export function drawConstellationThumb(cv: HTMLCanvasElement, g: GalaxyGroup, size: number) {
  const dpr = Math.min(2, window.devicePixelRatio || 1);
  const S = Math.round(size * dpr);
  if (cv.width !== S) cv.width = cv.height = S;
  const ctx = cv.getContext('2d');
  if (!ctx) return;
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.clearRect(0, 0, S, S);
  const k = S / 1000;
  ctx.setTransform(k, 0, 0, k, 0, 0);
  const art = artPaths(g.art);
  if (art) paintArt(ctx, art, 1.6, (v) => v / k);
  const pts = new Map((g.layout?.points ?? []).map((p) => [p.star_id, p]));
  ctx.lineCap = 'round';
  ctx.strokeStyle = 'rgba(235,245,255,0.85)';
  ctx.lineWidth = 1.6 / k;
  ctx.beginPath();
  for (const l of g.layout?.lines ?? []) {
    const A = pts.get(l.a);
    const B = pts.get(l.b);
    if (!A || !B) continue;
    ctx.moveTo(A.x, A.y);
    ctx.lineTo(B.x, B.y);
  }
  ctx.stroke();
  const core = g.members.find((m) => m.role === 'core')?.starId;
  for (const p of pts.values()) {
    const big = p.star_id === core;
    ctx.fillStyle = big ? 'rgba(255,214,120,1)' : 'rgba(255,255,255,0.95)';
    ctx.beginPath();
    ctx.arc(p.x, p.y, (big ? 4 : 3) / k, 0, TAU);
    ctx.fill();
  }
}

const spriteCache = new Map<string, HTMLCanvasElement>();
export function glowSprite(col: RGB): HTMLCanvasElement {
  const key = col.map((c) => Math.round(c / 16)).join(',');
  const hitSprite = spriteCache.get(key);
  if (hitSprite) return hitSprite;
  const c = document.createElement('canvas');
  c.width = c.height = 64;
  const g = c.getContext('2d')!;
  const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, 'rgba(255,255,255,1)');
  gr.addColorStop(0.12, rgba(mix(col, [255, 255, 255], 0.6), 0.95));
  gr.addColorStop(0.32, rgba(col, 0.35));
  gr.addColorStop(1, rgba(col, 0));
  g.fillStyle = gr;
  g.fillRect(0, 0, 64, 64);
  spriteCache.set(key, c);
  return c;
}

export function drawCompanions(
  g: CanvasRenderingContext2D,
  x: number,
  y: number,
  R: number,
  look: StarLook,
  t: number,
  alpha = 1,
  orbitK = 1,
) {
  for (const c of look.comps) {
    const th = c.ph + t * c.sp;
    const rad = R * c.orbit * orbitK;
    const cx = x + Math.cos(th) * rad;
    const cy = y + Math.sin(th) * rad * Math.cos(c.incl);
    const rr = Math.max(0.9, R * 0.32 * c.size);
    const gr = g.createRadialGradient(cx, cy, 0, cx, cy, rr * 2.4);
    gr.addColorStop(0, rgba(mix(c.col, [255, 255, 255], 0.55), 0.95 * alpha));
    gr.addColorStop(0.3, rgba(c.col, 0.55 * alpha));
    gr.addColorStop(1, rgba(c.col, 0));
    g.fillStyle = gr;
    g.beginPath();
    g.arc(cx, cy, rr * 2.4, 0, TAU);
    g.fill();
  }
}

/** 図鑑の行の小さな星(30px)。 */
export function drawThumb(cv: HTMLCanvasElement, look: StarLook) {
  const dpr = Math.min(2, window.devicePixelRatio || 1);
  const d = Math.round(30 * dpr);
  cv.width = cv.height = d;
  const g = cv.getContext('2d')!;
  g.setTransform(dpr, 0, 0, dpr, 0, 0);
  g.globalCompositeOperation = 'lighter';
  g.drawImage(glowSprite(look.base), 3, 3, 24, 24);
  const n = look.comps.length;
  look.comps.forEach((c, i) => {
    const a = (i / Math.max(1, n)) * TAU - 1.2;
    g.fillStyle = rgba(c.col, 0.9);
    g.beginPath();
    g.arc(15 + Math.cos(a) * 11, 15 + Math.sin(a) * 6, 1.3 * c.size, 0, TAU);
    g.fill();
  });
}

export class SpaceEngine {
  private canvas: HTMLCanvasElement;
  private ctx: CanvasRenderingContext2D;
  private opts: SpaceEngineOptions;
  private W = 0;
  private H = 0;
  private DPR = 1;
  private FOCAL = 600;
  private reduced: boolean;
  private stars: SpaceStar[] = [];
  private byId = new Map<string, SpaceStar>();
  private groups: SpaceGroup[] = [];
  private groupById = new Map<string, SpaceGroup>();
  private selectedGroup: SpaceGroup | null = null;
  private WS = 1;
  private dust: { dir: V3; a: number; s: number }[] = [];
  private bg: { x: number; y: number; a: number; s: number; tw: number }[] = [];
  private CAM = {
    target: [0, 0, 0] as V3, yaw: 0.6, pitch: 0.12, dist: 105, DMIN: 2.5, DMAX: 170, RMAX: 170,
    vel: [0, 0, 0] as V3, DAMP: 5, over: 0, lastZoomOut: 0, idle: 0,
    fly: null as null | { t: number; dur: number; from: { target: V3; yaw: number; pitch: number; dist: number }; to: { target: V3; yaw: number; pitch: number; dist: number } },
  };
  private cam: { f: V3; right: V3; up: V3; pos: V3 } | null = null;
  private VC = { x: 0, y: 0 };
  private mode: 'idle' | 'warpIn' | 'space' | 'warpOut' = 'idle';
  private warpT = 0;
  private warpPts: WarpPoint[] = [];
  private selectedId: string | null = null;
  /** 名札。side 1 = 右、-1 = 左、2 = 真上(down なら真下)。down: 星の下側。reach: 0 = ふつう、1 = 遠め */
  private labels = new Map<string, { a: number; target: number; since: number; side: number; down: boolean; reach: number }>();
  /** 名札を避ける所: 見えている星の芯(円)、正面か真裏を向いた星座の線と絵(線分)、星座・星雲の名前(四角)。
   *  星は chooseLabels のたびに、星座と名前は毎フレーム drawGroups で作る */
  private starDiscs: [number, number, number, string][] = [];
  private avoidRects: number[][] = [];
  private avoidSegs: [number[], number[]][] = [];
  /** 見えている星座の星(名札を優先して出す) */
  private shownCon = new Set<string>();
  private labelTimer = 0;
  private dt = 0.016;
  private raf = 0;
  private last = 0;
  private bigBuf = Array.from({ length: 4 }, () => {
    const c = document.createElement('canvas');
    return { c, x: c.getContext('2d')! };
  });
  private detail: { cv: HTMLCanvasElement; g: CanvasRenderingContext2D; id: string; S: number } | null = null;
  private pointers = new Map<number, { x: number; y: number }>();
  private drag: { x: number; y: number; sx: number; sy: number; t: number } | null = null;
  private pinch: number | null = null;
  private ro: ResizeObserver;
  private disposers: (() => void)[] = [];

  constructor(canvas: HTMLCanvasElement, opts: SpaceEngineOptions) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d')!;
    this.opts = opts;
    this.reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const r = rngFor(77, 1);
    this.bg = Array.from({ length: 420 }, () => ({ x: r(), y: r(), a: 0.15 + r() * 0.5, s: 0.4 + r() * 0.9, tw: r() * TAU }));
    const rd = rngFor(9, 9);
    this.dust = Array.from({ length: 1600 }, () => ({ dir: v3.norm([gauss(rd), gauss(rd), gauss(rd)]), a: 0.1 + rd() * 0.45, s: 0.4 + rd() * 0.9 }));
    this.ro = new ResizeObserver(() => this.resize());
    this.ro.observe(canvas);
    this.resize();
    this.bindInput();
    this.last = performance.now();
    this.raf = requestAnimationFrame(this.frame);
  }

  destroy() {
    cancelAnimationFrame(this.raf);
    this.ro.disconnect();
    for (const d of this.disposers) d();
  }

  get isSpace() {
    return this.mode === 'space';
  }

  /** 星と、見せる星雲・星座(visibleGroups を通したもの)を渡す */
  setStars(list: GalaxyStar[], groupList: GalaxyGroup[] = []) {
    const now = this.opts.now ? this.opts.now() : Date.now();
    const L = layoutSpace(list, groupList, now);
    this.WS = L.WS;
    this.CAM.DMAX = this.CAM.RMAX = 170 * this.WS;
    // 配置(spaceLayout)に、描画に要るもの(星座の絵・見え方)を足す。同じオブジェクトのまま(星の neb / con が指す)
    const groups = L.groups.map((lg) => Object.assign(lg, { art: lg.g.kind === 'constellation' && lg.g.layout ? artPaths(lg.g.art) : null, vis: 0 }) as SpaceGroup);
    this.stars = L.stars.map((ls) => Object.assign(ls, { title: ls.star.title, pr: null, px: 0 }) as SpaceStar);
    this.byId = new Map(this.stars.map((s) => [s.id, s]));
    this.groups = groups;
    this.groupById = new Map(groups.map((g) => [g.g.id, g]));
    this.selectedGroup = null;
    this.labels.clear();
  }

  private planePoint(g: SpaceGroup, u: number, v: number): V3 {
    return planePoint(g, u, v);
  }

  lookOf(id: string): StarLook | null {
    return this.byId.get(id)?.look ?? null;
  }

  warpIn(points: WarpPoint[]) {
    this.warpPts = points;
    this.mode = 'warpIn';
    this.warpT = 0;
    const C = this.CAM;
    C.target = [0, 0, 0];
    C.yaw = 0.6;
    C.pitch = 0.12;
    C.dist = 105 * this.WS;
    C.fly = null;
    C.vel = [0, 0, 0];
    C.over = 0;
    const va = this.opts.viewRect();
    this.VC = { x: this.W / 2, y: this.H / 2 };
    void va;
  }

  warpOut() {
    if (this.mode !== 'space') return;
    this.mode = 'warpOut';
    this.warpT = 0;
    this.CAM.over = 0;
    this.selectedId = null;
  }

  /** 図鑑や詳細カードから選んだとき(fly: その星へ1.2秒で飛ぶ) */
  select(id: string | null, fly = true) {
    this.selectedId = id;
    if (id) this.selectedGroup = null;
    if (!id || !fly) return;
    const s = this.byId.get(id);
    if (!s) return;
    const va = this.viewArea();
    const dist = clamp((this.FOCAL * 4.2) / (Math.min(va.w, va.h) * 0.8), this.CAM.DMIN, this.CAM.DMAX);
    this.flyTo({ target: s.pos, yaw: this.CAM.yaw, pitch: clamp(this.CAM.pitch, -0.6, 0.6), dist });
  }

  /** 図鑑から星雲・星座を選んだとき(fly: そのまとまりが収まる所へ飛ぶ。星座は今いる側の正面から) */
  selectGroup(id: string | null, fly = true) {
    const g = id ? this.groupById.get(id) ?? null : null;
    this.selectedGroup = g;
    if (g) this.selectedId = null;
    if (!g || !fly) return;
    const va = this.viewArea();
    const fit = (size: number) => clamp((this.FOCAL * size) / (Math.min(va.w, va.h) * 0.8), this.CAM.DMIN, this.CAM.DMAX);
    if (g.g.kind === 'constellation') {
      // 今カメラがいる側(表か裏)の正面へ
      this.updateCam();
      const back = v3.dot(v3.sub(this.cam!.pos, g.center), g.normal) < 0;
      const f = back ? g.normal : v3.mul(g.normal, -1);
      this.flyTo({ target: g.center, yaw: Math.atan2(f[0], f[2]), pitch: Math.asin(clamp(f[1], -1, 1)), dist: fit(g.S * 2.3) });
    } else this.flyTo({ target: g.center, yaw: this.CAM.yaw, pitch: clamp(this.CAM.pitch, -0.5, 0.5), dist: fit(30 * g.spread) });
  }

  setDetailCanvas(cv: HTMLCanvasElement | null, id: string | null) {
    if (!cv || !id) {
      this.detail = null;
      return;
    }
    const S = Math.round(84 * this.DPR);
    cv.width = cv.height = S;
    this.detail = { cv, g: cv.getContext('2d')!, id, S };
  }

  // ------------------------------------------------------------ layout
  private resize() {
    const rect = this.canvas.getBoundingClientRect();
    this.DPR = Math.min(2, window.devicePixelRatio || 1);
    this.W = rect.width;
    this.H = rect.height;
    this.canvas.width = Math.round(this.W * this.DPR);
    this.canvas.height = Math.round(this.H * this.DPR);
    this.FOCAL = Math.min(this.W, this.H) * 0.95;
  }

  private viewArea() {
    const r = this.mode === 'space' ? this.opts.viewRect() : { left: 0, top: 0, right: this.W, bottom: this.H };
    const top = Math.max(r.top, 70);
    return { x: (r.left + r.right) / 2, y: (top + r.bottom) / 2, w: Math.max(120, r.right - r.left), h: Math.max(120, r.bottom - top), l: r.left, r: r.right, t: top, b: r.bottom };
  }

  private isPhone() {
    return this.W < 768;
  }

  // ------------------------------------------------------------ camera
  private updateCam() {
    const C = this.CAM;
    const cp = Math.cos(C.pitch);
    const f: V3 = [cp * Math.sin(C.yaw), Math.sin(C.pitch), cp * Math.cos(C.yaw)];
    const right = v3.norm(v3.cross(f, [0, 1, 0]));
    const up = v3.cross(right, f);
    this.cam = { f, right, up, pos: v3.sub(C.target, v3.mul(f, C.dist)) };
  }

  private project(P: V3): [number, number, number] | null {
    const c = this.cam!;
    const d = v3.sub(P, c.pos);
    const z = v3.dot(d, c.f);
    if (z < 0.4) return null;
    return [this.VC.x + (v3.dot(d, c.right) * this.FOCAL) / z, this.VC.y - (v3.dot(d, c.up) * this.FOCAL) / z, z];
  }

  private flyTo(to: { target: V3; yaw: number; pitch: number; dist: number }, dur = 1.2) {
    const C = this.CAM;
    if (this.reduced) dur = 0.35;
    let dy = to.yaw - C.yaw;
    dy = Math.atan2(Math.sin(dy), Math.cos(dy));
    C.vel = [0, 0, 0];
    C.fly = { t: 0, dur, from: { target: [...C.target] as V3, yaw: C.yaw, pitch: C.pitch, dist: C.dist }, to: { ...to, yaw: C.yaw + dy } };
  }

  // ------------------------------------------------------------ input
  private bindInput() {
    const cv = this.canvas;
    const local = (e: PointerEvent | WheelEvent) => {
      const r = cv.getBoundingClientRect();
      return { x: e.clientX - r.left, y: e.clientY - r.top };
    };
    const down = (e: PointerEvent) => {
      cv.setPointerCapture?.(e.pointerId);
      const p = local(e);
      this.pointers.set(e.pointerId, p);
      if (this.pointers.size === 1) this.drag = { ...p, sx: p.x, sy: p.y, t: performance.now() };
      if (this.pointers.size === 2) {
        const [a, b] = [...this.pointers.values()];
        this.pinch = Math.hypot(a.x - b.x, a.y - b.y);
        this.drag = null;
      }
    };
    const move = (e: PointerEvent) => {
      if (!this.pointers.has(e.pointerId)) return;
      const p = local(e);
      this.pointers.set(e.pointerId, p);
      if (this.pointers.size === 2 && this.pinch) {
        const [a, b] = [...this.pointers.values()];
        const d = Math.hypot(a.x - b.x, a.y - b.y);
        this.zoomBy(d / this.pinch, (a.x + b.x) / 2, (a.y + b.y) / 2);
        this.pinch = d;
        return;
      }
      if (!this.drag || this.mode !== 'space') return;
      const dx = p.x - this.drag.x;
      const dy = p.y - this.drag.y;
      this.drag.x = p.x;
      this.drag.y = p.y;
      this.CAM.fly = null;
      this.CAM.yaw -= dx * 0.005;
      // 上下は 2026-12-15 に逆向きにした(元は pitch + dy。Flutter も同じ)
      this.CAM.pitch = clamp(this.CAM.pitch - dy * 0.004, -1.3, 1.3);
      this.CAM.idle = 0;
    };
    const up = (e: PointerEvent) => {
      const p = local(e);
      const wasTap = !!this.drag && this.pointers.size === 1 && Math.hypot(p.x - this.drag.sx, p.y - this.drag.sy) < 6 && performance.now() - this.drag.t < 350;
      this.pointers.delete(e.pointerId);
      if (this.pointers.size < 2) this.pinch = null;
      if (wasTap && this.mode === 'space') this.tapAt(p.x, p.y);
      if (this.pointers.size === 0) this.drag = null;
    };
    const wheel = (e: WheelEvent) => {
      e.preventDefault();
      const p = local(e);
      this.zoomBy(Math.exp(-e.deltaY * 0.0015), p.x, p.y);
    };
    cv.addEventListener('pointerdown', down);
    cv.addEventListener('pointermove', move);
    cv.addEventListener('pointerup', up);
    cv.addEventListener('pointercancel', up);
    cv.addEventListener('wheel', wheel, { passive: false });
    this.disposers.push(() => {
      cv.removeEventListener('pointerdown', down);
      cv.removeEventListener('pointermove', move);
      cv.removeEventListener('pointerup', up);
      cv.removeEventListener('pointercancel', up);
      cv.removeEventListener('wheel', wheel);
    });
  }

  /** 拡大ではなく、カメラ自体がカーソルの方へ進む/戻る。端で引き切ると銀河へ戻る。 */
  private zoomBy(ratio: number, px: number, py: number) {
    if (this.mode !== 'space' || !this.cam) return;
    const C = this.CAM;
    C.fly = null;
    C.idle = 0;
    const pos = this.cam.pos;
    const R = v3.len(pos);
    const u = (px - this.VC.x) / this.FOCAL;
    const v = -(py - this.VC.y) / this.FOCAL;
    const dir = v3.norm(v3.add(this.cam.f, v3.add(v3.mul(this.cam.right, u), v3.mul(this.cam.up, v))));
    const mv = ratio > 1 ? dir : v3.mul(dir, -1);
    const outward = v3.dot(mv, pos) > 0;
    if (R >= C.RMAX - 0.5 && outward) {
      if (ratio < 1) {
        C.over += -Math.log(ratio);
        C.lastZoomOut = performance.now();
        if (C.over >= OVER_THRESHOLD) this.opts.onRequestExit();
      }
      return;
    }
    C.over = 0;
    let dNear = 1e9;
    for (const s of this.stars) {
      const d = v3.len(v3.sub(s.pos, pos));
      if (d < dNear) dNear = d;
    }
    const K = clamp(dNear * 1.3, 2.5, 45);
    C.vel = v3.add(C.vel, v3.mul(dir, Math.log(ratio) * K * C.DAMP));
    const nd = clamp(dNear * 2, 6, 105 * this.WS);
    C.target = v3.add(pos, v3.mul(this.cam.f, nd));
    C.dist = nd;
  }

  /** 端で引いている量(0〜1)。画面の縁を光らせるのに使う */
  get overExit() {
    return this.mode === 'space' ? clamp(this.CAM.over / OVER_THRESHOLD) : 0;
  }

  private tapAt(x: number, y: number) {
    let best: SpaceStar | null = null;
    let bd = 1e9;
    for (const s of this.stars) {
      if (!s.pr) continue;
      const d = Math.hypot(s.pr[0] - x, s.pr[1] - y) - Math.max(0, s.px * 2);
      if (d < 22 && d < bd) {
        bd = d;
        best = s;
      }
    }
    // 星をタップしたら、その星へ飛ぶ(空をタップしたら選択を外すだけ)
    if (best) this.select(best.id, true);
    this.opts.onSelect(best ? best.id : null);
  }

  // ------------------------------------------------------------ frame
  private frame = (now: number) => {
    this.raf = requestAnimationFrame(this.frame);
    const dt = Math.min(0.05, (now - this.last) / 1000);
    this.last = now;
    this.dt = dt;
    const t = now / 1000;
    const C = this.CAM;
    if (this.mode === 'warpIn' || this.mode === 'warpOut') this.warpT += dt;
    if (this.mode === 'space' && now - C.lastZoomOut > 180) C.over *= Math.exp(-dt * 7);
    {
      const va = this.viewArea();
      const k = Math.min(1, dt * 6);
      this.VC.x += (va.x - this.VC.x) * k;
      this.VC.y += (va.y - this.VC.y) * k;
    }
    if (this.mode === 'space') {
      if (C.fly) {
        const F = C.fly;
        F.t += dt;
        const k = ease(clamp(F.t / F.dur));
        C.target = [0, 1, 2].map((i) => lerp(F.from.target[i], F.to.target[i], k)) as V3;
        C.yaw = lerp(F.from.yaw, F.to.yaw, k);
        C.pitch = lerp(F.from.pitch, F.to.pitch, k);
        C.dist = lerp(F.from.dist, F.to.dist, k);
        if (F.t >= F.dur) C.fly = null;
      } else if (v3.len(C.vel) > 1e-3) {
        C.target = v3.add(C.target, v3.mul(C.vel, dt));
        C.vel = v3.mul(C.vel, Math.exp(-dt * C.DAMP));
        this.updateCam();
        const R = v3.len(this.cam!.pos);
        if (R > C.RMAX) {
          C.target = v3.add(C.target, v3.mul(this.cam!.pos, C.RMAX / R - 1));
          const n = v3.mul(this.cam!.pos, 1 / R);
          const vo = v3.dot(C.vel, n);
          if (vo > 0) C.vel = v3.sub(C.vel, v3.mul(n, vo));
        }
      } else if (!this.drag && !this.pinch) {
        C.idle += dt;
        const facingCon = this.selectedGroup?.g.kind === 'constellation';
        if (!this.reduced && !facingCon) C.yaw += dt * 0.018 * smooth(1.5, 4, C.idle);
      }
    }
    const ctx = this.ctx;
    ctx.setTransform(this.DPR, 0, 0, this.DPR, 0, 0);
    ctx.clearRect(0, 0, this.W, this.H);
    if (this.mode === 'warpIn') this.drawWarpIn(t);
    else if (this.mode === 'warpOut') this.drawWarpOut(t);
    else if (this.mode === 'space') {
      this.drawBackground(t, 1, 0.35);
      this.drawSpace(t);
      this.drawDetailStar(t);
    }
  };

  private drawBackground(t: number, cover: number, starsAlpha: number) {
    const { ctx, W, H } = this;
    if (cover > 0) {
      const g = ctx.createRadialGradient(W * 0.5, H * 0.45, 0, W * 0.5, H * 0.5, Math.max(W, H) * 0.8);
      g.addColorStop(0, `rgba(11,16,48,${cover})`);
      g.addColorStop(1, `rgba(3,4,11,${cover})`);
      ctx.fillStyle = g;
      ctx.fillRect(0, 0, W, H);
    }
    if (starsAlpha <= 0) return;
    for (const b of this.bg) {
      ctx.fillStyle = `rgba(210,220,255,${(b.a * starsAlpha * (0.75 + 0.25 * Math.sin(t * 1.3 + b.tw))).toFixed(3)})`;
      ctx.fillRect(b.x * W, b.y * H, b.s, b.s);
    }
  }

  private drawSpace(t: number, alpha = 1, streak = 0) {
    this.updateCam();
    const { ctx, W, H } = this;
    const cam = this.cam!;
    const cx = this.VC.x;
    const cy = this.VC.y;
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    // 遠くのちり(向きだけ。カメラと一緒に回り、近づかない)
    for (const d of this.dust) {
      const z = v3.dot(d.dir, cam.f);
      if (z < 0.05) continue;
      const x = cx + (v3.dot(d.dir, cam.right) * this.FOCAL) / z;
      const y = cy - (v3.dot(d.dir, cam.up) * this.FOCAL) / z;
      if (x < 0 || y < 0 || x > W || y > H) continue;
      ctx.fillStyle = `rgba(200,212,255,${(d.a * alpha).toFixed(3)})`;
      ctx.fillRect(x, y, d.s, d.s);
    }
    if (!streak) this.drawGroups(alpha);
    ctx.globalCompositeOperation = 'lighter';
    // 星(遠い順)
    const vis: SpaceStar[] = [];
    for (const s of this.stars) {
      const pr = this.project(s.pos);
      s.pr = pr;
      if (!pr) continue;
      s.px = (s.worldR * this.FOCAL) / pr[2];
      if (pr[0] < -60 || pr[1] < -60 || pr[0] > W + 60 || pr[1] > H + 60) continue;
      vis.push(s);
    }
    vis.sort((a, b) => b.pr![2] - a.pr![2]);
    // 近い星は工房と同じ描き方に切り替わる。切り替えは一瞬ではなく、
    // 見た目の大きさが DETAIL_FROM〜DETAIL_TO の間で、光の玉から少しずつ移り変わる。
    const bigOnes = new Set(vis.filter((s) => s.px >= DETAIL_FROM).slice(-this.bigBuf.length));
    let bi = 0;
    for (const s of vis) {
      const [x, y] = s.pr!;
      const R = s.px;
      const L = s.look;
      const tw = 1 - L.p.twinkle * 0.4 * (0.5 + 0.5 * Math.sin(t * (1 + L.p.twinkleSpeed * 2) + (L.seed % 17)));
      const B = clamp(L.p.bright * tw, 0.2, 2.2) * alpha;
      if (streak > 0) {
        const ex = x + (cx - x) * streak;
        const ey = y + (cy - y) * streak;
        ctx.strokeStyle = rgba(mix(L.base, [210, 225, 255], 0.5), 0.38 * alpha);
        ctx.lineWidth = Math.max(0.8, Math.min(2.5, R * 1.5));
        ctx.beginPath();
        ctx.moveTo(x, y);
        ctx.lineTo(ex, ey);
        ctx.stroke();
        continue;
      }
      if (bigOnes.has(s) && bi < this.bigBuf.length) {
        // 近い星: 工房と同じ描き方
        const buf = this.bigBuf[bi++];
        const dk = smooth(DETAIL_FROM, DETAIL_TO, R);
        if (dk < 1) {
          // 工房の見た目が濃くなる分だけ、遠景用の光の玉を薄くする(足すと明るさがほぼ一定)
          const gs0 = Math.max(2.2, R * 7) * Math.sqrt(B);
          ctx.globalAlpha = clamp(B) * (1 - dk);
          ctx.drawImage(glowSprite(L.base), x - gs0 / 2, y - gs0 / 2, gs0, gs0);
          ctx.globalAlpha = 1;
        }
        const P0 = L.p;
        const S = R / (0.075 * P0.size);
        const ext = R * 1.15 * Math.max(
          1.2 + (P0.glow || 0) * 3,
          Math.round(P0.spikes || 0) >= 2 ? 1.4 + (P0.spikeLen || 0) * 4.2 : 0,
          (P0.ring || 0) > 0.001 ? (P0.ringSize || 1) * 1.6 : 0,
          3,
        );
        const P = 2 * ext;
        const sc = Math.min(1, 1400 / P);
        const Pd = Math.ceil(P * sc);
        if (buf.c.width !== Pd) buf.c.width = buf.c.height = Pd;
        const bx = buf.x;
        bx.setTransform(1, 0, 0, 1, 0, 0);
        bx.globalCompositeOperation = 'source-over';
        bx.clearRect(0, 0, Pd, Pd);
        bx.setTransform(sc, 0, 0, sc, ((P - S) / 2) * sc, ((P - S) / 2) * sc);
        drawStar.transparent = true;
        drawStar(bx, S, P0, L.seed, t);
        drawStar.transparent = false;
        bx.setTransform(1, 0, 0, 1, 0, 0);
        bx.globalCompositeOperation = 'destination-in';
        const fm = bx.createRadialGradient(Pd / 2, Pd / 2, Pd * 0.36, Pd / 2, Pd / 2, Pd / 2);
        fm.addColorStop(0, 'rgba(0,0,0,1)');
        fm.addColorStop(1, 'rgba(0,0,0,0)');
        bx.fillStyle = fm;
        bx.fillRect(0, 0, Pd, Pd);
        bx.globalCompositeOperation = 'source-over';
        ctx.globalAlpha = alpha * dk;
        ctx.drawImage(buf.c, x - P / 2, y - P / 2, P, P);
        ctx.globalAlpha = 1;
        drawCompanions(ctx, x, y, R, L, t, alpha);
      } else {
        const gs = Math.max(2.2, R * 7) * Math.sqrt(B);
        ctx.globalAlpha = clamp(B * (R < 0.6 ? 0.5 + R : 1));
        if (gs < 3.2) {
          ctx.fillStyle = rgba(mix(L.base, [255, 255, 255], 0.45), 1);
          const d = Math.max(1, gs * 0.55);
          ctx.fillRect(x - d / 2, y - d / 2, d, d);
        } else ctx.drawImage(glowSprite(L.base), x - gs / 2, y - gs / 2, gs, gs);
        ctx.globalAlpha = 1;
        if (R > 2.2) drawCompanions(ctx, x, y, R, L, t, alpha * smooth(2.2, 5, R));
      }
    }
    ctx.restore();
    if (!streak) this.drawLabels(alpha);
  }

  // ------------------------------------------------------------ nebulae / constellations
  private drawGroups(alpha: number) {
    const ctx = this.ctx;
    const cam = this.cam!;
    // 星雲のモヤ(カメラが中に入ると薄くなる)。レイアウトのモヤ(丸く散らした大きな円)をそのまま描くと球に見えるので、
    // 雲らしく作り直したもの(ちぎれた筋のあるモヤ + 暗黒帯)を描く。
    for (const g of this.groups) {
      if (g.g.kind !== 'nebula') continue;
      const near = smooth(4, 22, v3.len(v3.sub(g.center, cam.pos)));
      const boost = this.selectedGroup === g ? 1.6 : 1;
      const cloud = nebulaCloud(g.g.id, g.center, g.puffs, g.spread);
      // モヤは星雲の長い向きに沿わせて描く(画面上でのその向き)
      const c0 = this.project(g.center);
      const c1 = this.project(v3.add(g.center, v3.mul(cloud.axis, 10)));
      const axAng = c0 && c1 ? Math.atan2(c1[1] - c0[1], c1[0] - c0[0]) : 0;
      // 明るいガス: 足し算(lighter)だと、重なった中心が白に張り付く。白に近づくほど増えにくい合成(screen)にして、
      // 重なりやすい中心ほど1枚あたりを弱くする
      ctx.globalCompositeOperation = 'screen';
      for (const p of cloud.lobes) {
        const pr = this.project(p.pos);
        if (!pr) continue;
        const rad = (p.rad * this.FOCAL) / pr[2];
        if (rad < 2) continue;
        const a = p.a * (0.5 + 0.5 * smooth(0, 0.85, p.t)) * near * alpha * boost;
        drawNebulaSprite(ctx, nebulaSprite(p.sp, p.col, false), pr[0], pr[1], rad * 1.12, axAng + p.jit, 1.45, a * 1.1);
      }
      // 暗黒帯: 明るいガスの上に、暗い筋を重ねる
      ctx.globalCompositeOperation = 'source-over';
      for (const d of cloud.lanes) {
        const pr = this.project(d.pos);
        if (!pr) continue;
        const rad = (d.rad * this.FOCAL) / pr[2];
        if (rad < 2) continue;
        drawNebulaSprite(ctx, nebulaSprite(d.sp, NEBULA_DUST, true), pr[0], pr[1], rad, axAng, 2.4, d.a * 0.55 * near * alpha);
      }
    }
    // 星座: 正面か真裏から見たときだけ、絵と線(裏からは星の並びと一緒に絵も左右が反対に見える)。
    // はっきり見えている星座は、線・絵・名前を名札が避けるものとして覚えておく
    ctx.globalCompositeOperation = 'source-over';
    this.avoidRects = [];
    this.avoidSegs = [];
    this.shownCon.clear();
    for (const g of this.groups) {
      if (g.g.kind !== 'constellation') continue;
      const toCam = v3.norm(v3.sub(cam.pos, g.center));
      const a = smooth(Math.cos((35 * Math.PI) / 180), Math.cos((20 * Math.PI) / 180), Math.abs(v3.dot(toCam, g.normal))) * alpha;
      g.vis = a;
      if (a < 0.01) continue;
      ctx.save();
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      if (g.art) this.drawArt(g, a);
      const edges = new Path2D();
      for (const [p, q] of g.edges) {
        const A = this.byId.get(p);
        const B = this.byId.get(q);
        const pa = A && this.project(A.pos);
        const pb = B && this.project(B.pos);
        if (!pa || !pb) continue;
        edges.moveTo(pa[0], pa[1]);
        edges.lineTo(pb[0], pb[1]);
        if (a > 0.3) this.avoidSegs.push([[pa[0], pa[1]], [pb[0], pb[1]]]);
      }
      ctx.strokeStyle = `rgba(150,195,255,${(0.16 * a).toFixed(3)})`;
      ctx.lineWidth = 9;
      ctx.stroke(edges);
      ctx.strokeStyle = `rgba(150,195,255,${(0.22 * a).toFixed(3)})`;
      ctx.lineWidth = 4.5;
      ctx.stroke(edges);
      ctx.strokeStyle = `rgba(235,245,255,${(0.85 * a).toFixed(3)})`;
      ctx.lineWidth = 1.7;
      ctx.stroke(edges);
      const bottom = this.project(this.planePoint(g, 0, -1.12));
      if (bottom) {
        ctx.fillStyle = `rgba(225,235,255,${(0.9 * a).toFixed(3)})`;
        ctx.font = GROUP_FONT;
        ctx.textAlign = 'center';
        ctx.fillText(g.g.name, bottom[0], bottom[1] + 14);
      }
      if (a > 0.3) {
        for (const m of g.g.members) this.shownCon.add(m.starId);
        if (g.art) this.addArtSegments(g);
        if (bottom) {
          ctx.font = GROUP_FONT;
          const tw = ctx.measureText(g.g.name).width;
          this.avoidRects.push([bottom[0] - tw / 2 - 4, bottom[1] - 4, tw + 8, 26]);
        }
      }
      ctx.restore();
    }
    // 星雲の名前: 中心に淡く(近すぎず遠すぎないときだけ)
    ctx.save();
    ctx.font = GROUP_FONT;
    ctx.textAlign = 'center';
    for (const g of this.groups) {
      if (g.g.kind !== 'nebula') continue;
      const pr = this.project(g.center);
      if (!pr) continue;
      const a = smooth(12, 30, pr[2]) * (1 - smooth(140 * this.WS, 200 * this.WS, pr[2])) * alpha * (this.selectedGroup === g ? 1 : 0.7);
      if (a < 0.02) continue;
      ctx.fillStyle = `rgba(225,232,255,${(0.75 * a).toFixed(3)})`;
      ctx.fillText(g.g.name, pr[0], pr[1]);
      // 星雲の名前も名札で隠さない
      if (a > 0.2) {
        const tw = ctx.measureText(g.g.name).width;
        this.avoidRects.push([pr[0] - tw / 2 - 6, pr[1] - 22, tw + 12, 32]);
      }
    }
    ctx.restore();
  }

  /** 星座の絵の線を、画面の上の短い線分にして覚える(drawArt と同じ平面の変換) */
  private addArtSegments(g: SpaceGroup) {
    const O = this.project(this.planePoint(g, 0, 0));
    const R = this.project(this.planePoint(g, 1, 0));
    const U = this.project(this.planePoint(g, 0, 1));
    if (!O || !R || !U || !g.art) return;
    const ax = [(R[0] - O[0]) / 500, (R[1] - O[1]) / 500];
    const bx = [(U[0] - O[0]) / 500, (U[1] - O[1]) / 500];
    const ox = O[0] - ax[0] * 500 + bx[0] * 500;
    const oy = O[1] - ax[1] * 500 + bx[1] * 500;
    const map = (p: [number, number]) => [ox + ax[0] * p[0] - bx[0] * p[1], oy + ax[1] * p[0] - bx[1] * p[1]];
    for (const line of g.art.lines) {
      for (let i = 1; i < line.length; i++) this.avoidSegs.push([map(line[i - 1]), map(line[i])]);
    }
  }

  /** 星座の絵(1000×1000、y 下向き)を板に貼る。板の u = (x-500)/500, v = (500-y)/500 */
  private drawArt(g: SpaceGroup, a: number) {
    const O = this.project(this.planePoint(g, 0, 0));
    const R = this.project(this.planePoint(g, 1, 0));
    const U = this.project(this.planePoint(g, 0, 1));
    if (!O || !R || !U || !g.art) return;
    const ax = [R[0] - O[0], R[1] - O[1]];
    const bx = [U[0] - O[0], U[1] - O[1]];
    const px = Math.hypot(ax[0], ax[1]) / 500;
    if (px * 1000 < 30) return;
    const ctx = this.ctx;
    ctx.save();
    ctx.transform(ax[0] / 500, ax[1] / 500, -bx[0] / 500, -bx[1] / 500, O[0] - ax[0] + bx[0], O[1] - ax[1] + bx[1]);
    paintArt(ctx, g.art, a, (v) => v / px);
    ctx.restore();
  }

  // ------------------------------------------------------------ labels
  private labelGeom(s: SpaceStar, side: number, down: boolean, reach = 0) {
    const [x, y] = s.pr!;
    this.ctx.font = LABEL_FONT;
    const text = truncate(s.title);
    const tw = this.ctx.measureText(text).width;
    const dy = down ? 1 : -1;
    if (side === 2) {
      const ringR = s.px * 1.6;
      const ey = y + dy * (ringR + 22 + reach * 34);
      return { x, y, ex: x, ey, hx: x, side, down, box: [x - tw / 2 - 3, ey - 10, tw + 6, 16], text, lineFrom: [x, y + dy * (ringR + 3)] };
    }
    const base = Math.min(70, s.px * 3.2);
    const off = base + reach * 40;
    const ex = x + side * (16 + off);
    const ey = y + dy * (16 + off * 0.6);
    const hx = ex + side * 12;
    const bx = side > 0 ? hx + 4 : hx - 4 - tw;
    // 線は星のすぐそばから出す(遠めに置いても、出だしは星の近く)
    const o = base * 0.75;
    return { x, y, ex, ey, hx, side, down, box: [bx - 3, ey - 10, tw + 6, 16], text, lineFrom: [x + side * (3 + o), y + dy * (3 + o * 0.6)] };
  }

  /** 名札の置き場所の候補(好きな順)。今の場所 → 画面の中心から外側の斜め上 → 反対の斜め上 → 真上 → 斜め下 → 真下 → 同じ順で遠め */
  private labelOrder(s: SpaceStar): [number, boolean, number][] {
    const pref = s.pr![0] - this.VC.x >= 0 ? 1 : -1;
    const L = this.labels.get(s.id);
    const out: [number, boolean, number][] = L && L.side ? [[L.side, L.down, L.reach]] : [];
    for (const reach of [0, 1]) {
      out.push([pref, false, reach], [-pref, false, reach], [2, false, reach], [pref, true, reach], [-pref, true, reach], [2, true, reach]);
    }
    return out;
  }

  private collectObstacles() {
    this.starDiscs = [];
    for (const s of this.stars) {
      const pr = s.pr;
      if (!pr || pr[0] < -20 || pr[1] < -20 || pr[0] > this.W + 20 || pr[1] > this.H + 20) continue;
      // 光の玉の見た目の芯(描くときの大きさ px*7 の 3 割ほど)。点にしか見えない遠い星は避けない
      if (s.px * 7 < 3.2) continue;
      this.starDiscs.push([pr[0], pr[1], Math.max(5, s.px * 2.2), s.id]);
    }
  }

  private chooseLabels(now: number) {
    const MAX = this.isPhone() ? 5 : 7;
    const prio = (s: SpaceStar) =>
      (this.selectedId === s.id ? 100 : 0) + (this.shownCon.has(s.id) ? 8 : 0) + (s.strong ? 6 : 0) + (s.look.newborn ? 4 : 0);
    const depthMax = Math.max(80, this.CAM.dist * 1.25);
    const va = this.viewArea();
    const inVA = (b: number[]) => b[0] >= va.l + 4 && b[0] + b[2] <= va.r - 4 && b[1] >= va.t && b[1] + b[3] <= va.b - 4;
    const cand = this.stars.filter((s) => s.pr && s.pr[2] < depthMax && s.pr[0] > va.l + 20 && s.pr[0] < va.r - 20 && s.pr[1] > va.t + 10 && s.pr[1] < va.b - 20);
    cand.sort((a, b) => prio(b) - prio(a) || a.pr![2] - b.pr![2]);
    const candSet = new Set(cand);
    const blocked = this.opts.blockedRects().map((r) => [r.left, r.top, r.right - r.left, r.bottom - r.top]);
    this.collectObstacles();
    const placed: number[][] = [];
    const keep = new Set<string>();

    // 置ける場所を探す。strict でないとき(選んだ星)は、星と星座を避けるのをあきらめてでも出す
    const find = (s: SpaceStar, strict = true): [number, boolean, number] | null => {
      for (const [side, down, reach] of this.labelOrder(s)) {
        const box = this.labelGeom(s, side, down, reach).box;
        if (!inVA(box) || blocked.some((r) => hit(box, r)) || placed.some((p) => hit(box, p))) continue;
        if (strict) {
          if (this.avoidRects.some((r) => hit(box, r))) continue;
          const pad = [box[0] - 3, box[1] - 3, box[2] + 6, box[3] + 6];
          if (this.avoidSegs.some(([p, q]) => segHit(p, q, pad))) continue;
          if (this.starDiscs.some((d) => d[3] !== s.id && circleHit(box, d[0], d[1], d[2]))) continue;
        }
        placed.push(box);
        return [side, down, reach];
      }
      return null;
    };
    const put = (s: SpaceStar, at: [number, boolean, number]) => {
      keep.add(s.id);
      let L = this.labels.get(s.id);
      if (!L) {
        L = { a: 0, target: 1, since: now, side: 0, down: false, reach: 0 };
        this.labels.set(s.id, L);
      } else if (L.target !== 1) {
        L.target = 1;
        L.since = now;
      }
      [L.side, L.down, L.reach] = at;
    };

    // 選んだ星は必ず出す
    const sel = this.selectedId ? this.byId.get(this.selectedId) : undefined;
    if (sel && sel.pr && candSet.has(sel)) {
      const at = find(sel) ?? find(sel, false);
      if (at) put(sel, at);
    }
    // 出ている名札は、置ける間は残す(出たばかりのものは、候補から外れても少しの間は残す)
    for (const [id, L] of [...this.labels]) {
      if (L.target !== 1 || keep.has(id)) continue;
      const s = this.byId.get(id);
      if (!s || !s.pr) continue;
      const young = now - L.since < 2000;
      if (!candSet.has(s) && !young) continue;
      const at = find(s);
      if (at) put(s, at);
    }
    for (const s of cand) {
      if (keep.size >= MAX) break;
      if (keep.has(s.id)) continue;
      const at = find(s);
      if (at) put(s, at);
    }
    for (const [id, L] of this.labels) if (!keep.has(id)) L.target = 0;
  }

  private drawLabels(alpha: number) {
    const now = performance.now();
    if (now - this.labelTimer > 300) {
      this.labelTimer = now;
      this.chooseLabels(now);
    }
    const ctx = this.ctx;
    ctx.save();
    ctx.font = LABEL_FONT;
    ctx.textBaseline = 'middle';
    for (const [id, L] of this.labels) {
      L.a += (L.target - L.a) * Math.min(1, (this.dt / 0.25) * 1.6);
      if (L.a < 0.01 && L.target === 0) {
        this.labels.delete(id);
        continue;
      }
      const s = this.byId.get(id);
      if (!s || !s.pr) continue;
      const b = this.labelGeom(s, L.side || 1, L.down, L.reach);
      const a = L.a * alpha;
      ctx.strokeStyle = `rgba(190,205,255,${(0.55 * a).toFixed(3)})`;
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(b.lineFrom[0], b.lineFrom[1]);
      if (b.side === 2) ctx.lineTo(b.x, b.ey + (b.down ? -9 : 9));
      else {
        ctx.lineTo(b.ex, b.ey);
        ctx.lineTo(b.hx, b.ey);
      }
      ctx.stroke();
      ctx.fillStyle = `rgba(232,238,255,${(0.92 * a).toFixed(3)})`;
      ctx.textAlign = b.side === 2 ? 'center' : b.side > 0 ? 'left' : 'right';
      ctx.fillText(b.text, b.side === 2 ? b.x : b.side > 0 ? b.hx + 4 : b.hx - 4, b.ey);
    }
    ctx.restore();
  }

  // ------------------------------------------------------------ warp
  private drawStreaks(pts: WarpPoint[], cx: number, cy: number, push: number, len: number, ga: number, cm: number, fringe: boolean) {
    const { ctx, W, H } = this;
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    ctx.lineCap = 'round';
    const step = Math.max(1, Math.ceil(pts.length / 4000));
    for (let i = 0; i < pts.length; i += step) {
      const p = pts[i];
      const dx = p.x - cx;
      const dy = p.y - cy;
      const x0 = cx + dx * (1 + push);
      const y0 = cy + dy * (1 + push);
      const x1 = x0 + dx * len * (1 + push);
      const y1 = y0 + dy * len * (1 + push);
      if ((x0 < -50 && x1 < -50) || (x0 > W + 50 && x1 > W + 50) || (y0 < -50 && y1 < -50) || (y0 > H + 50 && y1 > H + 50)) continue;
      const col = mix(p.col, [200, 222, 255], cm);
      const a = p.a * ga * 0.32;
      ctx.lineWidth = p.s * (0.7 + push * 0.5);
      if (fringe) {
        ctx.strokeStyle = rgba([255, 90, 120], a * 0.22);
        ctx.beginPath();
        ctx.moveTo(x0, y0);
        ctx.lineTo(x1 - dx * 0.02, y1 - dy * 0.02);
        ctx.stroke();
        ctx.strokeStyle = rgba([90, 140, 255], a * 0.28);
        ctx.beginPath();
        ctx.moveTo(x0 + dx * 0.02, y0 + dy * 0.02);
        ctx.lineTo(x1 + dx * 0.04, y1 + dy * 0.04);
        ctx.stroke();
      }
      ctx.strokeStyle = rgba(col, a);
      ctx.beginPath();
      ctx.moveTo(x0, y0);
      ctx.lineTo(x1, y1);
      ctx.stroke();
    }
    ctx.restore();
  }

  private centerLight(a: number) {
    if (a <= 0) return;
    const { ctx, W, H } = this;
    const g = ctx.createRadialGradient(this.VC.x, this.VC.y, 0, this.VC.x, this.VC.y, Math.min(W, H) * 0.5);
    g.addColorStop(0, `rgba(220,235,255,${a})`);
    g.addColorStop(1, 'rgba(220,235,255,0)');
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, W, H);
  }

  /** 銀河の星が放射状の線になって流れ、星空になって止まる(0〜0.25 溜め / 0.25〜0.8 流れる / 0.8〜1.1 止まる) */
  private drawWarpIn(t: number) {
    const u = this.warpT;
    if (this.reduced) {
      const a = clamp(u / FADE);
      this.drawBackground(t, a, 0.35 * a);
      this.drawSpace(t, a);
      if (u >= FADE) this.enterSpace();
      return;
    }
    // 下の銀河ページを、星空の背景で少しずつ覆う
    this.drawBackground(t, smooth(0.12, 0.6, u), 0.35 * smooth(0.6, 1.0, u));
    const push = u < 0.25 ? 0.12 * smooth(0, 0.25, u) : 0.12 + 2.6 * Math.pow(smooth(0.25, 0.8, u), 1.6);
    const len = u < 0.25 ? 0.05 * smooth(0, 0.25, u) : 0.05 + 0.9 * smooth(0.25, 0.7, u);
    const ga = 1 - smooth(0.72, 0.9, u);
    if (ga > 0) this.drawStreaks(this.warpPts, this.VC.x, this.VC.y, push, len, ga, smooth(0.2, 0.6, u), u > 0.3);
    this.centerLight(0.5 * smooth(0.05, 0.8, u) * (1 - smooth(0.82, 1.05, u)));
    if (u > 0.7) {
      const k = smooth(0.7, 1.1, u);
      this.drawSpace(t, k, (1 - k) * 0.55 * (u < 1.08 ? 1 : 0));
    }
    if (u >= WARP_IN) this.enterSpace();
  }

  private enterSpace() {
    this.mode = 'space';
    this.opts.onEntered();
  }

  /** 星空が線になって流れ去り、銀河の星が線から元の場所へ戻る(下の銀河ページが現れる) */
  private drawWarpOut(t: number) {
    const u = this.warpT;
    if (this.reduced) {
      const a = 1 - clamp(u / FADE);
      this.drawBackground(t, a, 0.35 * a);
      this.drawSpace(t, a);
      if (u >= FADE) this.exitDone();
      return;
    }
    this.drawBackground(t, 1 - smooth(0.5, 0.95, u), 0.35 * (1 - smooth(0.3, 0.6, u)));
    const k = smooth(0, 0.45, u);
    if (u < 0.5) this.drawSpace(t, 1 - smooth(0.25, 0.5, u), 0.05 + 0.7 * k);
    this.centerLight(0.45 * smooth(0.15, 0.4, u) * (1 - smooth(0.55, 0.9, u)));
    if (u > 0.3) {
      const r = 1 - smooth(0.3, 0.92, u);
      const ga = smooth(0.3, 0.45, u) * (1 - smooth(0.82, 0.97, u));
      if (ga > 0) this.drawStreaks(this.warpPts, this.VC.x, this.VC.y, 2.4 * Math.pow(r, 1.6), 0.05 + 0.85 * Math.pow(r, 1.2), ga, r, r > 0.4);
    }
    if (u >= WARP_OUT) this.exitDone();
  }

  private exitDone() {
    this.mode = 'idle';
    this.opts.onExited();
  }

  private drawDetailStar(t: number) {
    const d = this.detail;
    if (!d) return;
    const s = this.byId.get(d.id);
    if (!s) return;
    const L = s.look;
    drawStar.transparent = false;
    const p = { ...L.p, size: Math.min(L.p.size, 1.1) };
    drawStar(d.g, d.S, p, L.seed, t);
    d.g.save();
    d.g.globalCompositeOperation = 'lighter';
    drawCompanions(d.g, d.S / 2, d.S / 2, d.S * 0.075 * p.size, L, t, 1, 0.9);
    d.g.restore();
  }
}
