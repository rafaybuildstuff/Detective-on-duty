extends Node2D

@export var culprit_name: String = "Toby"
@export_file("*.tscn") var restart_scene_path: String = "res://scenes/office two scene.tscn"
@export_file("*.tscn") var main_scene_path: String = "res://scenes/main_scene.tscn"
@export_file("*.tscn") var next_scene_path: String = ""
@export var hover_dark_modulate: Color = Color(0.55, 0.55, 0.55, 1.0)
@export var screen_fade_duration: float = 0.8
@export var solved_hold_duration: float = 1.8
@export var auto_advance_delay: float = 3.5

var suspect_dialogues: Dictionary = {
	"Marco": [
		"ME: Marco, you were running the kitchen during the tasting. What happened with Arthur's drink?",
		"MARCO: I keep hot pepper sauce near the stove for spicy dishes, sure—maybe a drop got near the counter.",
		"MARCO: But I didn't poison Arthur! Someone else was messing around back here."
	],
	"Clara": [
		"ME: Clara, you were right by the coffee shelf. Did you touch Arthur's cup?",
		"CLARA: I opened a cheap instant coffee packet on the shelf earlier, while the expensive coffee stayed right there.",
		"CLARA: I didn't put anything toxic in his drink—you have to believe me!"
	],
	"Toby": [
		"ME: Toby, as his butler, you were serving him tonight. What's your side of this?",
		"TOBY: I only added a pinch of salt to his drink like usual and left my bag in the corner.",
		"TOBY: Why would I hurt him? Check the others first!"
	]
}

var wrong_guess_lines: Dictionary = {
	"Marco": [
		"MARCO: Me?! I make spicy food, not poison! You're barking up the wrong pan!",
		"MR. VANCE: Wait, detective... Marco's spicy sauce explains the fumes, but that alone doesn't prove he poisoned Arthur."
	],
	"Clara": [
		"CLARA: What?! I only tore open a cheap coffee packet! I didn't poison anyone!",
		"MR. VANCE: Hold on, detective... an open cheap coffee packet doesn't match poison by itself."
	]
}

var wrong_guess_black_screen_text: Dictionary = {
	"Marco": "Marco's story didn't prove he poisoned Arthur—the spicy fumes alone weren't enough.",
	"Clara": "Clara's story didn't prove she poisoned Arthur—an open cheap coffee packet wasn't enough."
}

var toby_caught_lines: Array[String] = [
	"ME: Toby, your story falls apart. Marco's spicy sauce was in the cup, and Clara's cheap coffee packet was open on the shelf.",
	"ME: You claimed you put salt in his drink—yet the salt shaker on the counter wasn't even used today!",
	"ME: And I found the empty rat poison bottle hidden right near your bag in the corner.",
	"TOBY: N-No! How did you notice the salt shaker?! Okay, okay, I did it! I couldn't take his yelling anymore!",
	"MR. VANCE: Brilliant deduction, detective! You solved it without missing a single detail."
]

var toby_black_screen_line: String = "Case Solved — Toby was exposed as the murderer!"

var motivational_ending_lines: Array[String] = [
	"CASE CLOSED!",
	"Sharp eyes, sharp mind, zero shortcuts—every clue clicked into place.\nKeep cracking cases like this and one day your name will be famous everywhere as the greatest detective around!"
]

var checked_suspects: Dictionary = {
	"Marco": false,
	"Clara": false,
	"Toby": false
}

enum Phase { QUESTIONING, VANCE_PROMPT, ACCUSING, OUTCOME_DIALOGUE, BLACK_SCREEN, ENDING_SCREEN, DONE }
var current_phase: Phase = Phase.QUESTIONING

var active_lines: Array[String] = []
var current_index: int = 0
var is_dialogue_active: bool = false
var vance_prompt_shown: bool = false
var trigger_vance_after_current: bool = false
var chosen_suspect: String = ""
var hovered_suspect: String = ""

var suspect_nodes: Dictionary = {}
var suspect_original_modulates: Dictionary = {}

@onready var bg_music = get_node_or_null("BgMusic")
@onready var dialogue_click = get_node_or_null("DialogueClick")

var ui_layer: CanvasLayer
var root_control: Control
var dim_overlay: ColorRect
var dialogue_panel: Panel
var dialogue_label: RichTextLabel
var enter_button: Button

