extends Node

signal stats_changed
signal dialogue_requested(speaker: String, lines: Array)
signal boss_started(boss_name: String, max_hp: int)
signal boss_hp_changed(current_hp: int, max_hp: int)
signal boss_defeated(boss_name: String)
signal boss_reset
signal interact_prompt_changed(text: String)
signal demo_completed

const SAVE_PATH := "user://el_legado_save.json"
const SETTINGS_PATH := "user://el_legado_settings.json"

var player_max_hp: int = 100
var player_hp: int = 100
var has_machete: bool = true
var checkpoint_position: Vector2 = Vector2(120, 276)
var current_chapter: String = "Prólogo y Capítulo I: La Finca y La Quebrada"
var current_level_path: String = "res://scenes/levels/Nivel01_FincaYQuebrada.tscn"
var marks_unlocked: int = 0
var coffee_collected: int = 0
var flowers_collected: int = 0
var clues_found: Array[String] = []
var llorona_defeated: bool = false
var patasola_defeated: bool = false
var mohan_defeated: bool = false
var silbon_defeated: bool = false
var diablo_defeated: bool = false
var elapsed_time: float = 0.0
var is_dialogue_active: bool = false
var is_in_gameplay: bool = false

var settings := {
	"master_volume": 0.85,
	"music_volume": 0.70,
	"sfx_volume": 0.85,
	"fullscreen": false,
	"controls": {
		"move_left": KEY_A,
		"move_right": KEY_D,
		"move_up": KEY_W,
		"move_down": KEY_S,
		"jump": KEY_SPACE,
		"run": KEY_SHIFT,
		"attack": KEY_J,
		"heavy_attack": KEY_K,
		"interact": KEY_E,
	}
}

func _ready() -> void:
	_ensure_input_actions()
	load_settings()
	apply_settings()

func _process(delta: float) -> void:
	if is_in_gameplay and not get_tree().paused and not is_dialogue_active:
		elapsed_time += delta

func _ensure_input_actions() -> void:
	var defaults := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE, KEY_W, KEY_UP],
		"run": [KEY_SHIFT],
		"attack": [KEY_J, KEY_Z],
		"heavy_attack": [KEY_K, KEY_X],
		"interact": [KEY_E, KEY_F],
		"pause": [KEY_ESCAPE],
	}
	for action_name in defaults.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			for keycode in defaults[action_name]:
				var ev := InputEventKey.new()
				ev.keycode = keycode
				InputMap.action_add_event(action_name, ev)

func rebind_action(action_name: String, keycode: int) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	InputMap.action_erase_events(action_name)
	var ev := InputEventKey.new()
	ev.keycode = keycode
	InputMap.action_add_event(action_name, ev)
	_add_secondary_keys(action_name, keycode)
	settings["controls"][action_name] = keycode
	save_settings()


func _add_secondary_keys(action_name: String, primary_code: int) -> void:
	var extras := {
		"move_left": [KEY_LEFT],
		"move_right": [KEY_RIGHT],
		"move_up": [KEY_UP],
		"move_down": [KEY_DOWN],
		"jump": [KEY_W, KEY_UP],
		"attack": [KEY_Z],
		"heavy_attack": [KEY_X],
		"interact": [KEY_F],
	}
	for code in extras.get(action_name, []):
		if code != primary_code:
			_add_extra_key(action_name, code)

