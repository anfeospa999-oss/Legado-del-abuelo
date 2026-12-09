class_name Tomas
extends CharacterBody2D

signal health_changed(current_hp: int, max_hp: int)
signal died

@export var walk_speed: float = 128.0
@export var run_speed: float = 196.0
@export var acceleration: float = 1150.0
@export var friction: float = 1300.0
@export var air_accel: float = 760.0
@export var jump_velocity: float = -345.0
@export var gravity_up: float = 880.0
@export var gravity_down: float = 1120.0
@export var climb_speed: float = 105.0
@export var light_damage: int = 26
@export var heavy_damage: int = 46

var facing: int = 1
var coyote_timer: float = 0.0
var jump_buffer: float = 0.0
var was_on_floor: bool = true
var land_timer: float = 0.0
var step_timer: float = 0.0

var is_attacking: bool = false
var is_heavy_attack: bool = false
var attack_timer: float = 0.0
var attack_cooldown: float = 0.0
var heavy_cooldown: float = 0.0
var hit_targets_this_swing: Array = []

var is_hurt: bool = false
var hurt_timer: float = 0.0
var invuln_timer: float = 0.0
var is_dead: bool = false
var is_crouching: bool = false

var on_ladder_count: int = 0
var is_climbing: bool = false
var current_ladder_x: float = 0.0
var current_interactable: Node = null
var control_locked: bool = false

var _shake_amount: float = 0.0
var _last_safe_pos: Vector2 = Vector2(120, 298)
var _hitstop_active: bool = false
var _was_dialogue_active: bool = false
var _dialogue_exit_cooldown: float = 0.0
var _air_slash_used: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var machete_pivot: Node2D = $MachetePivot
@onready var machete_hitbox: Area2D = $MachetePivot/MacheteHitbox
@onready var machete_shape: CollisionShape2D = $MachetePivot/MacheteHitbox/CollisionShape2D
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	add_to_group("player")
	_setup_animations()
	machete_shape.disabled = true
	machete_hitbox.body_entered.connect(_on_machete_body_entered)
	machete_hitbox.area_entered.connect(_on_machete_area_entered)
	health_changed.emit(GameState.player_hp, GameState.player_max_hp)

func _setup_animations() -> void:
	var specs := [
		{"name": "idle", "row": 0, "count": 4, "fps": 6.0, "loop": true},
		{"name": "walk", "row": 1, "count": 6, "fps": 10.0, "loop": true},
		{"name": "run", "row": 2, "count": 6, "fps": 13.0, "loop": true},
		{"name": "jump", "row": 3, "count": 2, "fps": 8.0, "loop": false},
		{"name": "fall", "row": 4, "count": 2, "fps": 8.0, "loop": true},
		{"name": "land", "row": 5, "count": 2, "fps": 12.0, "loop": false},
		{"name": "crouch", "row": 6, "count": 2, "fps": 4.0, "loop": true},
		{"name": "climb", "row": 7, "count": 4, "fps": 8.0, "loop": true},
		{"name": "attack", "row": 8, "count": 5, "fps": 18.0, "loop": false},
		{"name": "heavy_attack", "row": 9, "count": 6, "fps": 14.0, "loop": false},
		{"name": "hurt", "row": 10, "count": 2, "fps": 10.0, "loop": false},
		{"name": "death", "row": 11, "count": 4, "fps": 7.0, "loop": false},
	]
	sprite.sprite_frames = SpriteSheetLoader.build_sprite_frames(
		"res://assets/sprites/tomas_sheet.png", 128, 128, specs
	)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.play("idle")

