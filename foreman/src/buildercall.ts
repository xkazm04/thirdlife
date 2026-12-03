// WP-09-02 (plan 09): a builder round: its feedback, its prompt, the base round and the call (moved from foreman.ts).
import fs from "node:fs";
import path from "node:path";
import { type JobEvent, type PackageSpec } from "./events.js";
import { type RunResult } from "./builder/types.js";
import { deriveBashAllowlist } from "./builder/allowlist.js";
import { type VerifyResult } from "./verifier.js";
import { snapshot } from "./scope.js";
import { cardBriefSection } from "./cards.js";
import { MANIFEST_FILE } from "./manifest.js";
import { builderFeelSection, servesLine } from "./roomtext.js";
import { briefText, critic, render } from "./designer.js";
import { botsBriefText } from "./botsdefault.js";
import { fairChecks, fairText } from "./fairseeds.js";
import { phaseLine } from "./phases.js";
import { coreRouteOf } from "./templates.js";
import { CARTRIDGE_INVALID, startFromBase } from "./coreroute.js";
import { juicePart } from "./juicepass.js";
import { PACK_TEST_FAILED, presentValuesText } from "./p10.js";
import { type ForemanHost } from "./host.js";
import { NOT_LOAD, PACK_STALL, classifyStalls } from "./machine.js";
import { FOREMAN_NOTE, builderConduct, clip } from "./conduct.js";
import { packTest } from "./p10gate.js";
import { queuedDetail, type RoundKind } from "./rounds.js";

