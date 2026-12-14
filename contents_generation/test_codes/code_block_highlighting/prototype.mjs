import assert from 'node:assert/strict';
import { readFile, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const packageRoot = process.env.CODE_BLOCK_PREVIEW_PACKAGES || new URL('../../../webapp', import.meta.url).pathname;
const requirePackage = createRequire(join(packageRoot, 'package.json'));
const { common, createLowlight } = await import(pathToFileURL(requirePackage.resolve('lowlight')).href);
const highlight = createLowlight(common);
const examples = [
  ['python', '# Project onto a unit vector to get the signed distance.\n# Keep the sign to distinguish direction.\ndef project(vector, direction):\n    return sum(a * b for a, b in zip(vector, direction))\n\nlabel = "projection"\n'],
  ['java', '// Missing labels count as zero.\nstatic int count(List<String> labels) {\n    return labels == null ? 0 : labels.size();\n}\n'],
  ['', '\tstep 1: compare [2] with ⟦3⟧ and $x  \n\n\tstep 2: keep <tag> & whitespace exactly\n'],
];

function escapeText(value) {
  return value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;')
    .replace(/ +(?=\r?\n|$)/g, spaces => '&#32;'.repeat(spaces.length));
}

function render(node) {
  if (node.type === 'text') return escapeText(node.value);
  const children = node.children.map(render).join('');
  return node.type === 'element' ? `<span class="${node.properties.className.join(' ')}">${children}</span>` : children;
}

function text(node) {
  return node.type === 'text' ? node.value : node.children.map(text).join('');
}

const cards = examples.map(([language, source]) => {
  const tree = language ? highlight.highlight(language, source) : { type: 'text', value: source };
  assert.equal(text(tree), source);
  if (language) assert.match(render(tree), /hljs-(keyword|comment)/);
  return { language, source, markup: render(tree) };
});

const css = await readFile(new URL('code-block.css', import.meta.url), 'utf8');
const icon = '<svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/></svg>';
const check = '<svg aria-hidden="true" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 4 4L19 6"/></svg>';
const page = `<!doctype html><html lang="en"><meta charset="utf-8"><title>Code block preview</title>
<style>${css}
*{box-sizing:border-box}body{margin:0;font:14px system-ui;color:#342c27;background:#e8e2d8}
main{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:1px}
section{padding:22px;background:#fffaf3}section:nth-child(2){background:#11151e;color:#e3e7ef}h1{font-size:14px;font-weight:600;margin:0 0 12px}
@media(max-width:600px){main{grid-template-columns:minmax(0,1fr)}}
</style><main>${['paper', 'dark'].map(theme =>
  `<section><h1>${theme === 'paper' ? 'Paper' : 'Dark'}</h1>${cards.map(({language, markup}, index) =>
    `<div class="code-block" data-theme="${theme}"><div class="code-block__header">
      <span class="code-block__language" data-language="${language === 'python' ? 'Python' : language === 'java' ? 'Java' : ''}"></span>
      <button type="button" class="code-block__copy" data-example="${index}" aria-label="Copy code">${icon}</button></div><pre class="code-block__body"><code>${markup}</code></pre></div>`).join('')}</section>`).join('')}</main>
<script>
const sources = ${JSON.stringify(cards.map(card => card.source)).replaceAll('<', '\\u003c')};
document.addEventListener('click', async ({target}) => {
  const button = target.closest('button[data-example]');
  if (!button) return;
  await navigator.clipboard.writeText(sources[Number(button.dataset.example)]);
  button.dataset.copied = 'true';
  button.setAttribute('aria-label', 'Copied');
  button.innerHTML = ${JSON.stringify(check)};
});
</script>`;
await writeFile(new URL('results/2026-12-06-web-preview.html', import.meta.url), page);
console.log('Three source-preservation checks passed; two tagged examples highlighted.');
