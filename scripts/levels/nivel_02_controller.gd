extends Node2D

var boss_triggered: bool = false
var _call_timer: float = 6.5
var _mist_particles: CPUParticles2D = null
var _lures_triggered: Array[String] = []

@onready var tomas: Tomas = $Tomas
@onready var moro: Moro = $Moro
@onready var boss: Node = $LaPatasolaBoss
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

	if GameState.current_level_path != "res://scenes/levels/Nivel02_BosqueYPatasola.tscn":
		GameState.start_chapter(
			"Capítulo II: El Monte Espeso",
			"res://scenes/levels/Nivel02_BosqueYPatasola.tscn",
			Vector2(120, 298)
		)

	tomas.global_position = GameState.checkpoint_position
	moro.global_position = GameState.checkpoint_position + Vector2(-38, 0)

	AudioManager.play_bgm("exploration")
	boss_trigger.body_entered.connect(_on_boss_trigger_entered)
	boss.encounter_finished.connect(_on_boss_encounter_finished)
	GameState.boss_reset.connect(_on_boss_reset)

	$VictoryLayer/VictoryPanel/VBox/BtnReplay.pressed.connect(_on_replay)
	$VictoryLayer/VictoryPanel/VBox/BtnMenu.pressed.connect(_on_main_menu)

	_setup_forest_mist()
	_connect_lure_areas()
	VisualEnhancer.enhance_level(
		self, 2, Color(0.68, 0.88, 0.74, 0.16), Color(0.45, 0.92, 0.58, 0.75)
	)

	if GameState.checkpoint_position.x < 300.0 and not GameState.patasola_defeated:
		_play_intro_sequence()


func _process(delta: float) -> void:
	var t := clampf((tomas.global_position.x - 900.0) / 1500.0, 0.0, 1.0)
	var edge_col := Color(0.86, 0.94, 0.88, 1.0)
	var deep_col := Color(0.68, 0.82, 0.76, 1.0)
	atmosphere_mod.color = edge_col.lerp(deep_col, t)

	if not boss_triggered and not GameState.patasola_defeated and tomas.global_position.x > 1100.0:
		_call_timer -= delta
		if _call_timer <= 0.0:
			var dist := clampf((tomas.global_position.x - 1050.0) / 1400.0, 0.16, 0.52)
			AudioManager.play_distant_lament(dist)
			moro.trigger_react(boss.global_position.x)
			_call_timer = randf_range(8.0, 12.0)


func _setup_forest_mist() -> void:
	_mist_particles = CPUParticles2D.new()
	_mist_particles.position = Vector2(1600, 265)
	_mist_particles.amount = 34
	_mist_particles.lifetime = 5.0
	_mist_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_mist_particles.emission_rect_extents = Vector2(1400, 48)
	_mist_particles.direction = Vector2(-1, 0)
	_mist_particles.spread = 18.0
	_mist_particles.gravity = Vector2(0, -1)
	_mist_particles.initial_velocity_min = 6.0
	_mist_particles.initial_velocity_max = 15.0
	_mist_particles.scale_amount_min = 7.0
	_mist_particles.scale_amount_max = 14.0
	_mist_particles.color = Color(0.76, 0.90, 0.80, 0.14)
	add_child(_mist_particles)


func _connect_lure_areas() -> void:
	for node in get_tree().get_nodes_in_group("forest_lure"):
		if node is Area2D:
			node.body_entered.connect(_on_lure_entered.bind(node))


func _on_lure_entered(body: Node, lure_node: Area2D) -> void:
	if not body.is_in_group("player") or _lures_triggered.has(lure_node.name):
		return
	_lures_triggered.append(lure_node.name)
	moro.trigger_react(lure_node.global_position.x)
	var tw := create_tween()
	tw.tween_property(lure_node, "modulate:a", 0.0, 0.65)
	await tw.finished
	lure_node.visible = false


func _play_intro_sequence() -> void:
	tomas.control_locked = true
	await get_tree().create_timer(0.4).timeout
	moro.trigger_react(tomas.global_position.x + 90.0)
	GameState.request_dialogue("Tomás", [
		"El monte se cierra más allá de los cafetales... aquí la neblina huele a tierra mojada.",
		"Moro, quédate cerca. Dicen en las veredas del Tolima que algo protege "
		+ "estas laderas con falsos llamados."
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false


func _on_boss_trigger_entered(body: Node) -> void:
	if boss_triggered or GameState.patasola_defeated or not body.is_in_group("player"):
		return
	boss_triggered = true
	tomas.control_locked = true
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", false)

	moro.trigger_react(boss.global_position.x)
	var orig_offset := tomas.camera.offset
	var tw := create_tween()
	tw.tween_property(tomas.camera, "offset", Vector2(105, -16), 0.85).set_trans(Tween.TRANS_SINE)
	await tw.finished

	boss.start_encounter()
	GameState.request_dialogue("La Patasola", [
		"¿Otro intruso hiriendo el monte con hierro? ¡Nadie pasa sin respeto por estas laderas!",
		"Pero llevas el acero del viejo que caminaba en silencio... "
		+ "¡demuestra entonces por qué lo buscas!"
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
	await get_tree().create_timer(0.6).timeout
	GameState.request_dialogue("Tomás", [
		"La segunda marca del machete acaba de encenderse con un brillo verdoso.",
		"La Patasola se retiró hacia la espesura... y dejó libre el sendero que baja al río caudaloso.",
		"Dicen que allá abajo, entre remansos y cuevas, habita El Mohán. Vamos, Moro."
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false
	victory_panel.visible = true


func _on_boss_reset() -> void:
	boss_triggered = false
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", true)
	AudioManager.play_bgm("exploration")


func _on_replay() -> void:
	GameState.start_chapter(
		"Capítulo III: El Río y las Cuevas",
		"res://scenes/levels/Nivel03_RioYCuevasMohan.tscn",
		Vector2(120, 298)
	)
	get_tree().change_scene_to_file("res://scenes/levels/Nivel03_RioYCuevasMohan.tscn")


func _on_main_menu() -> void:
	GameState.is_in_gameplay = false
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
