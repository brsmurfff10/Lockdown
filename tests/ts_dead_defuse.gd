extends Node
## Bomb planted, then every T dies: one CT should run straight to the bomb and
## defuse, and the others shouldn't all walk over to it.
##   godot --headless --audio-driver Dummy --path . --fixed-fps 60 res://tests/ts_dead_defuse.tscn -- --test [--ab=old_reload]
var fails := 0


func _ready() -> void:
	Game.autoplay = true
	Game.prepare_quick_match("Dustline")
	Game.pending_match.mode = "test"
	var m: Node = load(Game.MATCH_SCENE).instantiate()
	add_child(m)
	while not m.is_live():
		await get_tree().physics_frame
	for f in 600: # Let the CTs get to their spots.
		await get_tree().physics_frame
	var bomb: Vector2 = m.arena.site_center("A")
	m.bomb_carrier = null
	for u: Unit in m.units:
		u.has_bomb = false
	m.bomb_state = m.Bomb.PLANTED
	m.bomb_pos = bomb
	m.bomb_timer = 40.0
	m.bomb_site = "A"
	m.tactics.t_site = "A"
	var cts: Array = m.units.filter(func(u: Unit) -> bool: return u.side == 1 and u.alive)
	var start := {}
	for u: Unit in cts:
		start[u] = u.global_position
	for u: Unit in m.units:
		if u.side == 0 and u.alive:
			u.take_damage(999.0, cts[0])
	var t := 0.0
	var walked := 0.0
	while m.bomb_state == m.Bomb.PLANTED and t < 38.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		for u: Unit in cts:
			if u.alive and u.velocity.length() > 5.0 and u.velocity.length() < u.top_speed() * 0.7:
				walked += 1.0 / 60.0
	for u: Unit in cts:
		print("  %s alive=%s d=%.0f order=%s thought=%s" % [u.data.player_name, u.alive, u.global_position.distance_to(bomb), m.tactics.orders.get(u, {}).get("action", "-"), m.tactics.thought.get(u, "")])
	print("  bomb_state=%d phase=%d" % [m.bomb_state, m.phase])
	var defused: bool = m.bomb_state == m.Bomb.DEFUSED
	var near := 0
	for u: Unit in cts:
		if u.alive and u.global_position.distance_to(bomb) < 250.0 and start[u].distance_to(bomb) > 400.0:
			near += 1
	print("defused %s after %.1fs; CTs that came over to the bomb %d/%d; time spent walking slowly %.1fs" % [defused, t, near, cts.size(), walked])
	_check(defused, "the bomb gets defused")
	_check(near <= 2, "the whole team doesn't walk to the bomb")
	print("ts_dead_defuse: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1
