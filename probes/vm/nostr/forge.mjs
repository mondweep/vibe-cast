// QD-14: forged / tampered / replayed / unauthorised Nostr events must be rejected by EventBoundary.accept.
import { generateSecretKey, getPublicKey, finalizeEvent } from "nostr-tools/pure";
const dir = process.argv[2];
const { coordinationEvent, EventBoundary } = await import(dir + "/client.mjs");
const k = generateSecretKey(), pk = getPublicKey(k), other = generateSecretKey(); const t = Math.floor(Date.now() / 1000);
const B = () => new EventBoundary({ allowedPubkeys: [pk], clock: () => t });
const good = coordinationEvent(k, "Task", { job: "x" }, t);
const cases = {
  "valid event (control, must ACCEPT)": [good],
  "bad signature (flipped bit)": [{ ...good, sig: (good.sig[0] === "0" ? "1" : "0") + good.sig.slice(1) }],
  "content changed, old sig": [{ ...good, content: good.content.replace('"x"', '"rm -rf"') }],
  "id recomputed? no: id changed only": [{ ...good, id: "0".repeat(64) }],
  "signed by unauthorised key": [coordinationEvent(other, "Task", { job: "x" }, t)],
  "pubkey swapped to allowed key": [{ ...coordinationEvent(other, "Task", { job: "x" }, t), pubkey: pk }],
  "replay (same event twice)": [good, good],
  "stale (10 min old)": [coordinationEvent(k, "Task", { job: "x" }, t - 600)],
  "wrong group tag": [finalizeEvent({ kind: 1, created_at: t, tags: [["t", "other-swarm"]], content: JSON.stringify({ type: "Task" }) }, k)],
};
for (const [name, evs] of Object.entries(cases)) {
  const b = B(); const out = evs.map((e) => { try { b.accept(e); return "ACCEPTED"; } catch (x) { return "rejected: " + x.message; } });
  console.log(name.padEnd(40), out.join(" | "));
}
