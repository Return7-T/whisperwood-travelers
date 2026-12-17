extends Node
## Proximity, prompts and modal actions shared by town, cutaway tavern and field.

const DIALOGUES := preload("res://data/dialogues.json")
const TOAST := preload("res://resources/frames/return7_tavern_toast.tres")
const PANEL_TEX := preload("res://assets/ui/ui_panel_frame.png")
const ORNAMENT_TEX := preload("res://assets/ui/ui_title_ornament.png")
const GOLD := Color("ffda89")
const GIFT_GOLD := Color("ffe88c")

var points: Dictionary[StringName, Dictionary] = {}
var panel := NinePatchRect.new()
var reward_card := NinePatchRect.new()
var prompt := Label.new()
var dialogue_text := Label.new()
var reward_title := Label.new()
var reward_item := Label.new()
var reward_detail := Label.new()
var _speaker := Label.new()
var _advance := Label.new()
var _portrait := TextureRect.new()
var _reward_icon := TextureRect.new()
var _reward_sub_icon := TextureRect.new()
var _reward_close := Label.new()
var _bubble_normal := StyleBoxFlat.new()
var _bubble_gift := StyleBoxFlat.new()
var _font := SystemFont.new()
var _lines: Array = []
var _line := 0
var _active_npc: AnimatedSprite3D = null
var _active_npc_id: StringName = &""
var _talk_loops_left := 0
var _ambient_loops: Dictionary[AnimatedSprite3D, int] = {}
var _smith_actor: AnimatedSprite3D = null
var _smith_foot := Vector3.ZERO
var _smith_idle_timer := 9.0
var _reward_tween: Tween
var _elapsed := 0.0
var _prompt_gift_style := false
@onready var _party: PartyController = $"../Party"


func _ready() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	if OS.has_feature("web"):
		_font.fallbacks = [preload("res://assets/fonts/WhisperwoodSC.ttf")]
	_font.font_names = PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC"])
	_font.font_weight = 500

	_bubble_normal.bg_color = Color("151916f0")
	_bubble_normal.border_color = Color("c29551")
	_bubble_normal.set_border_width_all(2)
	_bubble_normal.set_corner_radius_all(8)
	_bubble_normal.content_margin_left = 14
	_bubble_normal.content_margin_right = 14
	_bubble_normal.content_margin_top = 4
	_bubble_normal.content_margin_bottom = 5

	_bubble_gift.bg_color = Color("261c0df4")
	_bubble_gift.border_color = Color("f6c85e")
	_bubble_gift.set_border_width_all(2)
	_bubble_gift.set_corner_radius_all(8)
	_bubble_gift.content_margin_left = 15
	_bubble_gift.content_margin_right = 15
	_bubble_gift.content_margin_top = 5
	_bubble_gift.content_margin_bottom = 6

	ui.add_child(prompt)
	_style(prompt, 25, GOLD)
	prompt.add_theme_stylebox_override("normal", _bubble_normal)
	prompt.hide()

	ui.add_child(panel)
	panel.name = "DialoguePanel"
	panel.texture = PANEL_TEX
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		panel.set_patch_margin(side, 32)
	panel.size = Vector2(1152, 238)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE)
	panel.position.y -= 56
	panel.hide()
	panel.add_child(_portrait)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.position = Vector2(34, 51)
	_portrait.size = Vector2(128, 128)
	panel.add_child(_speaker)
	_style(_speaker, 29, GOLD)
	_speaker.position = Vector2(185, 31)
	panel.add_child(dialogue_text)
	_style(dialogue_text, 30, Color("fff5dd"))
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.position = Vector2(185, 84)
	dialogue_text.size = Vector2(905, 100)
	panel.add_child(_advance)
	_style(_advance, 23, GOLD)
	_advance.position = Vector2(910, 178)
	_advance.size.x = 180
	_advance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_build_reward_card(ui)


