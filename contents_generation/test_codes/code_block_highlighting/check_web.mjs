import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { existsSync } from 'node:fs';
import { symlink, unlink } from 'node:fs/promises';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const webapp = fileURLToPath(new URL('../../../webapp/', import.meta.url));
const root = fileURLToPath(new URL('../../../', import.meta.url));
const modules = fileURLToPath(new URL('node_modules', import.meta.url));
const packageRoot = process.env.CODE_BLOCK_PREVIEW_PACKAGES;
const { chromium } = createRequire(join(packageRoot, 'package.json'))('playwright-core');
const { createServer } = await import(new URL('../../../webapp/node_modules/vite/dist/node/index.js', import.meta.url));
const createdLink = !existsSync(modules);
if (createdLink) await symlink(join(webapp, 'node_modules'), modules, 'dir');
let vite;
let browser;

try {
  vite = await createServer({
    root,
    envDir: webapp,
    configFile: false,
    optimizeDeps: { entries: ['contents_generation/test_codes/code_block_highlighting/preview.html'] },
    esbuild: { jsx: 'automatic' },
    server: { host: '127.0.0.1', port: 0, open: false },
  });
  await vite.listen();
  const port = vite.httpServer.address().port;
  const origin = `http://127.0.0.1:${port}`;
  browser = await chromium.launch({ executablePath: process.env.CODE_BLOCK_CHROME });
  const context = await browser.newContext({ viewport: { width: 1040, height: 660 }, locale: 'en-US' });
  await context.grantPermissions(['clipboard-read', 'clipboard-write'], { origin });
  const page = await context.newPage();
  page.on('pageerror', error => console.error(error.message));
  const previewUrl = origin + '/contents_generation/test_codes/code_block_highlighting/preview.html';
  await page.goto(previewUrl);
  await page.locator('#notes .hljs-keyword').first().waitFor({ timeout: 10000 });
  for (const selector of ['#notes', '#cards', '#chat']) {
    const box = page.locator(`${selector} .code-block`).first();
    const button = box.getByRole('button', { name: 'Copy code' });
    const displayed = await box.locator('code').textContent();
    await button.click();
    assert.equal(await page.evaluate(() => navigator.clipboard.readText()), displayed);
    assert.equal(await box.getByRole('button', { name: 'Code copied' }).count(), 1);
  }
  assert.equal(await page.locator('#notes mark').textContent(), 'Paragraph');
  assert.equal(await page.locator('#notes .hljs-comment').first().evaluate(node => getComputedStyle(node).color), 'rgb(149, 63, 102)');
  assert.equal(await page.locator('#chat .code-block code').first().textContent(),
    '\tstep 1: compare [2] with ⟦3⟧ and $x  \n\n\tstep 2: keep <tag> & whitespace exactly\n');
  assert.equal(await page.locator('#cards .katex').count(), 1);
  assert(await page.locator('#cards .hljs-keyword').count() > 0);
  assert.equal(await page.locator('#chat .code-block').count(), 2);
  assert.equal(await page.locator('#chat .code-block button').count(), 1);
  await page.locator('#preview').screenshot({
    path: fileURLToPath(new URL('results/2026-12-06-web-integration.png', import.meta.url)),
  });
  await page.setViewportSize({ width: 360, height: 760 });
  assert.equal(await page.evaluate(() => document.documentElement.scrollWidth), 360);
  await page.setViewportSize({ width: 1040, height: 510 });
  await page.goto(previewUrl + '?comparison');
  await page.locator('.hljs-keyword').first().waitFor({ timeout: 10000 });
  assert.equal(await page.locator('#preview > section + section .hljs-comment').first()
    .evaluate(node => getComputedStyle(node).color), 'rgb(240, 165, 201)');
  await page.locator('#preview').screenshot({
    path: fileURLToPath(new URL('results/2026-12-06-web-component.png', import.meta.url)),
  });
  console.log('Three real React rendering paths passed clipboard checks; notes annotations, math, streaming and mobile width passed.');

} finally {
  await browser?.close();
  await vite?.close();
  if (createdLink) await unlink(modules);
}
