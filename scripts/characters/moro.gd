class_name Moro
extends CharacterBody2D

@export var walk_speed: float = 115.0
@export var run_speed: float = 205.0
@export var follow_distance: float = 44.0
@export var run_threshold: float = 95.0
@export var gravity: float = 900.0
@export var jump_velocity: float = -330.0

var target_player: Node2D = null
var idle_time: float = 0.0
var react_timer: float = 0.0
var bark_cooldown: float = 0.0
var facing: int = 1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("companion")
	_setup_animations()
	call_deferred("_find_player")

func _find_player() -> void:
	target_player = get_tree().get_first_node_in_group("player")

func _setup_animations() -> void:
	var specs := [
		{"name": "idle", "row": 0, "count": 4, "fps": 6.0, "loop": true},
		{"name": "walk", "row": 1, "count": 4, "fps": 9.0, "loop": true},
		{"name": "run", "row": 2, "count": 4, "fps": 13.0, "loop": true},
		{"name": "sit_wait", "row": 3, "count": 2, "fps": 3.0, "loop": true},
		{"name": "react", "row": 4, "count": 3, "fps": 10.0, "loop": false},
	]
	sprite.sprite_frames = SpriteSheetLoader.build_sprite_frames(
		"res://assets/sprites/moro_sheet.png", 96, 72, specs
	)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.play("idle")

func _physics_process(delta: float) -> void:
	if target_player == null:
		_find_player()
		return

	if bark_cooldown > 0.0:
		bark_cooldown -= delta
	if react_timer > 0.0:
		react_timer -= delta

	if not is_on_floor():
		velocity.y = min(520.0, velocity.y + gravity * delta)

	# Reacción orgánica a enemigos o pistas cercanas (sin volverse detector mágico infalible)
	_check_environment_reactions()

	# Si quedó demasiado lejos (p. ej. tras escalera alta), reaparece cerca con suavidad
	var dist_total := global_position.distance_to(target_player.global_position)
	if dist_total > 340.0:
		global_position = target_player.global_position + Vector2(-facing * 36.0, -8.0)
		velocity = Vector2.ZERO

	# Posición ideal un poco detrás de Tomás para no estorbar nunca
	var player_dir := 1
	if "facing" in target_player:
		player_dir = target_player.facing
	var desired_x := target_player.global_position.x - player_dir * follow_distance
	var dx := desired_x - global_position.x
	var dy := target_player.global_position.y - global_position.y

	if react_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	elif abs(dx) > 12.0:
		idle_time = 0.0
		var speed := run_speed if abs(dx) > run_threshold else walk_speed
		var dir := signf(dx)
		velocity.x = move_toward(velocity.x, dir * speed, 950.0 * delta)
		facing = 1 if dir > 0 else -1
		sprite.flip_h = (facing < 0)
		# Saltar desniveles o rocas al seguir a Tomás
		if is_on_floor() and (is_on_wall() or (dy < -36.0 and abs(dx) < 120.0)):
			velocity.y = jump_velocity
	else:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		idle_time += delta

	move_and_slide()
	_update_animation()

func _check_environment_reactions() -> void:
	if bark_cooldown > 0.0 or GameState.is_dialogue_active:
		return
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < 150.0:
			trigger_react(enemy.global_position.x)
			return
	for clue in get_tree().get_nodes_in_group("clues"):
		if is_instance_valid(clue) and global_position.distance_to(clue.global_position) < 95.0:
			if "already_read" in clue and not clue.already_read:
				trigger_react(clue.global_position.x)
				return

func trigger_react(look_x: float) -> void:
	react_timer = 0.45
	bark_cooldown = 4.5
	facing = 1 if look_x >= global_position.x else -1
	sprite.flip_h = (facing < 0)
	AudioManager.play_sfx("bark", 0.1)
	sprite.play("react")

func _update_animation() -> void:
	if react_timer > 0.0:
		return
	if abs(velocity.x) > 140.0:
		_play_anim("run")
	elif abs(velocity.x) > 14.0:
		_play_anim("walk")
	elif idle_time > 2.2:
		_play_anim("sit_wait")
	else:
		_play_anim("idle")

func _play_anim(anim_name: String) -> void:
	if sprite.animation != anim_name:
		sprite.play(anim_name)
