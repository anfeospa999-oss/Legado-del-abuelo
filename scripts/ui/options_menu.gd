extends Control

const ACTION_LABELS := {
	"move_left": "Izquierda",
	"move_right": "Derecha",
	"move_up": "Subir escalera",
	"move_down": "Agacharse / Bajar",
	"jump": "Saltar",
	"run": "Correr",
	"attack": "Machetazo rápido",
	"heavy_attack": "Machetazo fuerte",
	"interact": "Interactuar",
}

var _waiting_action: String = ""
var _buttons_by_action := {}

@onready var tabs: TabContainer = $Panel/VBox/Tabs
@onready var sld_master: HSlider = $Panel/VBox/Tabs/Audio/MasterSlider
@onready var sld_music: HSlider = $Panel/VBox/Tabs/Audio/MusicSlider
@onready var sld_sfx: HSlider = $Panel/VBox/Tabs/Audio/SfxSlider
@onready var chk_full: CheckButton = $Panel/VBox/Tabs/Audio/FullscreenCheck
@onready var controls_list: VBoxContainer = $Panel/VBox/Tabs/Controles/ControlsList
@onready var btn_close: Button = $Panel/VBox/BtnClose

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	sld_master.value = float(GameState.settings["master_volume"])
	sld_music.value = float(GameState.settings["music_volume"])
	sld_sfx.value = float(GameState.settings["sfx_volume"])
	chk_full.button_pressed = bool(GameState.settings["fullscreen"])

	sld_master.value_changed.connect(_on_audio_changed)
	sld_music.value_changed.connect(_on_audio_changed)
	sld_sfx.value_changed.connect(_on_audio_changed)
	chk_full.toggled.connect(_on_fullscreen_toggled)
	btn_close.pressed.connect(func(): visible = false)

	_build_controls_ui()

func open_tab(idx: int) -> void:
	tabs.current_tab = idx

func _on_audio_changed(_val: float) -> void:
	GameState.settings["master_volume"] = sld_master.value
	GameState.settings["music_volume"] = sld_music.value
	GameState.settings["sfx_volume"] = sld_sfx.value
	GameState.apply_settings()
	GameState.save_settings()

func _on_fullscreen_toggled(pressed: bool) -> void:
	GameState.settings["fullscreen"] = pressed
	GameState.apply_settings()
	GameState.save_settings()

func _build_controls_ui() -> void:
	for child in controls_list.get_children():
		child.queue_free()
	_buttons_by_action.clear()

	for act in ACTION_LABELS.keys():
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = ACTION_LABELS[act]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(92, 22)
		btn.text = GameState.get_action_key_label(act)
		btn.pressed.connect(_start_rebind.bind(act))
		row.add_child(lbl)
		row.add_child(btn)
		controls_list.add_child(row)
		_buttons_by_action[act] = btn

func _start_rebind(act: String) -> void:
	_waiting_action = act
	_buttons_by_action[act].text = "Pulsa tecla..."

func _input(event: InputEvent) -> void:
	if _waiting_action == "" or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.keycode != KEY_ESCAPE:
			GameState.rebind_action(_waiting_action, event.keycode)
		_buttons_by_action[_waiting_action].text = GameState.get_action_key_label(_waiting_action)
		_waiting_action = ""
