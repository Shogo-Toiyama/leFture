// Headless check of the space-view prototype: console errors, frame time, and screenshots of each step.
// Usage: node check.mjs <outDir> [dev|sample]
// Screenshots can show personal star titles (dev data), so write them outside the repo (e.g. the scratchpad).
import { spawn } from "node:child_process";
import { mkdtemp, writeFile, mkdir } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const dir = dirname(fileURLToPath(import.meta.url));
const outDir = process.argv[2] ?? join(tmpdir(), "space_view_check");
const dataKey = process.argv[3] ?? "dev";
await mkdir(outDir, { recursive: true });
const chrome = process.env.CHROME_BIN ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const profile = await mkdtemp(join(tmpdir(), "space-view-chrome-"));
const port = 9300 + Math.floor(Math.random() * 400);
const browser = spawn(chrome, ["--headless=new", "--no-first-run", `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`, "--enable-unsafe-swiftshader", "about:blank"], { stdio: "ignore" });
const sleep = ms => new Promise(r => setTimeout(r, ms));

let targets;
for (let i = 0; i < 50; i++) { try { targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json(); if (targets.length) break; } catch {} await sleep(200); }
const page = targets.find(t => t.type === "page");
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pending = new Map(); const errors = [];
ws.addEventListener("message", ev => {
  const m = JSON.parse(ev.data);
  if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
  if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.exception?.description ?? m.params.exceptionDetails.text);
  if (m.method === "Runtime.consoleAPICalled" && m.params.type === "error") errors.push(m.params.args.map(a => a.value ?? a.description).join(" "));
  if (m.method === "Log.entryAdded" && m.params.entry.level === "error" && !/data_dev\.js/.test(m.params.entry.url ?? "")) errors.push(m.params.entry.text);
});
const send = (method, params = {}) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const ev = async expr => (await send("Runtime.evaluate", { expression: expr, awaitPromise: true, returnByValue: true })).result?.result?.value;
const shot = async name => { const r = await send("Page.captureScreenshot", { format: "png" }); await writeFile(join(outDir, name + ".png"), Buffer.from(r.result.data, "base64")); };

await send("Runtime.enable"); await send("Log.enable"); await send("Page.enable");
const report = { dataKey, steps: [] };
for (const [w, h, mobile, tag] of [[1280, 800, false, "pc"], [390, 844, true, "phone"]]) {
  await send("Emulation.setDeviceMetricsOverride", { width: w, height: h, deviceScaleFactor: 2, mobile });
  await send("Page.navigate", { url: pathToFileURL(join(dir, "index.html")).href });
  await sleep(1200);
  await ev(`(() => { const s = document.getElementById("dataSel"); s.value = "${dataKey}"; s.dispatchEvent(new Event("change")); })()`);
  await shot(`${tag}_1_galaxy`);
  await ev(`window.__proto.GAL.zoom = window.__proto.GAL.ZMAX; 0`); await sleep(300); await shot(`${tag}_2_galaxy_max_button`);
  await ev(`window.__proto.startWarpIn()`); await sleep(550); await shot(`${tag}_3_warp_mid`);
  await sleep(200); await shot(`${tag}_3b_warp_0p75`); await sleep(150); await shot(`${tag}_3c_warp_0p9`); await sleep(150); await shot(`${tag}_3d_warp_1p05`);
  await sleep(900); await shot(`${tag}_4_space`);
  const fps = await ev(`new Promise(r => { let n = 0; const t0 = performance.now(); const f = () => { n++; if (performance.now() - t0 < 2000) requestAnimationFrame(f); else r(n / ((performance.now() - t0) / 1000)); }; requestAnimationFrame(f); })`);
  const groups = await ev(`window.__proto.world.groups.map(g => [g.kind, g.id])`);
  const con = groups.find(g => g[0] === "con"), neb = groups.find(g => g[0] === "nebula");
  if (con) { await ev(`window.__proto.select("con", "${con[1]}")`); await sleep(1700); await shot(`${tag}_5_constellation`); }
  if (neb) { await ev(`window.__proto.select("nebula", "${neb[1]}")`); await sleep(1700); await shot(`${tag}_6_nebula`); }
  const core = await ev(`(() => { const w = window.__proto.world; const c = w.groups.find(g => g.kind === "con"); return c ? c.core : w.stars[w.stars.length - 1].id; })()`);
  await ev(`window.__proto.select("star", "${core}")`); await sleep(1700); await shot(`${tag}_7_star`);
  { const sides = []; for (let i = 0; i < 20; i++) { sides.push(await ev(`(window.__proto.labels.get("${core}") || {}).side || 0`)); await sleep(100); } console.log(tag, 'labelSides', JSON.stringify(sides)); }
  const labels = await ev(`document.querySelectorAll("#list .row").length`);
  await ev(`window.__proto.startWarpOut()`); await sleep(400); await shot(`${tag}_8_warp_out_mid`); await sleep(800); await shot(`${tag}_9_back_galaxy`);
  const modeEnd = await ev(`window.__proto.mode`);
  report.steps.push({ tag, fps: Math.round(fps), listRows: labels, modeEnd });
}
report.errors = errors;
console.log(JSON.stringify(report, null, 2));
ws.close(); browser.kill();
