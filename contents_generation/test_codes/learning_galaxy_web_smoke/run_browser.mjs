import { spawn } from 'node:child_process';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const dir = dirname(fileURLToPath(import.meta.url));
const chrome = process.env.CHROME_BIN ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const profile = await mkdtemp(join(tmpdir(), 'lefture-chrome-'));
const browser = spawn(chrome, [
  '--headless', '--disable-gpu', '--disable-background-networking', '--no-first-run',
  '--remote-debugging-pipe', `--user-data-dir=${profile}`,
], { stdio: ['ignore', 'ignore', 'ignore', 'pipe', 'pipe'] });

const replies = new Map();
let id = 0;
let buffer = '';
browser.stdio[4].setEncoding('utf8');
browser.stdio[4].on('data', (chunk) => {
  buffer += chunk;
  let end;
  while ((end = buffer.indexOf('\0')) !== -1) {
    const reply = JSON.parse(buffer.slice(0, end));
    buffer = buffer.slice(end + 1);
    const pending = replies.get(reply.id);
    if (!pending) continue;
    replies.delete(reply.id);
    if (reply.error) pending.reject(new Error(reply.error.message));
    else pending.resolve(reply.result);
  }
});

function call(method, params = {}, sessionId) {
  return new Promise((resolve, reject) => {
    const messageId = ++id;
    replies.set(messageId, { resolve, reject });
    browser.stdio[3].write(JSON.stringify({ id: messageId, method, params, sessionId }) + '\0');
  });
}

const deadline = setTimeout(() => browser.kill(), 15000);
browser.on('exit', () => {
  for (const { reject } of replies.values()) reject(new Error('Chrome closed before finishing'));
});

try {
  const { targetId } = await call('Target.createTarget', { url: 'about:blank' });
  const { sessionId } = await call('Target.attachToTarget', { targetId, flatten: true });
  await call('Page.navigate', { url: pathToFileURL(resolve(dir, 'patched/index.html')).href }, sessionId);
  let finished = false;
  for (let attempt = 0; attempt < 100; attempt++) {
    const { result } = await call('Runtime.evaluate', {
      expression: 'document.querySelector("pre")?.textContent', returnByValue: true,
    }, sessionId);
    if (!result.value || result.value === 'pending') {
      await new Promise((resolve) => setTimeout(resolve, 50));
      continue;
    }
    const parsed = JSON.parse(result.value);
    if (process.argv[2]) await writeFile(resolve(dir, 'results', process.argv[2]), JSON.stringify(parsed, null, 2) + '\n');
    console.log(JSON.stringify(parsed));
    if (parsed.error) process.exitCode = 1;
    for (const name of ['legacy', 'first', 'medium', 'huge']) {
      const { result: image } = await call('Runtime.evaluate', {
        expression: `window.galaxySnapshots?.[${JSON.stringify(name)}]`, returnByValue: true,
      }, sessionId);
      if (image.value && process.env.GALAXY_SNAPSHOTS_DIR) {
        const data = Buffer.from(image.value.split(',')[1], 'base64');
        await writeFile(join(process.env.GALAXY_SNAPSHOTS_DIR, `${name}.png`), data);
      }
    }
    finished = true;
    break;
  }
  if (!finished) throw new Error('No browser result');
} finally {
  clearTimeout(deadline);
  browser.kill();
  await new Promise((resolve) => browser.exitCode !== null || browser.signalCode !== null ? resolve() : browser.once('exit', resolve));
  await rm(profile, { recursive: true, force: true });
}
