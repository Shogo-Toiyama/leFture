// 本番の Web GalaxyView を Chrome(ヘッドレス)で描いて PNG にする。通信なし・利用料 0。
// 使い方: node run_web.mjs  (出力: patched/web_<stars>_<w>x<h>.png)
import { spawn } from 'node:child_process';
import { mkdtemp, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const dir = dirname(fileURLToPath(import.meta.url));
const cases = (process.env.CASES ?? '274,390,844;274,1497,838;10,390,844;7300,390,844').split(';').map((c) => c.split(',').map(Number));
const chrome = process.env.CHROME_BIN ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const profile = await mkdtemp(join(tmpdir(), 'lefture-chrome-'));
const browser = spawn(chrome, ['--headless', '--disable-gpu', '--no-first-run', '--remote-debugging-pipe', `--user-data-dir=${profile}`],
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
try {
  const { targetId } = await call('Target.createTarget', { url: 'about:blank' });
  const { sessionId } = await call('Target.attachToTarget', { targetId, flatten: true });
  await call('Runtime.enable', {}, sessionId);
  // 動きを減らす設定: 自動回転・ふわっと出す動きを止めて、毎回同じ絵にする
  await call('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-reduced-motion', value: 'reduce' }] }, sessionId);
  for (const [stars, w, h] of cases) {
    await call('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: false }, sessionId);
    const url = pathToFileURL(resolve(dir, 'patched/index.html')).href + `?stars=${stars}&w=${w}&h=${h}`;
    await call('Page.navigate', { url }, sessionId);
    await sleep(1200);
    const t0 = Date.now();
    const { data } = await call('Page.captureScreenshot', { format: 'png' }, sessionId);
    const name = `web_${stars}_${w}x${h}.png`;
    await writeFile(resolve(dir, 'patched', name), Buffer.from(data, 'base64'));
    console.log('shot', name, `${Date.now() - t0}ms`);
  }
} finally {
  clearTimeout(timer);
  browser.kill();
}
