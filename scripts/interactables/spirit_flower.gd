extends Area2D

var base_y: float = 0.0
var t: float = 0.0

func _ready() -> void:
	base_y = position.y
	t = randf() * TAU
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	t += delta * 2.5
	position.y = base_y + sin(t) * 2.5

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		AudioManager.play_sfx("pickup")
		GameState.add_coffee()
		if body.has_signal("health_changed"):
			body.health_changed.emit(GameState.player_hp, GameState.player_max_hp)
		_spawn_warm_flash()
		queue_free()


func _spawn_warm_flash() -> void:
	if not get_parent():
		return
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(0, -10)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 10
	p.lifetime = 0.35
	p.spread = 180.0
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 58.0
	p.gravity = Vector2(0, -20)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.2
	p.color = Color(1.0, 0.82, 0.38, 0.9)
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(0.55).timeout.connect(p.queue_free)
