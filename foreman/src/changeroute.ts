// WP-09-02 (plan 09): a person's change requests routed to packages (moved from foreman.ts).
import { changeReason } from "./joblog.js";
import { NEW_PACKAGE, grow, ownerOrNew } from "./grow.js";
import { botsEvents, botsPlanOf } from "./botsdefault.js";
import { rivalSplit } from "./rivals.js";
import { playSplit } from "./playsplit.js";
import { readOr, textSplit } from "./textowner.js";
import { cartridgeChange, jobCore } from "./coregate.js";
import { changeCandidates, coreChangeOwner, skinSplit } from "./coreowner.js";
import { juiceNoteFor } from "./juicepass.js";
import { skinPartText } from "./skintext.js";
import { type ForemanHost } from "./host.js";
import { FOREMAN_NOTE, clip } from "./conduct.js";
import { CHANGE_ROUND } from "./rounds.js";

/**
 * N3 item 1: every change request that has no `reopened` yet. With a package named, that package is the owner;
 * without one the Planner is asked which package owns the problem (one short generate call). The owner is
 * re-opened: the text joins its brief, it runs its normal rounds, and after its merge every package that depends
 * on it is verified again (reverifyDependants).
 */
export async function applyChangeRequests(h: ForemanHost, running?: ReadonlyMap<string, unknown>): Promise<number> {
  let applied = 0;
  for (const c of h.s.changes.filter((x) => x.state === "pending")) {
    // P10 item 4: a request that arrives while its package is being built waits until that package is finished.
    if (!h.changeReady(c, running)) continue;
    let owner = c.package;
    let how = "the request names the package";
    if (owner === undefined) {
      // The Planner is asked ONCE per request in a run; the answer is kept while the request waits for its package.
      let known = h.askedOwners.get(c.seq);
      if (known === undefined) {
        const model = h.o.plannerModel ?? h.o.model;
        const cands = changeCandidates(h.packageLines(), h.s.plan, jobCore(h.gateHost)); const res = await ownerOrNew(h.o.builder, { sentence: h.s.sentence ?? "", title: h.s.title ?? "", text: c.text, packages: cands }, model ? { model } : {}); h.logGenerateCalls(res.calls, model);
        const bots = res.ok ? botsPlanOf(res.value, cands) : undefined; // S1-bots A: a new move tells the bots by default
        known = res.ok
          ? { owner: res.value.package, how: res.value.package === NEW_PACKAGE ? clip(res.value.reason, 200) : `the Planner names the package: ${clip(res.value.reason, 200)}`, ...(bots ? { bots } : {}) }
          : { owner: h.rootId(), how: `the Planner gave no usable answer (${clip(res.reason, 160)}), so the root package takes it` };
        h.askedOwners.set(c.seq, known);
      }
      owner = known.owner;
      how = known.how;
      if (owner === NEW_PACKAGE) {
        // E4: no package's files hold the request: the plan grows (grow.ts), once no builder runs
        if (running !== undefined) continue;
        const g = await grow(h.growHost, c, how);
        if ("added" in g) {
          applied += 1;
          continue;
        }
        owner = h.rootId();
        how = `${g.reason}, so the root package takes it`;
        h.askedOwners.set(c.seq, { owner, how });
      }
      const moved = coreChangeOwner(h.s.plan, jobCore(h.gateHost), owner, c.text); // E3f (E5b job 2): never the base on a core
      if (moved.why !== undefined) [owner, how] = [moved.owner, `${how}; ${moved.why}`];
      // Asked while other packages ran: the package it names must be finished and idle as well, or the request waits.
      if (!h.changeReady({ ...c, package: owner }, running)) continue;
    }
    const sk = c.text.startsWith(FOREMAN_NOTE) ? undefined : skinSplit(h.s.plan, owner, c.text); // H1h: the game's text (title, tagline, names, commentary) goes to the skin's owner
    const text = sk === undefined ? c.text : sk.rest === "" ? ([owner, how] = [sk.to, `${how}; ${sk.why}`], c.text) : (h.append({ type: "change_requested", package: sk.to, text: skinPartText(c.seq, sk.why, sk.skinText) }), (how = `${how}; ${sk.why}`), sk.rest);
    const ps = textSplit(h.s.plan, (f) => readOr(h.dir("pack", ...f.split("/"))), owner, c.seq, text) ?? playSplit(h.s.plan, jobCore(h.gateHost), owner, c.seq, text); if (ps !== undefined && !h.changeReady({ ...c, package: ps.owner }, running)) continue; if (ps !== undefined) ([owner, how] = [ps.owner, `${how}; ${ps.why}`], ps.draw !== undefined && h.append({ type: "change_requested", package: ps.draw.package, text: ps.draw.text })); const rv = new Set<string>(); if (!c.text.startsWith(FOREMAN_NOTE)) for (const r of rivalSplit(h.s.plan, (x) => h.s.packages[x]?.mergedFiles, owner, c.seq, text)) (h.append({ type: "change_requested", package: r.package, text: r.text }), rv.add(r.package), (how = `${how}; ${r.why}`)); // D27 item 1: the rivals' words reach every package that drives a bot; D27 T3 items 37, 45: on a core the play goes to the cartridge first, and quoted words to the package whose file holds them
    h.reopen(owner, `${changeReason(c.seq)}; ${how}: ${clip(text, 300)}`, `${CHANGE_ROUND}: ${text}`); const bp = c.package === undefined ? h.askedOwners.get(c.seq)?.bots : undefined; if (bp !== undefined) { const ev = botsEvents(bp, owner, c.seq, text); if (ev.note !== undefined) h.append({ type: "note", package: owner, round: h.pkg(owner).round, text: ev.note }); for (const w of ev.wires) if (bp.mode !== "said" || !rv.has(w.package)) h.append({ type: "change_requested", package: w.package, text: w.text }); } const juiced = juiceNoteFor(text, owner); if (juiced !== undefined) h.append({ type: "note", package: owner, round: h.pkg(owner).round, text: juiced }); // S1-bots A (botsdefault.ts); words that name the bots already reached a package as its rivals' part (D27 item 1) get no second wire; S2-juice: the pass goes with it, or (arm B) is offered
    await cartridgeChange(h.gateHost, owner, h.pkg(owner).round, text); // E3b: on a core, a cartridge diff first (coregate.ts)
    applied += 1;
  }
  return applied;
}
