import React, { useEffect, useRef } from 'react';
import type { WarpPoint } from '../lib/space/spaceEngine';
import { galaxyLookForEarnedStars, galaxyZoomForRadius, galaxyZoomRangeForRadius } from '../lib/galaxyGrowth';
import { GalaxyStarCoverage } from '../lib/galaxyCoverage';

/**
 * Webアプリの銀河(Home のパネルと銀河ページ)。
 *
 * Flutter と同じ見た目にするため、生成は user_interface/lib/application/galaxy/galaxy_data_provider.dart、
 * 描画は user_interface/lib/presentation/widgets/galaxy/galaxy_view.dart をそのまま移したもの
 * (星・ガス雲・背景の星の作り方、ぼかした星の画像、カメラ(四元数)、中心の光、合成のしかた)。
 * 違うのは乱数だけ(Dart の math.Random は再現できないので mulberry32)。形は同じだが、星の1粒ずつの位置は Flutter と一致しない。
 * マーケティングサイトの銀河(website/src/components/home/GalaxyCanvas.tsx)は別物で、こちらとは揃えない。
 */

const VOID_COLOR = '#111422';
const STAR_PALETTE = ['#FFFFFF', '#B7D8FF', '#FFE7B0', '#FFB7B7'];
const NEBULA_PALETTE = ['#FF5FA2', '#FF9A3D', '#B86BFF', '#4FA8FF'];

const FOV = 1.2;
// 星の大きさ・明るさ・もやを倍率に合わせて変える時の基準の範囲(1〜8)。Flutter の _fadeMinZoom / _fadeMaxZoom。
const FADE_MIN_ZOOM = 1;
const FADE_MAX_ZOOM = 8;
// 自動回転: Flutter は 30fps で 1フレーム 0.002 rad
const AUTO_SPIN_PER_SECOND = 0.06;
// 慣性(Flutter と同じ。1フレーム = 1/30 秒)
const INERTIA_SMOOTHING = 0.35;
const INERTIA_DECAY = 0.94;
const INERTIA_STOP_THRESHOLD_SQ = 2.5e-7;
const TRACKBALL_SENSITIVITY = 0.5;
const BACKGROUND_SEED = 123;
const MAX_BACKGROUND_STARS = 3200;
// Canvas 2D で1粒ずつ描くので、描く星の数に上限を置く(Flutter にはない。巨大な銀河でだけ効く)
const MAX_BULGE_STARS = 2000;
const MAX_DISK_STARS = 10000;

function prefersReducedMotion(): boolean {
  return typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}

function clamp(v: number, lo: number, hi: number): number {
  return Math.min(hi, Math.max(lo, v));
}

function mulberry32(seed: number) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// ---------------------------------------------------------------------------
// 四元数(vector_math の Quaternion と同じ並び [x, y, z, w]・同じ掛け算)
// ---------------------------------------------------------------------------
type Quat = [number, number, number, number];

function quatMul(a: Quat, b: Quat): Quat {
  const [x, y, z, w] = a;
  const [ox, oy, oz, ow] = b;
  return [
    w * ox + x * ow + y * oz - z * oy,
    w * oy + y * ow + z * ox - x * oz,
    w * oz + z * ow + x * oy - y * ox,
    w * ow - x * ox - y * oy - z * oz,
  ];
}

function quatNormalize(q: Quat): Quat {
  const len = Math.hypot(q[0], q[1], q[2], q[3]) || 1;
  return [q[0] / len, q[1] / len, q[2] / len, q[3] / len];
}

function quatAxisAngle(ax: number, ay: number, az: number, angle: number): Quat {
  const len = Math.hypot(ax, ay, az);
  if (len === 0) return [0, 0, 0, 1];
  const s = Math.sin(angle * 0.5) / len;
  return [ax * s, ay * s, az * s, Math.cos(angle * 0.5)];
}

const INITIAL_CAMERA: Quat = quatNormalize([0.25, 0, 0, 1]);
// Flutter はカメラの向きを galaxyStateProvider(アプリ全体で1つ)に持ち、Home とページで共有している。Web も同じく1つにする。
let sharedCamera: Quat = INITIAL_CAMERA;

// ---------------------------------------------------------------------------
// 生成(galaxy_data_provider.dart と同じ式)
// ---------------------------------------------------------------------------
interface Stars {
  x: Float32Array;
  y: Float32Array;
  z: Float32Array;
  size: Float32Array;
  bright: Float32Array;
  opacity: Float32Array;
  type: Uint8Array;
  count: number;
}

interface Nebula {
  x: Float32Array;
  y: Float32Array;
  z: Float32Array;
  radius: Float32Array;
  alpha: Float32Array;
  color: Uint8Array;
  count: number;
}

