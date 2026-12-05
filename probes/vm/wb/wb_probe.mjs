// Workbench probe: boot the live workbench in headless Chromium, optionally with a Wisp relay,
// run guest commands, and record every browser-side request/WebSocket.
// node wb_probe.mjs --url URL [--wisp wss://...] --out out.json --cmds cmds.txt [--pages N]
import { parseArgs } from "node:util";
import { readFileSync, writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
import { execSync } from "node:child_process";
import { chromium } from "@playwright/test";
const { values: o } = parseArgs({ options: { url: { type: "string" }, wisp: { type: "string" }, out: { type: "string" }, cmds: { type: "string" }, pages: { type: "string", default: "1" }, shot: { type: "string" } } });
const res = { url: o.url, wisp: o.wisp || null, requests: {}, websockets: [], commands: [], boot: [], errors: [] };
const browser = await chromium.launch({ headless: true, args: ["--js-flags=--experimental-wasm-jspi", "--ignore-certificate-errors", "--host-resolver-rules=MAP wisp.test 127.0.0.1", "--disable-features=LocalNetworkAccessChecks,LocalNetworkAccessChecksWebSockets,LocalNetworkAccessPermissionPrompt"] });
const ctx = await browser.newContext(); try { await ctx.grantPermissions(["local-network-access"], { origin: new URL(o.url).origin }); res.lnaGrant = "ok"; } catch (e) { res.lnaGrant = String(e.message).slice(0, 120); }
ctx.on("request", (r) => { const u = new URL(r.url()); const k = u.protocol + "//" + u.host; res.requests[k] = (res.requests[k] || 0) + 1; });
const rss = () => { try { return Number(execSync("ps -C chrome,chromium,headless_shell,chrome-headless-shell -o rss= | awk '{s+=$1} END {print s}'").toString().trim()) * 1024; } catch { return null; } };
const pages = [];
for (let i = 0; i < Number(o.pages); i++) {
  const page = await ctx.newPage(); page.setDefaultTimeout(240000);
  page.on("websocket", (ws) => res.websockets.push(ws.url()));
  page.on("pageerror", (e) => res.errors.push(String(e).slice(0, 300)));
  res.console = res.console || []; page.on("console", (m) => { const t = m.text(); if (/net|wisp|relay/i.test(t)) res.console.push(t.slice(0, 300)); });
  page.on("worker", (w) => w.on("console", (m) => { const t = m.text(); if (/net|wisp|relay/i.test(t)) res.console.push("[worker] " + t.slice(0, 300)); }));
  const u = new URL(o.url); u.hash = "terminal";
  await page.goto(u.href, { waitUntil: "domcontentloaded" });
  if (o.wisp) { await page.goto(u.origin + u.pathname + "#network"); await page.locator("#proxy").fill(o.wisp); res.netConfig = await page.locator("#net-config").textContent().catch(() => null); await page.goto(u.href); }
  const t0 = Date.now(); await page.locator("#boot").click();
  try { await page.waitForFunction(() => ["Ready", "Stopped"].includes(document.querySelector("#state")?.textContent)); } catch (e) { res.errors.push("boot timeout page " + i); }
  res.boot.push({ page: i, state: await page.locator("#state").textContent(), ms: Date.now() - t0, browserRssBytes: rss() });
  pages.push(page);
}
const page = pages[0];
async function run(cmd, timeout = 60000) {
  const n = randomBytes(4).toString("hex");
  await page.locator("#terminal textarea").focus();
  await page.keyboard.type(`clear; echo B_${n}; ${cmd} 2>&1 | tail -n 12; echo E_${n}`, { delay: 2 });
  await page.keyboard.press("Enter");
  try {
    const h = await page.waitForFunction((n) => { const s = document.querySelector("#terminal .xterm-accessibility-tree")?.innerText || ""; const m = s.match(new RegExp("\\nB_" + n + "\\n([\\s\\S]*?)\\nE_" + n)) || s.match(new RegExp("B_" + n + "\\s*\\n([\\s\\S]*?)E_" + n + "\\s*$", "m")); return m ? m[1] : null; }, n, { timeout });
    return await h.jsonValue();
  } catch { return "TIMEOUT: " + (await page.locator("#terminal .xterm-accessibility-tree").innerText().catch(() => "")).slice(-600); }
}
if (o.cmds && res.boot[0]?.state === "Ready") {
  for (const line of readFileSync(o.cmds, "utf8").split("\n").filter((l) => l.trim() && !l.startsWith("#"))) {
    const out = await run(line); res.commands.push({ cmd: line, out }); console.log("$ " + line + "\n" + out);
  }
}
if (o.shot) await page.screenshot({ path: o.shot });
res.browserRssBytesEnd = rss();
writeFileSync(o.out, JSON.stringify(res, null, 1));
console.log(JSON.stringify({ console: (res.console || []).slice(0, 30), boot: res.boot, requests: res.requests, websockets: res.websockets, errors: res.errors.slice(0, 5) }, null, 1));
await browser.close();
