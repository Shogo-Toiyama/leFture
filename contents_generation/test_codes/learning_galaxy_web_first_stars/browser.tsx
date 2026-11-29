import React, { act } from 'react';
import { createRoot } from 'react-dom/client';
import { GalaxyView } from '../../../webapp/src/components/GalaxyView';
import { useGalaxyStarCount } from '../../../webapp/src/hooks/useGalaxyStarCount';
import { galaxyLookForEarnedStars, galaxySeedForUser } from '../../../webapp/src/lib/galaxyGrowth';
import { notifyGalaxyStarsChanged } from '../../../webapp/src/lib/galaxyStars';
import { requests } from '../learning_galaxy_web_smoke/fixtures';

globalThis.IS_REACT_ACT_ENVIRONMENT = true;
const root = createRoot(document.querySelector('main')!);
const results: Record<string, unknown> = {};
const realMatchMedia = window.matchMedia.bind(window);
window.matchMedia = (query) => query === '(prefers-reduced-motion: reduce)'
  ? { matches: true } as MediaQueryList
  : realMatchMedia(query);

const userId = 'synthetic-user';
let observed: number | null;
function Home() {
  observed = useGalaxyStarCount(userId);
  return <GalaxyView earnedStars={observed} seed={galaxySeedForUser(userId)} />;
}

function assert(condition: boolean, label: string) {
  if (!condition) throw new Error(label);
}

async function run() {
  await act(async () => { root.render(<Home />); });
  const canvas = document.querySelector('canvas')!;
  const ctx = canvas.getContext('2d')!;
  const readCenter = () => [...ctx.getImageData(canvas.width * .5, canvas.height * .4, 1, 1).data].slice(0, 3);
  const readEdge = () => [...ctx.getImageData(canvas.width * .88, canvas.height * .4, 1, 1).data].slice(0, 3);
  const fallback = readCenter();
  assert(observed === null, 'loading uses the unconfirmed fallback');

  const captured: { warm: boolean; x: number; y: number; distance: number; diameter: number }[] = [];
  let background = 0;
  let drewHalo = false;
  const fillRect = ctx.fillRect.bind(ctx);
  ctx.fillRect = (...args) => {
    captured.length = 0;
    drewHalo = false;
    fillRect(...args);
  };
  const gradient = ctx.createRadialGradient.bind(ctx);
  ctx.createRadialGradient = (...args) => {
    if (!drewHalo) {
      background = captured.length;
      drewHalo = true;
    }
    return gradient(...args);
  };
  const colors = new WeakMap<HTMLCanvasElement, boolean>();
  const draw = ctx.drawImage.bind(ctx);
  ctx.drawImage = ((source: CanvasImageSource, x: number, y: number, w: number, h: number) => {
    if (source instanceof HTMLCanvasElement && source.width === 40 && ctx.globalCompositeOperation === 'lighter') {
      if (!colors.has(source)) {
        const color = source.getContext('2d')!.getImageData(20, 20, 1, 1).data;
        colors.set(source, color[0] === 255 && color[1] === 224 && color[2] === 164);
      }
      captured.push({
        warm: colors.get(source)!,
        x: Math.round(x + w / 2),
        y: Math.round(y + h / 2),
        distance: Math.hypot(x + w / 2 - canvas.clientWidth / 2, y + h / 2 - canvas.clientHeight * .4),
        diameter: w,
      });
    }
    draw(source, x, y, w, h);
  }) as typeof ctx.drawImage;

  const snapshots: Record<string, string> = {};
  const views: Record<number, { count: number; galaxySprites: number; warmSprites: number; center: number[] }> = {};
  let emptyFrame: ImageData | undefined;
  for (const earned of [0, 1, 3, 10, 11, 140, 540, 18000]) {
    captured.length = 0;
    if (earned !== 0) notifyGalaxyStarsChanged();
    await act(async () => { requests.at(-1)!.respond(earned); });
    assert(observed === earned, `observed count ${earned}`);
    const center = readCenter();
    const warm = captured.filter((sprite) => sprite.warm);
    if (earned === 0) {
      assert(center[2] > readEdge()[2] + 30, 'zero has a center glow');
      assert(center.join() !== fallback.join(), 'verified zero is different from the fallback');
      emptyFrame = ctx.getImageData(0, 0, canvas.width, canvas.height);
    }
    if (earned <= 10) {
      assert(warm.length === earned && captured.length - background === earned, `actual early sprites ${earned}`);
    }
    if (earned === 1) {
      const { x, y } = warm[0];
      const red = ctx.getImageData(x, y, 1, 1).data[0];
      assert(red > emptyFrame!.data[(y * canvas.width + x) * 4] + 60, 'the first star remains visible against the glow');
    }
    if (earned === 11) {
      const bulge = captured.at(-12)!;
      assert(!bulge.warm && warm.length === 10 && captured.length - background === 12, 'bulge and starter stars at 11');
      const ratio = warm[0].diameter / bulge.diameter;
      assert(ratio > 1.08 && ratio < 1.2, 'similar sprite sizes with a slight increase');
      const round = (n: number) => Math.round(n * 10) / 10;
      results.atEleven = {
        bulgeDiameter: round(bulge.diameter),
        firstDiameter: round(warm[0].diameter),
        ratio: Math.round(ratio * 100) / 100,
        meanDistance: round(warm.reduce((sum, sprite) => sum + sprite.distance, 0) / warm.length),
      };
    }
    const count = galaxyLookForEarnedStars(earned).totalStars;
    views[earned] = { count, galaxySprites: captured.length - background, warmSprites: warm.length, center };
    const name = ({0: 'legacy', 1: 'first', 540: 'medium', 18000: 'huge'} as Record<number, string>)[earned];
    if (name) snapshots[name] = canvas.toDataURL();
  }
  (window as Window & { galaxySnapshots?: Record<string, string> }).galaxySnapshots = snapshots;
  const transition = [10, 11, 20, 40, 80, 139, 140].map((n) => galaxyLookForEarnedStars(n).totalStars);
  assert(transition.join() === '10,12,140,604,1430,2174,2182', 'matches HTML and Flutter growth');
  assert(galaxyLookForEarnedStars(540).totalStars === 4500, 'mature growth');
  canvas.parentElement!.style.width = '390px';
  for (let attempt = 0; attempt < 20 && canvas.clientWidth !== 390; attempt++) {
    await new Promise((resolve) => requestAnimationFrame(resolve));
  }
  assert(canvas.clientWidth === 390, `mobile width applied (actual ${canvas.clientWidth})`);
  const mobile: number[] = [];
  for (const earned of [0, 1, 10]) {
    notifyGalaxyStarsChanged();
    await act(async () => { requests.at(-1)!.respond(earned); });
    assert(captured.length - background === earned, `mobile star count ${earned}`);
    mobile.push(captured.filter((sprite) => sprite.warm).length);
  }
  results.views = views;
  results.mobile = mobile;
  results.transition = transition;
}
run().catch((error) => { results.error = String(error); }).finally(() => {
  document.querySelector('pre')!.textContent = JSON.stringify(results);
});
