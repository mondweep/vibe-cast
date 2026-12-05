import { chromium } from "playwright";
const flags = ["--ignore-certificate-errors", "--disable-features=" + (process.argv[2] || "LocalNetworkAccessChecks,PrivateNetworkAccessSendPreflights,PrivateNetworkAccessRespectPreflightResults,BlockInsecurePrivateNetworkRequests")];
const b = await chromium.launch({ headless: true, args: [...flags, "--host-resolver-rules=MAP wisp.test 127.0.0.1"] });
const p = await b.newPage();
await p.goto("https://rvm-agent-workbench.ruv.workers.dev/", { waitUntil: "domcontentloaded" });
for (const u of ["wss://wisp.test:6443/", "ws://127.0.0.1:6001/", "ws://localhost:6001/"]) {
  const r = await p.evaluate((u) => new Promise((res) => { let w; try { w = new WebSocket(u); } catch (e) { return res("throw " + e.message); }
    const t = setTimeout(() => res("timeout"), 8000); w.onopen = () => { clearTimeout(t); res("open"); w.close(); }; w.onclose = (e) => { clearTimeout(t); res("close " + e.code + " " + e.reason); }; }), u);
  console.log(u, "=>", r);
}
await b.close();
