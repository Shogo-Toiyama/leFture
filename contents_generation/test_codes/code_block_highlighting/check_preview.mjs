import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { join } from 'node:path';

const requirePackage = createRequire(join(process.env.CODE_BLOCK_PREVIEW_PACKAGES, 'package.json'));
const { chromium } = requirePackage('playwright-core');
const results = new URL('results/', import.meta.url);
const html = await readFile(new URL('2026-12-06-web-preview.html', results));
const server = createServer((_request, response) => {
  response.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
  response.end(html);
});
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
const url = `http://127.0.0.1:${server.address().port}`;
let browser;

try {
  browser = await chromium.launch({
    executablePath: process.env.CODE_BLOCK_CHROME,
    headless: true,
  });
  const context = await browser.newContext({ viewport: { width: 1040, height: 660 } });
  await context.grantPermissions(['clipboard-read', 'clipboard-write'], { origin: url });
  const page = await context.newPage();
  await page.goto(url);
  const button = page.getByRole('button', { name: 'Copy code' }).nth(2);
  const source = await page.locator('.code-block__body').nth(2).textContent();
  await button.click();
  assert.equal(await page.evaluate(() => navigator.clipboard.readText()), source);
  assert.equal(await page.getByRole('button', { name: 'Copied' }).count(), 1);
  await page.screenshot({ path: new URL('2026-12-06-web-preview.png', results).pathname });
  await page.setViewportSize({ width: 360, height: 760 });
  assert.equal(await page.evaluate(() => document.documentElement.scrollWidth), 360);
  assert(await page.locator('.code-block__body').first().evaluate(node => node.scrollWidth > node.clientWidth));
  console.log('Clipboard contents, success state and mobile horizontal scrolling passed.');
} finally {
  await browser?.close();
  server.close();
}
