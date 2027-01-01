extends CanvasLayer
class_name GameHUD

signal movement_input_changed(value: Vector2)
signal sprint_changed(is_sprinting: bool)
signal jump_pressed
signal shoot_changed(is_shooting: bool)
signal aim_changed(is_aiming: bool)
signal reload_requested
signal weapon_switch_requested
signal view_switch_requested

const STICK_CENTER := Vector2(0.15, 0.78)
const RUN_CENTER := Vector2(0.57, 0.80)
const JUMP_CENTER := Vector2(0.73, 0.82)
const AIM_CENTER := Vector2(0.57, 0.60)
const SWITCH_CENTER := Vector2(0.73, 0.60)
const VIEW_CENTER := Vector2(0.89, 0.48)
const SHOOT_CENTER := Vector2(0.90, 0.71)
const RELOAD_CENTER := Vector2(0.90, 0.92)
const BUTTON_RADIUS_RATIO := 0.075
const STICK_RADIUS := 76.0

var _overlay: Control
var _stick_panel: Panel
var _run_panel: Panel
var _jump_panel: Panel
var _aim_panel: Panel
var _switch_panel: Panel
var _view_panel: Panel
var _shoot_panel: Panel
var _reload_panel: Panel
var _health_bar: ProgressBar
var _health_text: Label
var _ammo_text: Label
var _status_text: Label
var _crosshair: Label
var _stick_touch_id := -1
var _touch_actions: Dictionary = {}
var _health_value := 100
var _health_maximum := 100
var _weapon_title := "RIFLE"
var _ammo_value := 30
var _reserve_value := 120
var _is_reloading := false
var _status_message := ""


func _ready() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)

	_stick_panel = _make_touch_panel("MOVE")
	_run_panel = _make_touch_panel("RUN")
	_jump_panel = _make_touch_panel("JUMP")
	_aim_panel = _make_touch_panel("AIM")
	_switch_panel = _make_touch_panel("SWAP")
	_view_panel = _make_touch_panel("VIEW")
	_shoot_panel = _make_touch_panel("FIRE")
	_reload_panel = _make_touch_panel("LOAD")
	for panel in [
		_stick_panel,
		_run_panel,
		_jump_panel,
		_aim_panel,
		_switch_panel,
		_view_panel,
		_shoot_panel,
		_reload_panel
	]:
		_overlay.add_child(panel)

	_create_status_display()
	_refresh_status()
	_layout_touch_controls()
	get_viewport().size_changed.connect(_layout_touch_controls)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_handle_touch_drag(event.index, event.position)


func update_health(current_health: int, maximum_health: int) -> void:
	_health_value = current_health
	_health_maximum = maximum_health
	_refresh_status()


func update_ammo(
	weapon_name: String,
	current_ammo: int,
	reserve_ammo: int,
	is_reloading: bool
) -> void:
	_weapon_title = weapon_name.to_upper()
	_ammo_value = current_ammo
	_reserve_value = reserve_ammo
	_is_reloading = is_reloading
	_refresh_status()


func show_status(message: String) -> void:
	_status_message = message
	_refresh_status()


func _handle_touch(index: int, position: Vector2, pressed: bool) -> void:
	if pressed:
		if _stick_touch_id == -1 and _is_joystick_area(position):
			_stick_touch_id = index
			_update_joystick(position)
			return

		var action := _action_for_touch(position)
		if action.is_empty():
			return
		_touch_actions[index] = action
		match action:
			"run":
				sprint_changed.emit(true)
			"jump":
				jump_pressed.emit()
			"aim":
				aim_changed.emit(true)
			"shoot":
				shoot_changed.emit(true)
			"reload":
				reload_requested.emit()
			"switch":
				weapon_switch_requested.emit()
			"view":
				view_switch_requested.emit()
		return

	if index == _stick_touch_id:
		_stick_touch_id = -1
		movement_input_changed.emit(Vector2.ZERO)
	if _touch_actions.has(index):
		var action: String = _touch_actions[index]
		_touch_actions.erase(index)
		match action:
			"run":
				sprint_changed.emit(false)
			"aim":
				aim_changed.emit(false)
			"shoot":
				shoot_changed.emit(false)


