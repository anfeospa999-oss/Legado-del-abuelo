extends EnemyBase

## Adaptación creativa de El Silbón (Capítulo IV — Llanos Orientales).
## Rasgo documentado: su silbido engaña la distancia (cuando suena suave está cerca;
## cuando suena fuerte está lejos). Patrones legibles con ventana clara de contraataque.

signal encounter_finished

@export var boss_display_name: String = "El Silbón — Espectro de la Sabana"
@export var arena_left_x: float = 2520.0
@export var arena_right_x: float = 3150.0
@export var arena_floor_y: float = 298.0

var active: bool = false
var ai_state: String = "dormant"
var state_timer: float = 0.0
var dash_dir: float = -1.0
var phase_two: bool = false
var orb_tex: Texture2D
var spawn_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	max_hp = 260
	contact_damage = 18
	is_flying = false
	super._ready()
	add_to_group("boss")
	spawn_position = global_position
	orb_tex = load("res://assets/environment/spectral_orb.png")
	visible = false
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = true
	if has_node("DamageArea"):
		$DamageArea.body_entered.connect(_damage_player_body)


func _setup_animations() -> void:
	var specs := [
		{"name": "appear", "row": 0, "count": 4, "fps": 6.0, "loop": false},
		{"name": "idle", "row": 1, "count": 4, "fps": 6.0, "loop": true},
		{"name": "special", "row": 2, "count": 4, "fps": 8.0, "loop": true},
		{"name": "dash", "row": 3, "count": 4, "fps": 13.0, "loop": true},
		{"name": "hurt", "row": 4, "count": 2, "fps": 10.0, "loop": false},
		{"name": "defeat", "row": 5, "count": 4, "fps": 5.0, "loop": false},
	]
	sprite.sprite_frames = SpriteSheetLoader.build_sprite_frames(
		"res://assets/sprites/silbon_sheet.png", 160, 192, specs
	)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func start_encounter() -> void:
	if active or is_dead:
		return
	visible = true
	ai_state = "appear"
	AudioManager.play_whistle(0.55)
	sprite.play("appear")
	await sprite.animation_finished
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	active = true
	ai_state = "prowl"
	state_timer = 1.15
	GameState.boss_started.emit(boss_display_name, max_hp)
	AudioManager.play_bgm("boss")


func _physics_process(delta: float) -> void:
	if not active or is_dead:
		return
	if GameState.is_dialogue_active:
		velocity = Vector2.ZERO
		return

	if not is_on_floor():
		velocity.y = min(560.0, velocity.y + gravity * delta)
	if is_hurt:
		hurt_timer -= delta
		if hurt_timer <= 0.0:
			is_hurt = false

	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null:
		return

	state_timer -= delta
	if hp <= max_hp / 2 and not phase_two:
		phase_two = true

	match ai_state:
		"prowl":
			facing = 1 if player.global_position.x >= global_position.x else -1
			sprite.flip_h = (facing < 0)
			velocity.x = -facing * 52.0
			if not is_hurt:
				sprite.play("idle")
			if state_timer <= 0.0:
				# Silbido suave = está cerca (embestida rápida); silbido fuerte = lejos (ráfaga)
				if randf() < 0.52:
					AudioManager.play_whistle(0.18)
					ai_state = "dash_prep"
					state_timer = 0.50
					dash_dir = 1.0 if player.global_position.x >= global_position.x else -1.0
					facing = int(dash_dir)
					sprite.flip_h = (facing < 0)
				else:
					AudioManager.play_whistle(0.75)
					ai_state = "whistle_cast"
					state_timer = 1.15
					_spawn_wind_orbs(player.global_position)
		"whistle_cast":
			velocity.x = 0.0
			if not is_hurt:
				sprite.play("special")
			if state_timer <= 0.0:
				ai_state = "vulnerable"
				state_timer = 1.85 if not phase_two else 1.55
		"dash_prep":
			velocity.x = -dash_dir * 26.0
			sprite.modulate = Color(1.3, 1.25, 0.85, 1.0)
			sprite.play("special")
			if state_timer <= 0.0:
				sprite.modulate = Color(1, 1, 1, 1)
				ai_state = "dash"
				state_timer = 0.72
		"dash":
			var spd := 310.0 if phase_two else 255.0
			velocity.x = dash_dir * spd
			if not is_hurt:
				sprite.play("dash")
			var hit_edge := (
				global_position.x <= arena_left_x + 28.0
				or global_position.x >= arena_right_x - 28.0
			)
			if state_timer <= 0.0 or hit_edge:
				ai_state = "vulnerable"
				state_timer = 1.85 if not phase_two else 1.55
		"vulnerable":
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
			if not is_hurt:
				sprite.play("idle")
			if state_timer <= 0.0:
				ai_state = "prowl"
				state_timer = 1.05 if phase_two else 1.3

	global_position.x = clampf(global_position.x, arena_left_x + 20.0, arena_right_x - 20.0)
	move_and_slide()


func _spawn_wind_orbs(target_pos: Vector2) -> void:
	var count := 4 if phase_two else 3
	var base_dir := (target_pos + Vector2(0, -16) - (global_position + Vector2(0, -32))).normalized()
	for i in range(count):
		var spread := (i - (count - 1) * 0.5) * 0.2
		var orb := Area2D.new()
		orb.set_script(load("res://scripts/enemies/proyectil_espectral.gd"))
		orb.collision_layer = 4
		orb.collision_mask = 3
		orb.speed = 170.0 if not phase_two else 200.0
		orb.global_position = global_position + Vector2(0, -32)
		orb.direction = base_dir.rotated(spread)
		var sp := Sprite2D.new()
		sp.texture = orb_tex
		sp.modulate = Color(1.0, 0.92, 0.65, 1.0)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		orb.add_child(sp)
		var col := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 6.0
		col.shape = sh
		orb.add_child(col)
		get_parent().add_child(orb)


func take_damage(amount: int, knockback: Vector2) -> void:
	if not active or is_dead:
		return
	super.take_damage(amount, Vector2(knockback.x * 0.22, 0.0))
	GameState.boss_hp_changed.emit(hp, max_hp)


func _die() -> void:
	is_dead = true
	active = false
	GameState.silbon_defeated = true
	GameState.unlock_mark(4)
	GameState.boss_defeated.emit(boss_display_name)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if has_node("DamageArea/CollisionShape2D"):
		$DamageArea/CollisionShape2D.set_deferred("disabled", true)
	sprite.play("defeat")
	await sprite.animation_finished
	visible = false
	encounter_finished.emit()


func reset_encounter() -> void:
	hp = max_hp
	is_dead = false
	active = false
	is_hurt = false
	phase_two = false
	ai_state = "dormant"
	state_timer = 0.0
	visible = false
	global_position = spawn_position
	velocity = Vector2.ZERO
	sprite.modulate = Color(1, 1, 1, 1)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if has_node("DamageArea/CollisionShape2D"):
		$DamageArea/CollisionShape2D.set_deferred("disabled", false)
	get_tree().call_group("spectral_projectile", "queue_free")
