// node gates_read.mjs <gates dir>: one PASS/FAIL line per log (the last tl.verify/1 line of each)
import fs from "node:fs";
const d = process.argv[2];
for (const f of fs.readdirSync(d).filter((x) => x.endsWith(".log")).sort()) {
  const n = f.replace(/\.log$/, "");
  const l = fs.readFileSync(`${d}/${f}`, "utf8").split(/\r?\n/).filter((x) => x.startsWith('{"schema":"tl.verify/1"')).pop();
  if (!l) { console.log(`FAIL ${n} (no verify line)`); continue; }
  const v = JSON.parse(l), r = (v.bot || {}).result || {};
  const h = v.metrics && v.metrics.state_hash ? `${v.metrics.state_hash.slice(0, 12)}@${v.frames} ` : "";
  const why = r.summary || (v.checks || []).filter((c) => !c.ok).map((c) => `${c.id}: ${c.detail}`).join("; ") || (v.errors || []).map((e) => e.message).join("; ");
  console.log(`${v.ok ? "PASS" : "FAIL"} ${n} ${h}${String(why).slice(0, 260)}`);
}
