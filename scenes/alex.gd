extends CharacterBody2D

@export var table_path: NodePath = NodePath("../Table")
@export var start_delay: float = 0.2
@export var fade_duration: float = 0.3
@export var walk_duration: float = 2.4

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	# 1. Start invisible in idle pose
	modulate.a = 0.0
	anim_sprite.play("idle")
	
	# 2. Match Table's horizontal X center while keeping Alex's starting Y
	var target_pos: Vector2 = global_position
	if has_node(table_path):
		target_pos.x = get_node(table_path).global_position.x
	
	# 3. Wait 0.2s -> fade in -> walk straight left to table center -> stop in idle
	var tween := create_tween()
	tween.tween_interval(start_delay)
	tween.tween_property(self, "modulate:a", 1.0, fade_duration)
	tween.tween_callback(func(): anim_sprite.play("walking left"))
	tween.tween_property(self, "global_position", target_pos, walk_duration)
	tween.tween_callback(func(): anim_sprite.play("idle"))