func _build_reward_card(ui: CanvasLayer) -> void:
	ui.add_child(reward_card)
	reward_card.name = "RewardCard"
	reward_card.texture = PANEL_TEX
	reward_card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		reward_card.set_patch_margin(side, 32)
	reward_card.size = Vector2(880, 294)
	reward_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE)
	reward_card.position.y -= 56
	reward_card.pivot_offset = reward_card.size * 0.5
	reward_card.hide()

	var ornament := TextureRect.new()
	ornament.texture = ORNAMENT_TEX
	ornament.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ornament.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ornament.position = Vector2(260, 56)
	ornament.size = Vector2(360, 26)
	ornament.modulate = Color(1.0, 0.92, 0.72, 0.78)
	reward_card.add_child(ornament)

	reward_card.add_child(reward_title)
	_style(reward_title, 24, GIFT_GOLD)
	reward_title.position = Vector2(40, 20)
	reward_title.size = Vector2(800, 34)
	reward_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var slot := Panel.new()
	var slot_style := StyleBoxFlat.new()
	slot_style.bg_color = Color("0d1417eb")
	slot_style.border_color = Color("dfb25a")
	slot_style.set_border_width_all(2)
	slot_style.set_corner_radius_all(6)
	slot.add_theme_stylebox_override("panel", slot_style)
	slot.position = Vector2(46, 98)
	slot.size = Vector2(118, 118)
	reward_card.add_child(slot)

	slot.add_child(_reward_icon)
	_reward_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_reward_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_reward_icon.position = Vector2(11, 11)
	_reward_icon.size = Vector2(96, 96)

	slot.add_child(_reward_sub_icon)
	_reward_sub_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_reward_sub_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_reward_sub_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_reward_sub_icon.position = Vector2(72, 72)
	_reward_sub_icon.size = Vector2(42, 42)
	_reward_sub_icon.hide()

	reward_card.add_child(reward_item)
	_style(reward_item, 32, Color("fff7dc"))
	reward_item.position = Vector2(188, 96)
	reward_item.size = Vector2(648, 44)

	reward_card.add_child(reward_detail)
	_style(reward_detail, 23, Color("d8ebdf"))
	reward_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_detail.position = Vector2(188, 146)
	reward_detail.size = Vector2(648, 86)

	reward_card.add_child(_reward_close)
	_style(_reward_close, 22, GOLD)
	_reward_close.position = Vector2(564, 234)
	_reward_close.size = Vector2(268, 34)
	_reward_close.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_reward_close.text = "[E]  收下  ✦"


func _style(label: Label, size: int, color: Color) -> void:
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)


func point(id: StringName, foot: Vector3, hint: String, radius: float,
		on_activate := Callable(), condition := Callable()) -> void:
	points[id] = {"position": foot, "hint": hint, "radius": radius}
	if on_activate.is_valid():
		points[id].on_activate = on_activate
	if condition.is_valid():
		points[id].condition = condition


func show_notice(title: String, lines: Array, icon: Texture2D = null,
		play_confirm := true) -> void:
	if lines.is_empty():
		return
	prompt.hide()
	_active_npc = null
	_active_npc_id = &""
	_lines = lines
	_line = 0
	_party.movement_enabled = false
	_speaker.text = title
	_portrait.texture = icon
	panel.show()
	_show_line(play_confirm)


func show_reward_card(gift: Dictionary, play_jingle := true) -> void:
	if gift.is_empty():
		return
	prompt.hide()
	panel.hide()
	_party.movement_enabled = false
	reward_title.text = "✦  %s  ✦" % String(gift.get("title", "获得赠礼"))
	reward_item.text = String(gift.get("item", ""))
	reward_detail.text = String(gift.get("detail", ""))
	var icon_path: String = String(gift.get("icon", ""))
	_reward_icon.texture = load(icon_path) if not icon_path.is_empty() else null
	var sub_path: String = String(gift.get("sub_icon", ""))
	if not sub_path.is_empty():
		_reward_sub_icon.texture = load(sub_path)
		_reward_sub_icon.show()
	else:
		_reward_sub_icon.texture = null
		_reward_sub_icon.hide()
	_reward_close.text = "[E]  收下  ✦" if play_jingle else "[E]  聆听  ♪"
	reward_card.show()
	if _reward_tween and _reward_tween.is_valid():
		_reward_tween.kill()
	reward_card.scale = Vector2(0.92, 0.92)
	reward_card.modulate.a = 0.0
	_reward_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_reward_tween.tween_property(reward_card, "scale", Vector2.ONE, 0.22)
	_reward_tween.tween_property(reward_card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD)
	if play_jingle:
		AudioManager.play_sfx(&"sfx_gift_jingle", -2.0)
	else:
		AudioManager.play_sfx(&"sfx_heal_chime", -7.0, 1.06)


