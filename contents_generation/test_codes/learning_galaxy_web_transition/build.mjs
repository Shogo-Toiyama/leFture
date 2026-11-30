import { build } from '../../../webapp/node_modules/esbuild/lib/main.js';
import { mkdir, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const dir = dirname(fileURLToPath(import.meta.url));
const out = resolve(dir, 'patched');
const fixtures = resolve(dir, '../learning_galaxy_web_page/fixtures.ts');
await mkdir(out, { recursive: true });
await build({
  absWorkingDir: dir,
  entryPoints: ['entry.tsx'],
  outfile: resolve(out, 'test.js'),
  bundle: true,
  jsx: 'automatic',
  nodePaths: [resolve(dir, '../../../webapp/node_modules')],
  plugins: [{
    name: 'fixtures',
    setup(b) {
      b.onResolve({ filter: /(^|\/)lib\/supabase$|^\.\/supabase$/ }, () => ({ path: fixtures }));
      b.onResolve({ filter: /(^|\/)auth\/AuthProvider$/ }, () => ({ path: fixtures }));
    },
  }],
});
const css = pathToFileURL(resolve(dir, '../../../webapp/src/index.css')).href;
await writeFile(resolve(out, 'index.html'), `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<link rel="stylesheet" href="${css}"><style>body{margin:0;background:#0b0d17}.topbar{height:56px;background:#11141f}</style>
<div class="topbar"></div><div id="root"></div><script src="test.js"></script>`);
console.log('built');
