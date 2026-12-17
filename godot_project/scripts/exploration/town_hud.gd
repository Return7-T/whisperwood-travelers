extends CanvasLayer
## North-up survey map for both exploration scenes. X and Z use the same scale.
## Keep scenery on a cached canvas so movement only redraws the leader arrow.

const INK := Color("101b1bea")
const GOLD := Color("deb66c")
const CREAM := Color("ffebba")
const WATER := Color("347e90")
const ROAD := Color("e4bf85")
const BRANCH := Color("c99566")
const RADIUS := 120.0

var _radar := Control.new()
var _pointer := Control.new()
var _heading := Vector2.DOWN
var _arrow := Vector2.ZERO
var _point_count := -1
var _scale: float
@onready var _party: PartyController = $"../Party"
@onready var _actions := $"../Interactions"
@onready var _ground := $"../Ground"
@onready var _field := has_node("../Patrols")


func _ready() -> void:
	layer = 2
	# Fit even the most distant corners, including the northern altar and river docks.
	_scale = (RADIUS - 19.0) * 2.0 / _party.walk_bounds.size.length()
	_radar.name = "Compass"
	add_child(_radar)
	_radar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_radar.offset_left = -160
	_radar.offset_top = -160
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar.draw.connect(_draw_map)
	_radar.add_child(_pointer)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_arrow)
	if not _field or GameManager.entry_point != &"after_battle":
		_title()


func _title() -> void:
	var card := Control.new()
	card.name = "FieldTitle" if _field else "TownTitle"
	add_child(card)
	card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	card.offset_left = 48
	card.offset_top = -202
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_actions.panel.visibility_changed.connect(card.hide, CONNECT_ONE_SHOT)
	var title := Label.new()
	if _field:
		title.text = "荧光林道 · Glowwood Trail"
	elif GameManager.entry_point == &"tavern_inside":
		title.text = "翠影旅店 · Whisperwood Inn"
	else:
		title.text = "森荫镇 · Whisperwood"
	var font := SystemFont.new()
	if OS.has_feature("web"):
		font.fallbacks = [preload("res://assets/fonts/WhisperwoodSC.ttf")]
	font.font_names = PackedStringArray(["Songti SC", "STSong", "Noto Serif CJK SC", "Georgia"])
	font.font_weight = 600
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 46 if _field else 47)
	title.add_theme_color_override("font_color", Color("d8fff3") if _field else CREAM)
	title.add_theme_color_override("font_outline_color", Color("0b1c1deb") if _field else Color("1b130deb"))
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_shadow_color", Color.BLACK)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size.x = 560 if _field else 530
	card.add_child(title)
	var ornament := TextureRect.new()
	ornament.texture = preload("res://assets/ui/ui_title_ornament.png")
	ornament.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ornament.size = Vector2(540 if _field else 490, 72)
	ornament.position = Vector2(10 if _field else 20, 65)
	card.add_child(ornament)
	card.modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(card, "modulate:a", 1.0, 0.52)
	fade.tween_interval(3.4)
	fade.tween_property(card, "modulate:a", 0.0, 0.85)
	fade.tween_callback(card.queue_free)


func _to_map(world_xz: Vector2) -> Vector2:
	return (world_xz - _party.walk_bounds.get_center()) * _scale


func _marker(at: Vector3) -> Vector2:
	return _to_map(Vector2(at.x, at.z))


func _process(_delta: float) -> void:
	# Interactions are registered after HUD ready, and the chest is erased on pickup.
	if _point_count != _actions.points.size():
		_point_count = _actions.points.size()
		_radar.queue_redraw()
	var player := _marker(_party.position)
	if player != _arrow:
		var motion := player - _arrow
		var heading := motion.normalized() if motion.length() < _scale else Vector2.DOWN
		if not _heading.is_equal_approx(heading):
			_heading = heading
			_pointer.queue_redraw()
		_arrow = player
		_pointer.position = player


func _draw_arrow() -> void:
	_pointer.draw_circle(Vector2.ZERO, 10.0, INK, true, -1, true)
	_pointer.draw_colored_polygon(PackedVector2Array([
		_heading * 11.0, _heading.rotated(2.4) * 9.0,
		-_heading * 3.0, _heading.rotated(-2.4) * 9.0,
	]), Color("86fff7"))


