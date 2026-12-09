extends EnemyBase

## Adaptación creativa de La Llorona para el Capítulo I (El Lamento del Río).
## Patrones legibles: 1) Onda de Lamento (orbes en abanico),
## 2) Desplazamiento Espectral sobre la quebrada,
## 3) Ventana de reposo vulnerable para contraatacar con el machete.

signal encounter_finished

@export var boss_display_name: String = "La Llorona — Espectro de la Quebrada"
@export var arena_left_x: float = 2560.0
@export var arena_right_x: float = 3190.0
@export var arena_floor_y: float = 280.0

var active: bool = false
# Estados posibles: dormant, appear, hover, lament, dash_prep, dash, vulnerable, defeat
var ai_state: String = "dormant"
var state_timer: float = 0.0
var dash_dir: float = -1.0
var phase_two: bool = false
var orb_tex: Texture2D
var time_acc: float = 0.0
var spawn_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	max_hp = 180
	contact_damage = 16
	is_flying = true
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
		{"name": "lament", "row": 2, "count": 4, "fps": 8.0, "loop": true},
		{"name": "dash", "row": 3, "count": 4, "fps": 12.0, "loop": true},
		{"name": "hurt", "row": 4, "count": 2, "fps": 10.0, "loop": false},
		{"name": "defeat", "row": 5, "count": 4, "fps": 5.0, "loop": false},
	]
	sprite.sprite_frames = SpriteSheetLoader.build_sprite_frames(
		"res://assets/sprites/llorona_sheet.png", 160, 192, specs
	)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func start_encounter() -> void:
	if active or is_dead:
		return
	visible = true
	ai_state = "appear"
	AudioManager.play_sfx("lament", 0.02)
	sprite.play("appear")
	await sprite.animation_finished
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	active = true
	ai_state = "hover"
	state_timer = 1.4
	GameState.boss_started.emit(boss_display_name, max_hp)
	AudioManager.play_bgm("boss")

func _physics_process(delta: float) -> void:
	if not active or is_dead:
		return

	time_acc += delta
	if GameState.is_dialogue_active:
		velocity = Vector2.ZERO
		return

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
		AudioManager.play_sfx("lament", 0.04)

	match ai_state:
		"hover":
			facing = 1 if player.global_position.x >= global_position.x else -1
			sprite.flip_h = (facing < 0)
			var target_x := clampf(
				player.global_position.x - facing * 155.0,
				arena_left_x + 40.0,
				arena_right_x - 40.0
			)
			var target_y := arena_floor_y - 26.0 + sin(time_acc * 2.5) * 10.0
			velocity = Vector2((target_x - global_position.x) * 2.2, (target_y - global_position.y) * 3.0)
			if not is_hurt:
				sprite.play("idle")
			if state_timer <= 0.0:
				if randf() < 0.52:
					ai_state = "lament"
					state_timer = 1.35
					AudioManager.play_sfx("lament", 0.06)
					_spawn_lament_orbs(player.global_position)
				else:
					ai_state = "dash_prep"
					state_timer = 0.55
					dash_dir = 1.0 if player.global_position.x >= global_position.x else -1.0
					facing = int(dash_dir)
					sprite.flip_h = (facing < 0)
		"lament":
			velocity = Vector2(0.0, sin(time_acc * 5.0) * 18.0)
			if not is_hurt:
				sprite.play("lament")
			if state_timer <= 0.0:
				ai_state = "vulnerable"
				state_timer = 1.85 if not phase_two else 1.55
		"dash_prep":
			# Señal visual clara antes de deslizarse sobre el agua
			velocity = Vector2(-dash_dir * 28.0, (arena_floor_y - 24.0 - global_position.y) * 4.0)
			sprite.modulate = Color(0.75, 1.25, 1.5, 1.0)
			sprite.play("lament")
			if state_timer <= 0.0:
				sprite.modulate = Color(1, 1, 1, 1)
				ai_state = "dash"
				state_timer = 0.92
		"dash":
			var spd := 275.0 if phase_two else 225.0
			velocity = Vector2(dash_dir * spd, (arena_floor_y - 18.0 - global_position.y) * 5.0)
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
			# Ventana clara cerca del suelo para golpear con el machete
			velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			velocity.y = (arena_floor_y - 4.0 - global_position.y) * 3.0
			if not is_hurt:
				sprite.play("idle")
			if state_timer <= 0.0:
				ai_state = "hover"
				state_timer = 1.2 if phase_two else 1.5

	global_position.x = clampf(global_position.x, arena_left_x + 20.0, arena_right_x - 20.0)
	move_and_slide()

func _spawn_lament_orbs(player_pos: Vector2) -> void:
	var count := 4 if phase_two else 3
	var base_dir := (player_pos + Vector2(0, -18) - (global_position + Vector2(0, -28))).normalized()
	for i in range(count):
		var spread := (i - (count - 1) * 0.5) * 0.24
		var orb := Area2D.new()
		orb.set_script(load("res://scripts/enemies/proyectil_espectral.gd"))
		orb.collision_layer = 4
		orb.collision_mask = 3
		orb.speed = 155.0 if not phase_two else 185.0
		orb.global_position = global_position + Vector2(0, -28)
		orb.direction = base_dir.rotated(spread)
		var sp := Sprite2D.new()
		sp.texture = orb_tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	hp = max(0, hp - amount)
	GameState.boss_hp_changed.emit(hp, max_hp)
	_flash_hurt()
	velocity.x += knockback.x * 0.25
	if hp <= 0:
		_die()
	else:
		is_hurt = true
		hurt_timer = 0.20
		sprite.play("hurt")

func _die() -> void:
	is_dead = true
	active = false
	GameState.llorona_defeated = true
	GameState.unlock_mark(1)
	GameState.boss_defeated.emit(boss_display_name)
	AudioManager.play_sfx("lament", 0.0)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if has_node("DamageArea/CollisionShape2D"):
		$DamageArea/CollisionShape2D.set_deferred("disabled", true)
	sprite.play("defeat")
	await sprite.animation_finished
	encounter_finished.emit()
	queue_free()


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
