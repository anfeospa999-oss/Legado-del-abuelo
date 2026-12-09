extends Control

@onready var btn_new: Button = $CenterPanel/VBox/BtnNewGame
@onready var btn_continue: Button = $CenterPanel/VBox/BtnContinue
@onready var btn_options: Button = $CenterPanel/VBox/BtnOptions
@onready var btn_controls: Button = $CenterPanel/VBox/BtnControls
@onready var btn_quit: Button = $CenterPanel/VBox/BtnQuit
@onready var options_overlay: Control = $OptionsMenu

func _ready() -> void:
	GameState.is_in_gameplay = false
	get_tree().paused = false
	AudioManager.play_bgm("exploration")

	btn_continue.disabled = not GameState.has_save_file()
	options_overlay.visible = false

	btn_new.pressed.connect(_on_new_game)
	btn_continue.pressed.connect(_on_continue)
	btn_options.pressed.connect(_on_options)
	btn_controls.pressed.connect(_on_controls)
	btn_quit.pressed.connect(_on_quit)
	_setup_menu_atmosphere()


func _setup_menu_atmosphere() -> void:
	var mist := ColorRect.new()
	mist.set_anchors_preset(Control.PRESET_FULL_RECT)
	mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/mist_scroll.gdshader")
	mat.set_shader_parameter("mist_color", Color(0.76, 0.86, 0.94, 0.16))
	mist.material = mat
	add_child(mist)
	move_child(mist, 1)

	var ff := CPUParticles2D.new()
	ff.position = Vector2(440, 240)
	ff.amount = 24
	ff.lifetime = 4.5
	ff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ff.emission_rect_extents = Vector2(220, 120)
	ff.gravity = Vector2(0, -5)
	ff.initial_velocity_min = 4.0
	ff.initial_velocity_max = 12.0
	ff.scale_amount_min = 1.6
	ff.scale_amount_max = 2.8
	ff.color = Color(1.0, 0.86, 0.44, 0.7)
	add_child(ff)
	move_child(ff, 2)

func _on_new_game() -> void:
	GameState.reset_new_game()
	get_tree().change_scene_to_file("res://scenes/levels/Nivel01_FincaYQuebrada.tscn")

func _on_continue() -> void:
	if GameState.load_game():
		var target := GameState.current_level_path
		if not ResourceLoader.exists(target):
			target = "res://scenes/levels/Nivel01_FincaYQuebrada.tscn"
		get_tree().change_scene_to_file(target)

func _on_options() -> void:
	options_overlay.visible = true
	if options_overlay.has_method("open_tab"):
		options_overlay.open_tab(0)

func _on_controls() -> void:
	options_overlay.visible = true
	if options_overlay.has_method("open_tab"):
		options_overlay.open_tab(1)

func _on_quit() -> void:
	get_tree().quit()
