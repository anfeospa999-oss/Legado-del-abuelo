class_name EnemyBase
extends CharacterBody2D

signal enemy_died(enemy: EnemyBase)

@export var max_hp: int = 40
@export var contact_damage: int = 15
@export var gravity: float = 900.0
@export var is_flying: bool = false

var hp: int = 40
var is_dead: bool = false
var is_hurt: bool = false
var hurt_timer: float = 0.0
var facing: int = -1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	hp = max_hp
	add_to_group("enemies")
	_setup_animations()

func _setup_animations() -> void:
	pass

func take_damage(amount: int, knockback: Vector2) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	velocity = knockback
	_flash_hurt()
	if hp <= 0:
		_die()
	else:
		is_hurt = true
		hurt_timer = 0.22
		if sprite.sprite_frames.has_animation("hurt"):
			sprite.play("hurt")

func _flash_hurt() -> void:
	sprite.modulate = Color(1.6, 0.75, 0.75, 1.0)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.16)

func _die() -> void:
	is_dead = true
	enemy_died.emit(self)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if has_node("DamageArea/CollisionShape2D"):
		$DamageArea/CollisionShape2D.set_deferred("disabled", true)
	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")
		await sprite.animation_finished
	queue_free()

func _damage_player_body(body: Node) -> void:
	if is_dead:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		var dir := 1.0 if body.global_position.x >= global_position.x else -1.0
		body.take_damage(contact_damage, Vector2(dir * 165.0, -140.0))