interface BgStars {
  x01: Float32Array;
  y01: Float32Array;
  r: Float32Array;
  alpha: Float32Array;
  count: number;
}

interface GalaxyConfig {
  seed: number;
  bulgeStarCount: number;
  diskStarCount: number;
  radius: number;
  bulgeRadiusNorm: number;
  nebulaCount: number;
  firstStarCount: number;
  dustOpacity: number;
}

const ARMS = 3;
const THICKNESS = 0.05;
const INNER_DISK_HOLE_NORM = 0.14;
const SPIRAL_TIGHTNESS = 5.0;

function makeRandNorm(rnd: () => number) {
  return () => {
    const u1 = Math.max(rnd(), 1e-9);
    const u2 = rnd();
    return Math.sqrt(-2 * Math.log(u1)) * Math.cos(2 * Math.PI * u2);
  };
}

/** 中心(バルジ)と腕は別々の乱数列(Flutter の stableGrowth: true)。星が増えても、今ある星は動かない。 */
function buildStars(config: GalaxyConfig): Stars {
  const { seed, bulgeStarCount, diskStarCount, radius, bulgeRadiusNorm, firstStarCount, dustOpacity } = config;
  const total = bulgeStarCount + diskStarCount + firstStarCount;
  const x = new Float32Array(total);
  const y = new Float32Array(total);
  const z = new Float32Array(total);
  const size = new Float32Array(total);
  const bright = new Float32Array(total);
  const opacity = new Float32Array(total);
  const type = new Uint8Array(total);

  // --- Bulge ---
  let rnd = mulberry32(seed);
  let randNorm = makeRandNorm(rnd);
  let i = 0;
  let referenceSize = 0;
  const bulgeSamples = bulgeStarCount > 0 ? bulgeStarCount : firstStarCount > 0 ? 1 : 0;
  for (let n = 0; n < bulgeSamples; n++) {
    const uOuter = 0.75 * (1 - Math.pow(rnd(), 2.6));
    const uInner = Math.pow(rnd(), 1.7);
    const u = rnd() < 0.28 ? uInner : uOuter;

    const maxR = radius * bulgeRadiusNorm;
    const r = maxR * u;
    const rJ = clamp(r + randNorm() * (maxR * 0.06), 0, maxR);

    const theta = Math.acos(2 * rnd() - 1);
    const phi = rnd() * 2 * Math.PI;
    const bx = rJ * Math.sin(theta) * Math.cos(phi);
    const by = rJ * Math.sin(theta) * Math.sin(phi);
    const bz = rJ * Math.cos(theta) * 0.75;

    const b = clamp(0.35 + 0.65 * Math.pow(1 - u, 0.7) + rnd() * 0.15, 0, 1);
    const s = 0.5 + b * 0.9 + rnd() * 0.35;
    const p = rnd();
    if (n === 0) referenceSize = s;
    if (bulgeStarCount === 0) break; // 最初の星の大きさの基準だけ取る

    // Flutter は pos = (x, z, y): 銀河の円盤は x-z 平面、厚みは y
    x[i] = bx;
    y[i] = bz;
    z[i] = by;
    size[i] = s;
    bright[i] = b;
    opacity[i] = dustOpacity;
    type[i] = p < 0.55 ? 2 : p < 0.95 ? 0 : 1;
    i++;
  }

  // --- Disk ---
  rnd = mulberry32(seed + 7919);
  randNorm = makeRandNorm(rnd);
  for (let n = 0; n < diskStarCount; n++, i++) {
    const rNormRaw = Math.pow(rnd(), 0.85);
    const rNorm = INNER_DISK_HOLE_NORM + (1 - INNER_DISK_HOLE_NORM) * rNormRaw;
    const r = radius * rNorm;

    const arm = Math.floor(rnd() * ARMS);
    const baseAngle = (arm / ARMS) * 2 * Math.PI;
    const angleNoise = 0.18 + 0.35 * rNorm;
    const angle = baseAngle + r * SPIRAL_TIGHTNESS + randNorm() * angleNoise;

    const posNoise = 0.012 + 0.05 * rNorm;
    const dx = r * Math.cos(angle) + randNorm() * posNoise;
    const dy = r * Math.sin(angle) + randNorm() * posNoise;
    const dz = randNorm() * THICKNESS * (0.6 + 0.8 * (1 - rNorm));

    const b = clamp(0.15 + 0.85 * Math.pow(1 - rNorm, 1.8) + rnd() * 0.15, 0, 1);
    const s = 0.6 + b * 1.8 + rnd() * 0.6;
    const p = rnd();

    x[i] = dx;
    y[i] = dz;
    z[i] = dy;
    size[i] = s;
    bright[i] = b;
    opacity[i] = dustOpacity;
    type[i] = p < 0.55 ? 1 : p < 0.78 ? 0 : p < 0.93 ? 2 : 3;
  }

  // --- 最初に集めた星(1〜10個は1粒ずつ) ---
  for (let n = 0; n < firstStarCount; n++, i++) {
    const r = radius * (0.047 + n * 0.002);
    const angle = 0.68 + n * 2.399963;
    x[i] = r * Math.cos(angle);
    y[i] = radius * 0.008 * Math.sin(n * 1.8);
    z[i] = r * Math.sin(angle);
    size[i] = referenceSize * 1.14;
    bright[i] = 0.95;
    opacity[i] = 1;
    type[i] = 2;
  }

  return { x, y, z, size, bright, opacity, type, count: total };
}

