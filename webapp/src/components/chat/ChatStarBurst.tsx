import { useEffect, useRef } from 'react';

/**
 * Learning Galaxy: チャットで星が生まれたときの「星の誕生エフェクト」。入力欄(.chat-input-row)の中に置く。
 * アプリ(user_interface/lib/presentation/widgets/ai_chat/chat_star_burst_effect.dart)と同じ動き。
 * 試作: contents_generation/test_codes/learning_galaxy/experiments/2026-11-29_star_birth_effect/index.html
 *
 * - 入力欄の枠を光が一周し、枠の内側がふわっと灯る(紙は濃い金の太い光)
 * - 送信ボタンがふわっと光る
 * - 送信ボタンのあたりから、生まれた星の数だけ光の粒が少しずつずれて弾け、真上から左へ60°の扇に飛んで消える
 *   (飛ぶ距離は粒ごとにばらばら)。紙(明るい地)は粒の下に暖かい影を敷いてから光を足す
 * 振動は付けない。「動きを減らす」設定では、粒は動かさずその場で灯って消える。
 */

/** 粒が飛び出せるように、入力欄の上と左右に描く余白(px。CSSの .chat-star-burst と同じ値)。 */
const OVERFLOW_TOP = 240;
const OVERFLOW_SIDE = 14;
/** 入力欄の角丸(.chat-input-row の border-radius)。 */
const RADIUS = 18;
/** 入力欄の右下からの送信ボタンの中心(余白6 + 枠1 + ボタン34の半分)。 */
const SEND_FROM_RIGHT = 24;
const SEND_FROM_BOTTOM = 24;
const DURATION_MS = 2300;
const GLOW_MS = 900;
const SEND_MS = 1100;

interface Dust {
  angle: number;
  radius: number;
  size: number;
}

interface Spark {
  angle: number;
  distance: number;
  bornMs: number;
  lifeMs: number;
  size: number;
  twinkle: number;
  dust: Dust[];
}

interface Palette {
  core: string;
  halo: [number, number, number];
  shade: [number, number, number] | null;
  flare: string;
  sweep: [number, string][];
  sweepWidth: number;
  bloom: [number, number, number];
  sendGlow: [number, number, number];
  sendLit: [number, number, number];
}

const UNIVERSE: Palette = {
  core: '#fff8e6',
  halo: [255, 196, 64],
  shade: null,
  flare: '#fff8e6',
  sweep: [
    [0, 'rgba(255,179,0,0)'],
    [0.69, 'rgba(255,179,0,0)'],
    [0.83, 'rgba(255,196,64,0.4)'],
    [0.92, 'rgba(255,179,0,1)'],
    [0.978, 'rgba(255,255,255,1)'],
    [1, 'rgba(255,255,255,0)'],
  ],
  sweepWidth: 1.5,
  bloom: [255, 196, 64],
  sendGlow: [255, 179, 0],
  sendLit: [255, 212, 92],
};

const PAPER: Palette = {
  core: '#fffaf0',
  halo: [250, 166, 10],
  shade: [90, 52, 8],
  flare: '#ffe9a0',
  sweep: [
    [0, 'rgba(232,148,0,0)'],
    [0.625, 'rgba(232,148,0,0)'],
    [0.79, 'rgba(232,148,0,0.5)'],
    [0.894, 'rgba(224,138,0,1)'],
    [0.95, 'rgba(245,168,0,1)'],
    [0.983, 'rgba(255,194,26,1)'],
    [1, 'rgba(255,194,26,0)'],
  ],
  sweepWidth: 3.5,
  bloom: [232, 148, 0],
  sendGlow: [245, 158, 11],
  sendLit: [255, 194, 51],
};

const rgba = ([r, g, b]: [number, number, number], a: number) => `rgba(${r},${g},${b},${Math.max(0, Math.min(1, a))})`;
const easeOutCubic = (t: number) => 1 - Math.pow(1 - Math.min(Math.max(t, 0), 1), 3);
const easeInOutCubic = (t: number) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);

