extends EnemyBase

## Antagonista original de cierre (Capítulo V — El Umbral del Diablo).
## Inspirado en motivos de pactos y engaños (mitología propia del juego).
## Combate en dos fases claras con uso completo del machete de cinco marcas.

signal encounter_finished

@export var boss_display_name: String = "El Diablo — Señor del Umbral"
@export var arena_left_x: float = 2120.0
@export var arena_right_x: float = 2780.0
@export var arena_floor_y: float = 298.0

var active: bool = false
var ai_state: String = "dormant"
var state_timer: float = 0.0
var dash_dir: float = -1.0
var phase_two: bool = false
var orb_tex: Texture2D
var spawn_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	max_hp = 320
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
		"res://assets/sprites/diablo_sheet.png", 160, 192, specs
	)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func start_encounter() -> void:
	if active or is_dead:
		return
	visible = true
	ai_state = "appear"
	AudioManager.play_sfx("lament", 0.1)
	sprite.play("appear")
	await sprite.animation_finished
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	active = true
	ai_state = "hover"
	state_timer = 1.1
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
		AudioManager.play_sfx("lament", 0.14)

	match ai_state:
		"hover":
			facing = 1 if player.global_position.x >= global_position.x else -1
			sprite.flip_h = (facing < 0)
			velocity.x = facing * 64.0
			if not is_hurt:
				sprite.play("idle")
			if state_timer <= 0.0:
				if randf() < 0.5:
					ai_state = "pact_fire"
					state_timer = 1.1
					_spawn_ember_orbs(player.global_position)
				else:
					ai_state = "dash_prep"
					state_timer = 0.45
					dash_dir = 1.0 if player.global_position.x >= global_position.x else -1.0
					facing = int(dash_dir)
					sprite.flip_h = (facing < 0)
		"pact_fire":
			velocity.x = 0.0
			if not is_hurt:
				sprite.play("special")
			if state_timer <= 0.0:
				ai_state = "vulnerable"
				state_timer = 1.85 if not phase_two else 1.55
		"dash_prep":
			velocity.x = -dash_dir * 30.0
			sprite.modulate = Color(1.5, 0.85, 0.75, 1.0)
			sprite.play("special")
			if state_timer <= 0.0:
				sprite.modulate = Color(1, 1, 1, 1)
				ai_state = "dash"
				state_timer = 0.76
		"dash":
			var spd := 325.0 if phase_two else 265.0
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
				ai_state = "hover"
				state_timer = 1.0 if phase_two else 1.25

	global_position.x = clampf(global_position.x, arena_left_x + 20.0, arena_right_x - 20.0)
	move_and_slide()


func _spawn_ember_orbs(target_pos: Vector2) -> void:
	var count := 5 if phase_two else 3
	var base_dir := (target_pos + Vector2(0, -16) - (global_position + Vector2(0, -32))).normalized()
	for i in range(count):
		var spread := (i - (count - 1) * 0.5) * 0.20
		var orb := Area2D.new()
		orb.set_script(load("res://scripts/enemies/proyectil_espectral.gd"))
		orb.collision_layer = 4
		orb.collision_mask = 3
		orb.speed = 175.0 if not phase_two else 210.0
		orb.global_position = global_position + Vector2(0, -32)
		orb.direction = base_dir.rotated(spread)
		var sp := Sprite2D.new()
		sp.texture = orb_tex
		sp.modulate = Color(1.0, 0.42, 0.28, 1.0)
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
	# Con 4+ marcas activas, el machete inflige mayor daño al sello final
	var bonus: int = 8 if GameState.marks_unlocked >= 4 else 0
	super.take_damage(amount + bonus, Vector2(knockback.x * 0.20, 0.0))
	GameState.boss_hp_changed.emit(hp, max_hp)


func _die() -> void:
	is_dead = true
	active = false
	GameState.diablo_defeated = true
	GameState.unlock_mark(5)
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