func _draw_map() -> void:
	_radar.draw_circle(Vector2.ZERO, RADIUS + 6, INK, true, -1, true)
	_radar.draw_circle(Vector2.ZERO, RADIUS - 6, Color("172f2ac8"), true, -1, true)
	for i in 48:
		var d := Vector2.RIGHT.rotated(i * TAU / 48)
		_radar.draw_line(d * (RADIUS - (12 if i % 12 == 0 else 5)), d * (RADIUS - 1), GOLD, 2, true)
	for r in [RADIUS, RADIUS - 7]:
		_radar.draw_arc(Vector2.ZERO, r, 0, TAU, 96, GOLD, 2, true)
	_radar.draw_string(ThemeDB.fallback_font, Vector2(-7, -89), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CREAM)
	if _field:
		_draw_field()
	else:
		_draw_town()
	for id in _actions.points:
		var p := _marker(_actions.points[id].position)
		match id:
			&"field", &"town_from_field":
				_diamond(p, Color("ffd475"))
			&"boss":
				_diamond(p, Color("ff8669"))
			&"chest":
				_radar.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), INK)
				_radar.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color("ffbc40"))
			&"toast", &"ridge_shrine":
				continue
			_:
				_radar.draw_circle(p, 4.5, INK, true, -1, true)
				_radar.draw_circle(p, 3.0, CREAM, true, -1, true)


func _draw_town() -> void:
	# Lighter greens trace successively higher shelves.
	_area(Rect2(-15.6, 6.8, 11.6, 10.7), Color("3e4942"))
	_area(Rect2(-16, -7.2, 20.4, 5.7), Color("355044"))
	_area(Rect2(-16, -10.6, 8.6, 3.4), Color("355044"))
	_area(Rect2(-17, -18.6, 9.6, 8), Color("45624c"))
	_area(Rect2(-7.4, -18.6, 19.8, 11.4), Color("45624c"))
	_area(Rect2(-17, -26, 33, 7.4), Color("557754"))
	_area(Rect2(10.2, -7.2, 5, 14), WATER)
	_area(Rect2(6.2, 2.8, 4, 4), WATER)
	_area(Rect2(-4, 6.8, 19.2, 12.2), WATER)

	# Avenue skirts the fountain and connects to both stairheads on the quay.
	_road([Vector2(-20.5, 2.8), Vector2(-13.2, 2.8), Vector2(-13.2, 5.5),
			Vector2(-3, 5.5), Vector2(-3, 4.6), Vector2(21.4, 4.6)])
	_road([Vector2(4.2, 4.6), Vector2(4.2, 1.0), Vector2(7.5, 1.0)])
	_road([Vector2(-3, 4.6), Vector2(-3, -3.2), Vector2(1.5, -3.2), Vector2(1.5, -9.2)])
	_road([Vector2(-12.6, -3.2), Vector2(-3, -3.2)])
	_road([Vector2(-11.5, 5.5), Vector2(-11.5, 12.5), Vector2(-8.5, 12.5),
			Vector2(-8.5, 14.2), Vector2(0.6, 14.2)], true)
	_road([Vector2(-6.1, 5.5), Vector2(-6.1, 10), Vector2(-8.5, 12.5)], true)
	# West flight leads directly from the bakery terrace to the herb garden.
	var lane_x: float = _ground.GARDEN.x
	_road([Vector2(lane_x, -3.2), Vector2(lane_x, -13.5), Vector2(-10, -13.5),
			Vector2(-10, -23.5), Vector2(10.25, -23.5)])
	_road([Vector2(10.25, -23.5), Vector2(10.25, -8.5), Vector2(lane_x, -8.5)], true)
	_road([Vector2(-10, -13.5), Vector2(-14.9, -13.5)], true)
	_bridge(_ground.WEST, _ground.EAST, _ground.BRIDGE_Z)
	for top: Vector2 in [_ground.LOWER, _ground.UPPER, _ground.GARDEN]:
		_stairs(top + Vector2.DOWN * _ground.STAIR_RUN, top)
	for x: float in _ground.LANDINGS:
		_stairs(Vector2(x, 9.2), Vector2(x, 6.8))
	for x: float in _ground.RIDGE_STAIRS:
		_stairs(Vector2(x, -15), Vector2(x, -18.6))

	_building(Rect2(-15.2, -10, 7.6, 4.8), Color("b96344"))
	_building(Rect2(-24.5, -5.6, 5.8, 4.8), Color("687e92"))
	_building(Rect2(5.1, -5.8, 4.6, 4.4), Color("947059"))
	_building(_ground.TAVERN_RECT, Color("b27e47"))
	_diamond(_to_map(Vector2(1.5, -9.2)), Color("ffd475"))
	_diamond(_marker($"../ForestShrine".position), Color("aceaae"))
	_diamond(_marker($"../PondBoat".position), Color("b7efff"))
	var fountain := _marker($"../FountainSpray".position)
	_radar.draw_circle(fountain, 5, Color("90d8e2"), true, -1, true)
	_radar.draw_circle(fountain, 3, WATER, true, -1, true)


