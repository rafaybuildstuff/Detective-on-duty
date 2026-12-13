extends Node2D

@export var lawyer_path: NodePath = NodePath("Mr_Vance")
@export var table_path: NodePath = NodePath("Table")
@export var next_scene_path: String = "res://scenes/kitchen_scene.tscn"
@export var start_delay: float = 0.2
@export var fade_duration: float = 0.3
@export var walk_duration: float = 2.4
@export var screen_fade_duration: float = 0.7

var intro_lines: Array[String] = [
	"MR. VANCE: Detective... thank goodness you're here. My boss, Arthur, just died during a tasting!",
	"MR. VANCE: He took a drink and collapsed right away—I'm certain he was poisoned.",
	"ME: Poisoned at a tasting? Then we need to check the kitchen before anything gets cleaned up.",
	"MR. VANCE: Right this way—everything from the prep and serving is in the kitchen."
]

var current_index: int = 0
var is_dialogue_active: bool = false
var is_transitioning: bool = false

var lawyer_node: Node2D
var lawyer_anim: AnimatedSprite2D

@onready var bg_music: AudioStreamPlayer2D = get_node_or_null("BgMusic")
@onready var dialogue_click: AudioStreamPlayer2D = get_node_or_null("DialogueClick")

var ui_layer: CanvasLayer
var root_control: Control
var dim_overlay: ColorRect
var dialogue_panel: Panel
var dialogue_label: RichTextLabel
var enter_button: Button
var fade_rect: ColorRect

func _ready() -> void:
	_build_ui()
	_run_intro()
	if bg_music and bg_music.stream != null:
		bg_music.play()

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_control)

	dim_overlay = ColorRect.new()
	dim_overlay.color = Color(0, 0, 0, 0.45)
	dim_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim_overlay.visible = false
	root_control.add_child(dim_overlay)

	dialogue_panel = Panel.new()
	dialogue_panel.anchor_left = 0.14
	dialogue_panel.anchor_right = 0.86
	dialogue_panel.anchor_top = 0.80
	dialogue_panel.anchor_bottom = 0.95
	dialogue_panel.offset_left = 0
	dialogue_panel.offset_right = 0
	dialogue_panel.offset_top = 0
	dialogue_panel.offset_bottom = 0
	dialogue_panel.visible = false
	root_control.add_child(dialogue_panel)

	dialogue_label = RichTextLabel.new()
	dialogue_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialogue_label.offset_left = 18
	dialogue_label.offset_top = 12
	dialogue_label.offset_right = -90
	dialogue_label.offset_bottom = -10
	dialogue_label.fit_content = false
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

func _run_intro() -> void:
	if lawyer_path != NodePath("") and has_node(lawyer_path):
		var found := get_node(lawyer_path)
		if found is Node2D:
			lawyer_node = found
			lawyer_anim = lawyer_node.get_node_or_null("AnimatedSprite2D")
			lawyer_node.modulate.a = 0.0
			_play_lawyer_anim("idle", false)

	var dest_pos: Vector2 = lawyer_node.global_position if lawyer_node != null else Vector2.ZERO
	if table_path != NodePath("") and has_node(table_path):
		var table_node := get_node(table_path)
		if table_node is Node2D:
			dest_pos.x = table_node.global_position.x

	var move_right: bool = true
	if lawyer_node != null:
		if dest_pos.x > lawyer_node.global_position.x + 1.0:
			move_right = true
		elif dest_pos.x < lawyer_node.global_position.x - 1.0:
			move_right = false

	var tween := create_tween()
	tween.tween_interval(start_delay)
	if lawyer_node != null:
		tween.tween_property(lawyer_node, "modulate:a", 1.0, fade_duration)
		tween.tween_callback(func():
			_play_lawyer_walk(move_right)
		)
		tween.tween_property(lawyer_node, "global_position", dest_pos, walk_duration).set_trans(Tween.TRANS_LINEAR)
	else:
		tween.tween_interval(walk_duration)
	tween.tween_callback(_on_arrived)

func _play_lawyer_walk(move_right: bool) -> void:
	if move_right:
		if _has_anim("walking right"):
			_play_lawyer_anim("walking right", false)
		elif _has_anim("walking left"):
			_play_lawyer_anim("walking left", true)
		elif _has_anim("walk"):
			_play_lawyer_anim("walk", false)
		else:
			_play_lawyer_anim("idle", false)
	else:
		if _has_anim("walking left"):
			_play_lawyer_anim("walking left", false)
		elif _has_anim("walking right"):
			_play_lawyer_anim("walking right", true)
		elif _has_anim("walk"):
			_play_lawyer_anim("walk", true)
		else:
			_play_lawyer_anim("idle", false)

func _on_arrived() -> void:
	_play_lawyer_anim("idle", false)
	start_dialogue()

func start_dialogue() -> void:
	if intro_lines.is_empty() or is_transitioning:
		return
	current_index = 0
	is_dialogue_active = true
	dim_overlay.visible = true
	dialogue_panel.visible = true
	dialogue_label.text = intro_lines[current_index]
	_play_click()

func _has_anim(anim_name: String) -> bool:
	return lawyer_anim != null and lawyer_anim.sprite_frames != null and lawyer_anim.sprite_frames.has_animation(anim_name)

func _play_lawyer_anim(anim_name: String, flip: bool) -> void:
	if lawyer_anim == null:
		return
	lawyer_anim.flip_h = flip
	if lawyer_anim.sprite_frames != null and lawyer_anim.sprite_frames.has_animation(anim_name):
		if lawyer_anim.animation != anim_name or not lawyer_anim.is_playing():
			lawyer_anim.play(anim_name)

func _play_click() -> void:
	if dialogue_click and dialogue_click.stream != null:
		dialogue_click.stop()
		dialogue_click.play()

func _unhandled_input(event: InputEvent) -> void:
	if not is_dialogue_active or is_transitioning:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next_pressed()

func _on_next_pressed() -> void:
	if not is_dialogue_active or is_transitioning:
		return

	current_index += 1
	if current_index < intro_lines.size():
		dialogue_label.text = intro_lines[current_index]
		_play_click()
	else:
		is_dialogue_active = false
		dialogue_panel.visible = false
		dim_overlay.visible = false
		_transition_to_kitchen()

func _transition_to_kitchen() -> void:
	is_transitioning = true
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.visible = true
	_play_click()

	if bg_music and bg_music.playing:
		bg_music.stop()

	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, screen_fade_duration)
	tween.tween_callback(func():
		if next_scene_path != "" and ResourceLoader.exists(next_scene_path):
			get_tree().change_scene_to_file(next_scene_path)
	)
