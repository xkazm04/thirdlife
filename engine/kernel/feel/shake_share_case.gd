extends SceneTree
## Selftest block 723 (WP-04-09 of plan 04, night of 6 Dec 2026), headless. Prints `SHAKE <case> ok=true|false ...`:
##   share    ctx.cameras.shake_share: the same share from a view 5 m and a view 15 m from the point gives offsets in the
##            ratio 1 to 3, each share * 2 * depth * tan(fov / 2) (fov 50: 0.02 at 5 m = 0.0933 m)
##   subject  with no point the share is measured at the active view's subject (set_subject); with neither, 10 m
##   old      shake(amount, frames) keeps its meaning: the offset is `amount` metres; a weaker shake inside a stronger one
##            running is kept out, also when it comes as a share

var cams: TLCameras


func _initialize() -> void:
	run.call_deferred()


func say(name: String, ok: bool, note: String) -> void:
	print("SHAKE %s ok=%s %s" % [name, "true" if ok else "false", note])


func calm() -> void:
	cams._shake_left = 0
	cams._shake_amount = 0.0


func run() -> void:
	cams = TLCameras.new()
	root.add_child(cams)
	cams.add_view(&"near", Vector3(0, 0, 5), Vector3.ZERO, 50.0)
	cams.add_view(&"far", Vector3(0, 0, 15), Vector3.ZERO, 50.0)
	var want5: float = 0.02 * 2.0 * 5.0 * tan(deg_to_rad(25.0))
	cams.activate(&"near")
	var m5: float = cams.shake_share(0.02, 10, Vector3.ZERO)
	var held5: float = cams._shake_amount
	calm()
	cams.activate(&"far")
	var m15: float = cams.shake_share(0.02, 10, Vector3.ZERO)
	calm()
	say("share", absf(m5 - want5) < 1e-4 and absf(held5 - m5) < 1e-6 and absf(m15 / m5 - 3.0) < 1e-3,
		"near %.4f m (want %.4f) far %.4f m ratio %.3f" % [m5, want5, m15, m15 / maxf(m5, 1e-9)])
	var subject := Node3D.new()
	root.add_child(subject)
	subject.global_position = Vector3(0, 0, -5)          # 10 m from the near view, 20 m from the far one
	cams.set_subject(&"far", subject)
	var ms: float = cams.shake_share(0.02, 10)
	calm()
	cams.activate(&"near")
	var md: float = cams.shake_share(0.02, 10)          # the near view has no subject: 10 m
	calm()
	say("subject", absf(ms - want5 * 4.0) < 1e-4 and absf(md - want5 * 2.0) < 1e-4, "subject at 20 m %.4f m, none (10 m) %.4f m" % [ms, md])
	cams.shake(0.3, 20)
	var big: float = cams._shake_amount
	cams.shake(0.05, 10)
	var kept: float = cams._shake_amount
	cams.shake_share(0.005, 10, Vector3.ZERO)
	var kept2: float = cams._shake_amount
	calm()
	cams.shake(0.05, 8)
	say("old", is_equal_approx(big, 0.3) and is_equal_approx(kept, 0.3) and is_equal_approx(kept2, 0.3) and is_equal_approx(cams._shake_amount, 0.05),
		"0.3 then 0.05 inside it: %.2f, a share inside it: %.2f, alone: %.2f" % [kept, kept2, cams._shake_amount])
	quit()
