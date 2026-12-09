extends EnemyBase

## Adaptación creativa de La Patasola (Capítulo II — Bosque Húmedo del Tolima).
## Inspirada en variantes tolimenses: defensora del monte que confunde con llamados
## y señuelos entre la maleza. Patrones: 1) Señuelo ilusorio, 2) Emboscada rápida,
## 3) Ventana de recuperación vulnerable para contraatacar con el machete.

signal encounter_finished

@export var boss_display_name: String = "La Patasola — Guardiana del Monte Espeso"
@export var arena_left_x: float = 2520.0
@export var arena_right_x: float = 3150.0
@export var arena_floor_y: float = 298.0

var active: bool = false
var ai_state: String = "dormant"
var state_timer: float = 0.0
var dash_dir: float = -1.0
var phase_two: bool = false
var decoy_sprite: Sprite2D = null
var spawn_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	max_hp = 210
	contact_damage = 16
	is_flying = false
	super._ready()
	add_to_group("boss")
	spawn_position = global_position
	visible = false
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = true
	if has_node("DamageArea"):
		$DamageArea.body_entered.connect(_damage_player_body)


func _setup_animations() -> void:
	var specs := [
		{"name": "appear", "row": 0, "count": 4, "fps": 6.0, "loop": false},
		{"name": "idle", "row": 1, "count": 4, "fps": 6.0, "loop": true},
		{"name": "lure", "row": 2, "count": 4, "fps": 8.0, "loop": true},
		{"name": "dash", "row": 3, "count": 4, "fps": 12.0, "loop": true},
		{"name": "hurt", "row": 4, "count": 2, "fps": 10.0, "loop": false},
		{"name": "defeat", "row": 5, "count": 4, "fps": 5.0, "loop": false},
	]
	sprite.sprite_frames = SpriteSheetLoader.build_sprite_frames(
		"res://assets/sprites/patasola_sheet.png", 160, 192, specs
	)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func start_encounter() -> void:
	if active or is_dead:
		return
	visible = true
	ai_state = "appear"
	AudioManager.play_sfx("lament", 0.08)
	sprite.play("appear")
	await sprite.animation_finished
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	active = true
	ai_state = "stalk"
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
		AudioManager.play_sfx("lament", 0.12)

	match ai_state:
		"stalk":
			facing = 1 if player.global_position.x >= global_position.x else -1
			sprite.flip_h = (facing < 0)
			var dist := absf(player.global_position.x - global_position.x)
			velocity.x = facing * (72.0 if dist > 110.0 else -48.0)
			if not is_hurt:
				sprite.play("idle")
			if state_timer <= 0.0:
				if randf() < 0.45:
					ai_state = "lure"
					state_timer = 1.1
					_spawn_decoy(player.global_position)
				else:
					ai_state = "dash_prep"
					state_timer = 0.48
					dash_dir = 1.0 if player.global_position.x >= global_position.x else -1.0
					facing = int(dash_dir)
					sprite.flip_h = (facing < 0)
		"lure":
			velocity.x = 0.0
			if not is_hurt:
				sprite.play("lure")
			if state_timer <= 0.0:
				_clear_decoy()
				# Salto rápido al otro lado del claro
				var target_x := (
					arena_left_x + 70.0
					if global_position.x > (arena_left_x + arena_right_x) * 0.5
					else arena_right_x - 70.0
				)
				global_position.x = target_x
				ai_state = "dash_prep"
				state_timer = 0.42
				dash_dir = 1.0 if player.global_position.x >= global_position.x else -1.0
				facing = int(dash_dir)
				sprite.flip_h = (facing < 0)
		"dash_prep":
			velocity.x = -dash_dir * 30.0
			sprite.modulate = Color(0.85, 1.35, 0.9, 1.0)
			sprite.play("lure")
			if state_timer <= 0.0:
				sprite.modulate = Color(1, 1, 1, 1)
				ai_state = "dash"
				state_timer = 0.72
		"dash":
			var spd := 290.0 if phase_two else 235.0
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
				ai_state = "stalk"
				state_timer = 1.1 if phase_two else 1.35

	global_position.x = clampf(global_position.x, arena_left_x + 20.0, arena_right_x - 20.0)
	move_and_slide()


func _spawn_decoy(player_pos: Vector2) -> void:
	_clear_decoy()
	decoy_sprite = Sprite2D.new()
	var tex: Texture2D = load("res://assets/sprites/patasola_sheet.png")
	decoy_sprite.texture = tex
	decoy_sprite.region_enabled = true
	decoy_sprite.region_rect = Rect2(0, 192, 160, 192)
	decoy_sprite.scale = Vector2(0.5, 0.5)
	decoy_sprite.modulate = Color(0.7, 1.0, 0.8, 0.45)
	var offset_x := 115.0 if player_pos.x < (arena_left_x + arena_right_x) * 0.5 else -115.0
	decoy_sprite.global_position = Vector2(
		clampf(player_pos.x + offset_x, arena_left_x + 40.0, arena_right_x - 40.0),
		arena_floor_y - 44.0
	)
	get_parent().add_child(decoy_sprite)


func _clear_decoy() -> void:
	if decoy_sprite and is_instance_valid(decoy_sprite):
		decoy_sprite.queue_free()
	decoy_sprite = null


func take_damage(amount: int, knockback: Vector2) -> void:
	if not active or is_dead:
		return
	super.take_damage(amount, Vector2(knockback.x * 0.25, 0.0))
	GameState.boss_hp_changed.emit(hp, max_hp)


func _die() -> void:
	is_dead = true
	active = false
	_clear_decoy()
	GameState.patasola_defeated = true
	GameState.unlock_mark(2)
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
	_clear_decoy()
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
