extends EnemyBase

@export var patrol_speed: float = 55.0
@export var charge_speed: float = 178.0
@export var detect_range: float = 190.0
@export var patrol_span: float = 95.0

var origin_x: float = 0.0
var state: String = "patrol" # patrol, windup, charge, recover
var state_timer: float = 0.0

func _ready() -> void:
	max_hp = 55
	contact_damage = 14
	super._ready()
	origin_x = global_position.x
	if has_node("DamageArea"):
		$DamageArea.body_entered.connect(_damage_player_body)

func _setup_animations() -> void:
	var specs := [
		{"name": "idle", "row": 0, "count": 4, "fps": 6.0, "loop": true},
		{"name": "patrol", "row": 1, "count": 4, "fps": 8.0, "loop": true},
		{"name": "charge", "row": 2, "count": 4, "fps": 14.0, "loop": true},
		{"name": "hurt", "row": 3, "count": 2, "fps": 10.0, "loop": false},
		{"name": "death", "row": 4, "count": 4, "fps": 8.0, "loop": false},
	]
	sprite.sprite_frames = SpriteSheetLoader.build_sprite_frames(
		"res://assets/sprites/jabali_sheet.png", 128, 96, specs
	)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.play("patrol")

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y = min(520.0, velocity.y + gravity * delta)

	if is_hurt:
		hurt_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		move_and_slide()
		if hurt_timer <= 0.0:
			is_hurt = false
		return

	if GameState.is_dialogue_active:
		velocity.x = 0.0
		move_and_slide()
		sprite.play("idle")
		return

	var player: Node2D = get_tree().get_first_node_in_group("player")
	state_timer -= delta

	match state:
		"patrol":
			velocity.x = facing * patrol_speed
			if global_position.x < origin_x - patrol_span:
				facing = 1
			elif global_position.x > origin_x + patrol_span:
				facing = -1
			elif is_on_wall():
				facing *= -1
			sprite.flip_h = (facing < 0)
			sprite.play("patrol")
			var in_range: bool = (
				player != null
				and global_position.distance_to(player.global_position) < detect_range
				and absf(player.global_position.y - global_position.y) < 48.0
			)
			if in_range:
				facing = 1 if player.global_position.x >= global_position.x else -1
				sprite.flip_h = (facing < 0)
				state = "windup"
				state_timer = 0.42
		"windup":
			# Telegrafía clara antes de embestir
			velocity.x = move_toward(velocity.x, -facing * 20.0, 260.0 * delta)
			sprite.play("idle")
			sprite.modulate = Color(1.25, 0.9, 0.9, 1.0)
			if state_timer <= 0.0:
				sprite.modulate = Color(1, 1, 1, 1)
				state = "charge"
				state_timer = 0.85
		"charge":
			velocity.x = facing * charge_speed
			sprite.play("charge")
			if state_timer <= 0.0 or is_on_wall():
				state = "recover"
				state_timer = 0.65
		"recover":
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
			sprite.play("idle")
			if state_timer <= 0.0:
				state = "patrol"

	move_and_slide()
