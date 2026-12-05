extends Node
## WP-04-01: one feedback call of every ledger channel at a fixed frame, so a bot can read the rows back
## (`TLFeel.rows`, `answers`, `first_answer`, `count`). Nothing here feeds the simulation but the hit-stop at frame 40,
## which is the walker's own state (TLHit.impact), as in any game.
const BED := "res://cores/rink/audio/crowd/CRD_Bed_b_lp3000.ogg"
const LINE := "res://cores/rink/audio/vo/VO_Commentator_ability_hip_check_01.ogg"
const LAST := 70
var ctx
var walker: TLBiped
var ribbon: Node3D = null


func _pack_setup(c) -> void:
	ctx = c
	ctx.root.add_child(TLBodies.ground(Vector2(8, 8), "concrete"))
	walker = TLBiped.create({"name": "Walker", "position": Vector3(0, 0.01, 0), "mode": "walk"})
	ctx.root.add_child(walker)
	ctx.cameras.add_view(&"play", Vector3(0, 1.6, 6), Vector3(0, 1.0, 0), 40.0)
	ctx.cameras.set_subject(&"play", walker)


func _pack_start() -> void:
	pass


func _pack_tick(frame: int) -> void:
	match frame:
		10:
			TLAudio.play(&"beep", null, -3.0)
		12:
			TLSound.loop(&"bed", BED, {"channel": "crowd", "db": -12.0})
		14:
			TLSound.say(LINE, {"db": -2.0})
		16:
			TLSound.stop_loop(&"bed", 6)       # a stop is not a row
		20:
			ctx.cameras.shake(0.1, 12)
		22:
			ctx.cameras.shake(0.05, 6)         # a weaker shake the running one overrides: still a row
		30:
			TLVfx.burst(&"sparks", Vector3(0, 1, 0), ctx.root, {"scale": 0.5})
		32:
			TLVfx.squash(walker.rig, 0.2, 12)
		34:
			ribbon = TLVfx.trail(walker, {"width": 0.2})
		40:
			TLHit.impact(null, walker, 6)
		44:
			if ribbon != null:
				ribbon.queue_free()
				ribbon = null
		50:
			TLFeel.note(&"word", "ROUND", 1.0)
			TLFeel.note(&"hold", "bump", 3.0)
			TLFeel.note(&"lens", "zoom", 0.5)
		60:
			TLAudio.play(&"hit_metal")
			ctx.cameras.shake(0.2, 10)


func _pack_state() -> Dictionary:
	return {"frame_done": ctx.frame >= LAST}
