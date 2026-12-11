extends Area2D

func _ready() -> void:
	input_pickable = true
	input_event.connect(_on_input_event)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var room := get_tree().current_scene
		if room and room.has_method("on_suspect_clicked"):
			room.on_suspect_clicked("Victor")
