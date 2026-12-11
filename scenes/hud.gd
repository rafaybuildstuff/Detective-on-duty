extends CanvasLayer

@export_file("*.tscn") var suspect_scene_path: String = "res://scenes/suspect_room.tscn"
@export var fade_duration: float = 1.3
@export var only_first_hint_sound: bool = false

@onready var hints_label: Label = $HintsLabel
@onready var bg_music: AudioStreamPlayer = $BgMusic
@onready var hint_sound: AudioStreamPlayer = $HintSound

var hints_found: int = 0
var total_hints: int = 3

var intro_lines: Array[String] = [
	"ME: Let's see if we can find any clues here."
]

var complete_lines: Array[String] = [
	"ME: That's all three clues. Time to bring in the suspects."
]

var active_lines: Array[String] = []
var current_index: int = 0
var is_dialogue_active: bool = false
var is_case_ready: bool = false
var is_transitioning: bool = false

var root_control: Control
var dialogue_panel: Panel
var dialogue_label: RichTextLabel
var enter_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Start museum background music
	if bg_music and bg_music.stream != null:
		bg_music.play()
	
	# 1. Top-right Hints HUD
	hints_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hints_label.offset_left = -160
	hints_label.offset_top = 16
	hints_label.offset_right = -20
	hints_label.offset_bottom = 50
	hints_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hints_label.add_theme_font_size_override("font_size", 22)
	_update_text()
	
	# 2. Build the bottom dialogue box via script and start the intro line
	_build_dialogue_ui()
	_start_dialogue(intro_lines, false)

func _build_dialogue_ui() -> void:
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_control)
	
	dialogue_panel = Panel.new()
	dialogue_panel.anchor_left = 0.14
	dialogue_panel.anchor_right = 0.86
	dialogue_panel.anchor_top = 0.80
	dialogue_panel.anchor_bottom = 0.95
	dialogue_panel.offset_left = 0
	dialogue_panel.offset_right = 0
	dialogue_panel.offset_top = 0
	dialogue_panel.offset_bottom = 0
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

func _start_dialogue(lines_to_show: Array[String], transition_after: bool) -> void:
	active_lines = lines_to_show
	current_index = 0
	is_dialogue_active = true
	is_case_ready = transition_after
	dialogue_panel.visible = true
	dialogue_label.text = active_lines[current_index]
	get_tree().paused = true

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
	if current_index < active_lines.size():
		dialogue_label.text = active_lines[current_index]
	else:
		is_dialogue_active = false
		if is_case_ready:
			_fade_and_switch_scene()
		else:
			dialogue_panel.visible = false
			get_tree().paused = false

func add_hint() -> void:
	if hints_found < total_hints:
		hints_found += 1
		
		# Play the hint sound on every collected hint
		if hint_sound and hint_sound.stream != null:
			if not only_first_hint_sound or hints_found == 1:
				hint_sound.play()
		
		_update_text()
		if hints_found == total_hints:
			_start_dialogue(complete_lines, true)

func _update_text() -> void:
	hints_label.text = "Hints: %d/%d" % [hints_found, total_hints]

func _fade_and_switch_scene() -> void:
	is_transitioning = true
	enter_button.disabled = true
	
	if bg_music and bg_music.playing:
		bg_music.stop()
	
	var fade_rect := ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(fade_rect)
	
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(fade_rect, "color:a", 1.0, fade_duration)
	tween.tween_callback(func():
		get_tree().paused = false
		if suspect_scene_path != "":
			get_tree().change_scene_to_file(suspect_scene_path)
	)