func _add_extra_key(action_name: String, keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	InputMap.action_add_event(action_name, ev)

func get_action_key_label(action_name: String) -> String:
	var code: int = int(settings["controls"].get(action_name, KEY_NONE))
	if code == KEY_NONE:
		return "-"
	return OS.get_keycode_string(code)

func reset_new_game() -> void:
	player_hp = player_max_hp
	has_machete = true
	current_chapter = "Prólogo y Capítulo I: La Finca y La Quebrada"
	current_level_path = "res://scenes/levels/Nivel01_FincaYQuebrada.tscn"
	checkpoint_position = Vector2(120, 298)
	marks_unlocked = 0
	coffee_collected = 0
	flowers_collected = 0
	clues_found.clear()
	llorona_defeated = false
	patasola_defeated = false
	mohan_defeated = false
	silbon_defeated = false
	diablo_defeated = false
	elapsed_time = 0.0
	is_dialogue_active = false
	save_game()
	stats_changed.emit()


func start_chapter(chapter_name: String, level_path: String, spawn_pos: Vector2) -> void:
	current_chapter = chapter_name
	current_level_path = level_path
	checkpoint_position = spawn_pos
	player_hp = player_max_hp
	is_dialogue_active = false
	save_game()
	stats_changed.emit()


func unlock_mark(mark_index: int) -> void:
	marks_unlocked = max(marks_unlocked, mark_index)
	stats_changed.emit()
	save_game()

func set_checkpoint(pos: Vector2) -> void:
	checkpoint_position = pos
	player_hp = player_max_hp
	save_game()
	stats_changed.emit()

func add_coffee() -> void:
	coffee_collected += 1
	flowers_collected = coffee_collected
	player_hp = min(player_max_hp, player_hp + 20)
	stats_changed.emit()
	save_game()


func add_flower() -> void:
	add_coffee()

func register_clue(clue_id: String) -> void:
	if not clues_found.has(clue_id):
		clues_found.append(clue_id)
		stats_changed.emit()
		save_game()

func request_dialogue(speaker: String, lines: Array) -> void:
	is_dialogue_active = true
	dialogue_requested.emit(speaker, lines)

func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> void:
	var data := {
		"chapter": current_chapter,
		"level_path": current_level_path,
		"checkpoint_x": checkpoint_position.x,
		"checkpoint_y": checkpoint_position.y,
		"player_hp": player_hp,
		"marks_unlocked": marks_unlocked,
		"coffee_collected": coffee_collected,
		"flowers_collected": coffee_collected,
		"clues_found": clues_found,
		"llorona_defeated": llorona_defeated,
		"patasola_defeated": patasola_defeated,
		"mohan_defeated": mohan_defeated,
		"silbon_defeated": silbon_defeated,
		"diablo_defeated": diablo_defeated,
		"elapsed_time": elapsed_time,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "	"))
		f.close()

func load_game() -> bool:
	if not has_save_file():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	current_chapter = str(parsed.get("chapter", current_chapter))
	current_level_path = str(
		parsed.get("level_path", "res://scenes/levels/Nivel01_FincaYQuebrada.tscn")
	)
	checkpoint_position = Vector2(
		float(parsed.get("checkpoint_x", 120.0)),
		float(parsed.get("checkpoint_y", 298.0))
	)
	player_hp = int(parsed.get("player_hp", player_max_hp))
	if player_hp <= 0:
		player_hp = player_max_hp
	marks_unlocked = int(parsed.get("marks_unlocked", 0))
	coffee_collected = int(
		parsed.get("coffee_collected", parsed.get("flowers_collected", 0))
	)
	flowers_collected = coffee_collected
	clues_found.clear()
	for c in parsed.get("clues_found", []):
		clues_found.append(str(c))
	llorona_defeated = bool(parsed.get("llorona_defeated", false))
	patasola_defeated = bool(parsed.get("patasola_defeated", false))
	mohan_defeated = bool(parsed.get("mohan_defeated", false))
	silbon_defeated = bool(parsed.get("silbon_defeated", false))
	diablo_defeated = bool(parsed.get("diablo_defeated", false))
	elapsed_time = float(parsed.get("elapsed_time", 0.0))
	stats_changed.emit()
	return true

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings, "	"))
		f.close()

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in ["master_volume", "music_volume", "sfx_volume", "fullscreen"]:
			if parsed.has(k):
				settings[k] = parsed[k]
		if parsed.has("controls") and typeof(parsed["controls"]) == TYPE_DICTIONARY:
			for act in parsed["controls"].keys():
				settings["controls"][act] = int(parsed["controls"][act])

func apply_settings() -> void:
	var master_db: float = linear_to_db(max(0.001, float(settings["master_volume"])))
	AudioServer.set_bus_volume_db(0, master_db)
	if bool(settings["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	for act in settings["controls"].keys():
		var code: int = int(settings["controls"][act])
		if code != KEY_NONE:
			InputMap.action_erase_events(act)
			var ev := InputEventKey.new()
			ev.keycode = code
			InputMap.action_add_event(act, ev)
			_add_secondary_keys(act, code)
	if AudioManager:
		AudioManager.update_volumes()
