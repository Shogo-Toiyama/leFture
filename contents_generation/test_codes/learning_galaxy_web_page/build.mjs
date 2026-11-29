import { build } from '../../../webapp/node_modules/esbuild/lib/main.js';
import { mkdir, writeFile, readFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const dir = dirname(fileURLToPath(import.meta.url));
const out = resolve(dir, 'patched');
await mkdir(out, { recursive: true });
await build({
  absWorkingDir: dir,
  entryPoints: ['entry.tsx'],
  outfile: resolve(out, process.env.NOCOV === '1' ? 'test_nocov.js' : 'test.js'),
  bundle: true,
  jsx: 'automatic',
  nodePaths: [resolve(dir, '../../../webapp/node_modules')],
  plugins: [{
    name: 'nocov',
    setup(b) {
      // NOCOV=1: 背景の星を隠す処理を外した版を作る(比べるためだけ)
      if (process.env.NOCOV !== '1') return;
      b.onLoad({ filter: /components\/GalaxyView\.tsx$/ }, async ({ path }) => ({
        contents: (await readFile(path, 'utf8')).replace('coverage.visibilityAt(x, y)', '1'),
        loader: 'tsx',
      }));
    },
  }, {
    name: 'fixtures',
    setup(b) {
      b.onResolve({ filter: /(^|\/)lib\/supabase$|^\.\/supabase$/ }, () => ({ path: resolve(dir, 'fixtures.ts') }));
      b.onResolve({ filter: /(^|\/)auth\/AuthProvider$/ }, () => ({ path: resolve(dir, 'fixtures.ts') }));
    },
  }],
});
const css = pathToFileURL(resolve(dir, '../../../webapp/src/index.css')).href;
await writeFile(resolve(out, process.env.NOCOV === '1' ? 'index_nocov.html' : 'index.html'), `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<link rel="stylesheet" href="${css}"><style>body{margin:0;background:#0b0d17}.topbar{height:56px;background:#11141f}</style>
<div class="topbar"></div><div id="root"></div><script src="${process.env.NOCOV === '1' ? 'test_nocov.js' : 'test.js'}"></script>`);
