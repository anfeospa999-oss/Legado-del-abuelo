extends Node2D

var boss_triggered: bool = false
var _embers: CPUParticles2D = null

@onready var tomas: Tomas = $Tomas
@onready var moro: Moro = $Moro
@onready var boss: Node = $ElDiabloBoss
@onready var boss_trigger: Area2D = $BossArenaTrigger
@onready var boss_left_wall: StaticBody2D = $BossLeftBarrier
@onready var atmosphere_mod: CanvasModulate = $AtmosphereModulate
@onready var dialogue_overlay: CanvasLayer = $DialogueOverlay
@onready var credits_panel: Control = $CreditsLayer/CreditsPanel


func _ready() -> void:
	GameState.is_in_gameplay = true
	get_tree().paused = false
	credits_panel.visible = false
	boss_left_wall.get_node("CollisionShape2D").disabled = true

	if GameState.current_level_path != "res://scenes/levels/Nivel05_UmbralDelDiablo.tscn":
		GameState.start_chapter(
			"Capítulo V: El Umbral del Diablo",
			"res://scenes/levels/Nivel05_UmbralDelDiablo.tscn",
			Vector2(120, 298)
		)

	tomas.global_position = GameState.checkpoint_position
	moro.global_position = GameState.checkpoint_position + Vector2(-38, 0)

	AudioManager.play_bgm("umbral")
	boss_trigger.body_entered.connect(_on_boss_trigger_entered)
	boss.encounter_finished.connect(_on_boss_encounter_finished)
	GameState.boss_reset.connect(_on_boss_reset)

	$CreditsLayer/CreditsPanel/VBox/BtnMenu.pressed.connect(_on_main_menu)

	_setup_embers()
	VisualEnhancer.enhance_level(
		self, 5, Color(0.88, 0.36, 0.32, 0.15), Color(1.0, 0.42, 0.30, 0.85)
	)

	if GameState.checkpoint_position.x < 300.0 and not GameState.diablo_defeated:
		_play_intro_sequence()


func _setup_embers() -> void:
	_embers = CPUParticles2D.new()
	_embers.position = Vector2(1400, 300)
	_embers.amount = 36
	_embers.lifetime = 4.2
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.emission_rect_extents = Vector2(1300, 24)
	_embers.gravity = Vector2(0, -18)
	_embers.initial_velocity_min = 8.0
	_embers.initial_velocity_max = 22.0
	_embers.scale_amount_min = 1.8
	_embers.scale_amount_max = 3.2
	_embers.color = Color(0.98, 0.45, 0.25, 0.65)
	add_child(_embers)


func _play_intro_sequence() -> void:
	tomas.control_locked = true
	await get_tree().create_timer(0.45).timeout
	moro.trigger_react(tomas.global_position.x + 85.0)
	GameState.request_dialogue("Tomás", [
		"El aire aquí huele a ceniza y lluvia vieja... estamos en el Umbral.",
		"Las cuatro marcas del machete brillan juntas. "
		+ "No vamos a dejar atrás al abuelo Eusebio, Moro."
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false


func _on_boss_trigger_entered(body: Node) -> void:
	if boss_triggered or GameState.diablo_defeated or not body.is_in_group("player"):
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
	GameState.request_dialogue("El Diablo", [
		"Así que el nieto de Eusebio juntó las cuatro marcas... "
		+ "y cree que el acero rompe un pacto antiguo.",
		"Tu abuelo se quedó atrás para cerrar este paso. ¡Ven y prueba si puedes reclamar su legado!"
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

	var tw := create_tween()
	tw.tween_property(atmosphere_mod, "color", Color(1.0, 0.96, 0.90, 1.0), 1.4)
	await tw.finished

	moro.trigger_react(tomas.global_position.x + 40.0)
	GameState.request_dialogue("Eusebio", [
		"¡Tomás! ¡Moro! Sabía que no se rendirían...",
		"Las cinco marcas se apagaron en paz. El umbral volvió a cerrarse y esta vez por completo.",
		"Vámonos a la finca, muchacho. El café y el corredor nos esperan."
	])
	await dialogue_overlay.dialogue_finished

	GameState.request_dialogue("Epílogo", [
		"Al amanecer, la finca del Sur del Tolima volvió a oler a tierra húmeda y café tostado.",
		"El viejo machete descansó de nuevo sobre la mesa de madera, junto al sombrero y la totuma."
	])
	await dialogue_overlay.dialogue_finished

	tomas.control_locked = false
	credits_panel.visible = true
	GameState.demo_completed.emit()


func _on_boss_reset() -> void:
	boss_triggered = false
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", true)
	AudioManager.play_bgm("umbral")


func _on_main_menu() -> void:
	GameState.is_in_gameplay = false
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
