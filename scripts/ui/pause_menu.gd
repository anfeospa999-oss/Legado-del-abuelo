extends CanvasLayer

@onready var panel: PanelContainer = $PausePanel
@onready var options_menu: Control = $OptionsMenu

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false
	options_menu.visible = false
	$PausePanel/VBox/BtnResume.pressed.connect(_resume)
	$PausePanel/VBox/BtnCheckpoint.pressed.connect(_restart_checkpoint)
	$PausePanel/VBox/BtnOptions.pressed.connect(_open_options)
	$PausePanel/VBox/BtnMenu.pressed.connect(_to_main_menu)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if options_menu.visible:
			options_menu.visible = false
			return
		if get_tree().paused:
			_resume()
		else:
			_pause()

func _pause() -> void:
	get_tree().paused = true
	panel.visible = true

func _resume() -> void:
	panel.visible = false
	options_menu.visible = false
	get_tree().paused = false

func _restart_checkpoint() -> void:
	_resume()
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("respawn_at_checkpoint"):
		player.respawn_at_checkpoint()

func _open_options() -> void:
	options_menu.visible = true

func _to_main_menu() -> void:
	get_tree().paused = false
	GameState.is_in_gameplay = false
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
