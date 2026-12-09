extends CharacterBody2D

@export var speed: float = 140.0

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_direction: Vector2 = Vector2.DOWN

func _physics_process(_delta: float) -> void:
	var input_vector := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if input_vector != Vector2.ZERO:
		velocity = input_vector.normalized() * speed
		last_direction = input_vector
		_play_walk_animation(input_vector)
	else:
		velocity = Vector2.ZERO
		_play_idle_animation(last_direction)
	
	move_and_slide()

func _play_walk_animation(dir: Vector2) -> void:
	if abs(dir.x) > abs(dir.y):
		anim_sprite.play("walking right" if dir.x > 0 else "walking left")
	else:
		anim_sprite.play("walking down" if dir.y > 0 else "walking up")

func _play_idle_animation(dir: Vector2) -> void:
	if abs(dir.x) > abs(dir.y):
		anim_sprite.play("right idle" if dir.x > 0 else "left idle")
	else:
		anim_sprite.play("down idle" if dir.y > 0 else "up idle")
