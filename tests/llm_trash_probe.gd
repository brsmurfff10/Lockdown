extends Node
## Trash talk through the local model (Ollama): sends DMs to a toxic player in
## an "angry" stance and prints what comes back, whether it passes the filter
## (ChatText.llm_ok) and what the player would actually see.
##   godot --headless --audio-driver Dummy --path . res://tests/llm_trash_probe.tscn -- --test [--ab=old_llm]
const MSGS := ["youre actually trash bro", "nice whiff on that awp lol", "how are you even pro", "uninstall the game",
	"your team carried you again", "0-14 again? embarrassing", "you play like a bot", "stick to casuals"]
var _done := false
var _out := ""


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var c := LlmClient.new()
	c.timeout = 60.0
	add_child(c)
	# Warm the model (first load can be slow).
	_done = false
	c.chat("Reply with one word.", "hi", func(t: String) -> void: _done = true, 2)
	while not _done:
		await get_tree().process_frame
	var kept := 0
	for msg: String in MSGS:
		var ln: Array = ChatText.line(ChatText.DM.flame.angry, "toxic", {"me": "you", "target": "you", "name": "vex"}, rng, [])
		var ctx := {"name": "vex", "age": 21, "role": "Entry", "team": "Ironclad", "voice": "toxic", "mood": "frustrated",
			"relation": "rivals", "me": "brsmurf", "stance": "angry", "events": "", "example": String(ln[0]),
			"examples": ChatText.trash_examples(rng, 3)}
		_done = false
		c.chat(ChatText.llm_system(ctx), msg, func(t: String) -> void:
			_out = t
			_done = true, 40)
		while not _done:
			await get_tree().process_frame
		var styled := _out if Game.ab_flag("old_llm") else ChatText.llm_style(_out, "angry", "toxic")
		var ok := Game.ab_flag("old_llm") or (ChatText.llm_ok(_out, "laugh") and ChatText.llm_ok(styled, "angry"))
		var shown := styled if ok and _out != "" else String(ln[0]) + "   [written line kept]"
		if ok and _out != "":
			kept += 1
		print("YOU: %s\n  model: %s\n  %s -> shown: %s\n" % [msg, _out, "OK " if ok else "REJECTED", shown])
	print("llm_trash_probe: model reply kept %d/%d" % [kept, MSGS.size()])
	get_tree().quit()
