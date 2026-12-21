extends Node
## "On your screen" for bot spotting means where you can actually see them:
## not under the score bar, not under the corner panels, not a sliver at the edge.
##   godot --audio-driver Dummy --path . res://tests/offscreen_probe.tscn -- --test [--ab=old_offscreen]
var fails := 0


func _ready() -> void:
	Game.autoplay = false
	Game.prepare_quick_match("Dustline")
	Game.pending_match.mode = "test"
	var m: Node = load(Game.MATCH_SCENE).instantiate()
	add_child(m)
	while not m.is_live():
		await get_tree().physics_frame
	var you: Unit = m.user_unit
	var bot: Unit = null
	for u: Unit in m.units:
		if u.side != you.side:
			bot = u
			break
	for i in 30:
		await get_tree().process_frame
	var c: Vector2 = m.camera.get_screen_center_position()
	var z: float = m.camera.zoom.x
	var half: Vector2 = get_viewport().get_visible_rect().size / 2.0 / z
	var cases := [
		["middle of the screen", c + Vector2(0, -half.y * 0.5), true],
		["under the score bar", c + Vector2(0, -half.y + 40.0 / z), false],
		["just below the score bar", c + Vector2(0, -half.y + 120.0 / z), true],
		["a sliver past the bottom edge", c + Vector2(0, half.y - 2.0), false],
		["under the ammo panel", c + Vector2(half.x - 60.0 / z, half.y - 30.0 / z), false],
		["under the radar", c + Vector2(-half.x + 80.0 / z, -half.y + 80.0 / z), false],
		["bottom middle", c + Vector2(0, half.y - 60.0 / z), true],
		["sliver at the right edge", c + Vector2(half.x - 2.0, 0), false],
	]
	for cs: Array in cases:
		bot.global_position = cs[1]
		var on: bool = m.on_users_screen(bot, you)
		_check(Game.ab_flag("old_offscreen") or on == bool(cs[2]), "%s: counts as on screen = %s" % [cs[0], on])
	print("offscreen_probe: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1
