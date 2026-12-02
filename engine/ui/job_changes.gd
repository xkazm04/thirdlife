extends RefCounted
## challenge-2026-12-01 ui-A: how each change of a job ends, by the Foreman's own boundary (foreman/src/changeend.ts, the
## Director's ruling of 27 Nov: a change ends at the next promotion, or at a job ending without one, which means it was
## NOT made). The first ending after the change's seq decides it:
##   promoted                       -> "made", with that version
##   job_state done (no promotion)  -> "not made", with the job's reason as "why" (the key is absent without a reason)
##   job_state failed | cancelled   -> that state, with the job's reason as "why"
##   none yet (a pause is none)     -> "in flight"
## A package-level "NOT made" detail is a note, never the ending. Every change ends by this rule: the person's and the
## Foreman's own hand-offs ("[foreman] ..."), and a later change never closes an earlier one (two changes sent before
## one promotion are both in it). The Foreman's twin is changeOutcomes(events) in changeend.ts; both are pinned to one
## corpus, ui/fixtures/changes/endings.json (create_ending_checks.gd case "corpus", foreman change_endings.test.ts).
## Moved out of job_model.gd (its 600-line ratchet).

const ENDINGS: PackedStringArray = ["done", "failed", "cancelled"]


## Closes each row of `changes` ({seq, outcome, version, ...}, from change_requested) by `events`, in place.
static func close(changes: Array, events: Array) -> void:
	for c: Dictionary in changes:
		var at: int = int(c["seq"])
		for e: Dictionary in events:
			if int(e.get("seq", 0)) <= at:
				continue
			var t: String = str(e.get("type", ""))
			if t == "promoted":
				c["outcome"] = "made"
				c["version"] = str(e.get("version", ""))
				break
			if t == "job_state" and str(e.get("state", "")) in ENDINGS:
				var s: String = str(e.get("state", ""))
				c["outcome"] = "not made" if s == "done" else s
				if not str(e.get("reason", "")).is_empty():
					c["why"] = str(e["reason"])
				break
