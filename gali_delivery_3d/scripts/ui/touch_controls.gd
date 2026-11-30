extends Control
## Simple on-screen touch controls for M3D-2.

var throttle := 0.0
var brake := 0.0
var steer := 0.0
var reverse_pressed := false

var _left_pressed := false
var _right_pressed := false
var _throttle_pressed := false
var _brake_pressed := false

@onready var scooter: CharacterBody3D = get_node("../../Scooter")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_buttons()

func _process(_delta: float) -> void:
	steer = 0.0
	if _left_pressed:
		steer -= 1.0
	if _right_pressed:
		steer += 1.0
	throttle = 1.0 if _throttle_pressed else 0.0
	brake = 1.0 if _brake_pressed else 0.0
	if scooter and scooter.has_method("set_inputs"):
		scooter.set_inputs(throttle, brake, steer, reverse_pressed)

func _build_buttons() -> void:
	_add_hold_button("Left", Vector2(30, -170), Vector2(120, 120), func(d): _left_pressed = d)
	_add_hold_button("Right", Vector2(170, -170), Vector2(120, 120), func(d): _right_pressed = d)
	_add_hold_button("Brake", Vector2(-300, -170), Vector2(120, 120), func(d): _brake_pressed = d)
	_add_hold_button("Gas", Vector2(-160, -170), Vector2(120, 120), func(d): _throttle_pressed = d)
	_add_toggle_button("Rev", Vector2(-160, -310), Vector2(120, 90))

func _add_hold_button(label_text: String, offset: Vector2, size: Vector2, on_change: Callable) -> void:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = size
	btn.size = size
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	if offset.x < 0:
		btn.anchor_left = 1.0
		btn.anchor_right = 1.0
		btn.anchor_top = 1.0
		btn.anchor_bottom = 1.0
		btn.offset_left = offset.x
		btn.offset_top = offset.y
		btn.offset_right = offset.x + size.x
		btn.offset_bottom = offset.y + size.y
	else:
		btn.anchor_left = 0.0
		btn.anchor_right = 0.0
		btn.anchor_top = 1.0
		btn.anchor_bottom = 1.0
		btn.offset_left = offset.x
		btn.offset_top = offset.y
		btn.offset_right = offset.x + size.x
		btn.offset_bottom = offset.y + size.y
	btn.button_down.connect(func(): on_change.call(true))
	btn.button_up.connect(func(): on_change.call(false))
	add_child(btn)

func _add_toggle_button(label_text: String, offset: Vector2, size: Vector2) -> void:
	var btn := Button.new()
	btn.text = label_text
	btn.toggle_mode = true
	btn.custom_minimum_size = size
	btn.size = size
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = offset.x
	btn.offset_top = offset.y
	btn.offset_right = offset.x + size.x
	btn.offset_bottom = offset.y + size.y
	btn.toggled.connect(func(pressed: bool): reverse_pressed = pressed)
	add_child(btn)