func _handle_touch_drag(index: int, position: Vector2) -> void:
	if index == _stick_touch_id:
		_update_joystick(position)


func _action_for_touch(position: Vector2) -> String:
	if _is_inside_button(position, SHOOT_CENTER):
		return "shoot"
	if _is_inside_button(position, AIM_CENTER):
		return "aim"
	if _is_inside_button(position, RELOAD_CENTER):
		return "reload"
	if _is_inside_button(position, SWITCH_CENTER):
		return "switch"
	if _is_inside_button(position, VIEW_CENTER):
		return "view"
	if _is_inside_button(position, JUMP_CENTER):
		return "jump"
	if _is_inside_button(position, RUN_CENTER):
		return "run"
	return ""


func _update_joystick(position: Vector2) -> void:
	var center := _screen_size() * STICK_CENTER
	var offset := (position - center).limit_length(STICK_RADIUS)
	movement_input_changed.emit(offset / STICK_RADIUS)


func _is_joystick_area(position: Vector2) -> bool:
	var size := _screen_size()
	return position.x < size.x * 0.4 and position.y > size.y * 0.52


func _is_inside_button(position: Vector2, center_ratio: Vector2) -> bool:
	var size := _screen_size()
	var center := size * center_ratio
	var radius := minf(size.y * BUTTON_RADIUS_RATIO, 50.0)
	return position.distance_to(center) <= radius * 1.35


func _layout_touch_controls() -> void:
	if _overlay == null:
		return
	var size := _screen_size()
	var button_radius := minf(size.y * BUTTON_RADIUS_RATIO, 50.0)
	_position_panel(_stick_panel, size * STICK_CENTER, STICK_RADIUS)
	_position_panel(_run_panel, size * RUN_CENTER, button_radius)
	_position_panel(_jump_panel, size * JUMP_CENTER, button_radius)
	_position_panel(_aim_panel, size * AIM_CENTER, button_radius)
	_position_panel(_switch_panel, size * SWITCH_CENTER, button_radius)
	_position_panel(_view_panel, size * VIEW_CENTER, button_radius)
	_position_panel(_shoot_panel, size * SHOOT_CENTER, button_radius)
	_position_panel(_reload_panel, size * RELOAD_CENTER, button_radius)
	if _health_text != null:
		_health_bar.position = Vector2(24, 48)
		_health_bar.size = Vector2(230, 20)
		_health_text.position = Vector2(24, 18)
		_health_text.size = Vector2(240, 26)
		_ammo_text.position = Vector2(24, 76)
		_ammo_text.size = Vector2(300, 30)
		_status_text.position = Vector2(size.x * 0.5 - 140, 22)
		_status_text.size = Vector2(280, 34)
		_status_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_crosshair.position = size * 0.5 - Vector2(12, 16)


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
	style.set_corner_radius_all(50)
	panel.add_theme_stylebox_override("panel", style)

	var label := Label.new()
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return panel


func _create_status_display() -> void:
	_health_text = _make_status_label("", 18)
	_overlay.add_child(_health_text)

	_health_bar = ProgressBar.new()
	_health_bar.show_percentage = false
	_health_bar.max_value = _health_maximum
	_overlay.add_child(_health_bar)

	_ammo_text = _make_status_label("", 17)
	_overlay.add_child(_ammo_text)

	_status_text = _make_status_label("", 20)
	_overlay.add_child(_status_text)

	_crosshair = _make_status_label("+", 24)
	_crosshair.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_overlay.add_child(_crosshair)


func _make_status_label(label_text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.94))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _refresh_status() -> void:
	if _health_text == null:
		return
	_health_bar.max_value = maxi(_health_maximum, 1)
	_health_bar.value = _health_value
	_health_text.text = "HEALTH  %d / %d" % [_health_value, _health_maximum]
	var reload_status := "  RELOADING" if _is_reloading else ""
	_ammo_text.text = "%s  %d / %d%s" % [
		_weapon_title,
		_ammo_value,
		_reserve_value,
		reload_status
	]
	_status_text.text = _status_message


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size
