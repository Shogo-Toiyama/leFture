import React from 'react';
import { createRoot } from 'react-dom/client';
import { act } from 'react';
import { ChatStarBurst } from '../../../webapp/src/components/chat/ChatStarBurst';
import { GalaxyView } from '../../../webapp/src/components/GalaxyView';
import { useChatConversation } from '../../../webapp/src/hooks/useChatConversation';
import { useGalaxyStarCount } from '../../../webapp/src/hooks/useGalaxyStarCount';
import { galaxyDrawnStarsForEarned, galaxySeedForUser } from '../../../webapp/src/lib/galaxyGrowth';
import { notifyGalaxyStarsChanged } from '../../../webapp/src/lib/galaxyStars';
import { GalaxyView as LegacyGalaxyView } from './patched/LegacyGalaxyView';
import { streams, messages, requests } from './fixtures';

globalThis.IS_REACT_ACT_ENVIRONMENT = true;
const root = createRoot(document.querySelector('main')!);
const results: Record<string, unknown> = {};
const frames = new Map<number, FrameRequestCallback>();
let rafId = 0;
window.requestAnimationFrame = (fn) => (frames.set(++rafId, fn), rafId);
window.cancelAnimationFrame = (id) => { frames.delete(id); };
const frame = (time: number) => {
  const callbacks = [...frames.values()];
  frames.clear();
  for (const callback of callbacks) callback(time);
};
let chat: ReturnType<typeof useChatConversation>;
let notified = 0;
function Chat({ id, paper = false }: { id: string; paper?: boolean }) {
  chat = useChatConversation(id, { onStarsBorn: () => { notified++; } });
  return <section className={paper ? 'is-paper' : ''}>
    <div className="chat-input-row"><ChatStarBurst burst={chat.starBurst} /></div>
  </section>;
}
let count: number | null;
function Home({ user }: { user: string }) {
  count = useGalaxyStarCount(user);
  return <GalaxyView earnedStars={count} seed={galaxySeedForUser(user)} />;
}
function checksum(canvas: HTMLCanvasElement) {
  let sum = 0;
  for (const byte of canvas.getContext('2d')!.getImageData(0, 0, canvas.width, canvas.height).data) {
    sum = (Math.imul(sum, 31) + byte) | 0;
  }
  return sum;
}
function meta(thread_id: string, n: number) {
  return { type: 'meta', thread_id, user_message_id: 'u' + n, assistant_message_id: 'a' + n };
}
const done = { type: 'done', status: 'complete' };
const stars = { type: 'stars', count: 3, stars: [] };