var black_screen_panel: ColorRect
var black_screen_title_label: Label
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

	black_screen_title_label = Label.new()
	black_screen_title_label.anchor_left = 0.15
	black_screen_title_label.anchor_right = 0.85
	black_screen_title_label.anchor_top = 0.20
	black_screen_title_label.anchor_bottom = 0.32
	black_screen_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	black_screen_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	black_screen_title_label.add_theme_font_size_override("font_size", 32)
	black_screen_title_label.visible = false
	black_screen_panel.add_child(black_screen_title_label)

	black_screen_label = Label.new()
	black_screen_label.anchor_left = 0.15
	black_screen_label.anchor_right = 0.85
	black_screen_label.anchor_top = 0.32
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
	try_again_button.offset_left = -95
	try_again_button.offset_right = 95
	try_again_button.offset_top = -22
	try_again_button.offset_bottom = 22
	try_again_button.add_theme_font_size_override("font_size", 18)
	try_again_button.visible = false
	try_again_button.pressed.connect(_on_try_again_pressed)
	black_screen_panel.add_child(try_again_button)

func _register_and_connect_suspects() -> void:
	for suspect_name in ["Marco", "Toby", "Clara"]:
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
	area.input_pickable = true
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
	if current_phase == Phase.OUTCOME_DIALOGUE or current_phase == Phase.BLACK_SCREEN or current_phase == Phase.ENDING_SCREEN or current_phase == Phase.DONE:
		return
	if not suspect_dialogues.has(suspect_id):
		return

	if current_phase == Phase.QUESTIONING:
		checked_suspects[suspect_id] = true

		var lines: Array[String] = []
		lines.assign(suspect_dialogues[suspect_id])

		if not vance_prompt_shown and _all_suspects_checked():
			vance_prompt_shown = true
			trigger_vance_after_current = true

		_start_dialogue(lines, true)

	elif current_phase == Phase.ACCUSING:
		chosen_suspect = suspect_id
		hovered_suspect = ""
		_refresh_suspect_highlights()
		current_phase = Phase.OUTCOME_DIALOGUE

		if chosen_suspect.to_lower() == culprit_name.to_lower():
			_start_dialogue(toby_caught_lines, true)
		else:
			var bad_lines: Array[String] = []
			bad_lines.assign(wrong_guess_lines.get(chosen_suspect, ["MR. VANCE: That doesn't seem right."]))
			_start_dialogue(bad_lines, true)

func _all_suspects_checked() -> bool:
	return checked_suspects["Marco"] and checked_suspects["Toby"] and checked_suspects["Clara"]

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
			if trigger_vance_after_current:
				trigger_vance_after_current = false
				current_phase = Phase.VANCE_PROMPT
				_start_dialogue(["MR. VANCE: So, who do you think poisoned Arthur?"], true)
		elif current_phase == Phase.VANCE_PROMPT:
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
	black_screen_title_label.visible = false
	try_again_button.visible = false

	var is_right_culprit := chosen_suspect.to_lower() == culprit_name.to_lower()
	if is_right_culprit:
		black_screen_label.text = toby_black_screen_line
	else:
		black_screen_label.text = wrong_guess_black_screen_text.get(
			chosen_suspect,
			"%s's story didn't match up with poisoning Arthur." % chosen_suspect
		)

	_play_dialogue_click()

	if bg_music and bg_music.playing:
		bg_music.stop()

	var tween := create_tween()
	tween.tween_property(black_screen_panel, "color:a", 1.0, screen_fade_duration)
	if not is_right_culprit:
		try_again_button.text = "Try Again"
		tween.tween_callback(func():
			try_again_button.visible = true
		)
	else:
		tween.tween_interval(solved_hold_duration)
		tween.tween_callback(_show_motivational_ending_screen)

func _show_motivational_ending_screen() -> void:
	current_phase = Phase.ENDING_SCREEN
	black_screen_panel.color = Color(0, 0, 0, 0.0)
	black_screen_panel.visible = true
	black_screen_title_label.text = motivational_ending_lines[0] if motivational_ending_lines.size() > 0 else "CASE CLOSED!"
	black_screen_title_label.visible = true
	black_screen_label.text = motivational_ending_lines[1] if motivational_ending_lines.size() > 1 else "You are on your way to becoming a famous detective!"
	try_again_button.text = "Play Again"
	try_again_button.visible = false

	var tween := create_tween()
	tween.tween_property(black_screen_panel, "color:a", 1.0, screen_fade_duration)
	if next_scene_path != "" and ResourceLoader.exists(next_scene_path):
		current_phase = Phase.DONE
		tween.tween_interval(auto_advance_delay)
		tween.tween_callback(func():
			get_tree().change_scene_to_file(next_scene_path)
		)
	else:
		tween.tween_callback(func():
			try_again_button.visible = true
		)

func _on_try_again_pressed() -> void:
	_play_dialogue_click()
	if current_phase == Phase.ENDING_SCREEN:
		if main_scene_path != "" and ResourceLoader.exists(main_scene_path):
			get_tree().change_scene_to_file(main_scene_path)
		else:
			get_tree().reload_current_scene()
		return

	if restart_scene_path != "" and ResourceLoader.exists(restart_scene_path):
		get_tree().change_scene_to_file(restart_scene_path)
	else:
		get_tree().reload_current_scene()
