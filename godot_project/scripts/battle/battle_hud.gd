extends CanvasLayer
## All layout coordinates use the project's 1920 x 1080 logical viewport.
## Unit plates and the active marker follow the actual camera projection.

signal confirmed
signal boost_changed(level: int)

const Rules := preload("res://scripts/battle/battle_rules.gd")
const Unit := Rules.Unit
const Command := Rules.Command
const FRAME := preload("res://assets/ui/ui_panel_frame.png")
const GEM := preload("res://assets/ui/icon_bp_gem.png")
const BURST := preload("res://assets/ui/icon_burst.png")
const SHIELD := preload("res://assets/ui/icon_shield.png")
const DIAMOND_SHADER := preload("res://shaders/diamond_slot.gdshader")
const BOOST_EDGE_SHADER := preload("res://shaders/boost_edge_glow.gdshader")
const ICONS := {
	"slash": preload("res://assets/ui/icon_elem_slash.png"),
	"spark": preload("res://assets/ui/icon_elem_spark.png"),
	"star": preload("res://assets/ui/icon_elem_star.png"),
	"tide": preload("res://assets/ui/icon_elem_tide.png"),
	"flame": preload("res://assets/ui/icon_elem_flame.png"),
	"potion": preload("res://assets/ui/icon_potion.png"),
	"heal": preload("res://assets/ui/icon_elem_tide.png"),
	"buff": preload("res://assets/ui/icon_elem_flame.png"),
	"guard": preload("res://assets/ui/icon_guard.png"),
}
const INK := Color("0b1820ed")
const PLATE_BG := Color("09131bc4")
const LINE := Color("ae904b")
const GOLD := Color("ffda83")
const CREAM := Color("fff7da")
const AQUA := Color("8fdbff")
const DIM := Color("a4b7b3")
const PINK := Color("ff8571")
const JADE := Color("72edbd")
const WIDTH := 416
const CMD_HEIGHT := 478
const MAX_CURRENT_SLOTS := 8
const MAX_NEXT_SLOTS := 9

var battle: Rules
var choosing := false
var selection := 0
var boost := 0
var used_honey_bread := false
var target: Unit
var _enemy: Unit
var _recipient: Unit
var _feet: Dictionary
var _actors: Dictionary
var _statuses: Array[Dictionary] = []
var _plates: Dictionary[Unit, Dictionary]
var _actions: Array[Dictionary] = []

# Octopath-style Dual-Track Diamond Turn Order Bar
var _turn_bar: Control
var _track_bg: Panel
var _current_rail: ColorRect
var _next_rail: ColorRect
var _current_label: Label
var _next_label: Label
var _next_separator: Label
var _turn: Label
var _active_slot: Dictionary = {}
var _current_track: Array[Dictionary] = []
var _next_track: Array[Dictionary] = []

# Boost Screen-Edge Golden Pulse Border
var _boost_border: ColorRect
var _boost_border_mat: ShaderMaterial
var _boost_surge_tween: Tween

var _menu: Control
var _header: Label
var _boost_label: Label
var _description: Label
var _aim: Label
var _pointer: Label
var _warning: Label
var _action: Label
var _guide: Label
# The sixth command opens a second page in the existing command frame.
# The combat director still receives only real battle commands, never navigation.
enum ItemRow { POTION, BREAD, BACK }
var _items_open := false
var _item_index := ItemRow.POTION
var _potion_armed := false
var _retreat_pending := false
var _retreat_btn: Label
var _result: Control
var _result_buttons: Array[Button] = []
var _result_index := 0
var _elapsed := 0.0

@onready var ui: Control = $Interface


