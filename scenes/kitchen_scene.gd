extends Node2D

@export var hints_container_path: NodePath = NodePath("hints")
@export_file("*.tscn") var next_scene_path: String = ""
@export var screen_fade_duration: float = 0.7
@export var auto_advance_delay: float = 1.0

var hint_dialogues: Dictionary = {
	"hint one": [],
	"hint two": [],
	"hint three": []
}

var found_hints: Dictionary = {
	"hint one": false,
	"hint two": false,
	"hint three": false
}

var hint_nodes: Dictionary = {}
var active_hint_name: String = ""
var active_lines: Array[String] = []
var current_index: int = 0
var is_dialogue_active: bool = false
var is_transitioning: bool = false

@onready var bg_music = get_node_or_null("BgMusic")
@onready var dialogue_click = get_node_or_null("DialogueClick")

var ui_layer: CanvasLayer
var root_control: Control
var hud_label: Label
var dim_overlay: ColorRect
var dialogue_panel: Panel
var dialogue_label: RichTextLabel
var enter_button: Button
var fade_rect: ColorRect

func _ready() -> void:
	_build_ui()
	_register_hints()
	_update_hud()
	if bg_music and bg_music.stream != null:
		bg_music.play()

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_control)

	hud_label = Label.new()
	hud_label.anchor_left = 1.0
	hud_label.anchor_right = 1.0
	hud_label.anchor_top = 0.0
	hud_label.anchor_bottom = 0.0
	hud_label.offset_left = -230
	hud_label.offset_right = -20
	hud_label.offset_top = 18
	hud_label.offset_bottom = 56
	hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(hud_label)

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

func _register_hints() -> void:
	var container: Node = get_node_or_null(hints_container_path)
	for hint_name in ["hint one", "hint two", "hint three"]:
		var node: Node = null
		if container != null:
			node = container.get_node_or_null(hint_name)
		if node == null:
			node = find_child(hint_name, true, false)
		if node == null:
			continue

		hint_nodes[hint_name] = node
		if node is Area2D:
			_connect_hint_area(node, hint_name)
		else:
			for area in node.find_children("*", "Area2D", true, false):
				_connect_hint_area(area, hint_name)

func _connect_hint_area(area: Area2D, hint_name: String) -> void:
	area.input_pickable = true
	if not area.input_event.is_connected(_on_hint_input_event):
		area.input_event.connect(_on_hint_input_event.bind(hint_name))

func _on_hint_input_event(_viewport: Node, event: InputEvent, _shape_idx: int, hint_name: String) -> void:
	if is_dialogue_active or is_transitioning:
		return
	if found_hints.get(hint_name, false):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_collect_or_open_hint(hint_name)

func _collect_or_open_hint(hint_name: String) -> void:
	var lines: Array[String] = []
	if hint_dialogues.has(hint_name):
		lines.assign(hint_dialogues[hint_name])

	if lines.is_empty():
		_play_click()
		_complete_hint(hint_name)
		return

	active_hint_name = hint_name
	active_lines = lines
	current_index = 0
	is_dialogue_active = true
	dim_overlay.visible = true
	dialogue_panel.visible = true
	dialogue_label.text = active_lines[current_index]
	_play_click()

func _complete_hint(hint_name: String) -> void:
	if hint_name == "" or found_hints.get(hint_name, false):
		return
	found_hints[hint_name] = true
	_hide_hint_node(hint_name)
	_update_hud()
	if _get_found_count() >= 3:
		_on_all_hints_found()

func _hide_hint_node(hint_name: String) -> void:
	if not hint_nodes.has(hint_name):
		return
	var node: Node = hint_nodes[hint_name]
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	if node is Area2D:
		(node as Area2D).input_pickable = false
	for area in node.find_children("*", "Area2D", true, false):
		(area as Area2D).input_pickable = false
	for shape in node.find_children("*", "CollisionShape2D", true, false):
		(shape as CollisionShape2D).set_deferred("disabled", true)

func _get_found_count() -> int:
	var count := 0
	for k in found_hints.keys():
		if found_hints[k]:
			count += 1
	return count

func _update_hud() -> void:
	hud_label.text = "Hints: %d / 3" % _get_found_count()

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
	if current_index < active_lines.size():
		dialogue_label.text = active_lines[current_index]
		_play_click()
	else:
		is_dialogue_active = false
		dialogue_panel.visible = false
		dim_overlay.visible = false
		var finished_hint := active_hint_name
		active_hint_name = ""
		_complete_hint(finished_hint)

func _on_all_hints_found() -> void:
	if next_scene_path != "" and ResourceLoader.exists(next_scene_path):
		is_transitioning = true
		fade_rect.color = Color(0, 0, 0, 0)
		fade_rect.visible = true
		var tween := create_tween()
		tween.tween_interval(auto_advance_delay)
		tween.tween_property(fade_rect, "color:a", 1.0, screen_fade_duration)
		tween.tween_callback(func():
			if bg_music and bg_music.playing:
				bg_music.stop()
			get_tree().change_scene_to_file(next_scene_path)
		)