func _physics_process(delta: float) -> void:
	_update_camera_shake(delta)

	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.y += gravity_down * delta
		move_and_slide()
		return

	if invuln_timer > 0.0:
		invuln_timer -= delta
		sprite.modulate.a = 0.55 if int(invuln_timer * 20.0) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0

	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if heavy_cooldown > 0.0:
		heavy_cooldown -= delta
	if land_timer > 0.0:
		land_timer -= delta

	# Bloqueo durante diálogo o cinemática breve
	if GameState.is_dialogue_active or control_locked:
		_was_dialogue_active = GameState.is_dialogue_active
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		if not is_on_floor():
			velocity.y += gravity_down * delta
		move_and_slide()
		_play_anim("idle")
		return

	if _was_dialogue_active:
		_was_dialogue_active = false
		_dialogue_exit_cooldown = 0.16
	if _dialogue_exit_cooldown > 0.0:
		_dialogue_exit_cooldown -= delta

	if is_hurt:
		hurt_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
		velocity.y += gravity_down * delta
		move_and_slide()
		if hurt_timer <= 0.0:
			is_hurt = false
		return

	# Interacción contextual con [E]
	if Input.is_action_just_pressed("interact") and current_interactable != null:
		if current_interactable.has_method("interact"):
			current_interactable.interact(self)
			return

	# Escalera de madera (referencia del video)
	var vertical_input := Input.get_axis("move_up", "move_down")
	if on_ladder_count > 0 and abs(vertical_input) > 0.1 and not is_attacking:
		is_climbing = true
	elif on_ladder_count <= 0:
		is_climbing = false

	if is_climbing:
		var h_in := Input.get_axis("move_left", "move_right")
		if abs(h_in) < 0.05 and current_ladder_x != 0.0:
			global_position.x = move_toward(global_position.x, current_ladder_x, 90.0 * delta)
		velocity.x = h_in * (walk_speed * 0.65)
		velocity.y = vertical_input * climb_speed
		if Input.is_action_just_pressed("jump"):
			is_climbing = false
			velocity.y = jump_velocity * 0.85
			AudioManager.play_sfx("jump")
		move_and_slide()
		if abs(velocity.y) > 5.0:
			_play_anim("climb")
		else:
			sprite.pause()
		return

	# Combate con machete
	if not is_attacking and GameState.has_machete and _dialogue_exit_cooldown <= 0.0:
		if Input.is_action_just_pressed("heavy_attack") and heavy_cooldown <= 0.0:
			_start_attack(true)
		elif Input.is_action_just_pressed("attack") and attack_cooldown <= 0.0:
			_start_attack(false)

	if is_attacking:
		attack_timer -= delta
		var total_dur := 0.42 if is_heavy_attack else 0.27
		var elapsed := total_dur - attack_timer
		# Ventana activa del filo del machete (tras preparación breve)
		var active_start := 0.14 if is_heavy_attack else 0.06
		var active_end := 0.30 if is_heavy_attack else 0.18
		machete_shape.disabled = not (elapsed >= active_start and elapsed <= active_end)
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, 750.0 * delta)
		else:
			var air_dir := Input.get_axis("move_left", "move_right")
			var air_speed := (run_speed if Input.is_action_pressed("run") else walk_speed) * air_dir
			velocity.x = move_toward(velocity.x, air_speed, air_accel * delta)
			velocity.y = min(560.0, velocity.y + gravity_down * delta)
		move_and_slide()
		if attack_timer <= 0.0:
			is_attacking = false
			machete_shape.disabled = true
		return

	# Coyote time & Jump buffer
	if is_on_floor():
		coyote_timer = 0.11
		_air_slash_used = false
	else:
		coyote_timer = max(0.0, coyote_timer - delta)

	if Input.is_action_just_pressed("jump") and _dialogue_exit_cooldown <= 0.0:
		jump_buffer = 0.11
	else:
		jump_buffer = max(0.0, jump_buffer - delta)

	# Movimiento horizontal fluido
	var dir := Input.get_axis("move_left", "move_right")
	is_crouching = is_on_floor() and Input.is_action_pressed("move_down") and abs(dir) < 0.2
	var is_running := Input.is_action_pressed("run")
	var target_speed := (run_speed if is_running else walk_speed) * dir
	if is_crouching:
		target_speed = 0.0

	if abs(dir) > 0.05:
		var accel := acceleration if is_on_floor() else air_accel
		velocity.x = move_toward(velocity.x, target_speed, accel * delta)
		facing = 1 if dir > 0 else -1
		sprite.flip_h = (facing < 0)
		machete_pivot.scale.x = facing
	else:
		var decel := friction if is_on_floor() else air_accel * 0.45
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	# Salto con altura variable
	if jump_buffer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		jump_buffer = 0.0
		coyote_timer = 0.0
		AudioManager.play_sfx("jump")

	if Input.is_action_just_released("jump") and velocity.y < -90.0:
		velocity.y *= 0.55

	# Gravedad consistente
	if not is_on_floor():
		var g := gravity_up if velocity.y < 0.0 else gravity_down
		velocity.y = min(560.0, velocity.y + g * delta)

	move_and_slide()

	# Aterrizaje
	if is_on_floor() and not was_on_floor:
		land_timer = 0.12
		AudioManager.play_sfx("land")
		_spawn_dust_particles(4)
	if is_on_floor():
		_last_safe_pos = global_position
	was_on_floor = is_on_floor()

	# Recuperación segura si cae al agua de la quebrada
	if global_position.y > 352.0:
		take_damage(12, Vector2(0, -100))
		if not is_dead:
			global_position = _last_safe_pos + Vector2(-facing * 12.0, -8.0)
			velocity = Vector2.ZERO

	# Pasos sonoros
	if is_on_floor() and abs(velocity.x) > 35.0:
		step_timer -= delta
		if step_timer <= 0.0:
			AudioManager.play_sfx("step", 0.12)
			step_timer = 0.24 if is_running else 0.34
	else:
		step_timer = 0.08

	_update_animation(is_running)

