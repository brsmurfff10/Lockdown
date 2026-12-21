extends Node
## Bots don't save when there's no next round to save for: the last round of a
## half, or when losing this round loses the match. A normal round still saves.
##   godot --headless --audio-driver Dummy --path . --fixed-fps 60 res://tests/last_round_save.tscn -- --test
var fails := 0


func _ready() -> void:
	Game.autoplay = true
	Game.prepare_quick_match("Dustline")
	Game.pending_match.mode = "test"
	var m: Node = load(Game.MATCH_SCENE).instantiate()
	add_child(m)
	while not m.is_live():
		await get_tree().physics_frame
	var tac = m.tactics
	var cases := [["normal round", 2, [0, 1], true], ["last round of the half", m.ROUNDS_PER_HALF, [1, 1], false],
		["CTs one round from winning", m.ROUNDS_PER_HALF + 2, [1, m.ROUNDS_TO_WIN - 1], false]]
	for c: Array in cases:
		m.round_num = int(c[1])
		var ct_team: int = m.team_of_side(1)
		var t_team: int = 1 - ct_team
		m.score[t_team] = int(c[2][0])
		m.score[ct_team] = int(c[2][1])
		# Hopeless for the Ts: two left against five, clock nearly out, bomb far away.
		var saves := 0
		for trial in 20:
			tac.saving.clear()
			m.round_clock = 60.0
			m.round_time_left = 6.0
			var ts: Array[Unit] = []
			var cts: Array[Unit] = []
			for u: Unit in m.units:
				if u.side == 0 and ts.size() < 2:
					ts.append(u)
				elif u.side == 1:
					cts.append(u)
			for u in ts:
				u.data.set_stat("decision", 95)
			tac._t_save_check(ts, cts)
			if tac.saving.has(ts[0]):
				saves += 1
		var want: bool = c[3]
		print("%s: saved %d/20 times" % [c[0], saves])
		_check((saves >= 15) if want else (saves == 0), "%s: %s" % [c[0], "saves" if want else "plays it out"])
	print("last_round_save: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		fails += 1
