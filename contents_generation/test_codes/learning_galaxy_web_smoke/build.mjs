import { execFileSync } from 'node:child_process';
import { build } from '../../../webapp/node_modules/esbuild/lib/main.js';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const dir = dirname(fileURLToPath(import.meta.url));
const entry = process.argv[2] ?? 'browser.tsx';
const out = resolve(dir, 'patched');
await mkdir(out, { recursive: true });
const repo = resolve(dir, '../../..');
const legacyFile = execFileSync('git', ['show', '59e44a5:webapp/src/components/GalaxyView.tsx'], { cwd: repo });
await writeFile(resolve(out, 'LegacyGalaxyView.tsx'), legacyFile);
await build({
  absWorkingDir: dir,
  entryPoints: [entry],
  outfile: resolve(out, 'test.js'),
  bundle: true,
  nodePaths: [resolve(dir, '../../../webapp/node_modules')],
  plugins: [{
    name: 'test-fixtures',
    setup(builder) {
      builder.onResolve({ filter: /^(\.\.\/lib\/(chat|supabase)|\.\/supabase)$/ }, ({ path }) => ({
        path: resolve(dir, 'fixtures.ts'),
      }));
    },
  }],
});
const css = await readFile(resolve(dir, '../../../webapp/src/index.css'), 'utf8');
const burstCss = css.match(/\.chat-star-burst(?:\[hidden\])? \{[^}]*\}/g)?.join('\n') ?? '';
await writeFile(resolve(out, 'index.html'), `<!doctype html><style>
.galaxy-view{width:900px;height:300px}.galaxy-view canvas{width:100%;height:100%}
.chat-input-row{position:relative;width:300px;height:50px}${burstCss}
</style><main></main><pre>pending</pre><script src="test.js"></script>`);
