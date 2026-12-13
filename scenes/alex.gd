extends CharacterBody2D

@export var walk_right: bool = true
@export var target_x: float = 0.0
@export var use_target_x: bool = false
@export var table_path: NodePath = NodePath("../Table")
@export var start_delay: float = 0.2
@export var fade_duration: float = 0.3
@export var walk_duration: float = 2.4

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	modulate.a = 0.0
	_play_anim("idle", false)

	var dest_pos: Vector2 = global_position
	if use_target_x:
		dest_pos.x = target_x
	elif table_path != NodePath("") and has_node(table_path):
		var table_node := get_node(table_path)
		if table_node is Node2D:
			dest_pos.x = table_node.global_position.x

	var move_right: bool = walk_right
	if dest_pos.x > global_position.x + 1.0:
		move_right = true
	elif dest_pos.x < global_position.x - 1.0:
		move_right = false

	var tween := create_tween()
	tween.tween_interval(start_delay)
	tween.tween_property(self, "modulate:a", 1.0, fade_duration)
	tween.tween_callback(func():
		_play_walk(move_right)
	)
	tween.tween_property(self, "global_position", dest_pos, walk_duration).set_trans(Tween.TRANS_LINEAR)
	tween.tween_callback(func():
		velocity = Vector2.ZERO
		_play_anim("idle", false)
	)

func _play_walk(move_right: bool) -> void:
	if move_right:
		if _has_anim("walking right"):
			_play_anim("walking right", false)
		elif _has_anim("walking left"):
			_play_anim("walking left", true)
		elif _has_anim("walk"):
			_play_anim("walk", false)
		else:
			_play_anim("idle", false)
	else:
		if _has_anim("walking left"):
			_play_anim("walking left", false)
		elif _has_anim("walking right"):
			_play_anim("walking right", true)
		elif _has_anim("walk"):
			_play_anim("walk", true)
		else:
			_play_anim("idle", false)

func _has_anim(anim_name: String) -> bool:
	return anim_sprite != null and anim_sprite.sprite_frames != null and anim_sprite.sprite_frames.has_animation(anim_name)

func _play_anim(anim_name: String, flip: bool) -> void:
	if anim_sprite == null:
		return
	anim_sprite.flip_h = flip
	if anim_sprite.sprite_frames != null and anim_sprite.sprite_frames.has_animation(anim_name):
		if anim_sprite.animation != anim_name or not anim_sprite.is_playing():
			anim_sprite.play(anim_name)