async function run() {
  await act(async () => { root.render(<Chat id="first" />); });
  await act(async () => { void chat.send('first'); });
  await act(async () => { streams[0].emit(meta('first', 1)); streams[0].emit(done); });
  results.readyAtDone = !chat.sending;

  await act(async () => { void chat.send('second'); });
  await act(async () => { streams[1].emit(meta('first', 2)); streams[0].emit(stars); streams[0].emit(stars); streams[0].close(); });
  results.duplicateNotificationIgnored = notified === 1;
  results.sendingAfterFirstClosed = chat.sending;
  results.firstMessageCount = chat.messages.find((m) => m.id === 'a1')?.galaxy_stars?.count;
  const canvas = document.querySelector('canvas')!;
  results.burstCanvas = [canvas.width, canvas.height, canvas.hidden];
  try {
    frame(performance.now() + 200);
    results.burstHasPixels = canvas.getContext('2d')!.getImageData(0, 0, canvas.width, canvas.height).data.some((x) => x > 0);
  } catch (error) {
    results.burstDrawError = String(error);
  }

  await act(async () => { streams[1].emit(done); });
  await act(async () => { root.render(<Chat id="other" />); });
  await act(async () => { streams[1].emit(stars); streams[1].close(); });
  results.switchedStreamAborted = streams[1].signal.aborted;
  results.noOldBurstAfterSwitch = chat.starBurst === null;

  messages.set('first', [{ id: 'a2', role: 'assistant', status: 'complete', galaxy_stars: { count: 3, stars: [] } }]);
  await act(async () => { root.render(<Chat id="first" />); });
  results.savedCountAfterReturn = chat.messages[0]?.galaxy_stars?.count;

  await act(async () => { root.render(<Chat id="first" paper />); });
  await act(async () => { void chat.send('paper'); });
  await act(async () => { streams[2].emit(meta('first', 3)); streams[2].emit(done); streams[2].emit(stars); streams[2].close(); });
  frame(performance.now() + 200);
  results.paperBurstHasPixels = canvas.getContext('2d')!.getImageData(0, 0, canvas.width, canvas.height).data.some((x) => x > 0);
  frame(performance.now() + 3000);
  results.burstHiddenAfterEnd = canvas.hidden;

  const timing = performance.now.bind(performance);
  const base = timing();
  performance.now = () => base;
  await act(async () => { root.render(<LegacyGalaxyView />); });
  for (let i = 1; i <= 110; i++) frame(base + i * 34);
  const legacyCanvas = document.querySelector('canvas')!;
  const legacyPixels = checksum(legacyCanvas);
  const legacyData = legacyCanvas.getContext('2d')!.getImageData(0, 0, legacyCanvas.width, legacyCanvas.height).data;
  await act(async () => { root.render(<GalaxyView />); });
  const galaxy = document.querySelector('canvas')!;
  for (let i = 1; i <= 110; i++) frame(base + i * 34);
  performance.now = timing;
  // 集めた星の数が分からないあいだは、規定の銀河を出さない(背景の星だけ)。明るい画素の数が、旧版よりずっと少ない。
  const bright = (data: Uint8ClampedArray) => {
    let n = 0;
    for (let i = 0; i < data.length; i += 4) if (data[i] + data[i + 1] + data[i + 2] > 300) n++;
    return n;
  };
  results.legacyBrightPixels = bright(legacyData);
  results.unknownBrightPixels = bright(galaxy.getContext('2d')!.getImageData(0, 0, galaxy.width, galaxy.height).data);
  results.unknownCountDrawsNoGalaxy = (results.unknownBrightPixels as number) < (results.legacyBrightPixels as number) * 0.2;
  results.legacyChecksum = legacyPixels;
  window.galaxySnapshots = { legacy: galaxy.toDataURL() };
  const seed = galaxySeedForUser('synthetic-user');
  const visuals: Record<number, number> = {};
  for (const [index, [earned, name]] of [[1, 'first'], [540, 'medium'], [18000, 'huge']].entries()) {
    await act(async () => { root.render(<GalaxyView earnedStars={earned} seed={seed} />); });
    frame(base + (111 + index) * 34);
    visuals[earned] = checksum(galaxy);
    window.galaxySnapshots[name] = galaxy.toDataURL();
  }
  results.galaxyChecksums = visuals;
  results.distinctGrowthFrames = new Set([results.legacyChecksum, ...Object.values(visuals)]).size === 4;
  results.drawCounts = [0, 1, 540, 18000].map(galaxyDrawnStarsForEarned);
  results.seed = seed;
  const perf: Record<number, number> = {};
  let sequence = 120;
  for (const earned of [0, 540, 18000]) {
    await act(async () => { root.render(<GalaxyView earnedStars={earned} seed={seed} />); });
    for (let i = 0; i < 4; i++) frame(base + sequence++ * 34);
    const elapsed: number[] = [];
    for (let i = 0; i < 20; i++) {
      const start = performance.now();
      frame(base + sequence++ * 34);
      galaxy.getContext('2d')!.getImageData(0, 0, 1, 1);
      elapsed.push(performance.now() - start);
    }
    elapsed.sort((a, b) => a - b);
    perf[earned] = Math.round(elapsed[18] * 100) / 100;
  }
  results.canvasFrameP95Ms = perf;

  const respondAll = (batch: typeof requests, value: number) => {
    for (const request of batch) request.respond(request.name === 'get_my_galaxy_star_counts' ? value : 1);
  };
  await act(async () => { root.render(<Home user="user-one" />); });
  results.unknownBeforeCount = count === null;
  results.firstUseFetchesOnce = requests.length === 2;
  await act(async () => { respondAll(requests.splice(0), 10); });
  results.initialCount = count;
  // 画面を作り直しても(ページを行き来しても)取り直さない
  await act(async () => { root.render(<main />); });
  await act(async () => { root.render(<Home user="user-one" />); });
  results.noRefetchOnRemount = requests.length === 0 && count === 10;
  // チャットで星が生まれたら取り直す。先に返った新しい結果が、あとから返る古い結果で上書きされない
  notifyGalaxyStarsChanged();
  notifyGalaxyStarsChanged();
  const older = requests.splice(0, 2);
  const newer = requests.splice(0, 2);
  await act(async () => { respondAll(newer, 14); respondAll(older, 12); });
  results.staleRequestIgnored = count === 14;
  // 取れなかったときは、前の値のまま
  notifyGalaxyStarsChanged();
  await act(async () => { for (const request of requests.splice(0)) request.respond(null); });
  results.failedRefreshKeptCount = count === 14;
  // 別のアカウントでは、前の人の値を出さず、取り直す
  await act(async () => { root.render(<Home user="user-two" />); });
  results.unknownAtAccountSwitch = count === null;
  await act(async () => { respondAll(requests.splice(0), 6); });
  results.secondAccountCount = count;

  const expected = {
    readyAtDone: true, duplicateNotificationIgnored: true, sendingAfterFirstClosed: true,
    firstMessageCount: 3, burstCanvas: [328, 290, false], burstHasPixels: true,
    switchedStreamAborted: true, noOldBurstAfterSwitch: true, savedCountAfterReturn: 3,
    paperBurstHasPixels: true, burstHiddenAfterEnd: true, unknownCountDrawsNoGalaxy: true,
    distinctGrowthFrames: true, drawCounts: [0, 154, 4500, 29500], seed: 236837340,
    unknownBeforeCount: true, firstUseFetchesOnce: true, initialCount: 10, noRefetchOnRemount: true,
    staleRequestIgnored: true, failedRefreshKeptCount: true, unknownAtAccountSwitch: true, secondAccountCount: 6,
  };
  for (const [check, value] of Object.entries(expected)) {
    if (JSON.stringify(results[check]) !== JSON.stringify(value)) throw new Error('Failed: ' + check);
  }
}
run().catch((e) => { results.error = String(e); }).finally(() => {
  document.querySelector('pre')!.textContent = JSON.stringify(results);
});
