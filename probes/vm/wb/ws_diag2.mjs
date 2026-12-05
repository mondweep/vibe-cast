import { chromium } from "playwright";
const b = await chromium.launch({ headless: true, args: ["--ignore-certificate-errors", "--host-resolver-rules=MAP wisp.test 127.0.0.1", "--disable-features=LocalNetworkAccessChecks"] });
const ctx = await b.newContext();
const p = await ctx.newPage();
p.on("console", m => console.log("console:", m.text()));
const test = async (label) => { for (const u of ["wss://wisp.test:6443/", "ws://127.0.0.1:6001/"]) {
  const r = await p.evaluate((u) => new Promise((res) => { let w; try { w = new WebSocket(u); } catch (e) { return res("throw " + e.message); }
    const t = setTimeout(() => res("timeout"), 8000); w.onopen = () => { clearTimeout(t); res("open"); w.close(); }; w.onclose = (e) => { clearTimeout(t); res("close " + e.code); }; }), u);
  console.log(label, u, "=>", r); } };
await p.goto("about:blank"); await test("about:blank");
await p.goto("http://127.0.0.1:6001/").catch(e=>console.log("goto err", e.message)); await test("http-local");
const resp = await p.goto("https://rvm-agent-workbench.ruv.workers.dev/"); console.log("headers", JSON.stringify(resp.headers()));
console.log("meta CSP:", await p.evaluate(() => [...document.querySelectorAll('meta[http-equiv]')].map(m => m.httpEquiv + "=" + m.content).join(" | ")));
await test("workbench");
await b.close();
