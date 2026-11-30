// Home の銀河 → 銀河ページ → 戻る の View Transitions を Chrome(ヘッドレス)で動かし、途中の絵と動いているアニメーションを記録する。
// 通信・ログインは偽物(../learning_galaxy_web_page/fixtures.ts)。利用料 0。
// 使い方: node build.mjs && SHOT_DIR=<出力先> node run.mjs  (W, H で画面の大きさ)
import { spawn } from 'node:child_process';
import { mkdtemp, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const dir = dirname(fileURLToPath(import.meta.url));
const outDir = process.env.SHOT_DIR ?? resolve(dir, 'patched');
const W = Number(process.env.W ?? 1280);
const H = Number(process.env.H ?? 800);
const chrome = process.env.CHROME_BIN ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const profile = await mkdtemp(join(tmpdir(), 'lefture-chrome-'));
const browser = spawn(chrome, ['--headless', '--no-first-run', '--remote-debugging-pipe', `--user-data-dir=${profile}`],
  { stdio: ['ignore', 'ignore', 'ignore', 'pipe', 'pipe'] });
const replies = new Map(); let id = 0; let buffer = '';
browser.stdio[4].setEncoding('utf8');
browser.stdio[4].on('data', (chunk) => {
  buffer += chunk; let end;
  while ((end = buffer.indexOf('\0')) !== -1) {
    const reply = JSON.parse(buffer.slice(0, end)); buffer = buffer.slice(end + 1);
    const p = replies.get(reply.id); if (!p) continue; replies.delete(reply.id);
    reply.error ? p.reject(new Error(reply.error.message)) : p.resolve(reply.result);
  }
});
const call = (method, params = {}, sessionId) => new Promise((res, rej) => {
  const m = ++id; replies.set(m, { resolve: res, reject: rej });
  browser.stdio[3].write(JSON.stringify({ id: m, method, params, sessionId }) + '\0');
});
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const timer = setTimeout(() => browser.kill(), 90000);
const results = { size: `${W}x${H}` };
try {
  const { targetId } = await call('Target.createTarget', { url: 'about:blank' });
  const { sessionId } = await call('Target.attachToTarget', { targetId, flatten: true });
  const ev = async (expression) => (await call('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true }, sessionId)).result.value;
  const shot = async (name) => {
    const { data } = await call('Page.captureScreenshot', { format: 'png' }, sessionId);
    await writeFile(join(outDir, `${name}.png`), Buffer.from(data, 'base64'));
  };
  await call('Runtime.enable', {}, sessionId);
  await call('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: W < 600 }, sessionId);
  await call('Page.navigate', { url: pathToFileURL(resolve(dir, 'patched/index.html')).href + '?stars=274&lang=ja' }, sessionId);
  await sleep(1500);
  results.hasStartViewTransition = await ev('typeof document.startViewTransition');
  results.homeGalaxyShown = await ev('document.querySelector(".home-hero .galaxy-view canvas")?.style.opacity');
  await shot(`${W}_0_home`);

  // 遷移中に動いているアニメーション(疑似要素の名前)を記録するフックを入れてからクリック
  const watch = `window.__anims = []; const t0 = performance.now(); (function poll(){ const names = document.documentElement.getAnimations({ subtree: true }).map(a => a.effect?.pseudoElement).filter(Boolean); if (names.length) window.__anims.push({ t: Math.round(performance.now() - t0), names: [...new Set(names)] }); if (performance.now() - t0 < 1500) requestAnimationFrame(poll); })(); true`;
  await ev(watch);
  await ev('document.querySelector(".home-hero-link").click(); true');
  for (const ms of [120, 260, 420]) { await sleep(ms === 120 ? 120 : 140); await shot(`${W}_1_open_${ms}ms`); }
  await sleep(1200);
  await shot(`${W}_2_page`);
  results.openAnimations = await ev('window.__anims.slice(0, 3).concat(window.__anims.slice(-1))');
  results.pageGalaxyShown = await ev('document.querySelector(".galaxy-page .galaxy-view canvas")?.style.opacity');
  results.pageHeaderOpacity = await ev('getComputedStyle(document.querySelector(".galaxy-page-top")).opacity');

  await ev(watch);
  await ev('document.querySelector(".galaxy-page-top .galaxy-circle-btn").click(); true');
  for (const ms of [120, 260, 420]) { await sleep(ms === 120 ? 120 : 140); await shot(`${W}_3_back_${ms}ms`); }
  await sleep(1200);
  await shot(`${W}_4_home_again`);
  results.backAnimations = await ev('window.__anims.slice(0, 3).concat(window.__anims.slice(-1))');
  results.backOnHome = await ev('!!document.querySelector(".home-hero") && !document.querySelector(".galaxy-page")');
  console.log(JSON.stringify(results, null, 1));
} finally {
  clearTimeout(timer);
  browser.kill();
}
