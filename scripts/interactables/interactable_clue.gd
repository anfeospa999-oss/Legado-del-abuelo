extends Area2D

@export var clue_id: String = "pista_01"
@export var prompt_label: String = "Examinar pista"
@export var speaker_name: String = "Tomás"
@export var dialogue_lines: Array[String] = ["Una nota del abuelo..."]

var already_read: bool = false

func _ready() -> void:
	add_to_group("clues")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("set_interactable"):
		var key_lbl := GameState.get_action_key_label("interact")
		body.set_interactable(self, "[%s] %s" % [key_lbl, prompt_label])

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("clear_interactable"):
		body.clear_interactable(self)

func interact(_player: Node) -> void:
	already_read = true
	AudioManager.play_sfx("pickup")
	GameState.register_clue(clue_id)
	GameState.request_dialogue(speaker_name, dialogue_lines)
