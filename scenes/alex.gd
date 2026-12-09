extends CharacterBody2D

@export var table_path: NodePath = NodePath("../Table")
@export var dialogue_box_path: NodePath = NodePath("../CanvasLayer/DialogueBox")
@export var start_delay: float = 0.2
@export var fade_duration: float = 0.3
@export var walk_duration: float = 2.4

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	modulate.a = 0.0
	anim_sprite.play("idle")
	
	var target_pos: Vector2 = global_position
	if has_node(table_path):
		target_pos.x = get_node(table_path).global_position.x
	
	var tween := create_tween()
	tween.tween_interval(start_delay)
	tween.tween_property(self, "modulate:a", 1.0, fade_duration)
	tween.tween_callback(func(): anim_sprite.play("walking left"))
	tween.tween_property(self, "global_position", target_pos, walk_duration)
	tween.tween_callback(_on_arrived_at_table)

func _on_arrived_at_table() -> void:
	anim_sprite.play("idle")
	if has_node(dialogue_box_path):
		var box := get_node(dialogue_box_path)
		if box.has_method("start_dialogue"):
			box.start_dialogue()
