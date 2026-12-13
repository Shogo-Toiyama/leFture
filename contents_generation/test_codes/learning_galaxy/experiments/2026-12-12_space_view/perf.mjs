// Load test for the space view: node perf.mjs  -> table of fps / slow frames per dataset, screen and CPU speed.
// Headless Chrome on this Mac; "CPU x4" slows the CPU 4 times (Chrome's throttling) as a rough stand-in for a phone.
import { spawn } from "node:child_process";
const port = 9340, url = "file://" + new URL("./index.html", import.meta.url).pathname;
const chrome = spawn("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", ["--headless=new", `--remote-debugging-port=${port}`, "--window-size=1280,800", `--user-data-dir=/tmp/space_view_perf_${process.pid}`, url], { stdio: "ignore" });
const sleep = ms => new Promise(r => setTimeout(r, ms));
let t; for (let i = 0; i < 50; i++) { try { t = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find(x => x.type === "page"); if (t) break; } catch {} await sleep(200); }
const ws = new WebSocket(t.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
let id = 0; const pend = new Map(); const errs = [];
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.method === "Runtime.exceptionThrown") errs.push(d.params.exceptionDetails.exception?.description); if (pend.has(d.id)) { pend.get(d.id)(d); pend.delete(d.id); } };
const send = (method, params) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const ev = async e => (await send("Runtime.evaluate", { expression: e, awaitPromise: true, returnByValue: true })).result?.result?.value;
await send("Runtime.enable", {}); await sleep(1500);
// frame intervals over 2.5 s -> fps and the 95th percentile interval
const measure = () => ev(`new Promise(r => { const iv = []; let last = performance.now(); const t0 = last;
  const f = now => { iv.push(now - last); last = now; if (now - t0 < 2500) requestAnimationFrame(f); else { iv.shift(); iv.sort((a,b)=>a-b);
    r({ fps: Math.round(1000 * iv.length / iv.reduce((a,b)=>a+b,0)), p95: Math.round(iv[Math.floor(iv.length*0.95)]), worst: Math.round(iv[iv.length-1]) }); } };
  requestAnimationFrame(f); })`);
const rows = [];
for (const ds of process.argv.slice(2).length ? process.argv.slice(2) : ["dev", "scale500", "scale1000", "scale2000"]) {
  for (const [w, h, dpr, mobile, scr] of [[1280, 800, 2, false, "PC"], [390, 844, 3, true, "phone"]]) {
    for (const cpu of [1, 4]) {
      await send("Emulation.setDeviceMetricsOverride", { width: w, height: h, deviceScaleFactor: dpr, mobile });
      await send("Emulation.setCPUThrottlingRate", { rate: 1 });
      const ok = await ev(`(() => { const sel = document.getElementById("dataSel"); if (![...sel.options].some(o => o.value === "${ds}")) return false;
        if (window.__proto.mode !== "galaxy") { return "x"; } sel.value = "${ds}"; sel.dispatchEvent(new Event("change")); return true; })()`);
      if (ok === false) { console.log("no dataset", ds); continue; }
      await ev(`window.__proto.GAL.zoom = window.__proto.GAL.ZMAX; window.__proto.startWarpIn(); 0`); await sleep(2000);
      await send("Emulation.setCPUThrottlingRate", { rate: cpu });
      const overview = await measure();
      const neb = await ev(`window.__proto.world.groups.find(g => g.kind === "nebula").id`);
      await ev(`window.__proto.select("nebula", "${neb}")`); await sleep(1800);
      const nebula = await measure();
      // fly: keep feeding wheel steps toward the center while measuring
      await ev(`window.__fly = setInterval(() => document.querySelector("canvas").dispatchEvent(new WheelEvent("wheel", { deltaY: -120, clientX: ${w / 2}, clientY: ${h / 2}, bubbles: true, cancelable: true })), 120); 0`);
      const fly = await measure();
      await ev(`clearInterval(window.__fly); 0`);
      await send("Emulation.setCPUThrottlingRate", { rate: 1 });
      const n = await ev(`(() => { const w = window.__proto.world; return [w.stars.length, w.stars.reduce((a, s) => a + (s.children || []).length, 0)]; })()`);
      rows.push({ data: ds, main: n[0], companions: n[1], screen: scr, cpu: `x${cpu}`, overview: `${overview.fps}fps p95 ${overview.p95}ms`, nebula: `${nebula.fps}fps p95 ${nebula.p95}ms`, flying: `${fly.fps}fps p95 ${fly.p95}ms worst ${fly.worst}ms`, worstOverview: overview.worst });
      console.log(JSON.stringify(rows[rows.length - 1]));
      await ev(`window.__proto.startWarpOut(); 0`); await sleep(1600);
    }
  }
}
console.log("errors", errs);
ws.close(); chrome.kill();
