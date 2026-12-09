extends CanvasLayer

signal dialogue_finished

var _lines: Array = []
var _index: int = 0

@onready var panel: PanelContainer = $DialoguePanel
@onready var speaker_lbl: Label = $DialoguePanel/VBox/SpeakerLabel
@onready var body_lbl: Label = $DialoguePanel/VBox/BodyLabel
@onready var hint_lbl: Label = $DialoguePanel/VBox/HintLabel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false
	GameState.dialogue_requested.connect(_on_dialogue_requested)

func _on_dialogue_requested(speaker: String, lines: Array) -> void:
	_lines = lines
	_index = 0
	speaker_lbl.text = speaker
	panel.visible = true
	_show_current_line()

func _show_current_line() -> void:
	if _index < _lines.size():
		body_lbl.text = str(_lines[_index])
		if _index == _lines.size() - 1:
			hint_lbl.text = "[E] Cerrar"
		else:
			hint_lbl.text = "[E] Continuar (%d/%d)" % [_index + 1, _lines.size()]
	else:
		panel.visible = false
		GameState.is_dialogue_active = false
		dialogue_finished.emit()

func _input(event: InputEvent) -> void:
	if not panel.visible or event.is_echo():
		return
	var mb := event as InputEventMouseButton
	var is_left_click: bool = (
		mb != null
		and mb.button_index == MOUSE_BUTTON_LEFT
		and mb.pressed
	)
	var advance: bool = (
		event.is_action_pressed("interact")
		or event.is_action_pressed("ui_accept")
		or is_left_click
	)
	if advance:
		get_viewport().set_input_as_handled()
		_index += 1
		_show_current_line()
