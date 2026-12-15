// Renders the web engine to web_<pose>.png with headless Chromium. Run from the repo root:
//   node tools/galaxy_space/compare/run.mjs
import { execFileSync } from 'node:child_process';
import { mkdirSync, writeFileSync, readdirSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..', '..');
const out = join(here, 'out');
mkdirSync(out, { recursive: true });
const esbuild = join(root, 'webapp', 'node_modules', '.bin', 'esbuild');
const js = execFileSync(esbuild, [join(here, 'web_entry.ts'), '--bundle', '--format=iife', '--log-level=warning'], { encoding: 'utf8' });
const posesJs = execFileSync(esbuild, [join(here, 'poses.ts'), '--bundle', '--format=esm', '--platform=node', '--log-level=warning'], { encoding: 'utf8' });
const P = await import('data:text/javascript,' + encodeURIComponent(posesJs));
writeFileSync(join(out, 'poses.json'), JSON.stringify({ W: P.W, H: P.H, FRAMES: P.FRAMES, GROUP_FRAMES: P.GROUP_FRAMES, FRAME_MS: P.FRAME_MS, POSES: P.POSES, WARP: P.warpPoints() }));
writeFileSync(join(out, 'web.html'), `<!doctype html><meta charset="utf-8"><style>html,body{margin:0;background:#000}canvas{display:block;width:${P.W}px;height:${P.H}px}</style><canvas id="c"></canvas><script>${js}</script>`);
const base = join(homedir(), 'Library/Caches/ms-playwright');
const dir = readdirSync(base).filter((d) => d.startsWith('chromium_headless_shell')).sort().pop();
const shell = join(base, dir, readdirSync(join(base, dir)).find((d) => d.startsWith('chrome-headless-shell')) ?? '', 'chrome-headless-shell');
const exe = readdirSync(join(base, dir)).some((d) => d === 'chrome-headless-shell') ? join(base, dir, 'chrome-headless-shell') : shell;
P.POSES.forEach((pose, i) => {
  const dom = execFileSync(exe, ['--headless', '--disable-gpu', '--force-device-scale-factor=1', `--window-size=${P.W},${P.H}`, '--dump-dom',
    `file://${join(out, 'web.html')}?pose=${i}`], { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'ignore'] });
  const m = dom.match(/<pre id="png">data:image\/png;base64,([^<]+)<\/pre>/);
  if (!m) throw new Error('no image for ' + pose.name);
  writeFileSync(join(out, `web_${pose.name}.png`), Buffer.from(m[1], 'base64'));
  console.log('wrote', `web_${pose.name}.png`);
});
