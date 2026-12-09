extends Control

@onready var panel: Panel = $Panel
@onready var dialogue_label: RichTextLabel = $Panel/DialogueLabel
@onready var enter_button: Button = $Panel/EnterButton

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

func _ready() -> void:
	visible = false
	_setup_layout()
	enter_button.pressed.connect(_on_next_pressed)

func _setup_layout() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# Sleeker, shorter dialogue box centered at the bottom
	panel.anchor_left = 0.14
	panel.anchor_right = 0.86
	panel.anchor_top = 0.80
	panel.anchor_bottom = 0.95
	panel.offset_left = 0
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0
	
	# Larger, fuller text inside the compact box
	dialogue_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialogue_label.offset_left = 18
	dialogue_label.offset_top = 12
	dialogue_label.offset_right = -90
	dialogue_label.offset_bottom = -10
	dialogue_label.fit_content = false
	dialogue_label.scroll_active = false
	dialogue_label.add_theme_font_size_override("normal_font_size", 24)
	
	# Small Enter button tucked into the bottom-right corner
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
	visible = true
	_show_line()

func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next_pressed()

func _on_next_pressed() -> void:
	if not is_active:
		return
	current_index += 1
	if current_index < lines.size():
		_show_line()
	else:
		is_active = false
		visible = false

func _show_line() -> void:
	dialogue_label.text = lines[current_index]
