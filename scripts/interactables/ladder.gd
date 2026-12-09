extends Area2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("register_ladder"):
		body.register_ladder(true, global_position.x)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("register_ladder"):
		body.register_ladder(false, global_position.x)