func npc(id: StringName, foot: Vector3, radius := 1.85,
		condition := Callable()) -> AnimatedSprite3D:
	for entry in DIALOGUES.data.town_npcs + DIALOGUES.data.tavern_npcs:
		if entry.id != id:
			continue
		var actor := AnimatedSprite3D.new()
		actor.name = id
		actor.sprite_frames = load(entry.frames)
		actor.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		get_parent().paper(actor, foot, 64, PartyController.PIXEL_SIZE)
		get_parent().obstacle(Vector2(foot.x, foot.z), Vector2(0.52, 0.35))
		PartyController.foot_shadow(actor)
		# Default to calm, natural standing pose (Frame 0) rather than mechanical looping.
		actor.animation = &"idle_loop"
		actor.frame = 0
		actor.frame_progress = 0.0
		actor.stop()
		actor.animation_looped.connect(_on_npc_looped.bind(actor))
		point(id, foot, "", radius, Callable(), condition)
		points[id].dialogue = entry
		points[id].actor = actor
		points[id].has_gift = bool(entry.get("has_gift", false))
		points[id].portrait = actor.sprite_frames.get_frame_texture(&"idle_loop", 0)
		if id == &"npc_blacksmith":
			_smith_actor = actor
			_smith_foot = foot
		return actor
	push_error("Unknown NPC in dialogues.json: %s" % id)
	return null


func _has_unclaimed_gift(id: StringName) -> bool:
	return points.has(id) and bool(points[id].get("has_gift", false)) \
		and not GameManager.has_npc_gift_claimed(id)