/** What goes back to the builder as the next round's prompt, derived from the log alone. */
export function feedback(h: ForemanHost, id: string, round: number): string {
  const parts: string[] = [];
  const p = h.pkg(id);
  if (p.lastAnswer !== undefined) parts.push(`Answer to your question: ${p.lastAnswer}`);
  // Sent back after a merge: no visible change (art pass), or the critic's one extra round.
  const queuedAs = (...kinds: RoundKind[]): string | undefined => queuedDetail(h.log.events, id, round, kinds);
  // N3: re-opened after it was finished (a change request, a changed dependency), or not merged for a kit regression.
  const change = queuedAs("change");
  if (change !== undefined) {
    parts.push(
      `This package was finished and merged. The player now asks for a change, and this package owns the files that must change:\n${change}\n` +
        "Your files are in the working directory as they were merged; the other packages' files are as the pack holds them now. Make the change inside your scope and keep everything else working: your acceptance runs again, and then the acceptance of every package that depends on yours. " +
        "Where the change request and your contract disagree, the change request wins; say what you changed under DEVIATIONS, because the builders of dependent packages read that.",
    ); const juice = juicePart(change); if (juice !== undefined) parts.push(juice); // S2-juice: the standard juice pass, when this change runs it
  }
  const depChanged = queuedAs("dep_changed");
  if (depChanged !== undefined) {
    parts.push(`This package was finished and merged, and has been re-opened:\n${depChanged}\nThe changed files of that package are in your working directory now. Adapt your own files to them (the report is below); do not try to change the other package.`);
  }
  // P10 item 2: re-opened because the final verification of the whole pack failed after this package merged.
  const fin = queuedAs("final_failed");
  if (fin !== undefined) {
    const rel = /\[report: ([^\]]+)\]/.exec(fin)?.[1];
    const body = rel !== undefined ? h.readClipped(h.dir(rel), 12_000) : undefined;
    parts.push(
      `This package was finished and merged, and the WHOLE pack then failed its final verification, so nothing was promoted:\n${fin}\n` +
        "The other packages' files are in your working directory as the pack holds them now. Change your own files so that the check passes again, without undoing what a change request asked for (see the change requests above, if any). You have ONE round for this: your acceptance runs, then every test of the pack with your files merged in, then the final verification again. Say what you changed under DEVIATIONS." +
        (body !== undefined ? `\nReport of the failed check (tl.verify/1):\n${body}` : ""),
    );
  }
  // P10 item 1: the round before was refused because a test of the pack failed with its files merged in.
  const packTest = [...h.s.notes].reverse().find((n) => n.package === id && n.round === round - 1 && n.text.startsWith(`${FOREMAN_NOTE}${PACK_TEST_FAILED}`));
  // E3 of 24 Nov: the round before changed a cartridge the validator refused (coregate.ts): its problems.
  const cart = [...h.s.notes].reverse().find((n) => n.package === id && n.round === round - 1 && n.text.startsWith(`${FOREMAN_NOTE}${CARTRIDGE_INVALID}`));
  if (cart) parts.push(`Round ${round - 1} was not run: ${cart.text.slice(FOREMAN_NOTE.length)}`);
  if (packTest) parts.push(`${packTest.text.slice(FOREMAN_NOTE.length)}\nEvery test of the pack must pass with your files in, not only your own acceptance: the report of the failed test is below. Change YOUR files; you cannot change the other package or its test.`);
  // N3b: a clock-based failure reaches the builder only after the machine was measured; say so.
  const notLoad = [...h.s.notes].reverse().find((n) => n.package === id && n.round === round - 1 && (n.text.startsWith(`${FOREMAN_NOTE}${NOT_LOAD}`) || n.text.startsWith(`${FOREMAN_NOTE}${PACK_STALL}`)));
  if (notLoad) parts.push(`${notLoad.text.startsWith(`${FOREMAN_NOTE}${PACK_STALL}`) ? "The Foreman compared the two runs before reporting this" : "The Foreman measured the machine before reporting this"}: ${notLoad.text.slice(FOREMAN_NOTE.length)}`);
  const kit = queuedAs("kit_regression");
  if (kit !== undefined) parts.push(`Round ${round - 1} passed its checks but was not merged:\n${kit}\nYour files from that round are still in the working directory.`);
  const sentBack = queuedAs("critic", "no_visible_change");
  if (sentBack !== undefined) {
    parts.push(
      `Round ${round - 1} passed the Verifier and was merged, but the package was sent back: ${sentBack}\n` +
        "Your files from that round are still in the working directory. Change them so that the milestone captures (the pack's declared cameras, taken while the bot plays) show the difference. Passing the same checks again without a visible change is not enough.",
    );
  }
  if (round > 1) {
    const prev = round - 1;
    const events = h.log.events;
    const lastRun = [...events].reverse().find((e) => e.type === "builder_run" && e.package === id && e.round === prev);
    if (lastRun && lastRun.type === "builder_run" && lastRun.outcome !== "ok") {
      parts.push(
        `Your previous run (round ${prev}) ended with outcome "${lastRun.outcome}"` +
          (lastRun.outcome === "truncated" ? ": the answer was cut off. Your files are still in the working directory; continue from them." : ".") +
          (lastRun.outcome === "timeout" ? " It ran out of time. Your files are still in the working directory; finish the remaining work." : ""),
      );
    }
    const packPrefix = `reports/${id}-r${prev}-pack-`;
    // A failed run that a later run of the same check overruled (the second run of a clock-based verdict, a retry
    // after "machine busy") is not feedback: only a failure that still stands goes back to the builder (N3b).
    const base = (report: string): string => report.replace(/(\.verdict)?\.json$/i, "").replace(/-s\d+$/, "").replace(/(-(again|retry\d+|starved\d+))+$/, "");
    const mine = events.filter((e): e is Extract<JobEvent, { type: "verify" }> => e.type === "verify" && e.round === prev && (e.package === id || (e.package === undefined && e.report.startsWith(packPrefix))));
    const failing = [...mine].reverse().find((e) => !e.ok && !mine.some((x) => x.ok && x.seq > e.seq && base(x.report) === base(e.report)));
    // N3c: the runs of that check, read again from their reports. If the watchdog stopped them at different frames
    // it was the machine (also in a log written before this rule existed): the builder is told exactly that and
    // is NOT given the report as a failure of its pack.
    const sameCheck = failing ? mine.filter((e) => !e.ok && base(e.report) === base(failing.report)) : [];
    const reread = sameCheck.map((e): VerifyResult | undefined => {
      try {
        const report = JSON.parse(fs.readFileSync(h.dir(e.report), "utf8")) as VerifyResult["report"];
        return report && Array.isArray(report.checks) && Array.isArray(report.errors) ? { verb: e.verb, level: e.level, ok: false, report, reportFile: e.report, verdictFile: e.report, flags: [], summary: "", durationMs: 0 } : undefined;
      } catch {
        return undefined;
      }
    });
    const stalled = reread.length >= 2 && reread.every((r) => r !== undefined) ? classifyStalls(reread as VerifyResult[]) : undefined;
    if (failing && stalled?.verdict === "machine_load") {
      parts.push(
        `Round ${prev} did not pass ${failing.verb} (${failing.level}), but NOT because of your pack: ${stalled.text}\n` +
          "Do not look for a stall in your code or in another package's files, do not ask a question about it and do not restructure anything for it. If an earlier message of the Foreman called this the pack's own time, that was wrong. Check that your files still meet your contract and finish; the same check will simply run again.",
      );
    } else if (failing && failing.type === "verify") {
      const reportAbs = h.dir(failing.report);
      const verdictAbs = reportAbs.endsWith(".verdict.json") ? reportAbs : reportAbs.replace(/\.json$/i, "") + ".verdict.json";
      let notes = "";
      try {
        const v = JSON.parse(fs.readFileSync(verdictAbs, "utf8")) as { notes?: string[]; flags?: string[] };
        notes = [...(v.flags?.length ? [`flags: ${v.flags.join(", ")}`] : []), ...(v.notes ?? [])].join(". ");
      } catch {
        /* the verdict file is a convenience; the report below is the substance */
      }
      let body = "(report file missing)";
      try {
        body = fs.readFileSync(reportAbs, "utf8");
      } catch {
        /* keep the placeholder */
      }
      parts.push(
        `The Verifier did not pass round ${prev}: ${failing.verb} (${failing.level})` +
          `${failing.package === undefined ? " on the whole pack with your files merged in" : " on your workspace"}.` +
          `${notes ? `\nVerifier notes: ${notes}` : ""}\nReport (tl.verify/1):\n${clip(body, 12_000)}\nFix the cause; do not work around the check.`,
      );
    }
  }
  return parts.length > 0 ? parts.join("\n\n") : round === 1 ? "First round: nothing to report yet." : "No report is available for the previous round.";
}

