extends Node2D

@export var thief_name: String = "Liam"
@export_file("*.tscn") var restart_scene_path: String = "res://scenes/main_scene.tscn"
@export_file("*.tscn") var office_two_scene_path: String = "res://scenes/office_scene_2.tscn"
@export var hover_dark_modulate: Color = Color(0.55, 0.55, 0.55, 1.0)
@export var screen_fade_duration: float = 0.8
@export var auto_advance_to_office_two_delay: float = 2.2

var suspect_dialogues: Dictionary = {
	"Maya": [
		"ME: Where were you when the museum artifact went missing?",
		"MAYA: I was in the server room all evening updating the security system.",
		"MAYA: Weirdly, the main hall cameras cut out right around midnight—I didn't even leave my desk until Alex called me."
	],
	"Liam": [
		"ME: Alex said you were at the museum tonight. What were you doing here?",
		"LIAM: I just stopped by to drop off Alex's spare office key and walked out through the back garden.",
		"LIAM: I'd never steal from Alex—we've been best friends for years."
	],
	"Victor": [
		"ME: You're the museum cleaner. What did you see tonight?",
		"VICTOR: I was just mopping the main floor when I heard glass shatter near the display case.",
		"VICTOR: I—uh, must have snagged my uniform sleeve on a cart earlier while rushing out in a panic!"
	]
}

var wrong_guess_lines: Dictionary = {
	"Maya": [
		"MAYA: What?! I told you I was in the server room the whole time!",
		"ALEX: Hold on... Maya's alibi about the server room still checks out."
	],
	"Victor": [
		"VICTOR: Hey, I'm just the cleaner! I panicked when I heard the glass break, I didn't steal anything!",
		"ALEX: Wait—Victor was only mopping and rushing out. Let's look closer at who really had access."
	]
}

var wrong_guess_black_screen_text: Dictionary = {
	"Maya": "Maya's story and what she said didn't match up with any proof that she took the artifact.",
	"Victor": "Victor's story and what he said didn't match up—he was just cleaning and panicked near the glass."
}

var liam_caught_lines: Array[String] = [
	"ME: Liam, think about what you just said. You claimed you only stopped by to drop off a spare key...",
	"ME: ...yet the main hall cameras cut out right around midnight and the artifact vanished.",
	"ME: Being Alex's best friend gave you the easiest trust and access in the building.",
	"LIAM: ...You really figured it out? I thought everyone would blame someone else first.",
	"LIAM: Fine! I saw my chance, took the artifact, and slipped out through the back garden before anyone noticed.",
	"ALEX: Liam... I trusted you. Incredible detective work catching him!"
]

var liam_black_screen_line: String = "Case Solved — Liam was exposed as the thief. Heading to the office..."

var checked_suspects: Dictionary = {
	"Maya": false,
	"Liam": false,
	"Victor": false
}

enum Phase { QUESTIONING, ALEX_PROMPT, ACCUSING, OUTCOME_DIALOGUE, BLACK_SCREEN, DONE }
var current_phase: Phase = Phase.QUESTIONING

var active_lines: Array[String] = []
var current_index: int = 0
var is_dialogue_active: bool = false
var alex_prompt_shown: bool = false
var trigger_alex_after_current: bool = false
var chosen_suspect: String = ""
var hovered_suspect: String = ""

var suspect_nodes: Dictionary = {}
var suspect_original_modulates: Dictionary = {}

@onready var bg_music: AudioStreamPlayer2D = $BgMusic
@onready var dialogue_click: AudioStreamPlayer2D = $DialogueClick

var ui_layer: CanvasLayer
var root_control: Control
var dim_overlay: ColorRect
var dialogue_panel: Panel
var dialogue_label: RichTextLabel
var enter_button: Button

var black_screen_panel: ColorRect
var black_screen_label: Label
var try_again_button: Button

