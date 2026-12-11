extends Area2D

@export var disappear_on_click: bool = false

var collected: bool = false

func _ready() -> void:
	input_pickable = true
	input_event.connect(_on_input_event)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if collected:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		collected = true
		var hud := get_tree().current_scene.get_node_or_null("HUD")
		if hud and hud.has_method("add_hint"):
			hud.add_hint()
		if disappear_on_click:
			queue_free()
