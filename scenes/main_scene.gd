extends Node2D

@export var client_node_path: NodePath = NodePath("Alex")
@export var walk_start_pos: Vector2 = Vector2(-260, 40)
@export var walk_target_pos: Vector2 = Vector2(-40, 40)
@export var walk_speed: float = 110.0
@export_file("*.tscn") var next_scene_path: String = "res://scenes/museum_scene.tscn"
@export var screen_fade_duration: float = 0.7

var intro_lines: Array[String] = [
	"ALEX: Detective! Thank goodness you're here—something was stolen from the museum!",
	"ME: Calm down, Alex. Tell me what went missing and who was in the gallery.",
	"ALEX: A priceless artifact vanished right during closing. Three staff members were still inside.",
	"ME: Show me the crime scene. I'll find the clues and see who's lying."
]

enum State { WALKING, DIALOGUE, TRANSITIONING }
var current_state: State = State.WALKING
var current_index: int = 0

@onready var client: Node2D = get_node_or_null(client_node_path)
@onready var bg_music = get_node_or_null("BgMusic")
@onready var dialogue_click = get_node_or_null("DialogueClick")

var ui_layer: CanvasLayer
var root_control: Control
var dim_overlay: ColorRect
var dialogue_panel: Panel
var dialogue_label: RichTextLabel
var enter_button: Button
var fade_rect: ColorRect

func _ready() -> void:
	_build_ui()
	if bg_music and bg_music.stream != null:
		bg_music.play()

	if client != null:
		client.position = walk_start_pos
		_play_client_anim("walk")
	else:
		# Fallback if client node path wasn't matched
		_start_dialogue()

func _process(delta: float) -> void:
	if current_state != State.WALKING or client == null:
		return

	var dist := client.position.distance_to(walk_target_pos)
	if dist <= 3.0:
		client.position = walk_target_pos
		_play_client_anim("idle")
		_start_dialogue()
	else:
		client.position = client.position.move_toward(walk_target_pos, walk_speed * delta)

func _play_client_anim(anim_name: String) -> void:
	if client == null:
		return
	if client is AnimatedSprite2D:
		if client.sprite_frames and client.sprite_frames.has_animation(anim_name):
			client.play(anim_name)
	else:
		var anim_sprite := client.find_child("*", true, false) as AnimatedSprite2D
		if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation(anim_name):
			anim_sprite.play(anim_name)

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_control)

	dim_overlay = ColorRect.new()
	dim_overlay.color = Color(0, 0, 0, 0.35)
	dim_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim_overlay.visible = false
	root_control.add_child(dim_overlay)

	dialogue_panel = Panel.new()
	dialogue_panel.anchor_left = 0.14
	dialogue_panel.anchor_right = 0.86
	dialogue_panel.anchor_top = 0.80
	dialogue_panel.anchor_bottom = 0.95
	dialogue_panel.visible = false
	root_control.add_child(dialogue_panel)

	dialogue_label = RichTextLabel.new()
	dialogue_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialogue_label.offset_left = 18
	dialogue_label.offset_top = 12
	dialogue_label.offset_right = -90
	dialogue_label.offset_bottom = -10
	dialogue_label.scroll_active = false
	dialogue_label.add_theme_font_size_override("normal_font_size", 24)
	dialogue_panel.add_child(dialogue_label)

	enter_button = Button.new()
	enter_button.text = "Enter"
	enter_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	enter_button.offset_left = -74
	enter_button.offset_top = -34
	enter_button.offset_right = -10
	enter_button.offset_bottom = -8
	enter_button.add_theme_font_size_override("font_size", 14)
	enter_button.pressed.connect(_on_next_pressed)
	dialogue_panel.add_child(enter_button)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.visible = false
	root_control.add_child(fade_rect)

func _start_dialogue() -> void:
	current_state = State.DIALOGUE
	current_index = 0
	dim_overlay.visible = true
	dialogue_panel.visible = true
	dialogue_label.text = intro_lines[current_index]
	_play_click()

func _play_click() -> void:
	if dialogue_click and dialogue_click.stream != null:
		dialogue_click.stop()
		dialogue_click.play()

func _unhandled_input(event: InputEvent) -> void:
	if current_state != State.DIALOGUE:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next_pressed()

func _on_next_pressed() -> void:
	if current_state != State.DIALOGUE:
		return

	current_index += 1
	if current_index < intro_lines.size():
		dialogue_label.text = intro_lines[current_index]
		_play_click()
	else:
		current_state = State.TRANSITIONING
		dialogue_panel.visible = false
		dim_overlay.visible = false
		_play_click()
		_go_to_next_scene()

func _go_to_next_scene() -> void:
	if next_scene_path != "" and ResourceLoader.exists(next_scene_path):
		fade_rect.color = Color(0, 0, 0, 0)
		fade_rect.visible = true
		var tween := create_tween()
		tween.tween_property(fade_rect, "color:a", 1.0, screen_fade_duration)
		tween.tween_callback(func():
			if bg_music and bg_music.playing:
				bg_music.stop()
			get_tree().change_scene_to_file(next_scene_path)
		)
