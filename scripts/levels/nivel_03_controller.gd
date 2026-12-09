extends Node2D

var boss_triggered: bool = false
var gate_opened: bool = false
var _water_time: float = 0.0

@onready var tomas: Tomas = $Tomas
@onready var moro: Moro = $Moro
@onready var boss: Node = $ElMohanBoss
@onready var boss_trigger: Area2D = $BossArenaTrigger
@onready var boss_left_wall: StaticBody2D = $BossLeftBarrier
@onready var sluice_gate: StaticBody2D = $RiverSluiceWall
@onready var sluice_trigger: Area2D = $SluiceSwitchArea
@onready var atmosphere_mod: CanvasModulate = $AtmosphereModulate
@onready var dialogue_overlay: CanvasLayer = $DialogueOverlay
@onready var victory_panel: Control = $VictoryLayer/VictoryPanel


func _ready() -> void:
	GameState.is_in_gameplay = true
	get_tree().paused = false
	victory_panel.visible = false
	boss_left_wall.get_node("CollisionShape2D").disabled = true

	if GameState.current_level_path != "res://scenes/levels/Nivel03_RioYCuevasMohan.tscn":
		GameState.start_chapter(
			"Capítulo III: El Río y las Cuevas",
			"res://scenes/levels/Nivel03_RioYCuevasMohan.tscn",
			Vector2(120, 298)
		)

	tomas.global_position = GameState.checkpoint_position
	moro.global_position = GameState.checkpoint_position + Vector2(-38, 0)

	AudioManager.play_bgm("exploration")
	boss_trigger.body_entered.connect(_on_boss_trigger_entered)
	boss.encounter_finished.connect(_on_boss_encounter_finished)
	GameState.boss_reset.connect(_on_boss_reset)
	sluice_trigger.body_entered.connect(_on_sluice_entered)
	sluice_trigger.body_exited.connect(_on_sluice_exited)

	$VictoryLayer/VictoryPanel/VBox/BtnNext.pressed.connect(_on_next_chapter)
	$VictoryLayer/VictoryPanel/VBox/BtnMenu.pressed.connect(_on_main_menu)

	_setup_river_spray()
	VisualEnhancer.enhance_level(
		self, 3, Color(0.66, 0.88, 0.96, 0.15), Color(0.40, 0.90, 0.92, 0.75)
	)

	if GameState.checkpoint_position.x < 300.0 and not GameState.mohan_defeated:
		_play_intro_sequence()


func _process(delta: float) -> void:
	_water_time += delta
	if has_node("World/WaterVisuals"):
		var idx := 0
		for w in $World/WaterVisuals.get_children():
			w.position.y = 338.0 + sin(_water_time * 2.6 + idx * 0.6) * 1.8
			idx += 1

	var t := clampf((tomas.global_position.x - 1000.0) / 1400.0, 0.0, 1.0)
	var river_col := Color(0.84, 0.94, 0.98, 1.0)
	var cave_col := Color(0.62, 0.78, 0.88, 1.0)
	atmosphere_mod.color = river_col.lerp(cave_col, t)


func _on_sluice_entered(body: Node) -> void:
	if body.is_in_group("player") and not gate_opened:
		var lbl := GameState.get_action_key_label("interact")
		body.set_interactable(self, "[%s] Abrir compuerta del remanso" % lbl)


func _on_sluice_exited(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("clear_interactable"):
		body.clear_interactable(self)


func interact(player: Node) -> void:
	if gate_opened:
		return
	gate_opened = true
	AudioManager.play_sfx("pickup")
	sluice_gate.get_node("CollisionShape2D").set_deferred("disabled", true)
	if has_node("World/Props/SluiceGateSprite"):
		$World/Props/SluiceGateSprite.modulate = Color(0.5, 0.7, 0.8, 0.4)
	if player.has_method("clear_interactable"):
		player.clear_interactable(self)
	GameState.request_dialogue("Tomás", [
		"La corriente bajó en el remanso y dejó libre el paso hacia las cuevas.",
		"Moro escucha algo resonando desde el fondo del agua..."
	])


func _play_intro_sequence() -> void:
	tomas.control_locked = true
	await get_tree().create_timer(0.4).timeout
	moro.trigger_react(tomas.global_position.x + 85.0)
	GameState.request_dialogue("Tomás", [
		"El rumor del Alto Magdalena llena todo el cañón... "
		+ "el agua subió y bloquea el paso bajo la peña.",
		"Busquemos cómo abrir la compuerta del remanso, Moro."
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false


func _on_boss_trigger_entered(body: Node) -> void:
	if boss_triggered or GameState.mohan_defeated or not body.is_in_group("player"):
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
	GameState.request_dialogue("El Mohán", [
		"Las aguas bravas obedecen a quien las respeta. ¿Qué buscas en mis cuevas, muchacho?",
		"Conozco al viejo Eusebio... si quieres cruzar hacia los llanos, "
		+ "muéstrame la temple de ese machete."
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
	GameState.request_dialogue("El Mohán", [
		"Basta... tu mano no tiembla ni busca codicia. La tercera marca del acero responde.",
		"Tu abuelo cruzó hacia el oriente, donde el viento barre la sabana abierta."
	])
	await dialogue_overlay.dialogue_finished
	tomas.control_locked = false
	victory_panel.visible = true


func _on_boss_reset() -> void:
	boss_triggered = false
	boss_left_wall.get_node("CollisionShape2D").set_deferred("disabled", true)
	AudioManager.play_bgm("exploration")


func _on_next_chapter() -> void:
	GameState.start_chapter(
		"Capítulo IV: Los Llanos y El Silbón",
		"res://scenes/levels/Nivel04_LlanosYSilbon.tscn",
		Vector2(120, 298)
	)
	get_tree().change_scene_to_file("res://scenes/levels/Nivel04_LlanosYSilbon.tscn")


func _on_main_menu() -> void:
	GameState.is_in_gameplay = false
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")


func _setup_river_spray() -> void:
	var spray := CPUParticles2D.new()
	spray.position = Vector2(2000, 305)
	spray.amount = 24
	spray.lifetime = 2.6
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(220, 12)
	spray.direction = Vector2(0, -1)
	spray.spread = 35.0
	spray.gravity = Vector2(0, 18)
	spray.initial_velocity_min = 10.0
	spray.initial_velocity_max = 22.0
	spray.scale_amount_min = 2.2
	spray.scale_amount_max = 4.2
	spray.color = Color(0.78, 0.92, 0.98, 0.35)
	add_child(spray)
