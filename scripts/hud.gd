extends CanvasLayer

signal movement_input_changed(value: Vector2)
signal sprint_changed(is_sprinting: bool)
signal jump_pressed

const STICK_CENTER := Vector2(0.17, 0.78)
const SPRINT_CENTER := Vector2(0.75, 0.78)
const JUMP_CENTER := Vector2(0.90, 0.78)
const BUTTON_RADIUS_RATIO := 0.09
const STICK_RADIUS := 76.0

var _overlay: Control
var _stick_panel: Panel
var _sprint_panel: Panel
var _jump_panel: Panel
var _stick_touch_id := -1
var _sprint_touch_ids: Array[int] = []


func _ready() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)

	_stick_panel = _make_touch_panel("MOVE")
	_sprint_panel = _make_touch_panel("RUN")
	_jump_panel = _make_touch_panel("JUMP")
	_overlay.add_child(_stick_panel)
	_overlay.add_child(_sprint_panel)
	_overlay.add_child(_jump_panel)

	_layout_touch_controls()
	get_viewport().size_changed.connect(_layout_touch_controls)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_handle_touch_drag(event.index, event.position)


func _handle_touch(index: int, position: Vector2, pressed: bool) -> void:
	if pressed:
		if _stick_touch_id == -1 and _is_joystick_area(position):
			_stick_touch_id = index
			_update_joystick(position)
		elif _is_inside_button(position, SPRINT_CENTER):
			if not _sprint_touch_ids.has(index):
				_sprint_touch_ids.append(index)
				sprint_changed.emit(true)
		elif _is_inside_button(position, JUMP_CENTER):
			jump_pressed.emit()
		return

	if index == _stick_touch_id:
		_stick_touch_id = -1
		movement_input_changed.emit(Vector2.ZERO)
	if _sprint_touch_ids.has(index):
		_sprint_touch_ids.erase(index)
		sprint_changed.emit(not _sprint_touch_ids.is_empty())


func _handle_touch_drag(index: int, position: Vector2) -> void:
	if index == _stick_touch_id:
		_update_joystick(position)


func _update_joystick(position: Vector2) -> void:
	var center := _screen_size() * STICK_CENTER
	var offset := (position - center).limit_length(STICK_RADIUS)
	movement_input_changed.emit(offset / STICK_RADIUS)


func _is_joystick_area(position: Vector2) -> bool:
	var size := _screen_size()
	return position.x < size.x * 0.43 and position.y > size.y * 0.52


func _is_inside_button(position: Vector2, center_ratio: Vector2) -> bool:
	var size := _screen_size()
	var center := size * center_ratio
	var radius := minf(size.y * BUTTON_RADIUS_RATIO, 68.0)
	return position.distance_to(center) <= radius * 1.35


func _layout_touch_controls() -> void:
	if _overlay == null:
		return
	var size := _screen_size()
	var button_radius := minf(size.y * BUTTON_RADIUS_RATIO, 68.0)
	_position_panel(_stick_panel, size * STICK_CENTER, STICK_RADIUS)
	_position_panel(_sprint_panel, size * SPRINT_CENTER, button_radius)
	_position_panel(_jump_panel, size * JUMP_CENTER, button_radius)


func _position_panel(panel: Panel, center: Vector2, radius: float) -> void:
	panel.position = center - Vector2.ONE * radius
	panel.size = Vector2.ONE * radius * 2.0
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.set_corner_radius_all(roundi(radius))


func _make_touch_panel(label_text: String) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.08, 0.46)
	style.border_color = Color(0.78, 0.85, 0.94, 0.62)
	style.set_border_width_all(2)
	style.set_corner_radius_all(64)
	panel.add_theme_stylebox_override("panel", style)

	var label := Label.new()
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return panel


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size
