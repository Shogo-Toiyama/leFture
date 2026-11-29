import { build } from '../../../webapp/node_modules/esbuild/lib/main.js';
import { mkdir, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const dir = dirname(fileURLToPath(import.meta.url));
const out = resolve(dir, 'patched');
await mkdir(out, { recursive: true });
await build({
  absWorkingDir: dir,
  entryPoints: ['entry.tsx'],
  outfile: resolve(out, 'web.js'),
  bundle: true,
  jsx: 'automatic',
  nodePaths: [resolve(dir, '../../../webapp/node_modules')],
});
await writeFile(resolve(out, 'index.html'), `<!doctype html><meta charset="utf-8">
<style>body{margin:0;background:#111422}.galaxy-view{position:relative;width:100%;height:100%;overflow:hidden}.galaxy-view canvas{display:block}</style>
<div id="root"></div><script src="web.js"></script>`);
console.log('built', out);