func _ready() -> void:
	_build_ui()
	_register_and_connect_suspects()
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
	
	black_screen_panel = ColorRect.new()
	black_screen_panel.color = Color(0, 0, 0, 0)
	black_screen_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black_screen_panel.visible = false
	root_control.add_child(black_screen_panel)
	
	black_screen_label = Label.new()
	black_screen_label.anchor_left = 0.15
	black_screen_label.anchor_right = 0.85
	black_screen_label.anchor_top = 0.30
	black_screen_label.anchor_bottom = 0.62
	black_screen_label.offset_left = 0
	black_screen_label.offset_right = 0
	black_screen_label.offset_top = 0
	black_screen_label.offset_bottom = 0
	black_screen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	black_screen_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	black_screen_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	black_screen_label.add_theme_font_size_override("font_size", 24)
	black_screen_panel.add_child(black_screen_label)
	
	try_again_button = Button.new()
	try_again_button.text = "Try Again"
	try_again_button.anchor_left = 0.5
	try_again_button.anchor_right = 0.5
	try_again_button.anchor_top = 0.68
	try_again_button.anchor_bottom = 0.68
	try_again_button.offset_left = -80
	try_again_button.offset_right = 80
	try_again_button.offset_top = -22
	try_again_button.offset_bottom = 22
	try_again_button.add_theme_font_size_override("font_size", 18)
	try_again_button.visible = false
	try_again_button.pressed.connect(_on_try_again_pressed)
	black_screen_panel.add_child(try_again_button)

func _register_and_connect_suspects() -> void:
	for suspect_name in ["Maya", "Liam", "Victor"]:
		var node := find_child(suspect_name, true, false)
		if node == null:
			continue
		suspect_nodes[suspect_name] = node
		suspect_original_modulates[suspect_name] = node.modulate
		
		if node is Area2D:
			_connect_area(node, suspect_name)
		else:
			for child in node.find_children("*", "Area2D", true, false):
				_connect_area(child, suspect_name)

func _connect_area(area: Area2D, suspect_name: String) -> void:
	if not area.input_event.is_connected(_on_area_input_event):
		area.input_event.connect(_on_area_input_event.bind(suspect_name))
	if not area.mouse_entered.is_connected(_on_area_mouse_entered):
		area.mouse_entered.connect(_on_area_mouse_entered.bind(suspect_name))
	if not area.mouse_exited.is_connected(_on_area_mouse_exited):
		area.mouse_exited.connect(_on_area_mouse_exited.bind(suspect_name))

func _on_area_mouse_entered(suspect_name: String) -> void:
	hovered_suspect = suspect_name
	_refresh_suspect_highlights()

func _on_area_mouse_exited(suspect_name: String) -> void:
	if hovered_suspect == suspect_name:
		hovered_suspect = ""
	_refresh_suspect_highlights()

func _refresh_suspect_highlights() -> void:
	for suspect_name in suspect_nodes.keys():
		var node: CanvasItem = suspect_nodes[suspect_name]
		var base_mod: Color = suspect_original_modulates.get(suspect_name, Color.WHITE)
		if current_phase == Phase.ACCUSING and not is_dialogue_active and hovered_suspect == suspect_name:
			node.modulate = Color(
				base_mod.r * hover_dark_modulate.r,
				base_mod.g * hover_dark_modulate.g,
				base_mod.b * hover_dark_modulate.b,
				base_mod.a
			)
		else:
			node.modulate = base_mod

func _on_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int, suspect_name: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		on_suspect_clicked(suspect_name)