function buildNebula(seed: number, count: number, radius: number): Nebula {
  const x = new Float32Array(count);
  const y = new Float32Array(count);
  const z = new Float32Array(count);
  const rad = new Float32Array(count);
  const alpha = new Float32Array(count);
  const color = new Uint8Array(count);
  const rnd = mulberry32(seed + 999);
  const randNorm = makeRandNorm(rnd);
  const innerStartNorm = 0.1;

  for (let i = 0; i < count; i++) {
    const rNorm = innerStartNorm + (1 - innerStartNorm) * Math.pow(rnd(), 0.55);
    const r = radius * rNorm;
    const arm = Math.floor(rnd() * ARMS);
    const baseAngle = (arm / ARMS) * 2 * Math.PI;
    const angle = baseAngle + r * SPIRAL_TIGHTNESS + randNorm() * (0.12 + 0.4 * rNorm);

    const posNoise = 0.015 + 0.06 * rNorm;
    const nx = r * Math.cos(angle) + randNorm() * posNoise;
    const ny = r * Math.sin(angle) + randNorm() * posNoise;
    const nz = randNorm() * THICKNESS * (0.4 + 0.8 * (1 - rNorm));

    const baseR = 14 + 38 * rNorm;
    const a = clamp(0.1 + 0.22 * (1 - rNorm) + rnd() * 0.08, 0.04, 0.32);
    const p = rnd();

    x[i] = nx;
    y[i] = nz;
    z[i] = ny;
    rad[i] = baseR * (0.7 + rnd() * 0.9);
    alpha[i] = a;
    color[i] = p < 0.45 ? 0 : p < 0.75 ? 1 : p < 0.92 ? 2 : 3;
  }
  return { x, y, z, radius: rad, alpha, color, count };
}

/** 背景の星。Flutter は数を変えても同じシードで作り直すので、先頭から必要な数だけ使えば同じになる。 */
function buildBgStars(count: number): BgStars {
  const rnd = mulberry32(BACKGROUND_SEED);
  const x01 = new Float32Array(count);
  const y01 = new Float32Array(count);
  const r = new Float32Array(count);
  const alpha = new Float32Array(count);
  for (let i = 0; i < count; i++) {
    x01[i] = rnd();
    y01[i] = rnd();
    r[i] = 0.25 + Math.pow(rnd(), 3.4) * 0.9;
    alpha[i] = 0.3 + Math.pow(rnd(), 2.5) * 0.7;
  }
  return { x01, y01, r, alpha, count };
}

/** Flutter の _generateSpriteTexture と同じ、中心から縁へ一直線に薄くなる丸(64px)。色ごとに1枚作る。 */
function makeSprite(color: string, size = 64): HTMLCanvasElement {
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const g = c.getContext('2d')!;
  const half = size / 2;
  const v = color.replace('#', '');
  const rgb = `${parseInt(v.slice(0, 2), 16)}, ${parseInt(v.slice(2, 4), 16)}, ${parseInt(v.slice(4, 6), 16)}`;
  const grad = g.createRadialGradient(half, half, 0, half, half, half);
  grad.addColorStop(0, `rgba(${rgb}, 1)`);
  grad.addColorStop(1, `rgba(${rgb}, 0)`);
  g.fillStyle = grad;
  g.beginPath();
  g.arc(half, half, half, 0, Math.PI * 2);
  g.fill();
  return c;
}

/** 銀河の見た目一式(集めた星の数から決まる)。 */
interface Look {
  config: GalaxyConfig;
  bgStarCount: number;
  glowScale: number;
  glowOpacity: number;
  starScale: number;
  defaultZoom: number;
  minZoom: number;
  maxZoom: number;
}