export function buildPrompt(h: ForemanHost, id: string, spec: PackageSpec, round: number, selfCheck: string[]): string {
  const s = h.s;
  const brief = s.brief ? briefText(s.brief) + phaseLine(s, id) + servesLine(s.brief, spec) : "(no brief in the log)";
  return render(h.template, {
    packId: s.packId ?? "",
    title: s.title ?? "",
    brief,
    packageId: id,
    packageTitle: spec.title,
    milestone: spec.milestone,
    deps: spec.deps.length > 0 ? spec.deps.join(", ") : "none",
    contract: spec.contract,
    scope: spec.scope.map((g) => `- ${g}`).join("\n"),
    acceptance:
      [...spec.acceptance.map((a) => `- ${a.verb} (${a.level}) ${a.args.join(" ")}`.trimEnd()), "- then, with your files merged: lint and smoke on the whole pack"].join("\n"),
    selfCheck:
      selfCheck.length > 0
        ? `You may run exactly these commands yourself to check your work (nothing else is allowed in the shell):\n${selfCheck.map((c) => `    ${c}`).join("\n")}`
        : "",
    round: String(round),
    roundLimit: String(Math.max(round, h.cap(id))),
    changes:
      (h.pkg(id).changes ?? []).length > 0
        ? `\n## Change requests from the player (made after this package was first finished; they are part of your brief, newest last, and win over the contract where the two disagree)\n${(h.pkg(id).changes ?? []).map((c, i) => `${i + 1}. ${c}`).join("\n")}\n${botsBriefText(h.s.notes, id)}${presentValues(h, id, spec)}`
        : "",
    depNotes: h.depNotesText(id),
    timeLimit: `${Math.max(1, Math.round(h.o.builderTimeoutMs / 60_000))} minutes`,
    feedback: `${feedback(h, id, round)}${fairText(h.gateHost, id)}`, // D27b item 32: the measure, per seed
    packContract: h.packContract,
    manifest: h.wsManifestText(id).trimEnd(),
    registers: JSON.stringify(spec.registers ?? {}),
    optionalFields: h.optionalFieldsText(),
    reference: h.referenceText(),
    card: cardBriefSection(h.refDir(), s.card),
    feel: s.brief?.design !== undefined ? builderFeelSection(s.brief.concept?.template) : "",
  });
}

/** P10 item 3: the values a change request is measured against, read from the package's workspace (or pack/). */
export function presentValues(h: ForemanHost, id: string, spec: PackageSpec): string {
  const ws = h.wsDir(id);
  const text = presentValuesText(fs.existsSync(path.join(ws, MANIFEST_FILE)) ? ws : h.dir("pack"), spec.scope);
  return text === "" ? "" : `\n${text}\n`;
}

/**
 * E3 of 24 Nov: a "start from the base" package (kind "base", coreroute.ts) is the Foreman's own round: the job's copy
 * of the base goes into the workspace, and the round is verified and merged like a builder's. No builder, no tokens.
 */
export function baseRound(h: ForemanHost, id: string, spec: PackageSpec, round: number): RunResult { // the Foreman method startFromBase (renamed: coreroute.ts owns that name)
  const r = startFromBase(h.wsDir(id), h.refDir(), h.dir("pack"), spec, h.s.plan, coreRouteOf(h.s.brief?.concept?.template));
  h.append({ type: "note", package: id, round, text: `${FOREMAN_NOTE}${r.text}` });
  return r.ok ? { ok: true, outcome: "ok", raw: { foreman: "base", files: r.files }, durationMs: 0 } : { ok: false, outcome: "refused", raw: { foreman: "base" }, durationMs: 0, error: { kind: "refusal", message: r.text } };
}