func _draw_field() -> void:
	_area(Rect2(-36.8, 13, 18.8, 8.6), Color("45624c"))
	_area(Rect2(-18, 14, 12.8, 7.6), Color("45624c"))
	_area(Rect2(-18, 6, 12.8, 8), Color("355044"))
	_area(Rect2(-5.2, -9.45, 10.4, 31.05), WATER)
	for fall: Node3D in [$"../HighSkyFallWest", $"../HighSkyFallEast"]:
		var stream := _marker(fall.position)
		_radar.draw_line(stream, stream + Vector2.DOWN * 7, Color("96ddd9"), 6, true)
	_area(Rect2(11.4, -4.2, 14.6, 9.1), Color("355044"))
	_area(Rect2(17.6, 4.9, 4.9, 7.8), Color("355044"))
	_area(Rect2(22.5, 7.6, 3.5, 5.1), Color("355044"))
	_area(Rect2(26, 6.5, 10.6, 6.2), Color("45624c"))
	_area(Rect2(11.4, -13.6, 14.6, 9.4), Color("45624c"))
	_area(Rect2(11.4, -22, 16.6, 8.4), Color("557754"))
	_area(Rect2(28, -22, 11, 8.4), Color("6b8056"))

	# West overlook, two descents, ravine crossing, tower switchbacks and altar.
	_road([Vector2(-36.6, 18.4), Vector2(-21, 18.3), Vector2(-9, 16.2),
			Vector2(-9, 8.3), Vector2(-14.6, 8.3), Vector2(-14.6, 0.75),
			Vector2(23, 0.75), Vector2(23, -7.2), Vector2(14, -7.2),
			Vector2(14, -15.6), Vector2(22, -15.6), Vector2(23, -17),
			Vector2(35, -17), Vector2(35, -19.5)])
	_road([Vector2(20, 0.75), Vector2(20, 10), Vector2(32, 10), Vector2(32, 8.2)], true)
	_bridge(-_ground.BANK, _ground.BANK, _ground.DECK_Z)
	for flight: Dictionary in _ground.flights:
		_stairs(flight.head - flight.dir * _ground.RUN, flight.head)
	_building(Rect2(-30, 8.35, 6.4, 4.4), Color("bb7446"))
	_building(Rect2(-10.25, -7.45, 4.4, 4), Color("947059"))
	_building(Rect2(15.65, -22.15, 4.7, 4.7), Color("a1b8b5"))
	# Offset the shrine symbol from the adjacent chest, with a leader to its actual site.
	var shrine := _marker($"../HollowShrine".position)
	var symbol := shrine + Vector2(5, -7)
	_radar.draw_line(shrine, symbol, CREAM, 1.5, true)
	_diamond(symbol, Color("aceaae"))


func _area(rect: Rect2, color: Color) -> void:
	_radar.draw_rect(Rect2(_to_map(rect.position), rect.size * _scale), color)


func _building(rect: Rect2, color: Color) -> void:
	_area(rect, color)
	_radar.draw_rect(Rect2(_to_map(rect.position), rect.size * _scale), INK, false, 1.5)


func _diamond(p: Vector2, color: Color) -> void:
	var d := PackedVector2Array([
		p + Vector2.UP * 7, p + Vector2.RIGHT * 6,
		p + Vector2.DOWN * 7, p + Vector2.LEFT * 6,
	])
	_radar.draw_colored_polygon(d, color)
	_radar.draw_circle(p, 2.5, INK)


func _road(route: Array[Vector2], branch := false) -> void:
	var path := PackedVector2Array()
	for p in route:
		path.append(_to_map(p))
	_radar.draw_polyline(path, BRANCH if branch else ROAD, 4.5 if branch else 6.0, true)


func _stairs(foot: Vector2, top: Vector2) -> void:
	var a := _to_map(foot)
	var b := _to_map(top)
	var crossway := a.direction_to(b).orthogonal()
	_radar.draw_line(a, b, INK, 9, true)
	# Three treads widen towards the foot to distinguish uphill from downhill.
	for i in 3:
		var center := a.lerp(b, (i + 0.5) / 3.0)
		var width := crossway * (5.0 - i)
		_radar.draw_line(center - width, center + width, CREAM, 1.7, true)


func _bridge(west: float, east: float, z: float) -> void:
	var a := _to_map(Vector2(west, z))
	var b := _to_map(Vector2(east, z))
	for side: int in [-1, 1]:
		var rail := Vector2.DOWN * (4.5 * side)
		_radar.draw_line(a + rail, b + rail, CREAM, 1.6, true)
