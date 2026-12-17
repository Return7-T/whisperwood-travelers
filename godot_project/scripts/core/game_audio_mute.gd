extends Button
## Session-only listening control. Master is this game's own mix bus.

const SPEAKER := Color("f3dfad")
const MUTED_SPEAKER := Color("e5a384")

var _master_bus := -1
var _has_accessibility_name := false


func _ready() -> void:
	toggle_mode = true
	# The global M shortcut covers keyboard use without stealing battle Enter.
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	install_styles()

	for info in get_property_list():
		if info.name == &"accessibility_name":
			_has_accessibility_name = true
			break
	_master_bus = AudioServer.get_bus_index(&"Master")
	if _master_bus < 0:
		disabled = true
		return
	set_pressed_no_signal(AudioServer.is_bus_mute(_master_bus))
	toggled.connect(_apply_mute)
	_sync_icon()


func install_styles() -> void:
	add_theme_stylebox_override("normal", _plate(Color("0c171bba"), Color("be9d636b")))
	add_theme_stylebox_override("hover", _plate(Color("19252de6"), Color("e9cb88c9")))
	add_theme_stylebox_override("pressed", _plate(Color("201719e0"), Color("bc755b9c")))
	add_theme_stylebox_override("hover_pressed", _plate(Color("342321f2"), Color("e5a384b8")))


func _plate(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 0.0
	style.content_margin_right = 0.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	return style


func _apply_mute(muted: bool) -> void:
	if _master_bus < 0:
		return
	# Avoid touching individual gains, playback/fades, OS sound, or saved preferences.
	AudioServer.set_bus_mute(_master_bus, muted)
	_sync_icon()


func _sync_icon() -> void:
	var action := "恢复游戏声音" if button_pressed else "静音游戏"
	tooltip_text = action + "（M）"
	if _has_accessibility_name:
		set(&"accessibility_name", action)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if disabled or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed or event.shift_pressed:
		return
	var key: Key = event.keycode if event.keycode else event.physical_keycode
	if key != KEY_M:
		return
	button_pressed = not button_pressed
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var p := (size - Vector2(26.0, 24.0)) * 0.5
	var tint := MUTED_SPEAKER if button_pressed else SPEAKER
	var speaker := PackedVector2Array()
	for point in [Vector2(1.5, 8.5), Vector2(6.6, 8.5), Vector2(13.0, 3.9), Vector2(13.0, 20.1),
		Vector2(6.6, 15.5), Vector2(1.5, 15.5)]:
		speaker.append(p + point)
	draw_colored_polygon(speaker, tint)
	if button_pressed:
		draw_line(p + Vector2(17.6, 8.9), p + Vector2(23.8, 15.1), tint, 1.9, true)
		draw_line(p + Vector2(17.6, 15.1), p + Vector2(23.8, 8.9), tint, 1.9, true)
	else:
		draw_arc(p + Vector2(12.7, 12.0), 7.0, -0.70, 0.70, 10, tint, 1.65, true)
		draw_arc(p + Vector2(12.7, 12.0), 11.0, -0.75, 0.75, 14, tint, 1.65, true)
