extends "support/player.gd"
## Stair step 5, the first 30 seconds (G-arsenal, 29-30 Nov 2026): HOME's PLAY NOW at ROOKIE, then a newcomer's hand
## (TLHand newcomer: reacts in 14-23 f, a cursor that lags and misses, lapses) through the keys the controls panel names,
## for 30 seconds of play. Held, as a newcomer must meet it: the puck on his blade inside 10 s; a shot of his own inside
## 30 s; every shot he lets go leaves (no left button wound up for nothing); he is on the ice more than he is down.

const PLAY_FRAMES: int = 1800


func _init() -> void:
	HAND = "newcomer"
	LEVEL = "rookie"
	MAX_FRAMES = PLAY_FRAMES


func _bot_result() -> Dictionary:
	var r: Dictionary = super._bot_result()
	var c: Dictionary = n
	var first_touch: int = int(c["first_touch"])
	var first_shot: int = int(c.get("first_shot", -1))
	# the refusals as the game counts them from the keys that reached it (main.gd _shot_answer: the button let go with the puck
	# his, a charge built, and no shot): step 5 (30 Nov) moved this from the player's own count, which timed from its intent
	# to let go (the hand lets go 14-23 frames later, and the game's release wait may hold it 12 more)
	var refused: int = int(ctx.root.get_meta(&"refused_shots", 0))
	var ok: bool = done and first_touch > 0 and first_touch <= 600 and first_shot > 0 and first_shot <= PLAY_FRAMES and refused == 0 \
		and int(c["down_frames"]) < PLAY_FRAMES / 4
	r["ok"] = ok
	r["summary"] = "first 30 s at rookie (newcomer): first touch %.1f s, first shot %s, %d shots left his blade (%d let go and refused), %d carries, %d taken off him, down %d times (%.1f s), score %d:%d; hints: %s" % [
		first_touch / 60.0, ("%.1f s" % (first_shot / 60.0)) if first_shot > 0 else "none", int(c.get("shot_events", 0)), refused, int(c["carries"]),
		int(c["takes_against"]), int(c["downs"]), int(c["down_frames"]) / 60.0, int(r["goals"]), int(r["against"]), ", ".join(PackedStringArray(hints.slice(0, 6)))]
	return r
