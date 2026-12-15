// Writes user_interface/test/core/galaxy_space/golden.json from the web code (webapp/src/lib/space).
// Run from the repo root:  node tools/galaxy_space/make_golden.mjs
// Re-run it whenever the web layout/look code changes; the Dart tests must then still pass.
import { execFileSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const esbuild = join(root, 'webapp', 'node_modules', '.bin', 'esbuild');
const js = execFileSync(esbuild, [join(root, 'tools/galaxy_space/golden_entry.ts'), '--bundle', '--platform=node', '--format=esm', '--log-level=warning',
  // starForgeCore makes a canvas when it loads; a stub is enough because nothing is drawn here
  '--banner:js=globalThis.document={createElement:()=>({getContext:()=>new Proxy({},{get:()=>()=>({addColorStop(){}})})})};'], { encoding: 'utf8' });
const json = execFileSync(process.execPath, ['--input-type=module', '-'], { input: js, encoding: 'utf8', maxBuffer: 1 << 26 });
const outPath = join(root, 'user_interface/test/core/galaxy_space/golden.json');
mkdirSync(dirname(outPath), { recursive: true });
writeFileSync(outPath, JSON.stringify(JSON.parse(json), null, 1) + '\n');
console.log('wrote', outPath, json.length, 'chars');