function makeSparks(count: number, reduce: boolean): Spark[] {
  const n = Math.max(1, Math.min(count, 12));
  const from = -150;
  const to = -90; // 真上(-90°)から左へ60°(-150°)
  return Array.from({ length: n }, (_, i) => ({
    angle: (((n === 1 ? -120 : from + ((to - from) * i) / (n - 1)) + (Math.random() - 0.5) * 6) * Math.PI) / 180,
    distance: reduce ? 0 : 70 + Math.random() * 150,
    bornMs: 40 + i * 75 + Math.random() * 45,
    lifeMs: reduce ? 900 : 1250 + Math.random() * 300,
    size: 2.8 + Math.random() * 1.2,
    twinkle: Math.random() * Math.PI * 2,
    dust: Array.from({ length: 4 }, () => ({
      angle: Math.random() * Math.PI * 2,
      radius: 4 + Math.random() * 7,
      size: 0.7 + Math.random() * 0.8,
    })),
  }));
}

function roundRectPath(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.arcTo(x + w, y, x + w, y + h, r);
  ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r);
  ctx.arcTo(x, y, x + w, y, r);
  ctx.closePath();
}

function draw(ctx: CanvasRenderingContext2D, w: number, h: number, ms: number, sparks: Spark[], pal: Palette) {
  ctx.clearRect(0, 0, w, h);
  const bx = OVERFLOW_SIDE;
  const by = OVERFLOW_TOP;
  const bw = w - OVERFLOW_SIDE * 2;
  const bh = h - OVERFLOW_TOP;
  const sendX = bx + bw - SEND_FROM_RIGHT;
  const sendY = by + bh - SEND_FROM_BOTTOM;

  // 枠を一周する光と、内側の灯り
  if (ms <= GLOW_MS) {
    const k = ms / GLOW_MS;
    const opacity = k < 0.12 ? k / 0.12 : k > 0.8 ? (1 - k) / 0.2 : 1;
    const bloom = Math.sin((Math.min(k / 0.3, 1) * Math.PI) / 2) * (1 - k);
    ctx.save();
    roundRectPath(ctx, bx, by, bw, bh, RADIUS);
    ctx.clip();
    const g = ctx.createRadialGradient(bx + bw / 2, by, 0, bx + bw / 2, by, Math.max(bw, bh) * 0.9);
    g.addColorStop(0, rgba(pal.bloom, 0.26 * bloom));
    g.addColorStop(0.62, rgba(pal.bloom, 0));
    ctx.fillStyle = g;
    ctx.fillRect(bx, by, bw, bh);
    ctx.restore();

    if ('createConicGradient' in ctx) {
      const start = ((-40 + 360 * easeInOutCubic(k)) * Math.PI) / 180;
      const cg = ctx.createConicGradient(start, bx + bw / 2, by + bh / 2);
      for (const [stop, color] of pal.sweep) cg.addColorStop(stop, color);
      ctx.save();
      ctx.globalAlpha = opacity;
      roundRectPath(ctx, bx, by, bw, bh, RADIUS);
      if (pal.shade) {
        // 紙: 濃い金の光の周りに、ごく弱い金の縁
        ctx.filter = 'blur(2px)';
        ctx.lineWidth = 5;
        ctx.strokeStyle = cg;
        ctx.stroke();
        ctx.filter = 'none';
      }
      ctx.lineWidth = pal.sweepWidth;
      ctx.strokeStyle = cg;
      ctx.stroke();
      ctx.restore();
    }
  }

  // 送信ボタンがふわっと光る
  if (ms <= SEND_MS) {
    const k = ms / SEND_MS;
    const peak = k < 0.16 ? k / 0.16 : k < 0.45 ? 1 - ((k - 0.16) / 0.29) * 0.35 : 0.65 * (1 - (k - 0.45) / 0.55);
    const r = 17 * (1 + 0.14 * peak);
    const g = ctx.createRadialGradient(sendX, sendY, 0, sendX, sendY, r + 22);
    g.addColorStop(0.35, rgba(pal.sendGlow, 0.85 * peak));
    g.addColorStop(1, rgba(pal.sendGlow, 0));
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(sendX, sendY, r + 22, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = rgba(pal.sendLit, 0.5 * peak);
    ctx.beginPath();
    ctx.arc(sendX, sendY, r, 0, Math.PI * 2);
    ctx.fill();
  }

  // 光の粒
  for (const s of sparks) {
    const k = (ms - s.bornMs) / s.lifeMs;
    if (k < 0 || k >= 1) continue;
    const e = easeOutCubic(Math.min(k / 0.55, 1));
    const x = sendX + Math.cos(s.angle) * s.distance * e;
    const y = sendY + Math.sin(s.angle) * s.distance * e - 10 * k;
    const fadeIn = Math.min(k / 0.06, 1);
    const fadeOut = 1 - Math.max(0, (k - 0.5) / 0.5);
    const tw = 0.8 + 0.2 * Math.sin(s.twinkle + ms / 65);
    const a = Math.max(0, Math.min(1, fadeIn * fadeOut * tw));
    const pop = k < 0.12 ? 1 + (1 - k / 0.12) * 0.6 : 1;
    const r = s.size * pop * (0.8 + 0.45 * (1 - k));

    ctx.globalCompositeOperation = 'source-over';
    if (pal.shade) {
      // 暖かい影を敷いて、その上に光を足す(影があるので光が際立つ)
      const sh = ctx.createRadialGradient(x, y, 0, x, y, r * 11);
      sh.addColorStop(0, rgba(pal.shade, 0.34 * a));
      sh.addColorStop(0.5, rgba(pal.shade, 0.14 * a));
      sh.addColorStop(1, rgba(pal.shade, 0));
      ctx.fillStyle = sh;
      ctx.beginPath();
      ctx.arc(x, y, r * 11, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.globalCompositeOperation = 'lighter';
    const halo = ctx.createRadialGradient(x, y, 0, x, y, r * 7);
    halo.addColorStop(0, rgba(pal.halo, (pal.shade ? 1 : 0.6) * a));
    halo.addColorStop(0.3, rgba(pal.halo, (pal.shade ? 0.6 : 0.2) * a));
    halo.addColorStop(1, rgba(pal.halo, 0));
    ctx.fillStyle = halo;
    ctx.beginPath();
    ctx.arc(x, y, r * 7, 0, Math.PI * 2);
    ctx.fill();

    ctx.globalCompositeOperation = 'source-over';
    ctx.globalAlpha = a;
    ctx.fillStyle = pal.core;
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fill();

    // 十字のきらめき
    ctx.globalCompositeOperation = 'lighter';
    const flare = r * (3.4 + 1.6 * Math.sin(s.twinkle + ms / 85)) * a;
    ctx.globalAlpha = (pal.shade ? 0.95 : 0.55) * a;
    ctx.strokeStyle = pal.flare;
    ctx.lineWidth = pal.shade ? 1.3 : 0.8;
    ctx.beginPath();
    ctx.moveTo(x - flare, y);
    ctx.lineTo(x + flare, y);
    ctx.moveTo(x, y - flare);
    ctx.lineTo(x, y + flare);
    ctx.stroke();

    // まわりの星屑
    for (const d of s.dust) {
      ctx.globalAlpha = 0.7 * a * (1 - k);
      ctx.fillStyle = rgba(pal.halo, 1);
      ctx.beginPath();
      ctx.arc(
        x + Math.cos(d.angle + k * 2) * d.radius * (0.5 + k),
        y + Math.sin(d.angle + k * 2) * d.radius * (0.5 + k) + k * 5,
        d.size,
        0,
        Math.PI * 2
      );
      ctx.fill();
    }
    ctx.globalAlpha = 1;
    ctx.globalCompositeOperation = 'source-over';
  }
}

export type StarBurst = { seq: number; count: number };

export function ChatStarBurst({ burst }: { burst: StarBurst | null }) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const rafRef = useRef(0);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!burst || !canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const pal = canvas.closest('.is-paper') ? PAPER : UNIVERSE;
    canvas.hidden = false;
    const rect = canvas.getBoundingClientRect();
    if (rect.width === 0 || rect.height === 0) {
      canvas.hidden = true;
      return;
    }
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.round(rect.width * dpr);
    canvas.height = Math.round(rect.height * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    const sparks = makeSparks(burst.count, reduce);
    const started = performance.now();
    const tick = (now: number) => {
      const ms = now - started;
      if (ms >= DURATION_MS) {
        ctx.clearRect(0, 0, rect.width, rect.height);
        canvas.hidden = true;
        rafRef.current = 0;
        return;
      }
      draw(ctx, rect.width, rect.height, ms, sparks, pal);
      rafRef.current = requestAnimationFrame(tick);
    };
    cancelAnimationFrame(rafRef.current);
    rafRef.current = requestAnimationFrame(tick);
    return () => {
      cancelAnimationFrame(rafRef.current);
      rafRef.current = 0;
      canvas.hidden = true;
    };
  }, [burst]);

  return <canvas ref={canvasRef} className="chat-star-burst" aria-hidden="true" hidden />;
}