func _start_attack(heavy: bool) -> void:
	is_attacking = true
	is_heavy_attack = heavy
	hit_targets_this_swing.clear()
	attack_timer = 0.42 if heavy else 0.27
	attack_cooldown = 0.24
	if heavy:
		heavy_cooldown = 0.52
	# Impulso sutil en suelo o leve suspensión en el primer golpe aéreo
	if is_on_floor():
		velocity.x = facing * (115.0 if heavy else 70.0)
	elif not _air_slash_used:
		velocity.y = min(velocity.y, 35.0)
		_air_slash_used = true
	AudioManager.play_sfx("machete_heavy" if heavy else "machete")
	_play_anim("heavy_attack" if heavy else "attack")

func _on_machete_body_entered(body: Node) -> void:
	_try_hit_target(body)

func _on_machete_area_entered(area: Area2D) -> void:
	if area.get_parent():
		_try_hit_target(area.get_parent())

func _try_hit_target(target: Node) -> void:
	if not is_attacking or target == self or hit_targets_this_swing.has(target):
		return
	if target.has_method("take_damage"):
		hit_targets_this_swing.append(target)
		var dmg := (heavy_damage if is_heavy_attack else light_damage) + (GameState.marks_unlocked * 4)
		var knock := Vector2(facing * (185.0 if is_heavy_attack else 120.0), -85.0)
		target.take_damage(dmg, knock)
		# Retroceso leve en Tomás al impactar (peso físico del machete)
		velocity.x = -facing * (65.0 if is_heavy_attack else 40.0)
		add_camera_shake(4.5 if is_heavy_attack else 2.2)
		AudioManager.play_sfx("hit")
		var hit_pos := global_position + Vector2(facing * 24.0, -22.0)
		_spawn_impact_particles(hit_pos, is_heavy_attack)
		_trigger_hitstop(0.055 if is_heavy_attack else 0.042)

func take_damage(amount: int, knockback: Vector2) -> void:
	if is_dead or invuln_timer > 0.0 or GameState.is_dialogue_active:
		return
	GameState.player_hp = max(0, GameState.player_hp - amount)
	GameState.stats_changed.emit()
	health_changed.emit(GameState.player_hp, GameState.player_max_hp)
	AudioManager.play_sfx("hurt")
	add_camera_shake(5.0)

	is_attacking = false
	machete_shape.disabled = true
	velocity = knockback

	if GameState.player_hp <= 0:
		_die()
	else:
		is_hurt = true
		hurt_timer = 0.24
		invuln_timer = 1.25
		_play_anim("hurt")