function lookFor(earned: number, seed: number): Look {
  const look = galaxyLookForEarnedStars(earned);
  const dust = look.totalStars - look.firstStars;
  const bulge = Math.round(dust * look.bulgeShare);
  const range = galaxyZoomRangeForRadius(look.radius);
  return {
    config: {
      seed,
      bulgeStarCount: Math.min(bulge, MAX_BULGE_STARS),
      diskStarCount: Math.min(dust - bulge, MAX_DISK_STARS),
      radius: look.radius,
      bulgeRadiusNorm: look.bulgeRadiusNorm,
      nebulaCount: look.nebulaCount,
      firstStarCount: look.firstStars,
      dustOpacity: look.dustOpacity,
    },
    bgStarCount: Math.min(look.bgStarCount, MAX_BACKGROUND_STARS),
    glowScale: look.glow,
    glowOpacity: 0.45 + 0.55 * look.dustOpacity,
    starScale: look.starScale,
    defaultZoom: galaxyZoomForRadius(look.radius),
    minZoom: range.min,
    maxZoom: range.max,
  };
}

/** 銀河ページから星空View へワープするときに使う(計画 06 の 4-0)。 */
export interface GalaxyWarpBridge {
  /** いま画面に描いている銀河の星(投影した位置・色・明るさ・大きさ) */
  snapshot: () => WarpPoint[];
  /** 星空から戻ったとき: ズームを上限の手前(82%)に戻し、貯めた量を消す */
  settleAfterReturn: () => void;
}

/** ズームの上限に対する様子。nearMax = 上限の80%以上(「星空へ」ボタンを出す)、over = 上限を越えて貯めた量(0〜1) */
export interface GalaxyZoomInfo {
  nearMax: boolean;
  over: number;
}

// 上限の 1.35 倍ぶん広げたら星空へ(計画 06 の 4-0)
const WARP_OVER_THRESHOLD = Math.log(1.35);

interface GalaxyViewProps {
  className?: string;
  /** 星空View へのワープに使う(銀河ページだけ) */
  warpBridgeRef?: React.MutableRefObject<GalaxyWarpBridge | null>;
  /** ズームの様子が変わったとき(銀河ページだけ) */
  onZoomInfo?: (info: GalaxyZoomInfo) => void;
  /** 上限を越えて十分に広げた(ワープを始める) */
  onWarpRequest?: () => void;
  earnedStars?: number | null;
  seed?: number;
  /** 銀河ページ用: ドラッグで回転(トラックボール・慣性あり)、ホイールとピンチでズーム。 */
  interactive?: boolean;
  /** 自動回転(既定は ON)。 */
  autoRotate?: boolean;
}

