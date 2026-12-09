extends Node2D

var boss_triggered: bool = false
var _whistle_timer: float = 5.5
var _wind_particles: CPUParticles2D = null

@onready var tomas: Tomas = $Tomas
@onready var moro: Moro = $Moro
@onready var boss: Node = $ElSilbonBoss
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

	if GameState.current_level_path != "res://scenes/levels/Nivel04_LlanosYSilbon.tscn":
		GameState.start_chapter(
			"Capítulo IV: Los Llanos y El Silbón",
			"res://scenes/levels/Nivel04_LlanosYSilbon.tscn",
			Vector2(120, 298)
		)

	tomas.global_position = GameState.checkpoint_position
	moro.global_position = GameState.checkpoint_position + Vector2(-38, 0)

	AudioManager.play_bgm("llanos")
	boss_trigger.body_entered.connect(_on_boss_trigger_entered)
	boss.encounter_finished.connect(_on_boss_encounter_finished)
	GameState.boss_reset.connect(_on_boss_reset)

	$VictoryLayer/VictoryPanel/VBox/BtnNext.pressed.connect(_on_next_chapter)
	$VictoryLayer/VictoryPanel/VBox/BtnMenu.pressed.connect(_on_main_menu)

	_setup_savanna_wind()
	VisualEnhancer.enhance_level(
		self, 4, Color(0.84, 0.84, 0.94, 0.11), Color(0.98, 0.86, 0.48, 0.75)
	)

	if GameState.checkpoint_position.x < 300.0 and not GameState.silbon_defeated:
		_play_intro_sequence()


func _process(delta: float) -> void:
	var t := clampf((tomas.global_position.x - 1000.0) / 1400.0, 0.0, 1.0)
	var dusk_col := Color(0.92, 0.90, 0.96, 1.0)
	var night_col := Color(0.70, 0.72, 0.88, 1.0)
	atmosphere_mod.color = dusk_col.lerp(night_col, t)

	# Mecánica sonora de distancia engañosa: silbido suave = peligro cercano
	if not boss_triggered and not GameState.silbon_defeated and tomas.global_position.x > 700.0:
		_whistle_timer -= delta
		if _whistle_timer <= 0.0:
			var prox := clampf((tomas.global_position.x - 700.0) / 1700.0, 0.0, 1.0)
			# Invertido a propósito: al acercarse a la arena suena más tenue y engañoso
			var vol := lerpf(0.65, 0.18, prox)
			AudioManager.play_whistle(vol)
			if prox > 0.45:
				moro.trigger_react(boss.global_position.x)
			_whistle_timer = randf_range(6.5, 10.0)


func _setup_savanna_wind() -> void:
	_wind_particles = CPUParticles2D.new()
	_wind_particles.position = Vector2(1600, 240)
	_wind_particles.amount = 28
	_wind_particles.lifetime = 3.2
	_wind_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_wind_particles.emission_rect_extents = Vector2(1400, 90)
	_wind_particles.direction = Vector2(-1, 0.08)
	_wind_particles.spread = 8.0
	_wind_particles.gravity = Vector2(0, 0)
	_wind_particles.initial_velocity_min = 48.0
	_wind_particles.initial_velocity_max = 82.0
	_wind_particles.scale_amount_min = 1.8
	_wind_particles.scale_amount_max = 3.2
	_wind_particles.color = Color(0.92, 0.88, 0.72, 0.25)
	add_child(_wind_particles)


func _play_intro_sequence() -> void:
	tomas.control_locked = true
	await get_tree().create_timer(0.4).timeout
	moro.trigger_react(tomas.global_position.x + 90.0)
	GameState.request_dialogue("Tomás", [
		"La cordillera quedó atrás... la sabana de los Llanos se abre infinita bajo la noche.",
		"Recuerda lo que decía el abuelo: si el silbido suena fuerte, viene de lejos; "
		+ "si apenas se oye, lo tienes encima."
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false


func _on_boss_trigger_entered(body: Node) -> void:
	if boss_triggered or GameState.silbon_defeated or not body.is_in_group("player"):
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
	GameState.request_dialogue("El Silbón", [
		"Ese silbido no engañó a tu perro... ni a la hoja marcada que cargas.",
		"El viejo Eusebio cruzó este mismo hato antes de entrar al umbral prohibido. "
		+ "¡Veamos si resistes la noche llanera!"
	])
	await dialogue_overlay.dialogue_finished

	var tw2 := create_tween()
	tw2.tween_property(tomas.camera, "offset", orig_offset, 0.5)
	await tw2.finished
	tomas.control_locked = false


func _on_boss_encounter_finished() -> void:
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", true)
	AudioManager.play_bgm("llanos")
	GameState.save_game()
	tomas.control_locked = true
	await get_tree().create_timer(0.6).timeout
	GameState.request_dialogue("Tomás", [
		"La cuarta marca arde sobre el filo... solo falta una.",
		"El sello que retiene al abuelo Eusebio está justo más allá del estero, en el Umbral.",
		"Un último esfuerzo, Moro. Vamos por él."
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false
	victory_panel.visible = true


func _on_boss_reset() -> void:
	boss_triggered = false
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", true)
	AudioManager.play_bgm("llanos")


func _on_next_chapter() -> void:
	GameState.start_chapter(
		"Capítulo V: El Umbral del Diablo",
		"res://scenes/levels/Nivel05_UmbralDelDiablo.tscn",
		Vector2(120, 298)
	)
	get_tree().change_scene_to_file("res://scenes/levels/Nivel05_UmbralDelDiablo.tscn")


func _on_main_menu() -> void:
	GameState.is_in_gameplay = false
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
