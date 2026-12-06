export const summary = "gate one game: tl pack check <dir|name> [--verbs lint,smoke,bot,invariants] [--test tests/x.gd]";
// WP-06-06: the units of the gate's `packs` step for one pack, through the same core (gatePacks): one PASS / FAIL / NOT RUN line
// per unit and the tl.devx/1 line last. Outputs under .tl/pack-check/<pack>/. No gate history row: a partial run must never
// become a count baseline. A bare name resolves to engine/packs/<name>, then engine/seeds/<name>.
// WP-06-07: the run's hash rows go to .tl/gate-packs/hashes.observed.json and one `hashes:<pack>` line compares them with
// devx/hashes/<pack>.json (a moved row is a FAIL; accept a reasoned move with `tl hashes accept --pack <name> --why ...`).
import fs from "node:fs";
import path from "node:path";
import * as realCtx from "../ctx.mjs";
import { compareHashes, gatePacks, machineNow, unitsOf } from "../gate/steps/packs.mjs";
import { couldNotRun, emit, usage } from "../verdict.mjs";

const VERBS = ["lint", "smoke", "bot", "invariants"];
const HELP = "tl pack check <dir|name> [--verbs lint,smoke,bot,invariants] [--test tests/x.gd]";

export function parseArgs(args) {
  const o = { sub: args[0], target: null, verbs: VERBS.slice(), test: null };
  for (let i = 1; i < args.length; i++) {
    const a = args[i];
    const val = (name) => { const v = a.startsWith(name + "=") ? a.slice(name.length + 1) : args[++i]; if (v === undefined) throw new Error(`${name} needs a value`); return v; };
    if (a === "--verbs" || a.startsWith("--verbs=")) o.verbs = String(val("--verbs")).split(",").map((s) => s.trim()).filter(Boolean);
    else if (a === "--test" || a.startsWith("--test=")) o.test = val("--test");
    else if (a.startsWith("--")) throw new Error(`unknown option '${a}'`);
    else if (!o.target) o.target = a;
    else throw new Error(`one pack at a time ('${o.target}', then '${a}')`);
  }
  if (o.sub !== "check") throw new Error(`unknown verb '${o.sub ?? ""}' (have: check)`);
  if (!o.target) throw new Error("name a pack");
  const bad = o.verbs.filter((v) => !VERBS.includes(v));
  if (bad.length || !o.verbs.length) throw new Error(`unknown verb(s) '${bad.join(", ")}' (have: ${VERBS.join(", ")})`);
  return o;
}

/** <dir|name> -> the pack directory, or null. */
export function resolvePack(target, { REPO, ENGINE }) {
  const isPath = /[\\/]/.test(target);
  const cands = isPath ? [path.resolve(REPO, target)] : [path.join(ENGINE, "packs", target), path.join(ENGINE, "seeds", target)];
  return cands.find((d) => fs.existsSync(path.join(d, "pack.json"))) ?? null;
}

/** The units of one pack, filtered by --verbs and --test (a broken manifest stays: it is a failed unit). */
export function unitsFor(dir, { verbs, test }) {
  return unitsOf(dir).filter((u) => {
    if (u.error) return true;
    const kind = u.verb.startsWith("bot:") ? "bot" : u.verb;
    if (!verbs.includes(kind)) return false;
    return !(test && kind === "bot" && u.args[0] !== `--test=${test}`);
  });
}

export async function execute(args, deps = {}) {
  const ctx = deps.ctx ?? realCtx;
  let o;
  try { o = parseArgs(args); } catch (e) { return usage("pack", `tl pack: ${e.message}; ${HELP}`); }
  const dir = resolvePack(o.target, ctx);
  if (!dir) return couldNotRun("pack", `tl pack check: no pack.json for '${o.target}' (engine/packs/<name>, engine/seeds/<name>, or a directory)`);
  const units = unitsFor(dir, o);
  if (!units.length) return couldNotRun("pack", `tl pack check: no unit of ${path.basename(dir)} matches --verbs ${o.verbs.join(",")}${o.test ? ` --test ${o.test}` : ""}: nothing to check`);
  if (!ctx.resolveGodot()) return couldNotRun("pack", "tl pack check: no Godot found: set TL_GODOT or .tl/local.json (tl doctor)");
  const name = path.basename(dir);
  const out = path.join(ctx.REPO, ".tl", "pack-check", name);
  fs.mkdirSync(out, { recursive: true });
  for (const f of fs.readdirSync(out)) if (f.endsWith(".log")) fs.rmSync(path.join(out, f));
  const tl = path.join(ctx.ENGINE, "tools", "tl.sh");
  const res = await gatePacks([dir],
    (d, verb, a) => ctx.bash(tl, [verb, `--pack=${d}`, ...a], { cwd: ctx.REPO, timeout: 20 * 60 * 1000 }),
    (n, text) => fs.writeFileSync(path.join(out, n), text),
    { machine: deps.machine ?? ctx.machine ?? machineNow, unitsFor: () => units });
  const steps = units.map((u) => {
    const f = res.failures.find((x) => x.verb === u.verb), nj = res.notJudged.find((x) => x.verb === u.verb);
    const s = res.summary.find((x) => x.verb === u.verb), rt = res.retried.find((x) => x.verb === u.verb);
    const detail = f ? f.why : nj ? nj.why : `${s?.hash ?? "-"}@${s?.frames ?? "-"}${rt ? ` (flaky-retry-passed: ${rt.why})` : ""}`;
    console.log(`${f ? "FAIL" : nj ? "NOT RUN" : "PASS"}  ${`${name} ${u.verb}`.padEnd(40)} ${detail}`.trimEnd());
    return { id: `${name}.${u.verb}`, ok: !f && !nj, ...(nj ? { not_run: true } : {}), detail };
  });
  const h = compareHashes(ctx.REPO, res.observed, deps.machineId ?? ctx.machineId);
  const hj = h.judged[0], hashOk = !h.errors.length && hj?.j.status !== "moved";
  const hashLine = h.errors.length ? { status: "FAIL", text: `hash ledger unreadable: ${h.errors[0]}` } : hj.line;
  console.log(`${hashLine.status}  ${`hashes:${name}`.padEnd(40)} ${hashLine.text}`);
  steps.push({ id: `hashes:${name}`, ok: hashOk, detail: hashLine.text });
  const exit = res.failures.length || !hashOk ? 1 : res.notJudged.length ? 2 : 0;
  return emit("pack", exit, { pack: path.relative(ctx.REPO, dir).split(path.sep).join("/"), found: res.found, completed: res.completed, steps,
    output: path.relative(ctx.REPO, out).split(path.sep).join("/") });
}

export async function run(args, ctx) { return execute(args, { ctx }); }
