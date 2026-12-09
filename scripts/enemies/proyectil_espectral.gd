extends Area2D

@export var speed: float = 165.0
@export var damage: int = 11
@export var lifetime: float = 3.2

var direction: Vector2 = Vector2.LEFT

func _ready() -> void:
	add_to_group("spectral_projectile")
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	global_position += direction.normalized() * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		var push := 1.0 if direction.x >= 0.0 else -1.0
		body.take_damage(damage, Vector2(push * 130.0, -110.0))
		queue_free()
	elif body is StaticBody2D or body is TileMapLayer:
		queue_free()
