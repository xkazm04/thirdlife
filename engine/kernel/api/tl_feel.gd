class_name TLFeel
extends RefCounted
## The feedback ledger (kernel 1.34, WP-04-01): every feedback call a pack makes is one row `[frame, channel, name,
## amount]` in its context, also headless, so a bot can count what answered a press or a hit and how fast.
## Capability: none (reading the ledger and `note` work in every pack).
##
##   TLFeel.answers(hit_frame)            # {&"sound": 1, &"stop": 1, &"burst": 1}: channels that answered in 2 frames
##   TLFeel.first_answer(press_frame)     # frames from the press to the first row, -1 when none came in 12 frames
##   TLFeel.note(&"word", "PARRY")        # feedback only the pack knows (a banner word, a picture hold, a lens move)
##
## The kernel writes the rows of its own calls: TLAudio.play and a contact sound (`sound`: the preset, the dB), TLSound
## (`sound` / `loop` / `voice`: the clip, the dB; a stop is not a row), ctx.cameras.shake (`shake`: metres, every call,
## also one a running stronger shake overrides), TLVfx.burst / attach (`burst`: the preset, the scale), TLVfx.squash
## (`squash`: the amount), TLVfx.trail (`trail`: the width), TLHit.impact (`stop`: the frames set).
## The ledger is never state: nothing hashed reads it. Past MAX_ROWS rows a pack's further rows are dropped.

const CHANNELS: PackedStringArray = ["sound", "loop", "voice", "stop", "shake", "burst", "squash", "trail", "word", "hold", "lens"]
const NOTE_CHANNELS: PackedStringArray = ["word", "hold", "lens"]
const MAX_ROWS: int = 20000


## The rows of frames `from_frame` .. `to_frame` (both included; -1 = to the end), oldest first: [frame, channel, name, amount].
static func rows(from_frame: int = 0, to_frame: int = -1) -> Array:
	var out: Array = []
	for r: Array in _rows_of(TLContext.current):
		var f: int = int(r[0])
		if f >= from_frame and (to_frame < 0 or f <= to_frame):
			out.append(r.duplicate())
	return out


## Channel -> count of rows in frames `frame` .. `frame + window` (both included). Channels with no row are absent.
static func answers(frame: int, window: int = 2) -> Dictionary:
	var out: Dictionary = {}
	for r: Array in _rows_of(TLContext.current):
		var f: int = int(r[0])
		if f >= frame and f <= frame + window:
			out[r[1]] = int(out.get(r[1], 0)) + 1
	return out


## Frames from `frame` to the first row at or after it, -1 when no row came within `max_wait` frames.
static func first_answer(frame: int, max_wait: int = 12) -> int:
	for r: Array in _rows_of(TLContext.current):
		var f: int = int(r[0])
		if f >= frame and f <= frame + max_wait:
			return f - frame
	return -1


## Rows of a channel, of one name only when `name` is given.
static func count(channel: StringName, name: String = "") -> int:
	var n: int = 0
	for r: Array in _rows_of(TLContext.current):
		if r[1] == channel and (name.is_empty() or String(r[2]) == name):
			n += 1
	return n


## A row for feedback only the pack knows: `word` (a banner, a caption), `hold` (a held picture: amount = frames),
## `lens` (a zoom or a lens kick of the pack's own). Any other channel is an error (the kernel writes those itself).
static func note(channel: StringName, name: String = "", amount: float = 0.0) -> void:
	if not NOTE_CHANNELS.has(String(channel)):
		push_error("TLFeel.note: channel '%s' is the kernel's or unknown (a pack notes: %s)" % [channel, ", ".join(NOTE_CHANNELS)])
		return
	_row(TLContext.current, channel, StringName(name), amount)


## Kernel door: one row in `ctx`'s ledger (no context: no row; a kernel tool has no ledger).
static func _row(ctx: TLContext, channel: StringName, name: StringName, amount: float) -> void:
	if ctx == null or ctx.feel_rows.size() >= MAX_ROWS:
		return
	ctx.feel_rows.append([ctx.frame, channel, name, amount])


static func _rows_of(ctx: TLContext) -> Array:
	return ctx.feel_rows if ctx != null else []