func _die() -> void:
	is_dead = true
	_play_anim("death")
	died.emit()
	await get_tree().create_timer(1.4).timeout
	respawn_at_checkpoint()

func respawn_at_checkpoint() -> void:
	is_dead = false
	is_hurt = false
	is_attacking = false
	invuln_timer = 1.0
	GameState.player_hp = GameState.player_max_hp
	GameState.stats_changed.emit()
	health_changed.emit(GameState.player_hp, GameState.player_max_hp)
	global_position = GameState.checkpoint_position
	velocity = Vector2.ZERO
	_play_anim("idle")
	GameState.boss_reset.emit()
	for boss_node in get_tree().get_nodes_in_group("boss"):
		if boss_node.has_method("reset_encounter"):
			boss_node.reset_encounter()

func add_camera_shake(amount: float) -> void:
	_shake_amount = max(_shake_amount, amount)

func _update_camera_shake(delta: float) -> void:
	if _shake_amount > 0.1:
		camera.offset = Vector2(
			randf_range(-_shake_amount, _shake_amount),
			randf_range(-_shake_amount, _shake_amount)
		)
		_shake_amount = move_toward(_shake_amount, 0.0, 22.0 * delta)
	else:
		camera.offset = Vector2.ZERO

func register_ladder(entering: bool, ladder_x: float = 0.0) -> void:
	on_ladder_count = max(0, on_ladder_count + (1 if entering else -1))
	if entering:
		current_ladder_x = ladder_x

func set_interactable(node: Node, prompt: String) -> void:
	current_interactable = node
	GameState.interact_prompt_changed.emit(prompt)

func clear_interactable(node: Node) -> void:
	if current_interactable == node:
		current_interactable = null
		GameState.interact_prompt_changed.emit("")

func _update_animation(is_running: bool) -> void:
	if not is_on_floor():
		_play_anim("jump" if velocity.y < 0.0 else "fall")
	elif land_timer > 0.0 and abs(velocity.x) < 40.0:
		_play_anim("land")
	elif is_crouching:
		_play_anim("crouch")
	elif abs(velocity.x) > 15.0:
		_play_anim("run" if is_running else "walk")
	else:
		_play_anim("idle")

func _play_anim(anim_name: String) -> void:
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)


func _trigger_hitstop(duration: float) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


func _spawn_impact_particles(pos: Vector2, heavy: bool) -> void:
	if not get_parent():
		return
	var p := CPUParticles2D.new()
	p.global_position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 12 if heavy else 7
	p.lifetime = 0.28
	p.direction = Vector2(facing, -0.35)
	p.spread = 58.0
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 115.0 if heavy else 85.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.5 if heavy else 2.5
	var mark_colors := [
		Color(0.95, 0.92, 0.78, 0.9),
		Color(0.76, 0.90, 0.98, 0.9),
		Color(0.72, 0.95, 0.78, 0.9),
		Color(0.68, 0.94, 0.96, 0.9),
		Color(0.98, 0.88, 0.58, 0.9),
		Color(1.0, 0.62, 0.42, 0.95),
	]
	var idx := clampi(GameState.marks_unlocked, 0, mark_colors.size() - 1)
	p.color = mark_colors[idx]
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(0.5).timeout.connect(p.queue_free)


func _spawn_dust_particles(count: int) -> void:
	if not get_parent():
		return
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(0, -2)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.24
	p.direction = Vector2(0, -1)
	p.spread = 75.0
	p.initial_velocity_min = 18.0
	p.initial_velocity_max = 42.0
	p.gravity = Vector2(0, 90)
	p.scale_amount_min = 1.8
	p.scale_amount_max = 2.8
	p.color = Color(0.65, 0.58, 0.46, 0.65)
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(0.45).timeout.connect(p.queue_free)