export const GalaxyView: React.FC<GalaxyViewProps> = ({
  className,
  earnedStars = null,
  seed = 42,
  interactive = false,
  autoRotate = true,
  warpBridgeRef,
  onZoomInfo,
  onWarpRequest,
}) => {
  const onZoomInfoRef = useRef(onZoomInfo);
  onZoomInfoRef.current = onZoomInfo;
  const onWarpRequestRef = useRef(onWarpRequest);
  onWarpRequestRef.current = onWarpRequest;
  const containerRef = useRef<HTMLDivElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const updateGrowthRef = useRef<((earned: number | null, seed: number) => void) | null>(null);
  const autoRotateRef = useRef(autoRotate);
  autoRotateRef.current = autoRotate;

  useEffect(() => {
    const container = containerRef.current;
    const canvas = canvasRef.current;
    if (!container || !canvas) return;

    const ctx = canvas.getContext('2d', { alpha: false });
    if (!ctx) return;

    const reduced = prefersReducedMotion();
    const dpr = Math.min(window.devicePixelRatio || 1, 2);

    let width = container.clientWidth;
    let height = container.clientHeight;

    // 集めた星の数が分かるまでは、銀河ごと出さない(Flutter の AnimatedOpacity 600ms と同じく、分かったらふわっと出す)
    canvas.style.opacity = '0';
    canvas.style.transition = reduced ? 'none' : 'opacity 600ms ease';

    let look: Look | null = null;
    let stars: Stars = buildStars({
      seed: 42, bulgeStarCount: 0, diskStarCount: 0, radius: 1, bulgeRadiusNorm: 0.2,
      nebulaCount: 0, firstStarCount: 0, dustOpacity: 1,
    });
    let nebula: Nebula = buildNebula(42, 0, 0.7);
    const bgStars = buildBgStars(MAX_BACKGROUND_STARS);
    let zoom = 4;

    const starSprites = STAR_PALETTE.map((c) => makeSprite(c));
    const nebulaSprites = NEBULA_PALETTE.map((c) => makeSprite(c));
    const whiteSprite = starSprites[0];

    // --- 操作(銀河ページ): トラックボール回転・慣性・ピンチ/ホイールでズーム ---
    let interacting = false;
    let spin: [number, number, number] = [0, 0, 0];
    const pointers = new Map<number, { x: number; y: number }>();
    let pinchDistance = 0;

    function projectToSphere(px: number, py: number): [number, number, number] {
      const hw = width * 0.5;
      const hh = height * 0.5;
      const nx = -(px - hw) / hw;
      const ny = -(py - hh) / hh;
      const lenSq = nx * nx + ny * ny;
      if (lenSq <= 1) return [nx, ny, Math.sqrt(1 - lenSq)];
      const inv = 1 / Math.sqrt(lenSq);
      return [nx * inv, ny * inv, 0];
    }
    function clampZoom(v: number) {
      return look ? clamp(v, look.minZoom, look.maxZoom) : v;
    }
    // 上限を越えて広げた量(log)。指を止めると少しずつ戻る
    let over = 0;
    let lastOverAt = 0;
    let lastInfo = { nearMax: false, over: 0 };
    function zoomTo(next: number) {
      if (look && next > look.maxZoom && zoom >= look.maxZoom - 1e-6) {
        over += Math.log(next / look.maxZoom);
        lastOverAt = performance.now();
        if (over >= WARP_OVER_THRESHOLD) {
          over = 0;
          onWarpRequestRef.current?.();
        }
      } else if (next < zoom) {
        over = 0;
      }
      zoom = clampZoom(next);
      reportZoom();
    }
    function reportZoom() {
      if (!look || !onZoomInfoRef.current) return;
      const info = { nearMax: zoom >= look.maxZoom * 0.8, over: clamp(over / WARP_OVER_THRESHOLD, 0, 1) };
      if (info.nearMax !== lastInfo.nearMax || Math.abs(info.over - lastInfo.over) > 0.02) {
        lastInfo = info;
        onZoomInfoRef.current(info);
      }
    }
    function localPoint(e: PointerEvent) {
      const rect = container!.getBoundingClientRect();
      return { x: e.clientX - rect.left, y: e.clientY - rect.top };
    }
    function pinchSpan() {
      const [a, b] = [...pointers.values()];
      return Math.hypot(a.x - b.x, a.y - b.y);
    }
    function onPointerDown(e: PointerEvent) {
      container!.setPointerCapture?.(e.pointerId);
      pointers.set(e.pointerId, localPoint(e));
      if (pointers.size === 2) pinchDistance = pinchSpan();
      spin = [0, 0, 0]; // 新しいドラッグを始めたら、前回の慣性の勢いは打ち消す
      interacting = true;
    }
    function onPointerMove(e: PointerEvent) {
      const prev = pointers.get(e.pointerId);
      if (!prev) return;
      const next = localPoint(e);
      pointers.set(e.pointerId, next);
      if (pointers.size === 1 && width > 0 && height > 0) {
        const a = projectToSphere(prev.x, prev.y);
        const b = projectToSphere(next.x, next.y);
        const dot = clamp(a[0] * b[0] + a[1] * b[1] + a[2] * b[2], -1, 1);
        const angle = Math.acos(dot) * TRACKBALL_SENSITIVITY;
        if (angle > 1e-6) {
          let ax = a[1] * b[2] - a[2] * b[1];
          let ay = a[2] * b[0] - a[0] * b[2];
          let az = a[0] * b[1] - a[1] * b[0];
          const len = Math.hypot(ax, ay, az);
          if (len * len > 1e-12) {
            ax /= len;
            ay /= len;
            az /= len;
            sharedCamera = quatNormalize(quatMul(quatAxisAngle(ax, ay, az, angle), sharedCamera));
            spin = [
              spin[0] * (1 - INERTIA_SMOOTHING) + ax * angle * INERTIA_SMOOTHING,
              spin[1] * (1 - INERTIA_SMOOTHING) + ay * angle * INERTIA_SMOOTHING,
              spin[2] * (1 - INERTIA_SMOOTHING) + az * angle * INERTIA_SMOOTHING,
            ];
          }
        }
      } else if (pointers.size === 2) {
        const span = pinchSpan();
        if (pinchDistance > 0) zoomTo(zoom * (span / pinchDistance));
        pinchDistance = span;
      }
      if (reduced) render(0);
    }
    function onPointerUp(e: PointerEvent) {
      pointers.delete(e.pointerId);
      pinchDistance = 0;
      if (pointers.size === 0) interacting = false;
    }
    function onWheel(e: WheelEvent) {
      e.preventDefault();
      zoomTo(zoom * Math.exp(-e.deltaY * 0.0012));
      if (reduced) render(0);
    }
    if (interactive) {
      container.addEventListener('pointerdown', onPointerDown);
      container.addEventListener('pointermove', onPointerMove);
      container.addEventListener('pointerup', onPointerUp);
      container.addEventListener('pointercancel', onPointerUp);
      container.addEventListener('wheel', onWheel, { passive: false });
    }

    let resizeRaf = 0;
    function resize() {
      width = container!.clientWidth;
      height = container!.clientHeight;
      const nextW = Math.round(width * dpr);
      const nextH = Math.round(height * dpr);
      if (canvas!.width === nextW && canvas!.height === nextH) return;
      canvas!.width = nextW;
      canvas!.height = nextH;
      canvas!.style.width = `${width}px`;
      canvas!.style.height = `${height}px`;
      render(0);
    }
    function onResize() {
      if (resizeRaf) cancelAnimationFrame(resizeRaf);
      resizeRaf = requestAnimationFrame(resize);
    }
    const resizeObserver = new ResizeObserver(onResize);
    resizeObserver.observe(container);
    resize();

    /** カメラを進める(Flutter の _onTick。dt 秒ぶん) */
    function step(dt: number) {
      if (over > 0 && performance.now() - lastOverAt > 180) {
        over *= Math.exp(-dt * 7);
        if (over < 1e-3) over = 0;
        reportZoom();
      }
      if (reduced || interacting) return;
      const frames = dt * 30;
      const spinLenSq = spin[0] * spin[0] + spin[1] * spin[1] + spin[2] * spin[2];
      if (spinLenSq > INERTIA_STOP_THRESHOLD_SQ) {
        const angle = Math.sqrt(spinLenSq);
        const q = quatAxisAngle(spin[0] / angle, spin[1] / angle, spin[2] / angle, angle * frames);
        sharedCamera = quatNormalize(quatMul(q, sharedCamera));
        const decay = Math.pow(INERTIA_DECAY, frames);
        spin = [spin[0] * decay, spin[1] * decay, spin[2] * decay];
      } else {
        spin = [0, 0, 0];
        if (autoRotateRef.current) {
          sharedCamera = quatNormalize(quatMul(quatAxisAngle(0, 1, 0, AUTO_SPIN_PER_SECOND * dt), sharedCamera));
        }
      }
    }

    // 毎フレーム使い回す、投影した銀河の星
    let projX = new Float32Array(0);
    let projY = new Float32Array(0);
    let projD = new Float32Array(0);
    let projA = new Float32Array(0);
    let projT = new Uint8Array(0);
    let lastProjCount = 0;

    /** Flutter の _GalaxyPainter.paint と同じ順番・同じ式で描く。 */
    function render(dt: number) {
      step(dt);

      ctx!.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx!.globalAlpha = 1;
      ctx!.globalCompositeOperation = 'source-over';
      ctx!.fillStyle = VOID_COLOR;
      ctx!.fillRect(0, 0, width, height);
      if (!look || width <= 0 || height <= 0) return;

      const cx = width * 0.5;
      const cy = height * 0.52;
      const screenMin = Math.min(width, height);
      // Density Fix: 大きい画面で星がスカスカになるのを防ぐ
      const densityScale = screenMin / 380;
      const scale = screenMin * 0.38 * zoom;
      const z01 = clamp((zoom - FADE_MIN_ZOOM) / (FADE_MAX_ZOOM - FADE_MIN_ZOOM), 0, 1);

      // 回転行列(vector_math の copyRotationInto と同じ)
      const [qx, qy, qz, qw] = sharedCamera;
      const m00 = 1 - 2 * (qy * qy + qz * qz);
      const m10 = 2 * (qx * qy + qw * qz);
      const m20 = 2 * (qx * qz - qw * qy);
      const m01 = 2 * (qx * qy - qw * qz);
      const m11 = 1 - 2 * (qx * qx + qz * qz);
      const m21 = 2 * (qy * qz + qw * qx);
      const m02 = 2 * (qx * qz + qw * qy);
      const m12 = 2 * (qy * qz - qw * qx);
      const m22 = 1 - 2 * (qx * qx + qy * qy);

      // --- 0. 銀河の星を投影(背景の星より先に、位置と覆っている所を求める) ---
      if (projX.length < stars.count) {
        projX = new Float32Array(stars.count);
        projY = new Float32Array(stars.count);
        projD = new Float32Array(stars.count);
        projA = new Float32Array(stars.count);
        projT = new Uint8Array(stars.count);
      }
      const coverage = new GalaxyStarCoverage(width, height);
      const zoomT = clamp((zoom - 0.6) / 2.4, 0, 1);
      const zoomBoost = 0.55 + 0.9 * Math.pow(zoomT, 2.2);
      const baseAlphaFactor = 0.3 + 0.5 * z01;
      const { starScale } = look;
      let projCount = 0;

      for (let i = 0; i < stars.count; i++) {
        const px = stars.x[i];
        const py = stars.y[i];
        const pz = stars.z[i];
        const rotX = m00 * px + m01 * py + m02 * pz;
        const rotY = m10 * px + m11 * py + m12 * pz;
        const rotZ = m20 * px + m21 * py + m22 * pz;

        const z = rotZ + 2.5;
        if (z <= 0.2) continue;
        const x2 = (rotX / (z * FOV)) * scale + cx;
        const y2 = (rotY / (z * FOV)) * scale + cy;
        if (x2 < -20 || x2 > width + 20 || y2 < -20 || y2 > height + 20) continue;

        const sizePx = (stars.size[i] / z) * zoomBoost * densityScale * starScale;
        if (sizePx < 0.2) continue;
        const alpha =
          clamp((stars.bright[i] / Math.pow(z, 0.8)) * baseAlphaFactor * (0.6 + 0.4 * starScale), 0.3, 1) *
          stars.opacity[i];
        if (alpha < 0.01) continue;

        const diameter = sizePx * 2 * 1.2;
        coverage.add(x2, y2, alpha * clamp(diameter / 3, 0.3, 1.5));
        projX[projCount] = x2;
        projY[projCount] = y2;
        projD[projCount] = diameter;
        projA[projCount] = alpha;
        projT[projCount] = stars.type[i];
        projCount++;
      }
      coverage.finish();
      lastProjCount = projCount;

      // --- 1. 背景の星(普通に重ねる) ---
      const avoidR = screenMin * 0.14;
      const avoidRSq = avoidR * avoidR;
      const bgCount = Math.min(look.bgStarCount, bgStars.count);
      for (let i = 0; i < bgCount; i++) {
        const x = bgStars.x01[i] * width;
        const y = bgStars.y01[i] * height;
        const dx = x - cx;
        const dy = y - cy;
        const avoid = clamp((dx * dx + dy * dy) / avoidRSq, 0.55, 1);
        const a = clamp(bgStars.alpha[i] * avoid * coverage.visibilityAt(x, y), 0, 0.5);
        if (a < 0.02) continue;
        const d = bgStars.r[i] * 2.5 * densityScale;
        ctx!.globalAlpha = a;
        ctx!.drawImage(whiteSprite, x - d / 2, y - d / 2, d, d);
      }

      // --- 2. 中心の光(見る角度で楕円に変形) ---
      const tilt = Math.abs(m21);
      const angle = Math.atan2(m11, m01);
      const haze = 1.35 - 0.55 * z01;
      const coreRadius = screenMin * 0.18 * zoom * haze * look.glowScale;
      const go = look.glowOpacity;
      ctx!.globalAlpha = 1;
      ctx!.globalCompositeOperation = 'screen';
      if (coreRadius > 0.5) {
        ctx!.save();
        ctx!.translate(cx, cy);
        ctx!.rotate(angle);
        ctx!.scale(0.35 + 0.65 * tilt, 1);
        const outer = ctx!.createRadialGradient(0, 0, 0, 0, 0, coreRadius);
        outer.addColorStop(0, `rgba(216, 243, 255, ${(0xe6 / 255) * go})`);
        outer.addColorStop(0.3, `rgba(107, 203, 255, ${(0x7a / 255) * go})`);
        outer.addColorStop(0.8, 'rgba(30, 27, 46, 0)');
        outer.addColorStop(1, 'rgba(30, 27, 46, 0)');
        ctx!.fillStyle = outer;
        ctx!.beginPath();
        ctx!.arc(0, 0, coreRadius, 0, Math.PI * 2);
        ctx!.fill();
        ctx!.restore();

        ctx!.save();
        ctx!.translate(cx, cy);
        ctx!.rotate(angle);
        ctx!.scale(0.75 + 0.25 * tilt, 1);
        const innerRadius = coreRadius * 0.55;
        const inner = ctx!.createRadialGradient(0, 0, 0, 0, 0, innerRadius);
        inner.addColorStop(0, `rgba(255, 178, 107, ${(0x66 / 255) * go})`);
        inner.addColorStop(0.5, `rgba(255, 79, 162, ${(0x33 / 255) * go})`);
        inner.addColorStop(1, 'rgba(255, 79, 162, 0)');
        ctx!.fillStyle = inner;
        ctx!.beginPath();
        ctx!.arc(0, 0, innerRadius, 0, Math.PI * 2);
        ctx!.fill();
        ctx!.restore();
      }

      // --- 3. ガス雲 ---
      const zoomFade = Math.log(20 * z01 + 0.8) / 2;
      const sizeFade = 0.35 + 0.65 * z01;
      for (let i = 0; i < nebula.count; i++) {
        const px = nebula.x[i];
        const py = nebula.y[i];
        const pz = nebula.z[i];
        const rotX = m00 * px + m01 * py + m02 * pz;
        const rotY = m10 * px + m11 * py + m12 * pz;
        const rotZ = m20 * px + m21 * py + m22 * pz;
        const z = rotZ + 2.5;
        if (z <= 0.2) continue;
        const x2 = (rotX / (z * FOV)) * scale + cx;
        const y2 = (rotY / (z * FOV)) * scale + cy;
        if (x2 < -150 || x2 > width + 150 || y2 < -150 || y2 > height + 150) continue;

        const rPx = (nebula.radius[i] / z) * 2.4 * sizeFade * densityScale;
        const a = clamp(nebula.alpha[i] * zoomFade, 0, 1) * 0.7;
        if (a < 0.01) continue;
        ctx!.globalAlpha = a;
        ctx!.drawImage(nebulaSprites[nebula.color[i]], x2 - rPx, y2 - rPx, rPx * 2, rPx * 2);
      }

      // --- 4. 銀河の星 ---
      for (let k = 0; k < projCount; k++) {
        const d = projD[k];
        ctx!.globalAlpha = projA[k];
        ctx!.drawImage(starSprites[projT[k]], projX[k] - d / 2, projY[k] - d / 2, d, d);
      }

      ctx!.globalAlpha = 1;
      ctx!.globalCompositeOperation = 'source-over';
    }

    let rafId = 0;
    let lastTime = performance.now();
    let accumulator = 0;

    // Flutter と同じく 30fps で描く
    function frame(now: number) {
      rafId = requestAnimationFrame(frame);
      const dt = Math.min(0.1, (now - lastTime) / 1000);
      lastTime = now;
      accumulator += dt;
      if (accumulator < 1 / 30 - 0.002) return;
      const elapsed = accumulator;
      accumulator = 0;
      render(elapsed);
    }

    if (reduced) {
      render(0);
    } else {
      rafId = requestAnimationFrame(frame);
    }

    function onVisibilityChange() {
      if (reduced) return;
      if (document.hidden) {
        cancelAnimationFrame(rafId);
      } else {
        lastTime = performance.now();
        accumulator = 0;
        rafId = requestAnimationFrame(frame);
      }
    }
    document.addEventListener('visibilitychange', onVisibilityChange);

    if (warpBridgeRef) {
      warpBridgeRef.current = {
        snapshot: () => {
          const out: WarpPoint[] = [];
          const cols = STAR_PALETTE.map((h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)] as [number, number, number]);
          for (let k = 0; k < lastProjCount; k++) {
            out.push({ x: projX[k], y: projY[k], col: cols[projT[k]] ?? cols[0], a: projA[k], s: Math.max(0.4, Math.min(1.6, projD[k] * 0.3)) });
          }
          return out;
        },
        settleAfterReturn: () => {
          over = 0;
          if (look) zoom = look.maxZoom * 0.82;
          reportZoom();
          render(0);
        },
      };
    }

    let lastRadius: number | null = null;
    let firstUpdate = true;
    updateGrowthRef.current = (earned, userSeed) => {
      // 最初から星の数が分かっている(画面を行き来したとき)は、ふわっと出さずにすぐ出す。
      // Home ⇄ 銀河ページの View Transitions は、切り替え直後の絵を撮ってつなぐため。
      if (firstUpdate && earned !== null) {
        canvas.style.transition = 'none';
        canvas.style.opacity = '1';
        void canvas.offsetWidth;
        canvas.style.transition = reduced ? 'none' : 'opacity 600ms ease';
      }
      firstUpdate = false;
      if (earned === null) {
        look = null;
        canvas.style.opacity = '0';
      } else {
        look = lookFor(earned, userSeed);
        stars = buildStars(look.config);
        nebula = buildNebula(userSeed, look.config.nebulaCount, look.config.radius * 0.7);
        // 育った銀河の大きさに合わせた既定の画角にする(大きさが変わったときだけ。Flutter の Home と同じ)
        if (lastRadius !== look.config.radius) {
          zoom = look.defaultZoom;
          lastRadius = look.config.radius;
        }
        zoom = clamp(zoom, look.minZoom, look.maxZoom);
        canvas.style.opacity = '1';
      }
      render(0);
    };

    return () => {
      updateGrowthRef.current = null;
      if (warpBridgeRef) warpBridgeRef.current = null;
      cancelAnimationFrame(rafId);
      cancelAnimationFrame(resizeRaf);
      resizeObserver.disconnect();
      document.removeEventListener('visibilitychange', onVisibilityChange);
      container!.removeEventListener('pointerdown', onPointerDown);
      container!.removeEventListener('pointermove', onPointerMove);
      container!.removeEventListener('pointerup', onPointerUp);
      container!.removeEventListener('pointercancel', onPointerUp);
      container!.removeEventListener('wheel', onWheel);
    };
  }, [interactive]);

  useEffect(() => {
    updateGrowthRef.current?.(earnedStars, seed);
  }, [earnedStars, seed, interactive]);

  return (
    <div ref={containerRef} className={`galaxy-view ${className ?? ''}`} aria-hidden="true">
      <canvas ref={canvasRef} />
      <div className="galaxy-view-vignette" />
    </div>
  );
};