func setup(rules: Rules, feet: Dictionary, actors_map: Dictionary = {}) -> void:
	battle = rules
	_feet = feet
	_actors = actors_map
	_build_boost_border()
	_build_turns()
	_build_party()
	_build_commands()
	for unit in battle.enemies:
		_build_plate(unit)
	_pointer = _label(ui, "▼", Rect2(0, 0, 60, 42), 32, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_pointer.add_theme_constant_override("outline_size", 7)
	_pointer.add_theme_color_override("font_outline_color", INK)
	_warning = _ribbon("ChargeWarning", 136, Color("681423ee"), PINK)
	_action = _ribbon("CurrentAction", 136, INK, LINE)
	_skin(%SwitchOpponent)
	%SwitchOpponent.pressed.connect(GameManager.cycle_opponent)
	ui.hide()


func _build_boost_border() -> void:
	_boost_border = ColorRect.new()
	_boost_border.name = "BoostEdgeGlow"
	_boost_border.anchor_right = 1.0
	_boost_border.anchor_bottom = 1.0
	_boost_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boost_border_mat = ShaderMaterial.new()
	_boost_border_mat.shader = BOOST_EDGE_SHADER
	_boost_border_mat.set_shader_parameter(&"level", 0.0)
	_boost_border_mat.set_shader_parameter(&"surge", 0.0)
	_boost_border.material = _boost_border_mat
	ui.add_child(_boost_border)
	ui.move_child(_boost_border, 0)


func _build_turns() -> void:
	_turn_bar = Control.new()
	_turn_bar.name = "TurnOrder"
	_place(ui, _turn_bar, Rect2(20, 14, 1410, 122))

	_track_bg = _box(_turn_bar, Rect2(58, 35, 920, 48), Color("071119c8"), Color("ae904b96"))
	_track_bg.name = "TrackBackdrop"
	_track_bg.add_theme_stylebox_override("panel", _style(Color("071119c8"), Color("ae904b96"), 1))

	_current_rail = ColorRect.new()
	_current_rail.name = "CurrentRail"
	_current_rail.color = Color("ecc972")
	_place(_turn_bar, _current_rail, Rect2(106, 58, 320, 3))

	_next_rail = ColorRect.new()
	_next_rail.name = "NextRail"
	_next_rail.color = Color("a68d52cc")
	_place(_turn_bar, _next_rail, Rect2(540, 58, 360, 2))

	_current_label = _label(_turn_bar, "本回合", Rect2(126, 2, 92, 20), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_current_label.add_theme_constant_override("outline_size", 4)
	_current_label.add_theme_color_override("font_outline_color", INK)

	_next_label = _label(_turn_bar, "下一回合预测", Rect2(540, 2, 130, 20), 15, Color("d4c496"), HORIZONTAL_ALIGNMENT_LEFT)
	_next_label.add_theme_constant_override("outline_size", 4)
	_next_label.add_theme_color_override("font_outline_color", INK)

	_next_separator = _label(_turn_bar, "« 下一回合 »", Rect2(410, 42, 132, 34), 17, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_next_separator.name = "NextTurnSeparator"
	_next_separator.add_theme_stylebox_override("normal", _style(Color("16202ae8"), GOLD, 1))

	for i in MAX_CURRENT_SLOTS:
		_current_track.append(_make_diamond_slot(_turn_bar, "CurrentDiamond_%d" % i, 68.0, false))

	for i in MAX_NEXT_SLOTS:
		_next_track.append(_make_diamond_slot(_turn_bar, "NextDiamond_%d" % i, 62.0, false, true))

	# Far-left large gold-rimmed 45-degree active diamond (drawn on top of track rail).
	_active_slot = _make_diamond_slot(_turn_bar, "ActiveDiamond", 104.0, true)
	_active_slot.root.position = Vector2(4, 7)

	_turn = _label(_turn_bar, "回合 01", Rect2(6, 110, 100, 21), 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_turn.name = "RoundLabel"
	_turn.add_theme_stylebox_override("normal", _style(Color("0b1620e8"), LINE, 1))


func _make_diamond_slot(parent: Control, slot_name: String, side: float, is_active: bool,
		with_guard_mark := false) -> Dictionary:
	var holder := Control.new()
	holder.name = slot_name
	holder.pivot_offset = Vector2(side * 0.5, side * 0.5)
	_place(parent, holder, Rect2(0, 0, side, side))

	var mat := ShaderMaterial.new()
	mat.shader = DIAMOND_SHADER
	mat.set_shader_parameter(&"shield_tex", SHIELD)
	mat.set_shader_parameter(&"is_active", 1.0 if is_active else 0.0)
	mat.set_shader_parameter(&"is_broken", 0.0)
	mat.set_shader_parameter(&"is_hero", 1.0)
	mat.set_shader_parameter(&"guard_pulse", 0.0)
	mat.set_shader_parameter(&"dim_factor", 1.0)

	var icon := _icon(holder, null, Rect2(0, 0, side, side))
	icon.name = "DiamondPortrait"
	icon.material = mat

	var badge_w := 28.0 if is_active else 22.0
	var badge_h := 24.0 if is_active else 20.0
	var badge := _label(holder, "", Rect2(side - badge_w - 2.0, side - badge_h - 1.0, badge_w, badge_h),
			16 if is_active else 13, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	badge.name = "SlotBadge"
	badge.add_theme_stylebox_override("normal", _style(Color("26111ae8"), GOLD, 1))
	badge.hide()

	var guard_mark: Label = null
	if with_guard_mark:
		guard_mark = _label(holder, "▲", Rect2((side - 26.0) * 0.5, -13.0, 26.0, 18.0), 15, AQUA, HORIZONTAL_ALIGNMENT_CENTER)
		guard_mark.name = "GuardMark"
		guard_mark.add_theme_constant_override("outline_size", 4)
		guard_mark.add_theme_color_override("font_outline_color", INK)
		guard_mark.hide()

	return {
		"root": holder,
		"icon": icon,
		"mat": mat,
		"badge": badge,
		"guard_mark": guard_mark,
		"unit": null,
		"broken": false,
		"guard_boosted": false,
		"slot_idx": 0,
	}


func _apply_diamond_slot(slot: Dictionary, unit: Unit, slot_idx: int, is_active: bool,
		is_broken: bool, guard_boosted: bool, dim_factor := 1.0) -> void:
	slot.unit = unit
	slot.broken = is_broken
	slot.guard_boosted = guard_boosted
	slot.slot_idx = slot_idx
	slot.icon.texture = load(unit.icon())
	var mat: ShaderMaterial = slot.mat
	mat.set_shader_parameter(&"is_active", 1.0 if is_active else 0.0)
	mat.set_shader_parameter(&"is_broken", 1.0 if is_broken else 0.0)
	mat.set_shader_parameter(&"is_hero", 1.0 if unit.hero else 0.0)
	mat.set_shader_parameter(&"guard_pulse", 1.0 if guard_boosted else 0.0)
	mat.set_shader_parameter(&"dim_factor", dim_factor)

	if is_broken:
		mat.set_shader_parameter(&"bg_top", Color("222930"))
		mat.set_shader_parameter(&"bg_bot", Color("10151b"))
		mat.set_shader_parameter(&"rim_outer", Color("8996a0"))
		mat.set_shader_parameter(&"rim_inner", Color("5c6873"))
	elif is_active:
		mat.set_shader_parameter(&"bg_top", Color("1c3552") if unit.hero else Color("4a1822"))
		mat.set_shader_parameter(&"bg_bot", Color("091524") if unit.hero else Color("1d090e"))
		mat.set_shader_parameter(&"rim_outer", Color("ffe284"))
		mat.set_shader_parameter(&"rim_inner", Color("fff6c4") if unit.hero else Color("ff7c6e"))
	elif unit.hero:
		mat.set_shader_parameter(&"bg_top", Color("152e4a"))
		mat.set_shader_parameter(&"bg_bot", Color("081422"))
		mat.set_shader_parameter(&"rim_outer", Color("8be6ff") if guard_boosted else Color("e0bf6a"))
		mat.set_shader_parameter(&"rim_inner", Color("66e0ff") if guard_boosted else Color("4ab4f5"))
	else:
		mat.set_shader_parameter(&"bg_top", Color("5e1f2a"))
		mat.set_shader_parameter(&"bg_bot", Color("280c12"))
		mat.set_shader_parameter(&"rim_outer", Color("e6846a"))
		mat.set_shader_parameter(&"rim_inner", Color("de3c47"))

	if unit.boss:
		slot.badge.text = "Ⅰ" if slot_idx == 0 else "Ⅱ"
		slot.badge.modulate = Color("8a96a0") if is_broken else Color.WHITE
		slot.badge.show()
	else:
		slot.badge.hide()

	if slot.guard_mark:
		slot.guard_mark.visible = guard_boosted and not is_broken


func _build_party() -> void:
	var team := _frame(ui, "PartyStatus", Rect2(-WIDTH - 32, 25, WIDTH, 518))
	team.anchor_left = 1.0
	team.anchor_right = 1.0
	for i in battle.heroes.size():
		var unit := battle.heroes[i]
		var row := _box(team, Rect2(17, 19 + 120 * i, WIDTH - 34, 118), Color.TRANSPARENT)
		_click_area(row, _target.bind(unit))
		_icon(row, load(unit.icon()), Rect2(13, 11, 72, 72))
		_label(row, unit.data.name, Rect2(98, 0, 175, 40), 25, CREAM)
		var state := _label(row, "", Rect2(232, 0, 137, 40), 20, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		var hp := _meter(row, "HP", 43, JADE)
		var sp := _meter(row, "SP", 69, AQUA)
		_label(row, "BP", Rect2(16, 84, 38, 29), 19, GOLD)
		var gems: Array[TextureRect] = []
		for j in 5:
			gems.append(_icon(row, GEM, Rect2(44 + j * 22, 83, 29, 29)))
		var glow := GradientTexture2D.new()
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(0.5, 0.5)
		glow.fill_to = Vector2(1, 0.5)
		glow.gradient = Gradient.new()
		glow.gradient.colors = PackedColorArray([Color("ffb22ad9"), Color("ff921500")])
		var halo := _icon(row, glow, Rect2(145, 65, 64, 64))
		var flare := _icon(row, BURST, Rect2(160, 80, 34, 34))
		var burst := _bar(row, Rect2(198, 94, 105, 9), GOLD)
		var percent := _label(row, "", Rect2(305, 80, 64, 33), 20, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		_statuses.append({"row": row, "state": state, "hp": hp, "sp": sp, "gems": gems,
			"flare": flare, "halo": halo, "burst": burst, "percent": percent})


func _meter(row: Control, caption: String, y: int, color: Color) -> Dictionary:
	_label(row, caption, Rect2(98, y - 8, 40, 27), 19, color)
	var bar := _bar(row, Rect2(137, y + 1, 130, 10), color)
	var digits := _label(row, "", Rect2(268, y - 9, 101, 28), 20, CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	return {"bar": bar, "digits": digits}


func _build_commands() -> void:
	_menu = _frame(ui, "Commands", Rect2(-WIDTH - 32, -CMD_HEIGHT - 26, WIDTH, CMD_HEIGHT))
	_menu.anchor_left = 1.0
	_menu.anchor_right = 1.0
	_menu.anchor_top = 1.0
	_menu.anchor_bottom = 1.0
	_header = _label(_menu, "", Rect2(32, 17, 189, 44), 25, GOLD)
	var minus := _button(_menu, "Q −", Rect2(214, 23, 55, 36))
	minus.pressed.connect(_boost.bind(-1))
	_boost_label = _label(_menu, "", Rect2(268, 17, 65, 45), 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var plus := _button(_menu, "E +", Rect2(331, 23, 55, 36))
	plus.pressed.connect(_boost.bind(1))
	for i in 6:
		var row := _box(_menu, Rect2(20, 69 + 48 * i, WIDTH - 40, 46), Color.TRANSPARENT)
		var icon := _icon(row, null, Rect2(7, 2, 42, 42))
		var title := _label(row, "", Rect2(55, 0, 249, 46), 25, CREAM)
		var cost := _label(row, "", Rect2(284, 0, 80, 46), 21, AQUA, HORIZONTAL_ALIGNMENT_RIGHT)
		_click_area(row, _click_command.bind(i), _hover.bind(i))
		_actions.append({"row": row, "icon": icon, "title": title, "cost": cost})
	_aim = _label(_menu, "", Rect2(32, 359, 352, 34), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_description = _label(_menu, "", Rect2(29, 393, 358, 62), 21, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide = _label(ui, "   ↑↓ 选择    ←→ 目标    Enter 确认", Rect2(-905, -82, 450, 52), 20, CREAM)
	_guide.anchor_left = 1.0
	_guide.anchor_right = 1.0
	_guide.anchor_top = 1.0
	_guide.anchor_bottom = 1.0
	_guide.add_theme_stylebox_override("normal", _style(INK, LINE))
	_retreat_btn = _label(_guide, "R  撤退", Rect2(341, 0, 102, 52), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_click_area(_retreat_btn, _ask_retreat)


## Compact, Octopath-proportioned floating enemy plate highlighting [Shield #] + [? / Weakness] + thin HP bar.
func _build_plate(unit: Unit) -> void:
	var is_boss := unit.boss
	var w := 342 if is_boss else 210
	var h := 74 if is_boss else 66
	var plate := _box(ui, Rect2(0, 0, w, h), PLATE_BG, Color("ae904bcc"))
	plate.name = "Plate_" + unit.data.id

	var title := _label(plate, "", Rect2(10, 1, w - 20, 24), 19 if is_boss else 17, CREAM,
			HORIZONTAL_ALIGNMENT_LEFT if is_boss else HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color("060d12"))

	var hp_text: Label = null
	if is_boss:
		hp_text = _label(plate, "", Rect2(w - 154, 2, 144, 22), 16, Color("ecdba8"), HORIZONTAL_ALIGNMENT_RIGHT)
		hp_text.add_theme_constant_override("outline_size", 3)
		hp_text.add_theme_color_override("font_outline_color", Color("060d12"))

	var hp := _bar(plate, Rect2(10, 26 if is_boss else 24, w - 20, 6 if is_boss else 5), PINK)
	hp.add_theme_stylebox_override("background", _style(Color("081015dc"), Color("786234aa"), 1))
	hp.add_theme_stylebox_override("fill", _style(PINK, Color("ffbeb2"), 1))

	var sh_size := 34 if is_boss else 30
	var sh_y := 36 if is_boss else 32
	_icon(plate, SHIELD, Rect2(10, sh_y, sh_size, sh_size))
	var shield := _label(plate, "", Rect2(9, sh_y - 1, sh_size + 2, sh_size + 2), 21 if is_boss else 19, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	shield.add_theme_color_override("font_outline_color", Color("120d0a"))
	shield.add_theme_constant_override("outline_size", 7)

	var tag := _label(plate, "", Rect2(14 + sh_size, sh_y + 2, 140 if is_boss else 66, sh_size - 2),
			16 if is_boss else 14, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	tag.add_theme_constant_override("outline_size", 4)
	tag.add_theme_color_override("font_outline_color", Color("060d12"))

	var tile_sz := 34 if is_boss else 30
	var tile_gap := 38 if is_boss else 33
	var start_x := w - 10 - (3 * tile_gap - (tile_gap - tile_sz))
	var slots: Array[Dictionary] = []
	var icons: Array[TextureRect] = []
	for j in 3:
		var box := _box(plate, Rect2(start_x + j * tile_gap, sh_y, tile_sz, tile_sz), Color("19140fe6"), Color("9a7e44"))
		box.name = "WeakSlot_%d" % j
		box.pivot_offset = Vector2(tile_sz * 0.5, tile_sz * 0.5)
		var q_label := _label(box, "?", Rect2(0, 0, tile_sz, tile_sz), 22 if is_boss else 19, Color("dfb864"), HORIZONTAL_ALIGNMENT_CENTER)
		q_label.add_theme_constant_override("outline_size", 4)
		q_label.add_theme_color_override("font_outline_color", Color("120c07"))
		var ic := _icon(box, null, Rect2(2, 2, tile_sz - 4, tile_sz - 4))
		ic.hide()
		var flash := ColorRect.new()
		flash.color = Color("fff5b0")
		flash.modulate.a = 0.0
		_place(box, flash, Rect2(0, 0, tile_sz, tile_sz))
		slots.append({"box": box, "q_label": q_label, "icon": ic, "flash": flash, "element": ""})
		icons.append(ic)

	_click_area(plate, _target.bind(unit))

	var counter_badge: Panel = null
	if is_boss:
		counter_badge = _box(plate, Rect2(w + 8, 12, 146, 46), Color("3c2606ec"), GOLD)
		counter_badge.name = "CounterBadge"
		counter_badge.add_theme_stylebox_override("panel", _style(Color("3c2606ec"), GOLD, 2))
		var shield_ic := _icon(counter_badge, SHIELD, Rect2(6, 7, 30, 30))
		shield_ic.modulate = GOLD
		_label(counter_badge, "反击姿态", Rect2(40, 2, 102, 22), 18, GOLD)
		_label(counter_badge, "非弱点触发", Rect2(40, 23, 102, 18), 13, CREAM)
		counter_badge.hide()

	_plates[unit] = {
		"plate": plate,
		"title": title,
		"hp_text": hp_text,
		"hp": hp,
		"shield": shield,
		"tag": tag,
		"slots": slots,
		"icons": icons,
		"counter_badge": counter_badge,
	}


func _ribbon(id: String, y: int, fill: Color, line: Color) -> Label:
	var caption := _label(ui, "", Rect2(-280, y, 560, 52), 24, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	caption.anchor_left = 0.50
	caption.anchor_right = 0.50
	caption.name = id
	caption.add_theme_stylebox_override("normal", _style(fill, line))
	caption.hide()
	return caption


func _process(delta: float) -> void:
	if not visible or not ui.visible:
		return
	_elapsed += delta
	var camera := get_viewport().get_camera_3d()
	for unit in _plates:
		var plate: Control = _plates[unit].plate
		var pos := camera.unproject_position(_feet[unit])
		plate.position = (pos + Vector2(-plate.size.x * 0.5, 14)).round()
	if choosing and battle.active:
		var anchor_pos: Vector3 = _feet[battle.active]
		if _actors.has(battle.active) and is_instance_valid(_actors[battle.active]):
			var actor_pos: Vector3 = _actors[battle.active].global_position
			anchor_pos = Vector3(actor_pos.x, 0.0, actor_pos.z)
		var point := camera.unproject_position(anchor_pos + Vector3.UP * 1.69)
		_pointer.position = (point - Vector2(30, 40 + 6 * sin(_elapsed * 4))).round()
	for i in _statuses.size():
		if battle.heroes[i].burst == 100:
			var pulse := 1.2 + 0.35 * sin(_elapsed * 6)
			_statuses[i].halo.self_modulate.a = pulse * 0.65
			_statuses[i].flare.self_modulate = Color(pulse, pulse, pulse)
			_statuses[i].flare.scale = Vector2.ONE * (1.15 + pulse * 0.12)
	for unit in _plates:
		var badge: Panel = _plates[unit].counter_badge
		if badge and badge.visible:
			var glow := 0.92 + 0.16 * sin(_elapsed * 7.5)
			badge.modulate = Color(glow, glow, 0.94 + 0.06 * sin(_elapsed * 7.5), 1.0)


func begin() -> void:
	choosing = true
	used_honey_bread = false
	selection = Command.BASIC
	_items_open = false
	_retreat_pending = false
	boost = 0
	_set_boost_border(0, false)
	_recipient = null
	_select_target()
	refresh()


func announce(text: String) -> void:
	_action.text = text
	_action.visible = not text.is_empty()
	_layout_ribbons()


func _layout_ribbons() -> void:
	if _warning and _action:
		_action.position.y = 196.0 if _warning.visible else 136.0


func _set_boost_border(level: int, pulse_surge: bool) -> void:
	if _boost_border_mat == null:
		return
	_boost_border_mat.set_shader_parameter(&"level", float(level))
	if _boost_surge_tween and is_instance_valid(_boost_surge_tween):
		_boost_surge_tween.kill()
		_boost_surge_tween = null
	if pulse_surge and level > 0:
		_boost_border_mat.set_shader_parameter(&"surge", 1.0)
		_boost_surge_tween = create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_boost_surge_tween.tween_property(_boost_border_mat, "shader_parameter/surge", 0.0, 0.36)
	else:
		_boost_border_mat.set_shader_parameter(&"surge", 0.0)


## Golden flash + elastic card-flip bounce when a hidden '?' weakness is newly revealed!
func animate_weakness_reveal(unit: Unit, element: String) -> void:
	if not _plates.has(unit):
		return
	var card: Dictionary = _plates[unit]
	var idx: int = unit.weaknesses.find(element)
	if idx < 0 or idx >= card.slots.size():
		return
	var slot: Dictionary = card.slots[idx]
	slot.q_label.hide()
	slot.icon.texture = ICONS[element]
	slot.icon.show()
	slot.box.add_theme_stylebox_override("panel", _style(Color("292312f5"), GOLD, 2))
	var box: Control = slot.box
	var flash: ColorRect = slot.flash
	box.scale = Vector2(0.18, 1.32)
	flash.modulate.a = 0.96
	var tw := box.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	tw.tween_property(box, "scale", Vector2(1.32, 1.32), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var ftw := flash.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	ftw.tween_property(flash, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func refresh() -> void:
	ui.show()
	_refresh_turn_bar()
	for i in battle.heroes.size():
		_update_hero(battle.heroes[i], _statuses[i])
	_warning.hide()
	for unit in battle.enemies:
		_update_plate(unit, _plates[unit])
		if unit.charging and unit.hp > 0:
			_warning.text = "蓄力    " + unit.data.skills[2].name + "    ·    破盾打断"
			_warning.show()
	_layout_ribbons()
	_menu.visible = choosing
	_pointer.visible = choosing
	_guide.visible = choosing
	if choosing:
		_update_commands()
	else:
		_set_boost_border(0, false)


func _refresh_turn_bar() -> void:
	_turn.text = "回合 %02d" % battle.round_no

	# 1. Far-left large active diamond
	if battle.active != null:
		var act_slot_idx := battle.active_slot()
		_active_slot.root.show()
		_apply_diamond_slot(_active_slot, battle.active, act_slot_idx, true,
				battle.active.broken(), false, 1.0)
	else:
		_active_slot.root.hide()

	# 2. Gather remaining living slots in the current round (cursor + 1 .. end)
	var remaining: Array[Dictionary] = []
	for i in range(maxi(0, battle.cursor + 1), battle.order.size()):
		var u := battle.order[i]
		if u.hp <= 0:
			continue
		var s_idx := battle.order_slots[i] if i < battle.order_slots.size() else 0
		remaining.append({"unit": u, "slot": s_idx, "broken": u.broken()})

	# 3. Real-time next-round prediction (moves hovering/confirmed Guard hero to front!)
	var pending_guard: Unit = battle.active if (choosing and selection == Command.GUARD and battle.active != null and battle.active.hero) else null
	var next_entries := battle.preview_next_round_order(pending_guard)

	var total_small := remaining.size() + next_entries.size()
	var cur_step := 70.0 if total_small <= 11 else 62.0
	var nxt_step := 66.0 if total_small <= 11 else 58.0

	var x := 124.0
	var rem_start_x := x
	for i in _current_track.size():
		var slot := _current_track[i]
		if i < remaining.size():
			var item := remaining[i]
			slot.root.show()
			slot.root.position = Vector2(x, 25.0)
			_apply_diamond_slot(slot, item.unit, item.slot, false, item.broken, false, 1.0)
			x += cur_step
		else:
			slot.root.hide()
			slot.unit = null

	_current_label.visible = not remaining.is_empty()
	_current_label.position.x = rem_start_x + 4.0

	var sep_x := (x + 8.0) if not remaining.is_empty() else 132.0
	_current_rail.position = Vector2(96.0, 58.0)
	_current_rail.size.x = maxf(24.0, sep_x - 96.0)

	_next_separator.position = Vector2(sep_x, 42.0)

	var nxt_start_x := sep_x + _next_separator.size.x + 12.0
	var nx := nxt_start_x
	for i in _next_track.size():
		var slot := _next_track[i]
		if i < next_entries.size():
			var item := next_entries[i]
			slot.root.show()
			slot.root.position = Vector2(nx, 28.0)
			_apply_diamond_slot(slot, item.unit, item.slot, false, item.broken, item.guard_boosted,
					1.0 if item.guard_boosted else 0.90)
			nx += nxt_step
		else:
			slot.root.hide()
			slot.unit = null

	_next_label.visible = not next_entries.is_empty()
	_next_label.position.x = nxt_start_x + 4.0

	var rail_end := (nx - nxt_step + 32.0) if not next_entries.is_empty() else nxt_start_x
	_next_rail.position = Vector2(sep_x + _next_separator.size.x, 58.0)
	_next_rail.size.x = maxf(20.0, rail_end - _next_rail.position.x)

	var bg_right := (nx + 10.0) if not next_entries.is_empty() else (sep_x + _next_separator.size.x + 12.0)
	_track_bg.position = Vector2(56.0, 35.0)
	_track_bg.size = Vector2(maxf(220.0, bg_right - 56.0), 48.0)


func _update_hero(unit: Unit, row: Dictionary) -> void:
	var current := unit == battle.active
	var selectable := false
	if choosing and not _retreat_pending and target != null:
		var choice: Dictionary = battle.active.commands()[selection]
		selectable = choice.target in ["single_ally", Rules.REVIVE_TARGET] and unit in battle.targets(choice)
	var aimed := selectable and unit == target
	var fill := Color("4c4230") if current else Color("12202775")
	var border := LINE if current else Color.TRANSPARENT
	row.row.add_theme_stylebox_override("panel", _style(Color("135749") if aimed else fill, JADE if aimed else border))
	row.row.mouse_filter = Control.MOUSE_FILTER_STOP if selectable else Control.MOUSE_FILTER_IGNORE
	row.row.modulate.a = 1.0 if unit.hp > 0 or aimed else 0.57
	var state := PackedStringArray()
	if unit.guarding:
		state.append("防御")
	if unit.atk_bonus > 1.0:
		state.append("刃↑")
	if unit.buff_turns:
		state.append("攻↑%d" % mini(unit.buff_turns, 6))
	if unit.vulnerable:
		state.append("易伤%d" % unit.vulnerable)
	row.state.text = "   ".join(state) if unit.hp > 0 else "倒地"
	row.hp.bar.value = 100.0 * unit.hp / unit.data.max_hp
	row.hp.digits.text = "%d/%d" % [unit.hp, unit.data.max_hp]
	row.sp.bar.value = 100.0 * unit.sp / unit.data.max_sp
	row.sp.digits.text = "%d/%d" % [unit.sp, unit.data.max_sp]
	for i in 5:
		var reserved := choosing and current and i >= unit.bp - boost
		row.gems[i].modulate = (Color("73dbff") if reserved else Color.WHITE) if i < unit.bp else Color("685e5768")
	row.percent.text = "%d%%" % unit.burst
	row.burst.value = unit.burst
	row.halo.visible = unit.burst == 100
	if unit.burst < 100:
		row.flare.self_modulate = Color("aa9166")
		row.flare.scale = Vector2.ONE


func _update_plate(unit: Unit, card: Dictionary) -> void:
	card.plate.visible = unit.hp > 0
	var selected: bool = choosing and not _retreat_pending and (unit == target or battle.active.commands()[selection].target == "all_enemies")
	card.plate.add_theme_stylebox_override("panel", _style(PLATE_BG, GOLD if selected else Color("ae904bcc"), 2 if selected else 1))
	card.title.text = unit.data.name
	if card.hp_text:
		card.hp_text.text = "%d / %d" % [unit.hp, unit.data.max_hp]
	card.hp.value = 100.0 * unit.hp / unit.data.max_hp
	card.shield.text = str(unit.shield)
	if unit.broken():
		card.tag.text = "破防 ×2" if unit.boss else "破防"
		card.tag.add_theme_color_override("font_color", PINK)
	else:
		card.tag.text = unit.data.phases[unit.phase - 1].name if unit.boss else ""
		card.tag.add_theme_color_override("font_color", GOLD)
	var tile_sz := 34.0 if unit.boss else 30.0
	var tile_gap := 38.0 if unit.boss else 33.0
	var count := mini(unit.weaknesses.size(), 3)
	var row_w := count * tile_gap - (tile_gap - tile_sz) if count > 0 else 0.0
	var right_start: float = float((card.plate as Control).size.x) - 10.0 - row_w
	for i in 3:
		var slot: Dictionary = card.slots[i]
		var has_w := i < count
		slot.box.visible = has_w
		if not has_w:
			slot.element = ""
			continue
		slot.box.position.x = right_start + i * tile_gap
		var elem := String(unit.weaknesses[i])
		slot.element = elem
		var known := unit.is_weakness_revealed(elem)
		slot.q_label.visible = not known
		slot.icon.visible = known
		if known:
			slot.icon.texture = ICONS[elem]
			slot.box.add_theme_stylebox_override("panel", _style(Color("16222ce8"), Color("d8b862"), 1))
		else:
			slot.box.add_theme_stylebox_override("panel", _style(Color("1a140ee8"), Color("8d733e"), 1))
	if card.counter_badge:
		card.counter_badge.visible = unit.counter_stance and unit.hp > 0 and not unit.broken()


func _update_commands() -> void:
	var unit := battle.active
	var skills := unit.commands()
	_header.text = unit.data.name
	_boost_label.text = "BP %d" % boost
	_retreat_btn.visible = not _retreat_pending
	_guide.text = "   ↑↓ 选择    ←→ 目标    Enter 确认"
	if _items_open or _retreat_pending:
		_update_submenu()
		return
	for i in skills.size():
		var skill: Dictionary = skills[i]
		var row := _actions[i]
		var selected := i == selection
		row.row.show()
		var enabled := i == Command.POTION or battle.can_use(i, GameManager.healing_items)
		var fill := Color("66502a") if selected else Color.TRANSPARENT
		row.row.add_theme_stylebox_override("panel", _style(fill, GOLD if selected else Color.TRANSPARENT))
		row.row.modulate.a = 1.0 if enabled or selected else 0.49
		row.icon.texture = BURST if i == Command.BURST else ICONS[skill.element]
		row.title.text = "物品" if i == Command.POTION else skill.name
		row.title.add_theme_font_size_override("font_size", 22 if i == Command.BURST else 25)
		row.cost.add_theme_color_override("font_color", (AQUA if i < 3 else GOLD) if enabled else PINK)
		match i:
			Command.BASIC: row.cost.text = "普攻 ×%d" % (1 + boost)
			Command.GUARD: row.cost.text = ""
			Command.BURST: row.cost.text = "爆发" if enabled else "%d%%" % unit.burst
			Command.POTION: row.cost.text = "›"
			_: row.cost.text = "%d SP" % skill.sp_cost
	if selection == Command.POTION:
		_aim.text = "随身物品"
		_description.text = "查看补给和剩余数量"
		return
	var choice: Dictionary = skills[selection]
	if choice.get("id") == "codex_insight":
		_description.text = "全队攻魔 +35%%（%d 回合）· 洞察 1 个未知弱点" % (3 + boost)
	else:
		_description.text = choice.desc
	match choice.target:
		"single_enemy", "single_ally", Rules.REVIVE_TARGET:
			var empty_hint := "无倒地队友" if choice.target == Rules.REVIVE_TARGET else "无可治疗的队友"
			_aim.text = "‹    %s    ›" % target.data.name if target else empty_hint
		"all_allies": _aim.text = "我方全体"
		"all_enemies": _aim.text = "敌方全体"
		_: _aim.text = "自身"
	if boost > 0:
		if selection in [Command.GUARD, Command.POTION]:
			_aim.text += "  ·  不消耗 BP"
		elif choice.element == "buff" and choice.get("id") != "codex_insight":
			_description.text = "全队物攻与魔攻提升 35%%，持续 %d 回合" % (3 + boost)
		elif selection != Command.BASIC and choice.element != "buff":
			_aim.text += "  ·  效果 +%d%%" % (boost * 50)


func _update_submenu() -> void:
	# Reuse the very same rows, fonts, hit areas and description space.
	for row in _actions:
		row.row.hide()
	if _retreat_pending:
		_header.text = "确认撤退？"
		_subrow(0, "继续战斗", "Esc", ICONS.guard, false)
		_subrow(1, "确认撤退", "Enter", null, true)
		_aim.text = "返回原地图"
		_description.text = "敌人仍在，本场不获得金币和经验。"
		_guide.text = "       Esc  继续战斗        Enter  确认撤退"
		return
	_header.text = "物品"
	_guide.text = "   ↑↓ 物品    ←→ 目标    Esc 返回"
	var medicine := battle.can_use(Command.POTION, GameManager.healing_items)
	var bread := GameManager.honey_bread > 0 and battle.can_use_honey_bread()
	_subrow(ItemRow.POTION, "[I]  林露急救药", "×%d" % GameManager.healing_items,
			ICONS.potion, _item_index == ItemRow.POTION, medicine)
	_subrow(ItemRow.BREAD, "[B]  森林蜂蜜面包", "×%d" % GameManager.honey_bread,
			ICONS.heal, _item_index == ItemRow.BREAD, bread)
	_subrow(ItemRow.BACK, "返回指令", "Esc", null, _item_index == ItemRow.BACK)
	match _item_index:
		ItemRow.POTION:
			_aim.text = "‹    %s    ›" % target.data.name if target else "林露急救药"
			_description.text = Rules.POTION.desc
			if GameManager.healing_items <= 0:
				_description.text = "可向守林长老领取，或开启荧光林道宝箱"
			elif target == null:
				_description.text = "没有可治疗的队友 · 急救药不能复活"
			elif _potion_armed:
				_guide.text = "   ←→ 目标    Enter 使用    Esc 返回"
		ItemRow.BREAD:
			_aim.text = "未倒地的队友"
			_description.text = Rules.HONEY_BREAD.desc
			if GameManager.honey_bread <= 0:
				_description.text = "可向森荫镇面包坊老板领取"
			elif not bread:
				_description.text = "未倒地队友的 HP 和 SP 已满"
		ItemRow.BACK:
			_aim.text = "返回指令"
			_description.text = "不消耗物品或行动机会"


func _subrow(index: int, title: String, cost: String, icon: Texture2D, selected: bool, enabled := true) -> void:
	var row := _actions[index]
	row.row.show()
	row.row.modulate.a = 1.0 if enabled or selected else 0.49
	var fill := Color("66502a") if selected else Color.TRANSPARENT
	row.row.add_theme_stylebox_override("panel", _style(fill, GOLD if selected else Color.TRANSPARENT))
	row.icon.texture = icon
	row.title.text = title
	row.cost.text = cost
	row.cost.add_theme_color_override("font_color", GOLD if enabled else PINK)


func _select_target() -> void:
	var skill: Dictionary = battle.active.commands()[selection]
	target = null
	if selection == Command.POTION and (not _items_open or _item_index != ItemRow.POTION):
		return
	var valid := battle.targets(skill)
	if skill.target == "single_enemy":
		if not valid.has(_enemy):
			_enemy = valid.front()
		target = _enemy
	elif skill.target in ["single_ally", Rules.REVIVE_TARGET] and not valid.is_empty():
		# Moving the pointer from the party panel back to the command crosses
		# other command rows. Keep the player's choice throughout this turn.
		if not valid.has(_recipient):
			_recipient = valid.reduce(func(a: Unit, b: Unit): return a if a.hp < b.hp else b)
		target = _recipient


func _hover(index: int) -> void:
	if choosing and not _retreat_pending and not _items_open and selection != index:
		var was_guard := selection == Command.GUARD
		selection = index
		_select_target()
		AudioManager.play_sfx(&"sfx_ui_move", -3.0)
		refresh()
		if (selection == Command.GUARD) != was_guard and not _next_track.is_empty() and _next_track[0].root.visible:
			var lead: Control = _next_track[0].root
			lead.scale = Vector2.ONE * 1.18
			lead.create_tween().set_ignore_time_scale(true).tween_property(lead, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)


func _target(unit: Unit) -> void:
	if not choosing or _retreat_pending or target == null or unit.hero != target.hero:
		return
	if not unit in battle.targets(battle.active.commands()[selection]):
		return
	target = unit
	if unit.hero:
		_recipient = unit
		if _items_open:
			_potion_armed = true
	else:
		_enemy = unit
	AudioManager.play_sfx(&"sfx_ui_move", -3.0)
	refresh()


func _cycle(step: int) -> void:
	if not target:
		return
	var valid := battle.targets(battle.active.commands()[selection])
	_target(valid[posmod(valid.find(target) + step, valid.size())])


func _boost(step: int) -> void:
	if not choosing or _retreat_pending or _items_open:
		return
	var amount := clampi(boost + step, 0, mini(3, battle.active.bp))
	if amount == boost:
		AudioManager.play_sfx(&"sfx_ui_cancel", -6.0)
		return
	boost = amount
	boost_changed.emit(boost)
	if step > 0:
		match boost:
			1: AudioManager.play_sfx(&"sfx_boost_lv1", -2.0)
			2: AudioManager.play_sfx(&"sfx_boost_lv2", -1.0)
			_: AudioManager.play_sfx(&"sfx_boost_lv3", 0.0)
		_set_boost_border(boost, true)
	else:
		AudioManager.play_sfx(&"sfx_ui_cancel", -4.5, 0.94)
		_set_boost_border(boost, false)
	refresh()


func _click_command(index: int) -> void:
	if _retreat_pending:
		_resolve_retreat(index == 1)
	elif _items_open and index == ItemRow.POTION and (_item_index != index or not _potion_armed):
		_open_items(ItemRow.POTION, true)
	else:
		_choose(index)


func _choose(index: int) -> void:
	if not choosing or GameManager.transitioning or _retreat_pending:
		return
	if _items_open:
		match index:
			ItemRow.BACK:
				_close_items()
				return
			ItemRow.BREAD:
				_use_honey_bread()
				return
			ItemRow.POTION:
				index = Command.POTION
			_: return
	elif index == Command.POTION:
		_open_items(ItemRow.POTION)
		return
	_hover(index)
	_select_target()
	var skill: Dictionary = battle.active.commands()[index]
	var needs_ally: bool = skill.target in ["single_ally", Rules.REVIVE_TARGET]
	if not battle.can_use(index, GameManager.healing_items) or (needs_ally and target == null):
		AudioManager.play_sfx(&"sfx_ui_cancel", -4.0)
		if index == Command.POTION:
			_description.text = "可向守林长老领取，或开启荧光林道宝箱" if GameManager.healing_items == 0 else "没有可治疗的队友 · 急救药不能复活"
		elif index == Command.BURST:
			_description.text = "没有倒地的队友可复活" if skill.target == Rules.REVIVE_TARGET and target == null else "爆发槽达到 100% 后可施放"
		else:
			_description.text = "SP 不足 · 普攻可恢复 SP"
		return
	choosing = false
	_set_boost_border(0, false)
	AudioManager.play_sfx(&"sfx_ui_confirm", -2.5)
	confirmed.emit()


func _open_items(index: int, arm_potion := false) -> void:
	if not choosing or GameManager.transitioning or _retreat_pending:
		return
	_items_open = true
	_item_index = index
	_potion_armed = arm_potion
	selection = Command.POTION
	_select_target()
	AudioManager.play_sfx(&"sfx_ui_move", -3.0)
	refresh()


func _close_items() -> void:
	_items_open = false
	_select_target()
	AudioManager.play_sfx(&"sfx_ui_cancel", -4.0)
	refresh()


func _move_selection(step: int) -> void:
	if _items_open:
		_open_items(posmod(_item_index + step, ItemRow.size()))
	else:
		_hover(posmod(selection + step, _actions.size()))


func _ask_retreat() -> void:
	if choosing and not GameManager.transitioning and not _retreat_pending:
		_retreat_pending = true
		AudioManager.play_sfx(&"sfx_ui_move", -3.0)
		refresh()


func _resolve_retreat(leave: bool) -> void:
	if not choosing or GameManager.transitioning or not _retreat_pending:
		return
	if leave:
		# This is not a turn, defeat or victory. Normal return restores the
		# saved party position and leaves patrols alive with contact grace.
		AudioManager.play_sfx(&"sfx_ui_confirm", -2.5)
		GameManager.return_to_exploration()
	else:
		_retreat_pending = false
		AudioManager.play_sfx(&"sfx_ui_cancel", -4.0)
		refresh()


func _use_honey_bread() -> void:
	if not choosing or GameManager.transitioning:
		return
	if GameManager.honey_bread <= 0 or not battle.can_use_honey_bread():
		_open_items(ItemRow.BREAD)
		AudioManager.play_sfx(&"sfx_ui_cancel", -4.0)
		return
	used_honey_bread = true
	choosing = false
	_set_boost_border(0, false)
	AudioManager.play_sfx(&"sfx_ui_confirm", -2.5)
	confirmed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.transitioning or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
		return
	var key: Key = event.keycode if event.keycode else event.physical_keycode
	if _result:
		match key:
			KEY_LEFT, KEY_A:
				_highlight_result(posmod(_result_index - 1, _result_buttons.size()))
				AudioManager.play_sfx(&"sfx_ui_move", -3.0)
			KEY_RIGHT, KEY_D:
				_highlight_result((_result_index + 1) % _result_buttons.size())
				AudioManager.play_sfx(&"sfx_ui_move", -3.0)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				AudioManager.play_sfx(&"sfx_ui_confirm", -2.5)
				_result_buttons[_result_index].pressed.emit()
			_: return
	elif _retreat_pending:
		match key:
			KEY_ESCAPE: _resolve_retreat(false)
			KEY_ENTER, KEY_KP_ENTER: _resolve_retreat(true)
			_: pass
	elif choosing:
		match key:
			KEY_W, KEY_UP: _move_selection(-1)
			KEY_S, KEY_DOWN: _move_selection(1)
			KEY_A, KEY_LEFT: _cycle(-1)
			KEY_D, KEY_RIGHT, KEY_TAB: _cycle(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _choose(_item_index if _items_open else selection)
			KEY_Q: _boost(-1)
			KEY_E: _boost(1)
			KEY_I: _open_items(ItemRow.POTION, true)
			KEY_R: _ask_retreat()
			KEY_B: _use_honey_bread()
			KEY_ESCAPE:
				if _items_open:
					_close_items()
				else:
					if boost:
						_boost(-boost)
					_hover(Command.BASIC)
			_: return
	else:
		return
	get_viewport().set_input_as_handled()


func finish(won: bool) -> void:
	for child: Control in ui.get_children():
		child.hide()
	_result = _frame(ui, "Results", Rect2(-785, -275, 790, 550) if won else Rect2(-785, -222, 790, 444))
	_result.anchor_left = 0.5
	_result.anchor_right = 0.5
	_result.anchor_top = 0.5
	_result.anchor_bottom = 0.5
	_label(_result, "战斗胜利" if won else "队伍倒下了", Rect2(0, 40, 790, 84), 58, GOLD if won else PINK, HORIZONTAL_ALIGNMENT_CENTER)
	_icon(_result, preload("res://assets/ui/ui_title_ornament.png"), Rect2(155, 119, 480, 62))
	_label(_result, %EncounterLabel.text, Rect2(25, 174, 740, 46), 28, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	var summary := "%d 回合    ·    破防 %d 次    ·    总伤害 %d" % [battle.round_no, battle.breaks, battle.total_damage]
	_label(_result, summary, Rect2(25, 224, 740, 40), 23, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var actions: Array[Dictionary] = []
	if won:
		var payout := battle.demo_rewards()
		var gold := _reward_tile("Gold", "金币", payout.x, Rect2(91, 283, 290, 89), GOLD)
		var xp := _reward_tile("Experience", "EXP 经验", payout.y, Rect2(409, 283, 290, 89), AQUA)
		_label(_result, "本次战斗的演示奖励，不计入存档", Rect2(90, 378, 610, 29), 20, DIM, HORIZONTAL_ALIGNMENT_CENTER)
		actions.append({"id": "Return", "title": "继续探索", "call": GameManager.return_to_exploration})
		if GameManager.current_location == &"training":
			actions.append({"id": "NextOpponent", "title": "下一组演练", "call": GameManager.cycle_opponent})
		for i in [0, 1]:
			var tile: Panel = [gold, xp][i]
			var stagger := tile.create_tween().set_parallel()
			stagger.tween_property(tile, "position:y", 283.0, 0.27).from(293.0).set_delay(i * 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			stagger.tween_property(tile, "modulate:a", 1.0, 0.28).from(0.0).set_delay(i * 0.10)
	else:
		actions.append({"id": "Retry", "title": "再战一次", "call": GameManager.replay_battle})
		actions.append({"id": "Return", "title": "返回探索", "call": GameManager.return_to_exploration})
	for i in actions.size():
		var action := actions[i]
		var x := 252 if actions.size() == 1 else 91 + i * 318
		var button := _button(_result, action.title, Rect2(x, 437 if won else 322, 290, 64))
		button.name = action.id
		button.pressed.connect(action.call)
		button.mouse_entered.connect(_highlight_result.bind(i))
		_result_buttons.append(button)
	_highlight_result(0)
	_result.create_tween().tween_property(_result, "modulate:a", 1.0, 0.28).from(0.0)


func _reward_tile(id: String, caption: String, amount: int, bounds: Rect2, tint: Color) -> Panel:
	var tile := _box(_result, bounds, Color("182426"), LINE)
	tile.name = id
	_label(tile, caption, Rect2(16, 8, 258, 28), 21, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var value := _label(tile, "+%d" % amount, Rect2(16, 29, 258, 53), 40, tint, HORIZONTAL_ALIGNMENT_CENTER)
	value.name = "Amount"
	return tile


func _highlight_result(index: int) -> void:
	_result_index = index
	for i in _result_buttons.size():
		_skin(_result_buttons[i], i == index)


func _place(parent: Node, control: Control, bounds: Rect2) -> void:
	control.position = bounds.position
	control.size = bounds.size
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(control)


func _frame(parent: Control, id: String, bounds: Rect2) -> NinePatchRect:
	var panel := NinePatchRect.new()
	panel.name = id
	panel.texture = FRAME
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		panel.set_patch_margin(side, 32)
	_place(parent, panel, bounds)
	return panel


func _style(fill: Color, line := Color.TRANSPARENT, thickness := 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = line
	style.set_border_width_all(thickness)
	return style


func _box(parent: Control, bounds: Rect2, fill: Color, line := Color.TRANSPARENT) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _style(fill, line))
	_place(parent, panel, bounds)
	return panel


func _bar(parent: Control, bounds: Rect2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.01
	bar.add_theme_stylebox_override("background", _style(Color("081015")))
	bar.add_theme_stylebox_override("fill", _style(color, color.lightened(0.18), 1))
	_place(parent, bar, bounds)
	return bar


func _icon(parent: Control, texture: Texture2D, bounds: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.pivot_offset = bounds.size * 0.5
	_place(parent, image, bounds)
	return image


func _label(parent: Control, text: String, bounds: Rect2, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	_place(parent, label, bounds)
	return label


func _button(parent: Control, text: String, bounds: Rect2) -> Button:
	var button := Button.new()
	button.text = text
	_place(parent, button, bounds)
	_skin(button)
	return button


func _skin(button: Button, selected := false) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var regular := _style(INK, LINE)
	var lit := _style(Color("ebc476"), GOLD)
	button.add_theme_stylebox_override("normal", lit if selected else regular)
	button.add_theme_stylebox_override("hover", lit)
	button.add_theme_stylebox_override("pressed", _style(LINE, GOLD))
	button.add_theme_color_override("font_color", INK if selected else CREAM)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)


func _click_area(control: Control, click: Callable, hover := Callable()) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			click.call()
		if event is InputEventMouseMotion and hover.is_valid():
			hover.call()
	)