export async function callBuilder(h: ForemanHost, id: string, spec: PackageSpec, round: number): Promise<RunResult> {
  const ws = h.wsDir(id);
  const derived = deriveBashAllowlist(h.o.verifier.location, [...spec.acceptance, ...fairChecks(h.gateHost, id)].map((a) => ({ ...a, args: h.o.verifier.argsFor(a.verb, a.args) })), ws, h.dir("reports", `self-${id}`)); // D27b item 32: a fairness tuner may run the hand check
  for (let attempt = 1; ; attempt++) {
    const prompt = buildPrompt(h, id, spec, round, derived.commands);
    const refBefore = fs.existsSync(h.refDir()) ? snapshot(h.refDir()) : undefined;
    fs.mkdirSync(h.dir("reports", `self-${id}`), { recursive: true });
    const res = await h.o.builder.run({
      prompt,
      mode: "edit",
      cwd: ws,
      timeoutMs: h.o.builderTimeoutMs,
      ...(h.o.model ? { model: h.o.model } : {}),
      ...(derived.allow.length > 0 ? { bash: { allow: derived.allow, deny: derived.deny } } : {}),
      ...(refBefore ? { addDirs: [h.refDir()] } : {}),
      meta: { role: "builder", package: id, round },
    });
    // The reference copy is outside the workspace but inside the builder's reach: a write there is recorded.
    const refTouched = refBefore && JSON.stringify(refBefore) !== JSON.stringify(snapshot(h.refDir()));
    const conduct = builderConduct(res.raw);
    if (refTouched) {
      // Put the reference copy back as it was, so the next builder reads the real thing.
      conduct.notes.push("the builder changed files under ref/ (outside its workspace); the reference copy was restored");
      fs.rmSync(h.refDir(), { recursive: true, force: true });
      h.prepareReference();
    }
    const transcript = h.reportPath(`${id}-r${round}-builder`);
    fs.mkdirSync(path.dirname(transcript), { recursive: true });
    fs.writeFileSync(
      transcript,
      JSON.stringify(
        {
          schema: "tl.foreman.transcript/1",
          adapter: h.o.builder.name,
          package: id,
          round,
          attempt,
          mode: "edit",
          cwd: ws,
          timeoutMs: h.o.builderTimeoutMs,
          bash: { allow: derived.allow, deny: derived.deny, rejected: derived.rejected },
          conduct,
          prompt,
          result: { ok: res.ok, outcome: res.outcome, text: res.text, json: res.json, error: res.error, tokensIn: res.tokensIn, tokensOut: res.tokensOut, durationMs: res.durationMs, observed: res.observed },
          raw: res.raw,
        },
        null,
        1,
      ) + "\n",
    );
    h.append({
      type: "builder_run",
      package: id,
      round,
      adapter: h.o.builder.name,
      mode: "edit",
      model: res.model ?? h.o.model ?? "default",
      outcome: res.outcome,
      durationMs: Math.max(0, Math.round(res.durationMs)),
      ...(res.tokensIn !== undefined ? { tokensIn: res.tokensIn } : {}),
      ...(res.tokensOut !== undefined ? { tokensOut: res.tokensOut } : {}),
      ...(res.tokensCacheRead !== undefined ? { tokensCacheRead: res.tokensCacheRead } : {}),
      transcript: h.rel(transcript),
    });
    // What the child itself reports beats what we inferred from outside: a contradiction is logged at once.
    const seen = res.observed?.billingMode;
    if (seen !== undefined && h.s.billing && seen !== h.s.billing.mode) {
      h.append({
        type: "billing",
        adapter: h.o.builder.name,
        mode: seen,
        evidence: `the CLI's own init event reports apiKeySource=${res.observed?.apiKeySource ?? "?"}, which contradicts the probe`,
      });
    }
    if (res.outcome === "error" && res.error?.kind === "rate_limit" && attempt <= h.o.rateLimitRetries) {
      const waitMs = res.error.retryAfterMs ?? h.o.rateLimitBackoffMs * 2 ** (attempt - 1);
      const reason = `rate_limit: ${clip(res.error.message, 200)}`;
      h.append({ type: "package_state", package: id, state: "blocked", round, cause: "budget", detail: reason });
      await h.gate.pauseFor(reason, waitMs);
      await h.gate.wait();
      h.append({ type: "package_state", package: id, state: "running", round, detail: "retry after rate limit" });
      continue;
    }
    return res;
  }
}
