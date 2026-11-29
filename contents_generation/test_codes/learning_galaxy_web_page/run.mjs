import { spawn } from 'node:child_process';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { createHash } from 'node:crypto';

const dir = dirname(fileURLToPath(import.meta.url));
const outDir = process.env.SHOT_DIR ?? resolve(dir, 'patched');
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
const call = (method, params = {}, sessionId) => new Promise((resolve, reject) => {
  const m = ++id; replies.set(m, { resolve, reject });
  browser.stdio[3].write(JSON.stringify({ id: m, method, params, sessionId }) + '\0');
});
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const deadline = setTimeout(() => browser.kill(), 120000);
const results = {};
try {
  const { targetId } = await call('Target.createTarget', { url: 'about:blank' });
  const { sessionId } = await call('Target.attachToTarget', { targetId, flatten: true });
  const ev = async (expression) => (await call('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true }, sessionId)).result.value;
  const errors = [];
  await call('Runtime.enable', {}, sessionId);
  const shot = async (name) => {
    const { data } = await call('Page.captureScreenshot', { format: 'png' }, sessionId);
    await writeFile(join(outDir, `${name}.png`), Buffer.from(data, 'base64'));
    return createHash('md5').update(data).digest('hex');
  };
  const open = async (query, w, h) => {
    if (process.env.REDUCED === '1') await call('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-reduced-motion', value: 'reduce' }] }, sessionId);
    await call('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: Number(process.env.DSF ?? 1), mobile: w < 600 }, sessionId);
    await call('Page.navigate', { url: pathToFileURL(resolve(dir, 'patched/' + (process.env.NOCOV === '1' ? 'index_nocov.html' : 'index.html'))).href + query }, sessionId);
    await sleep(3800); // 導入の動き(約2.6秒)が終わるまで
  };
  const clickText = (text) => ev(`(() => { const b=[...document.querySelectorAll('button')].find(x => x.textContent.includes(${JSON.stringify(text)})); if(!b) return false; b.click(); return true; })()`);
  const text = () => ev('document.querySelector(".galaxy-page")?.innerText');

  if (process.env.ONLY) {
    const [q, w, h, name] = process.env.ONLY.split(',');
    await open(q, Number(w), Number(h));
    for (let i = 0; i < Number(process.env.WHEEL ?? 0); i++) await call('Input.dispatchMouseEvent', { type: 'mouseWheel', x: 750, y: 420, deltaX: 0, deltaY: -300 }, sessionId);
    await sleep(400);
    await shot(name);
    const stats = await ev(`(() => { const c = document.querySelector('.galaxy-page canvas'); const w = c.width, h = c.height; const d = c.getContext('2d').getImageData(Math.floor(w*0.2), Math.floor(h*0.15), Math.floor(w*0.6), Math.floor(h*0.6)).data; let n = 0; for (let i = 0; i < d.length; i += 4) if (d[i] + d[i+1] + d[i+2] > 200) n++; return n; })()`);
    console.log('only', name, 'brightPixelsInGalaxyArea', stats);
    throw new Error('done');
  }
  await open('?stars=540&lang=ja', 1280, 800);
  results.desktop540 = { shot: await shot('desktop_540_ja'), text: await text() };
  results.hasCanvas = await ev('!!document.querySelector(".galaxy-page canvas")');

  await open('?stars=540&lang=ja', 390, 800);
  await shot('phone_540_ja');
  await open('?stars=3&lang=ja', 390, 800);
  await shot('phone_3_ja');
  await open('?stars=7300&lang=en', 1280, 800);
  await shot('desktop_7300_en');
  results.detailsOpened = await clickText('Details');
  await sleep(400);
  await shot('desktop_7300_en_modal');
  results.modalText = await ev('document.querySelector("dialog.modal")?.innerText');
  await ev('document.querySelector("dialog.modal")?.close()');

  // メニュー → 自動回転をOFF → ドラッグで見た目が変わる / 放っておくと変わらない
  await open('?stars=540&lang=ja', 1280, 800);
  await ev('document.querySelector(".galaxy-menu button")?.click()');
  await sleep(150);
  results.menuShown = await ev('!!document.querySelector(".galaxy-menu-list")');
  results.menuChecked = await ev('document.querySelector("[role=menuitemcheckbox]")?.getAttribute("aria-checked")');
  await clickText('自動回転');
  await sleep(200);
  const a = await shot('rot_off_1');
  await sleep(700);
  const b = await shot('rot_off_2');
  results.stillWhenAutoRotateOff = a === b;
  await call('Input.dispatchMouseEvent', { type: 'mousePressed', x: 600, y: 400, button: 'left', clickCount: 1 }, sessionId);
  for (let i = 1; i <= 8; i++) await call('Input.dispatchMouseEvent', { type: 'mouseMoved', x: 600 + i * 30, y: 400 + i * 6, button: 'left' }, sessionId);
  await call('Input.dispatchMouseEvent', { type: 'mouseReleased', x: 840, y: 448, button: 'left', clickCount: 1 }, sessionId);
  await sleep(300);
  const c = await shot('rot_off_dragged');
  results.dragChangedView = c !== b;
  await call('Input.dispatchMouseEvent', { type: 'mouseWheel', x: 640, y: 400, deltaX: 0, deltaY: -400 }, sessionId);
  await sleep(300);
  const d = await shot('rot_off_zoomed');
  results.wheelChangedView = d !== c;

  // 取得に失敗: カードは出ず、数は「–」
  await open('?stars=540&lang=ja&fail=1', 1280, 800);
  results.failText = await text();
  await shot('fail');
  console.log(JSON.stringify(results, null, 2));
} finally {
  clearTimeout(deadline); browser.kill();
  await new Promise((r) => (browser.exitCode !== null || browser.signalCode !== null ? r() : browser.once('exit', r)));
  await rm(profile, { recursive: true, force: true });
}
