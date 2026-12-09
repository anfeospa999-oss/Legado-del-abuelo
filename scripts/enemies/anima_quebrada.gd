extends EnemyBase

@export var float_speed: float = 48.0
@export var shoot_range: float = 230.0
@export var shoot_cooldown: float = 2.4

var base_pos: Vector2
var time_acc: float = 0.0
var cooldown: float = 1.2
var casting: bool = false
var orb_tex: Texture2D

func _ready() -> void:
	max_hp = 38
	contact_damage = 10
	is_flying = true
	super._ready()
	base_pos = global_position
	orb_tex = load("res://assets/environment/spectral_orb.png")
	if has_node("DamageArea"):
		$DamageArea.body_entered.connect(_damage_player_body)

func _setup_animations() -> void:
	var specs := [
		{"name": "idle", "row": 0, "count": 4, "fps": 6.0, "loop": true},
		{"name": "move", "row": 1, "count": 4, "fps": 7.0, "loop": true},
		{"name": "cast", "row": 2, "count": 4, "fps": 10.0, "loop": false},
		{"name": "hurt", "row": 3, "count": 2, "fps": 10.0, "loop": false},
		{"name": "death", "row": 4, "count": 4, "fps": 8.0, "loop": false},
	]
	sprite.sprite_frames = SpriteSheetLoader.build_sprite_frames(
		"res://assets/sprites/anima_sheet.png", 96, 96, specs
	)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.play("idle")

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	time_acc += delta
	if is_hurt:
		hurt_timer -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 480.0 * delta)
		move_and_slide()
		if hurt_timer <= 0.0:
			is_hurt = false
		return

	if GameState.is_dialogue_active:
		velocity = Vector2.ZERO
		return

	var player: Node2D = get_tree().get_first_node_in_group("player")
	cooldown -= delta

	# Oscilación flotante suave sobre la quebrada
	var hover_y := base_pos.y + sin(time_acc * 2.4) * 14.0
	velocity.y = (hover_y - global_position.y) * 3.0

	if player and global_position.distance_to(player.global_position) < shoot_range:
		facing = 1 if player.global_position.x >= global_position.x else -1
		sprite.flip_h = (facing < 0)
		var desired_x := player.global_position.x - facing * 130.0
		velocity.x = clampf((desired_x - global_position.x) * 1.4, -float_speed, float_speed)
		if cooldown <= 0.0 and not casting:
			_cast_orb(player.global_position + Vector2(0, -16))
	else:
		velocity.x = sin(time_acc * 1.1) * (float_speed * 0.6)
		if not casting:
			sprite.play("move")

	move_and_slide()

func _cast_orb(target_pos: Vector2) -> void:
	casting = true
	cooldown = shoot_cooldown
	sprite.play("cast")
	await get_tree().create_timer(0.32).timeout
	if is_dead or not is_inside_tree():
		return
	var orb := Area2D.new()
	orb.set_script(load("res://scripts/enemies/proyectil_espectral.gd"))
	orb.collision_layer = 4
	orb.collision_mask = 3
	orb.global_position = global_position + Vector2(facing * 12.0, -14.0)
	orb.direction = (target_pos - orb.global_position).normalized()
	var sp := Sprite2D.new()
	sp.texture = orb_tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	orb.add_child(sp)
	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 6.0
	col.shape = sh
	orb.add_child(col)
	get_parent().add_child(orb)
	casting = false
	sprite.play("idle")