func _stop_npc(actor: AnimatedSprite3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	actor.stop()
	actor.animation = &"idle_loop"
	actor.frame = 0
	actor.frame_progress = 0.0


func _start_npc_talk_anim(actor: AnimatedSprite3D, loops := 2) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	_ambient_loops.erase(actor)
	_talk_loops_left = loops
	actor.animation = &"idle_loop"
	actor.frame = 0
	actor.frame_progress = 0.0
	actor.play(&"idle_loop")


func _on_npc_looped(actor: AnimatedSprite3D) -> void:
	if actor == _active_npc:
		_talk_loops_left -= 1
		if _talk_loops_left <= 0:
			_stop_npc(actor)
	elif _ambient_loops.has(actor):
		_ambient_loops[actor] -= 1
		if _ambient_loops[actor] <= 0:
			_ambient_loops.erase(actor)
			_stop_npc(actor)


func _nearest() -> StringName:
	var nearest: StringName
	var best := INF
	for id in points:
		var data := points[id]
		if data.has("condition") and not data.condition.call():
			continue
		var distance := _party.global_position.distance_to(data.position)
		if distance <= data.radius and distance < best:
			best = distance
			nearest = id
	return nearest


func _process(delta: float) -> void:
	_elapsed += delta
	_update_blacksmith_ambient(delta)
	var modal := panel.visible or reward_card.visible
	var id := _nearest() if not modal and _party.movement_enabled and not GameManager.transitioning else &""
	prompt.visible = id != &""
	if not prompt.visible:
		return
	var data := points[id]
	var is_gift := data.has("dialogue") and _has_unclaimed_gift(id)
	var caption: String
	if data.has("dialogue"):
		caption = "[E] ✦ 交谈" if is_gift else "[E] ···"
	else:
		caption = "[E]" if data.hint.is_empty() else "[E] " + data.hint
	if is_gift != _prompt_gift_style:
		_prompt_gift_style = is_gift
		prompt.add_theme_stylebox_override("normal", _bubble_gift if is_gift else _bubble_normal)
		prompt.add_theme_color_override("font_color", GIFT_GOLD if is_gift else GOLD)
	if caption != prompt.text:
		prompt.text = caption
		prompt.reset_size()
	var head: Vector3 = data.position + Vector3.UP * (1.8 if data.has("dialogue") else 2.5)
	var screen := get_viewport().get_camera_3d().unproject_position(head)
	var bob := -3.0 * absf(sin(_elapsed * 3.4)) if is_gift else 0.0
	prompt.position = (screen - prompt.size * Vector2(0.5, 1.0) + Vector2(0.0, bob)).round()


func _update_blacksmith_ambient(delta: float) -> void:
	if _smith_actor == null or not is_instance_valid(_smith_actor) or _smith_actor == _active_npc:
		return
	var dist := _party.global_position.distance_to(_smith_foot)
	# Stand calmly at Frame 0 whenever the party approaches or talks; occasional lone hammer beat from afar.
	if dist <= 4.8 or panel.visible or reward_card.visible:
		if _ambient_loops.has(_smith_actor) or _smith_actor.is_playing():
			_ambient_loops.erase(_smith_actor)
			_stop_npc(_smith_actor)
		return
	_smith_idle_timer -= delta
	if _smith_idle_timer <= 0.0:
		_smith_idle_timer = 11.5
		_ambient_loops[_smith_actor] = 1
		_smith_actor.animation = &"idle_loop"
		_smith_actor.frame = 0
		_smith_actor.play(&"idle_loop")


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.transitioning:
		return
	if reward_card.visible:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_reward()
			get_viewport().set_input_as_handled()
		return
	if panel.visible and event.is_action_pressed("ui_cancel"):
		_close()
	elif event.is_action_pressed("interact"):
		if panel.visible:
			_line += 1
			if _line >= _lines.size():
				_finish_dialogue()
			else:
				if _active_npc != null and not _active_npc.is_playing():
					_start_npc_talk_anim(_active_npc, 1)
				_show_line(true)
		elif _party.movement_enabled:
			_activate(_nearest())
	else:
		return
	get_viewport().set_input_as_handled()


func _activate(id: StringName) -> void:
	if id == &"":
		return
	prompt.hide()
	if points.has(id) and points[id].has("on_activate"):
		points[id].on_activate.call()
		return
	match id:
		&"toast":
			_toast()
		&"town", &"tavern":
			AudioManager.play_sfx(&"sfx_door_open")
			GameManager.travel_to(id, 0, &"tavern_door")
		&"town_from_field":
			GameManager.travel_to(&"town", 0, &"field_gate")
		&"field", &"boss":
			GameManager.travel_to(id)
		_:
			var entry: Dictionary = points[id].dialogue
			var claimed := GameManager.has_npc_gift_claimed(id)
			var after: Array = entry.get("after_lines", [])
			var use_after := claimed and not after.is_empty()
			_lines = after if use_after else entry.lines
			_line = 0
			_active_npc_id = id
			_active_npc = points[id].get("actor", null)
			_start_npc_talk_anim(_active_npc, 2)
			_party.movement_enabled = false
			_speaker.text = entry.name
			_portrait.texture = points[id].portrait
			panel.show()
			_show_line(true)


func _finish_dialogue() -> void:
	var npc_id := _active_npc_id
	if npc_id != &"" and _has_unclaimed_gift(npc_id):
		var gift := GameManager.claim_npc_gift(npc_id)
		if not gift.is_empty():
			if _active_npc != null and not _active_npc.is_playing():
				_start_npc_talk_anim(_active_npc, 1)
			show_reward_card(gift, true)
			return
	if npc_id == &"npc_bard" and GameManager.has_npc_gift_claimed(&"npc_bard"):
		var tune := GameManager.cycle_bard_tune()
		show_reward_card({
			"title": "吟游曲调切换",
			"item": "♪ %s" % tune.title,
			"icon": "res://assets/ui/icon_burst.png",
			"detail": "%s\n（再次与艾尔交谈可继续切换背景旋律）" % tune.verse,
		}, false)
		return
	_close()


func _show_line(play_sound := true) -> void:
	dialogue_text.text = _lines[_line]
	_advance.text = "[E]  继续  ▸" if _line + 1 < _lines.size() else "[E]  结束"
	if play_sound:
		AudioManager.play_sfx(&"sfx_ui_confirm", -7)


func _close() -> void:
	panel.hide()
	_stop_npc(_active_npc)
	_active_npc = null
	_active_npc_id = &""
	_party.movement_enabled = true
	AudioManager.play_sfx(&"sfx_ui_cancel", -7)


func _close_reward() -> void:
	if _reward_tween and _reward_tween.is_valid():
		_reward_tween.kill()
	reward_card.hide()
	_stop_npc(_active_npc)
	_active_npc = null
	_active_npc_id = &""
	_party.movement_enabled = true
	AudioManager.play_sfx(&"sfx_ui_confirm", -8)


func _toast() -> void:
	var leader := _party.members[0]
	var exploration := leader.sprite_frames
	var idle := PartyController.to_idle_animation(leader.animation)
	_party.movement_enabled = false
	AudioManager.play_sfx(&"sfx_heal_chime", -6)
	leader.sprite_frames = TOAST
	leader.play(&"tavern_toast")
	# The supplied clip loops at five fps. Show three full rounds.
	for i in 3:
		await leader.animation_looped
	leader.sprite_frames = exploration
	leader.play(idle)
	_party.movement_enabled = true