func on_suspect_clicked(suspect_id: String) -> void:
	if is_dialogue_active:
		return
	if current_phase == Phase.OUTCOME_DIALOGUE or current_phase == Phase.BLACK_SCREEN or current_phase == Phase.DONE:
		return
	if not suspect_dialogues.has(suspect_id):
		return
	
	if current_phase == Phase.QUESTIONING:
		checked_suspects[suspect_id] = true
		
		var lines: Array[String] = []
		lines.assign(suspect_dialogues[suspect_id])
		
		if not alex_prompt_shown and _all_suspects_checked():
			alex_prompt_shown = true
			trigger_alex_after_current = true
		
		_start_dialogue(lines, true)
		
	elif current_phase == Phase.ACCUSING:
		chosen_suspect = suspect_id
		hovered_suspect = ""
		_refresh_suspect_highlights()
		current_phase = Phase.OUTCOME_DIALOGUE
		
		if chosen_suspect.to_lower() == thief_name.to_lower():
			_start_dialogue(liam_caught_lines, true)
		else:
			var bad_lines: Array[String] = []
			bad_lines.assign(wrong_guess_lines.get(chosen_suspect, ["ALEX: That doesn't seem right."]))
			_start_dialogue(bad_lines, true)

func _all_suspects_checked() -> bool:
	return checked_suspects["Maya"] and checked_suspects["Liam"] and checked_suspects["Victor"]

func _start_dialogue(lines_to_show: Array[String], dim_bg: bool) -> void:
	if lines_to_show.is_empty():
		return
	active_lines = lines_to_show
	current_index = 0
	is_dialogue_active = true
	dim_overlay.visible = dim_bg
	dialogue_panel.visible = true
	dialogue_label.text = active_lines[current_index]
	_play_dialogue_click()
	_refresh_suspect_highlights()

func _play_dialogue_click() -> void:
	if dialogue_click and dialogue_click.stream != null:
		dialogue_click.stop()
		dialogue_click.play()

func _unhandled_input(event: InputEvent) -> void:
	if not is_dialogue_active:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next_pressed()

func _on_next_pressed() -> void:
	if not is_dialogue_active:
		return
	
	current_index += 1
	if current_index < active_lines.size():
		dialogue_label.text = active_lines[current_index]
		_play_dialogue_click()
	else:
		is_dialogue_active = false
		dialogue_panel.visible = false
		
		if current_phase == Phase.QUESTIONING:
			dim_overlay.visible = false
			if trigger_alex_after_current:
				trigger_alex_after_current = false
				current_phase = Phase.ALEX_PROMPT
				_start_dialogue(["ALEX: So, who do you think is the real thief?"], true)
		elif current_phase == Phase.ALEX_PROMPT:
			dim_overlay.visible = false
			current_phase = Phase.ACCUSING
			_refresh_suspect_highlights()
		elif current_phase == Phase.OUTCOME_DIALOGUE:
			dim_overlay.visible = false
			_show_black_screen_outcome()

func _show_black_screen_outcome() -> void:
	current_phase = Phase.BLACK_SCREEN
	black_screen_panel.color = Color(0, 0, 0, 0)
	black_screen_panel.visible = true
	try_again_button.visible = false
	
	var is_right_thief := chosen_suspect.to_lower() == thief_name.to_lower()
	if is_right_thief:
		black_screen_label.text = liam_black_screen_line
	else:
		black_screen_label.text = wrong_guess_black_screen_text.get(
			chosen_suspect,
			"%s's story and what they said didn't match up." % chosen_suspect
		)
	
	_play_dialogue_click()
	
	if bg_music and bg_music.playing:
		bg_music.stop()
	
	var tween := create_tween()
	tween.tween_property(black_screen_panel, "color:a", 1.0, screen_fade_duration)
	if not is_right_thief:
		tween.tween_callback(func():
			try_again_button.visible = true
		)
	else:
		current_phase = Phase.DONE
		tween.tween_interval(auto_advance_to_office_two_delay)
		tween.tween_callback(func():
			if office_two_scene_path != "" and ResourceLoader.exists(office_two_scene_path):
				get_tree().change_scene_to_file(office_two_scene_path)
		)

func _on_try_again_pressed() -> void:
	_play_dialogue_click()
	if restart_scene_path != "" and ResourceLoader.exists(restart_scene_path):
		get_tree().change_scene_to_file(restart_scene_path)
	else:
		get_tree().reload_current_scene()
