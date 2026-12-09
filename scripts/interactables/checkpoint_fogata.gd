extends Area2D

@export var checkpoint_name: String = "Fogata del Camino"
var activated: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("set_interactable"):
		var key_lbl := GameState.get_action_key_label("interact")
		body.set_interactable(self, "[%s] Guardar en %s" % [key_lbl, checkpoint_name])

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("clear_interactable"):
		body.clear_interactable(self)

func interact(player: Node) -> void:
	activated = true
	AudioManager.play_sfx("pickup")
	GameState.set_checkpoint(global_position + Vector2(0, -4))
	if player.has_signal("health_changed"):
		player.health_changed.emit(GameState.player_hp, GameState.player_max_hp)
	var msg := "Progreso guardado en %s. Tomás recupera el aliento." % checkpoint_name
	GameState.request_dialogue("Punto de control", [msg])
