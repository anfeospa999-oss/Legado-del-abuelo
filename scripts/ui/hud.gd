extends CanvasLayer

var _last_prompt: String = ""
var _mark_glyphs: Array[ColorRect] = []

@onready var hp_bar: ProgressBar = $TopBar/PlayerPanel/VBox/HealthBar
@onready var timer_label: Label = $TopBar/LeftInfo/TimeLabel
@onready var stats_label: Label = $TopBar/LeftInfo/StatsLabel
@onready var prompt_panel: PanelContainer = $InteractPrompt
@onready var prompt_label: Label = $InteractPrompt/PromptLabel
@onready var boss_panel: PanelContainer = $BossPanel
@onready var boss_name_label: Label = $BossPanel/VBox/BossName
@onready var boss_hp_bar: ProgressBar = $BossPanel/VBox/BossHPBar

func _ready() -> void:
	prompt_panel.visible = false
	boss_panel.visible = false
	GameState.stats_changed.connect(_refresh)
	GameState.interact_prompt_changed.connect(_on_prompt_changed)
	GameState.boss_started.connect(_on_boss_started)
	GameState.boss_hp_changed.connect(_on_boss_hp_changed)
	GameState.boss_defeated.connect(_on_boss_defeated)
	GameState.boss_reset.connect(_on_boss_reset)
	_build_marks_row()
	_refresh()


func _build_marks_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var lbl := Label.new()
	lbl.text = "Marcas:"
	lbl.add_theme_font_size_override("font_size", 9)
	row.add_child(lbl)
	for i in range(5):
		var glyph := ColorRect.new()
		glyph.custom_minimum_size = Vector2(10, 10)
		glyph.color = Color(0.24, 0.20, 0.18, 0.85)
		row.add_child(glyph)
		_mark_glyphs.append(glyph)
	$TopBar/LeftInfo.add_child(row)

func _process(_delta: float) -> void:
	timer_label.text = "Tiempo: %d" % int(GameState.elapsed_time)
	prompt_panel.visible = (_last_prompt != "" and not GameState.is_dialogue_active)


func _refresh() -> void:
	hp_bar.max_value = GameState.player_max_hp
	hp_bar.value = GameState.player_hp
	stats_label.text = "Café: %d  |  HP: %d/%d" % [
		GameState.coffee_collected,
		GameState.player_hp,
		GameState.player_max_hp,
	]
	var mark_colors := [
		Color(0.55, 0.85, 1.0, 1.0),
		Color(0.45, 0.92, 0.58, 1.0),
		Color(0.40, 0.90, 0.92, 1.0),
		Color(0.98, 0.84, 0.42, 1.0),
		Color(0.98, 0.42, 0.32, 1.0),
	]
	for i in range(_mark_glyphs.size()):
		if i < GameState.marks_unlocked:
			_mark_glyphs[i].color = mark_colors[i]
		else:
			_mark_glyphs[i].color = Color(0.24, 0.20, 0.18, 0.85)


func _on_prompt_changed(text: String) -> void:
	_last_prompt = text
	prompt_panel.visible = (text != "" and not GameState.is_dialogue_active)
	prompt_label.text = text

func _on_boss_started(boss_name: String, max_hp: int) -> void:
	boss_panel.visible = true
	boss_name_label.text = boss_name
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = max_hp

func _on_boss_hp_changed(cur_hp: int, max_hp: int) -> void:
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = cur_hp

func _on_boss_defeated(_boss_name: String) -> void:
	boss_panel.visible = false


func _on_boss_reset() -> void:
	boss_panel.visible = false
