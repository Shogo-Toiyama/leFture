// Screenshots of the web SpaceView UI (phone size) with headless Chromium. Run from the repo root:
//   node tools/galaxy_space/compare/ui_run.mjs
// The data loaders are replaced with the golden data (no Supabase), so this needs no login.
import { spawn } from 'node:child_process';
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..', '..');
const out = join(here, 'out');
mkdirSync(out, { recursive: true });
const { build } = await import(join(root, 'webapp', 'node_modules', 'esbuild', 'lib', 'main.js'));

// replace the Supabase client and the two loaders (keep everything else in those files)
const stub = {
  name: 'stub',
  setup(b) {
    b.onResolve({ filter: /(^|\/)supabase$/ }, (a) => (a.importer.includes('/lib/') ? { path: 'supabase', namespace: 'stub' } : undefined));
    b.onLoad({ filter: /.*/, namespace: 'stub' }, () => ({ contents: 'export const supabase = {};', loader: 'js' }));
    b.onLoad({ filter: /lib\/space\/(galaxyStarList|galaxyGroups)\.ts$/ }, (a) => {
      let src = readFileSync(a.path, 'utf8');
      src = src.replace('export async function fetchGalaxyStarList(', 'async function _realStars(');
      src = src.replace('export async function fetchGalaxyGroups(', 'async function _realGroups(');
      if (a.path.endsWith('galaxyStarList.ts')) src += '\nexport async function fetchGalaxyStarList(_u: string) { return (window as any).__stars; }\n';
      else src += '\nexport async function fetchGalaxyGroups(_u: string) { return (window as any).__groups; }\n';
      return { contents: src, loader: 'ts' };
    });
  },
};
await build({
  entryPoints: [join(here, 'ui_entry.tsx')],
  bundle: true,
  format: 'iife',
  outdir: join(out, 'ui'),
  loader: { '.png': 'dataurl', '.svg': 'dataurl', '.woff2': 'dataurl', '.woff': 'dataurl', '.ttf': 'dataurl' },
  define: { 'process.env.NODE_ENV': '"production"', 'import.meta.env': '{}' },
  jsx: 'automatic',
  logLevel: 'warning',
  plugins: [stub],
  nodePaths: [join(root, 'webapp', 'node_modules')],
});
writeFileSync(
  join(out, 'ui', 'index.html'),
  '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><link rel="stylesheet" href="ui_entry.css"><style>html,body,#root{margin:0;height:100%;background:#000}#err{position:fixed;z-index:99;color:red;margin:0}</style>' +
    '<pre id="err"></pre><div id="root"></div><script>onerror=(m,s,l,c,e)=>{err.textContent+=m+" "+(e&&e.stack)+"\\n"};addEventListener("unhandledrejection",e=>{err.textContent+="rej "+(e.reason&&e.reason.stack||e.reason)+"\\n"})</script><script src="ui_entry.js"></script>',
);

const base = join(homedir(), 'Library/Caches/ms-playwright');
const dir = readdirSync(base).filter((d) => d.startsWith('chromium_headless_shell')).sort().pop();
const sub = readdirSync(join(base, dir)).find((d) => d.startsWith('chrome-headless-shell'));
const exe = join(base, dir, sub, 'chrome-headless-shell');

// drive the browser over the DevTools protocol (the plain --screenshot flag does not wait for the warp)
const profile = join(out, 'ui', 'profile');
const chrome = spawn(exe, ['--headless', '--force-device-scale-factor=2', '--window-size=390,844', '--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
const wsUrl = await new Promise((res, rej) => {
  let buf = '';
  chrome.stderr.on('data', (d) => {
    buf += d;
    const m = buf.match(/ws:\/\/[^\s]+/);
    if (m) res(m[0]);
  });
  setTimeout(() => rej(new Error('no devtools url')), 10000);
});
const targets = await (await fetch(wsUrl.replace('ws://', 'http://').replace(/\/devtools\/browser\/.*/, '/json'))).json();
const page = targets.find((t) => t.type === 'page');
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener('open', r));
let id = 0;
const pending = new Map();
ws.addEventListener('message', (e) => {
  const m = JSON.parse(e.data);
  if (m.id && pending.has(m.id)) {
    pending.get(m.id)(m);
    pending.delete(m.id);
  }
});
const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
await send('Emulation.setDeviceMetricsOverride', { width: 390, height: 844, deviceScaleFactor: 2, mobile: true });
await send('Emulation.setTouchEmulationEnabled', { enabled: true });
const steps = process.argv.slice(2).length ? process.argv.slice(2) : ['index', 'star', 'star_open', 'group', 'group_open'];
for (const step of steps) {
  await send('Page.navigate', { url: `file://${join(out, 'ui', 'index.html')}?step=${step}` });
  await sleep(5500);
  const err = await send('Runtime.evaluate', { expression: 'document.getElementById("err")?.textContent || ""', returnByValue: true });
  if (err.result?.result?.value) console.log('page error:', err.result.result.value);
  const shot = await send('Page.captureScreenshot', { format: 'png' });
  const png = join(out, `webui_${step}.png`);
  writeFileSync(png, Buffer.from(shot.result.data, 'base64'));
  console.log('wrote', png);
}
ws.close();
chrome.kill();
