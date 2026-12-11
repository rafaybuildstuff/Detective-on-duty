extends Control

@export_file("*.tscn") var next_scene_path: String = "res://scenes/museum_scene.tscn"
@export var fade_duration: float = 1.3

@onready var panel: Panel = $Panel
@onready var dialogue_label: RichTextLabel = $Panel/DialogueLabel
@onready var enter_button: Button = $Panel/EnterButton
@onready var alex_voice: AudioStreamPlayer2D = $AlexVoice

var lines: Array[String] = [
	"ALEX: I'm Alex, and I've got a case for you.",
	"ME: Go ahead, tell me what's going on. I'll help you out.",
	"ALEX: Some items went missing from my museum.",
	"ALEX: I think someone close to me pulled this off—and I have three suspects in mind.",
	"ALEX: Come with me to the museum and investigate, please. Whatever was taken is really valuable.",
	"ME: Okay, let's go."
]

var current_index: int = 0
var is_active: bool = false
var is_transitioning: bool = false

func _ready() -> void:
	visible = false
	_setup_layout()
	enter_button.pressed.connect(_on_next_pressed)

func _setup_layout() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	panel.anchor_left = 0.14
	panel.anchor_right = 0.86
	panel.anchor_top = 0.80
	panel.anchor_bottom = 0.95
	panel.offset_left = 0
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0
	
	dialogue_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialogue_label.offset_left = 18
	dialogue_label.offset_top = 12
	dialogue_label.offset_right = -90
	dialogue_label.offset_bottom = -10
	dialogue_label.fit_content = false
	dialogue_label.scroll_active = false
	dialogue_label.add_theme_font_size_override("normal_font_size", 24)
	
	enter_button.text = "Enter"
	enter_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	enter_button.offset_left = -74
	enter_button.offset_top = -34
	enter_button.offset_right = -10
	enter_button.offset_bottom = -8
	enter_button.add_theme_font_size_override("font_size", 14)

func start_dialogue() -> void:
	current_index = 0
	is_active = true
	is_transitioning = false
	visible = true
	_show_line()

func _unhandled_input(event: InputEvent) -> void:
	if not is_active or is_transitioning:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next_pressed()

func _on_next_pressed() -> void:
	if not is_active or is_transitioning:
		return
	
	_stop_alex_voice()
	
	current_index += 1
	if current_index < lines.size():
		_show_line()
	else:
		is_active = false
		_fade_and_switch_scene()

func _show_line() -> void:
	var line: String = lines[current_index]
	dialogue_label.text = line
	
	_stop_alex_voice()
	if line.begins_with("ALEX:") and alex_voice.stream != null:
		alex_voice.play()

func _stop_alex_voice() -> void:
	if alex_voice.playing:
		alex_voice.stop()

func _fade_and_switch_scene() -> void:
	is_transitioning = true
	enter_button.disabled = true
	
	var fade_rect := ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fade_rect)
	
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, fade_duration)
	tween.tween_callback(func():
		if next_scene_path != "":
			get_tree().change_scene_to_file(next_scene_path)
	)
