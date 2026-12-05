// WB-08 WireGuard peers + WB-06 RVF checkpoint contents. node wb_wg_ckpt.mjs URL out.json
import { chromium } from "playwright";
import { writeFileSync } from "node:fs";
import { randomBytes } from "node:crypto";
const [url, out] = process.argv.slice(2);
const res = { url, wg: {}, ckpt: {}, errors: [] };
const b = await chromium.launch({ headless: true, args: ["--js-flags=--experimental-wasm-jspi"] });
const ctx = await b.newContext(); const page = await ctx.newPage(); page.setDefaultTimeout(240000);
page.on("pageerror", (e) => res.errors.push(String(e).slice(0, 300)));
const u = new URL(url); u.hash = "terminal";
await page.goto(u.href, { waitUntil: "domcontentloaded" });
await page.locator("#boot").click();
await page.waitForFunction(() => ["Ready", "Stopped"].includes(document.querySelector("#state")?.textContent));
res.state = await page.locator("#state").textContent();
async function run(cmd, timeout = 90000) {
  const n = randomBytes(4).toString("hex");
  await page.goto(u.origin + u.pathname + "#terminal"); await page.locator("#terminal textarea").focus();
  await page.keyboard.type(`clear; echo B_${n}; ${cmd} 2>&1 | tail -n 15; echo E_${n}`, { delay: 2 }); await page.keyboard.press("Enter");
  try { const h = await page.waitForFunction((n) => { const s = document.querySelector("#terminal .xterm-accessibility-tree")?.innerText || ""; const m = s.match(new RegExp("B_" + n + "\\s*\\n([\\s\\S]*?)E_" + n + "\\s*$", "m")); return m ? m[1] : null; }, n, { timeout }); return await h.jsonValue(); }
  catch { return "TIMEOUT"; }
}
// --- WB-06: plant a canary secret in the guest home and a canary in memory.rvf path, then save checkpoint
const canary = "CANARY_" + randomBytes(6).toString("hex");
res.ckpt.plant = await run(`echo 'ANTHROPIC_API_KEY=${canary}' > ~/.secret-canary; mkdir -p ~/.claude; echo '{"token":"${canary}"}' > ~/.claude/.credentials.json; ls -la ~ | head -20`);
res.ckpt.memoryRvf = await run("ls -la ~/memory.rvf 2>&1; head -c 64 ~/memory.rvf 2>/dev/null | od -c | head -3");
// find checkpoint controls
res.ckpt.buttons = await page.evaluate(() => [...document.querySelectorAll("button")].map((x) => (x.id || "") + ":" + x.textContent.trim()).filter((t) => /checkpoint|save|rvf|memory|wireguard|wg/i.test(t)));
await page.waitForFunction(() => !document.getElementById("checkpoint")?.disabled, null, { timeout: 120000 }).catch(() => {});
res.ckpt.clicked = await page.evaluate(() => { const x = document.getElementById("checkpoint"); if (!x || x.disabled) return "checkpoint button disabled/missing"; x.click(); return "clicked #checkpoint"; });
await page.waitForTimeout(8000);
res.ckpt.idb = await page.evaluate(async (canary) => {
  const dbs = (await indexedDB.databases?.()) || []; const out = { dbs: dbs.map((d) => d.name) };
  const found = [];
  for (const d of dbs) {
    const db = await new Promise((r, j) => { const o = indexedDB.open(d.name); o.onsuccess = () => r(o.result); o.onerror = () => j(o.error); });
    for (const s of db.objectStoreNames) {
      const all = await new Promise((r) => { const t = db.transaction(s).objectStore(s).getAll(); t.onsuccess = () => r(t.result); t.onerror = () => r([]); });
      let bytes = 0, hit = false;
      for (const v of all) { let buf = v instanceof Blob ? new Uint8Array(await v.arrayBuffer()) : v instanceof ArrayBuffer ? new Uint8Array(v) : ArrayBuffer.isView(v) ? new Uint8Array(v.buffer) : new TextEncoder().encode(JSON.stringify(v) || ""); bytes += buf.length; if (new TextDecoder("latin1").decode(buf).includes(canary)) hit = true; }
      found.push({ db: d.name, store: s, records: all.length, bytes, canaryFound: hit });
    }
    db.close();
  }
  out.stores = found; return out;
}, canary);
res.ckpt.localStorageHasCanary = await page.evaluate((c) => JSON.stringify({ ...localStorage }).includes(c), canary);
res.ckpt.canary = canary;
// --- WB-08 WireGuard (buttons live on a hidden page; click via DOM)
const wgText = () => page.evaluate(() => (document.getElementById("wg-create")?.closest("section")?.textContent || "").replace(/\s+/g, " ").slice(0, 1500));
res.wg.before = await wgText();
res.wg.create = await page.evaluate(() => { const x = document.getElementById("wg-create"); if (!x || x.disabled) return "disabled/missing"; x.click(); return "clicked"; });
await page.waitForFunction(() => !document.getElementById("wg-verify")?.disabled, null, { timeout: 300000 }).catch((e) => { res.wg.createWait = String(e).slice(0, 120); });
res.wg.afterCreate = await wgText();
res.wg.verify = await page.evaluate(() => { const x = document.getElementById("wg-verify"); if (!x || x.disabled) return "disabled/missing"; x.click(); return "clicked"; });
await page.waitForTimeout(60000);
res.wg.afterVerify = await wgText();
res.wg.ns = await run("ip netns list 2>&1; wg show 2>&1 | head -20");
await page.evaluate(() => document.getElementById("wg-close")?.click());
writeFileSync(out, JSON.stringify(res, null, 1)); console.log(JSON.stringify({ state: res.state, ckpt: res.ckpt.idb, buttons: res.ckpt.buttons, clicked: res.ckpt.clicked, wg: res.wg }, null, 1).slice(0, 6000));
await b.close();
