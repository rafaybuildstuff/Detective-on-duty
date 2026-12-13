extends Node2D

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

var checked_suspects: Dictionary = {
	"Maya": false,
	"Liam": false,
	"Victor": false
}

enum Phase { QUESTIONING, ALEX_PROMPT, ACCUSING, DONE }
var current_phase: Phase = Phase.QUESTIONING

var active_lines: Array[String] = []
var current_index: int = 0
var is_dialogue_active: bool = false
var alex_prompt_shown: bool = false
var trigger_alex_after_current: bool = false
var chosen_suspect: String = ""

@onready var bg_music: AudioStreamPlayer2D = $BgMusic
@onready var dialogue_click: AudioStreamPlayer2D = $DialogueClick

var ui_layer: CanvasLayer
var root_control: Control
var dim_overlay: ColorRect
var dialogue_panel: Panel
var dialogue_label: RichTextLabel
var enter_button: Button

func _ready() -> void:
	_build_ui()
	if bg_music and bg_music.stream != null:
		bg_music.play()

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_control)
	
	# Full-screen semi-transparent dark overlay to dull the background during dialogue
	dim_overlay = ColorRect.new()
	dim_overlay.color = Color(0, 0, 0, 0.45)
	dim_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_overlay.visible = false
	root_control.add_child(dim_overlay)
	
	# Sleek bottom dialogue box matching previous scenes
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

func on_suspect_clicked(suspect_id: String) -> void:
	if is_dialogue_active:
		return
	if not suspect_dialogues.has(suspect_id):
		return
	
	if current_phase == Phase.QUESTIONING:
		checked_suspects[suspect_id] = true
		
		var lines: Array[String] = []
		lines.assign(suspect_dialogues[suspect_id])
		
		# Show Alex's message once all 3 suspects have been checked at least once
		if not alex_prompt_shown and _all_suspects_checked():
			alex_prompt_shown = true
			trigger_alex_after_current = true
		
		_start_dialogue(lines, true)
		
	elif current_phase == Phase.ACCUSING:
		chosen_suspect = suspect_id
		current_phase = Phase.DONE
		_play_dialogue_click()
		print("Player accused: ", chosen_suspect)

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
		dim_overlay.visible = false
		dialogue_panel.visible = false
		
		if trigger_alex_after_current:
			trigger_alex_after_current = false
			current_phase = Phase.ALEX_PROMPT
			_start_dialogue(["ALEX: So, who do you think is the thief?"], true)
		elif current_phase == Phase.ALEX_PROMPT:
			current_phase = Phase.ACCUSING
