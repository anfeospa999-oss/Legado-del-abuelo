extends Node2D

var boss_triggered: bool = false
var _water_time: float = 0.0
var _distant_lament_timer: float = 5.0
var _mist_layer: CPUParticles2D = null
var _fireflies: CPUParticles2D = null

@onready var tomas: Tomas = $Tomas
@onready var moro: Moro = $Moro
@onready var boss: Node = $LaLloronaBoss
@onready var boss_trigger: Area2D = $BossArenaTrigger
@onready var boss_left_wall: StaticBody2D = $BossLeftBarrier
@onready var atmosphere_mod: CanvasModulate = $AtmosphereModulate
@onready var dialogue_overlay: CanvasLayer = $DialogueOverlay
@onready var victory_panel: Control = $VictoryLayer/VictoryPanel

func _ready() -> void:
	GameState.is_in_gameplay = true
	get_tree().paused = false
	victory_panel.visible = false
	boss_left_wall.get_node("CollisionShape2D").disabled = true

	tomas.global_position = GameState.checkpoint_position
	moro.global_position = GameState.checkpoint_position + Vector2(-38, 0)

	AudioManager.play_bgm("exploration")
	boss_trigger.body_entered.connect(_on_boss_trigger_entered)
	boss.encounter_finished.connect(_on_boss_encounter_finished)
	GameState.boss_reset.connect(_on_boss_reset)

	$VictoryLayer/VictoryPanel/VBox/BtnReplay.pressed.connect(_on_replay)
	$VictoryLayer/VictoryPanel/VBox/BtnMenu.pressed.connect(_on_main_menu)

	# Escena introductoria breve en la finca si es partida nueva
	_setup_ambient_effects()
	VisualEnhancer.enhance_level(
		self, 1, Color(0.76, 0.86, 0.96, 0.14), Color(0.55, 0.85, 1.0, 0.75)
	)
	if GameState.clues_found.is_empty() and GameState.checkpoint_position.x < 300.0:
		_play_intro_sequence()


func _process(delta: float) -> void:
	_water_time += delta
	# Movimiento sutil del agua en la quebrada
	if has_node("World/WaterVisuals"):
		var water_idx := 0
		for w in $World/WaterVisuals.get_children():
			w.position.y = 338.0 + sin(_water_time * 2.1 + water_idx * 0.7) * 1.4
			water_idx += 1

	# Transición gradual de atmósfera: calma campesina -> niebla inquietante en la quebrada
	var t := clampf((tomas.global_position.x - 1200.0) / 1400.0, 0.0, 1.0)
	var finca_col := Color(1.0, 0.98, 0.94, 1.0)
	var quebrada_col := Color(0.74, 0.85, 1.0, 1.0)
	atmosphere_mod.color = finca_col.lerp(quebrada_col, t)

	# Tensión previa a La Llorona: lamento lejano en la niebla antes de verla
	if not boss_triggered and not GameState.llorona_defeated and tomas.global_position.x > 1680.0:
		_distant_lament_timer -= delta
		if _distant_lament_timer <= 0.0:
			var dist_factor := clampf((tomas.global_position.x - 1650.0) / 1100.0, 0.18, 0.58)
			AudioManager.play_distant_lament(dist_factor)
			moro.trigger_react(boss.global_position.x)
			_distant_lament_timer = randf_range(7.5, 11.5)

func _play_intro_sequence() -> void:
	tomas.control_locked = true
	await get_tree().create_timer(0.45).timeout
	moro.trigger_react(tomas.global_position.x + 80.0)
	GameState.request_dialogue("Tomás", [
		"Abuelo Eusebio... la puerta quedó abierta y el café sin recoger.",
		"Solo dejaste tu viejo machete sobre la mesa. ¿Qué ocurrió anoche?",
		"Vamos, Moro. Sigamos el sendero hacia la quebrada. "
		+ "[A/D Mover | Espacio Saltar | J/K Machete | E Examinar]"
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false

func _on_boss_trigger_entered(body: Node) -> void:
	if boss_triggered or GameState.llorona_defeated or not body.is_in_group("player"):
		return
	boss_triggered = true
	tomas.control_locked = true
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", false)

	# Breve cinemática in-engine: lamento sobre la quebrada + aparición de La Llorona
	moro.trigger_react(boss.global_position.x)
	var orig_offset := tomas.camera.offset
	var tw := create_tween()
	tw.tween_property(tomas.camera, "offset", Vector2(110, -18), 0.9).set_trans(Tween.TRANS_SINE)
	await tw.finished

	boss.start_encounter()
	GameState.request_dialogue("La Llorona", [
		"¡Ayyy... el agua se llevó lo que más quería!",
		"Ese acero... conozco las marcas que guarda el viejo Eusebio. ¡Aléjate de la quebrada!"
	])
	await dialogue_overlay.dialogue_finished

	var tw2 := create_tween()
	tw2.tween_property(tomas.camera, "offset", orig_offset, 0.5)
	await tw2.finished
	tomas.control_locked = false

func _on_boss_encounter_finished() -> void:
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", true)
	AudioManager.play_bgm("exploration")
	GameState.save_game()
	tomas.control_locked = true
	await get_tree().create_timer(0.7).timeout
	GameState.request_dialogue("Tomás", [
		"La niebla se disipó... y el lamento calló por fin.",
		"Entre las piedras de la orilla hay huellas que suben hacia el monte espeso.",
		"El abuelo pasó por aquí. Vamos, Moro... el bosque nos espera."
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false
	victory_panel.visible = true
	GameState.demo_completed.emit()

func _on_boss_reset() -> void:
	boss_triggered = false
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", true)
	AudioManager.play_bgm("exploration")


func _on_replay() -> void:
	GameState.start_chapter(
		"Capítulo II: El Monte Espeso",
		"res://scenes/levels/Nivel02_BosqueYPatasola.tscn",
		Vector2(120, 298)
	)
	get_tree().change_scene_to_file("res://scenes/levels/Nivel02_BosqueYPatasola.tscn")

func _on_main_menu() -> void:
	GameState.is_in_gameplay = false
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")


func _setup_ambient_effects() -> void:
	_fireflies = CPUParticles2D.new()
	_fireflies.position = Vector2(620, 230)
	_fireflies.amount = 22
	_fireflies.lifetime = 4.5
	_fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fireflies.emission_rect_extents = Vector2(540, 80)
	_fireflies.gravity = Vector2(0, -4)
	_fireflies.initial_velocity_min = 4.0
	_fireflies.initial_velocity_max = 12.0
	_fireflies.scale_amount_min = 1.6
	_fireflies.scale_amount_max = 2.6
	_fireflies.color = Color(0.98, 0.88, 0.45, 0.55)
	add_child(_fireflies)

	_mist_layer = CPUParticles2D.new()
	_mist_layer.position = Vector2(2560, 278)
	_mist_layer.amount = 28
	_mist_layer.lifetime = 5.5
	_mist_layer.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_mist_layer.emission_rect_extents = Vector2(680, 28)
	_mist_layer.direction = Vector2(-1, 0)
	_mist_layer.spread = 15.0
	_mist_layer.gravity = Vector2(0, -1.5)
	_mist_layer.initial_velocity_min = 8.0
	_mist_layer.initial_velocity_max = 18.0
	_mist_layer.scale_amount_min = 8.0
	_mist_layer.scale_amount_max = 16.0
	_mist_layer.color = Color(0.72, 0.85, 0.94, 0.14)
	add_child(_mist_layer)
