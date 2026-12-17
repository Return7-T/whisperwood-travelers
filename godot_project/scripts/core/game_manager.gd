extends Node
## Scene changes, encounter selection and exploration state for this play session.

signal travel_finished(location: StringName)

const LOCATIONS := {
	&"town": "res://scenes/Town.tscn",
	&"field": "res://scenes/Field.tscn",
	&"boss": "res://scenes/Battle.tscn",
	&"wild": "res://scenes/Battle.tscn",
	&"training": "res://scenes/Battle.tscn",
	&"tavern": "res://scenes/Town.tscn",
	&"snow_trail": "res://scenes/SnowTrail.tscn",
	&"snow_town": "res://scenes/SnowTown.tscn",
	&"snow_chapel": "res://scenes/SnowChapel.tscn",
	&"snow_boss": "res://scenes/SnowBoss.tscn",
	&"snow_wild": "res://scenes/SnowBoss.tscn",
}
const MUSIC := {
	&"town": &"bgm_town_forest",
	&"field": &"bgm_field_glowwood",
	&"boss": &"bgm_boss_dragon",
	&"wild": &"bgm_field_glowwood",
	&"training": &"bgm_field_glowwood",
	&"tavern": &"bgm_tavern_cozy",
	&"snow_trail": &"bgm_snow_trail",
	&"snow_town": &"bgm_snow_whitehearth",
	&"snow_chapel": &"bgm_snow_whitecandle",
	&"snow_boss": &"bgm_snow_frostmane",
	&"snow_wild": &"bgm_snow_wild",
}
const AMBIENCE := {&"town": &"sfx_waterwheel_ambience", &"tavern": &"sfx_fire_crackle"}
const HOTKEYS := {
	KEY_1: &"town", KEY_2: &"field", KEY_3: &"boss", KEY_5: &"tavern",
}
# Snow uses its own encounter data. Do not index into the forest bestiary for it.
const FORMATION_STAGES := [&"wild", &"training"]
const SnowEncounters := preload("res://scripts/exploration/snow_trail_encounters.gd")
const PATROL_STAGE_FOR := {&"field": &"wild", &"snow_trail": &"snow_wild"}
const PATROL_BATTLES := [&"wild", &"snow_wild"]
const BARD_TUNES: Array[Dictionary] = [
	{
		"bgm": &"bgm_tavern_cozy",
		"title": "壁炉暖谣 · 鲁特琴变奏",
		"verse": "「翠叶摇风炉火暖，四位旅人赴古林；\n听罢暖谣启新程，长夜不寒剑光清。」",
	},
	{
		"bgm": &"bgm_field_glowwood",
		"title": "荧光林道 · 萤火夜曲",
		"verse": "「双瀑悬桥萤火明，苔石古塔守幽径；\n若见鹿神扬角鸣，星火电刃破灵屏。」",
	},
	{
		"bgm": &"bgm_town_forest",
		"title": "森荫镇 · 晨光原曲",
		"verse": "「水车轻转荷塘碧，面包麦香满石街；\n归来仍是森荫客，举杯同叙旧山河。」",
	},
]

var party: Array[Dictionary] = []
var bestiary: Dictionary = preload("res://data/monsters.json").data
var current_location: StringName
var entry_point: StringName
var encounter_index := 0
var field_chest_opened := false
var healing_items := 0
var honey_bread := 0
var boss_intel_revealed := false
var boss_revealed_weaknesses: Array[String] = []
var blessing_start_bp := false
var blessing_sharpened := false
var bard_ballad_claimed := false
var bard_song_index := 0
var npc_gifts_claimed: Dictionary[StringName, bool] = {}
var transitioning := false
var exploration_origin: StringName = &"field"
var _formation_snapshot: Dictionary
# A battle temporarily detaches the field scene; it does not end that visit.
var _defeated_field_patrols: Dictionary[StringName, bool] = {}
var _active_field_patrol: StringName = &""

# Keep generated materials alive when their last mesh leaves the tree, so
# the Compatibility renderer can reuse its compiled WebGL shader variants.
# Only the fixed startup previews and first town contribute to this cache.
var _web_materials: Dictionary[Material, bool] = {}

var _overlay := preload("res://scenes/TravelOverlay.tscn").instantiate()
var _slash := ShaderMaterial.new()
var _hints_fade: Tween
@onready var _hints: Control = _overlay.get_node("Hints")
@onready var _curtain: ColorRect = _overlay.get_node("Curtain")


func retain_web_materials(stage: Node) -> void:
	for node: GeometryInstance3D in stage.find_children("*", "GeometryInstance3D", true, false):
		_keep_material(node.material_override)
		if node is MeshInstance3D and node.mesh:
			for i in node.mesh.get_surface_count():
				_keep_material(node.get_active_material(i))
		elif node is MultiMeshInstance3D and node.multimesh:
			_keep_mesh_materials(node.multimesh.mesh)
		elif node is GPUParticles3D:
			_keep_material(node.process_material)
			for i in node.draw_passes:
				_keep_mesh_materials(node.get_draw_pass_mesh(i))


func _keep_mesh_materials(mesh: Mesh) -> void:
	if mesh:
		for i in mesh.get_surface_count():
			_keep_material(mesh.surface_get_material(i))


func _keep_material(material: Material) -> void:
	if material:
		_web_materials[material] = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	party.assign(preload("res://data/party.json").data.party)
	_slash.shader = preload("res://shaders/battle_slash_transition.gdshader")
	add_child(_overlay)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
		return
	var key: Key = event.keycode if event.keycode else event.physical_keycode
	if key == KEY_H:
		if _hints_fade:
			_hints_fade.kill()
		_hints.visible = not _hints.visible
		_hints.modulate.a = 1.0
	elif key == KEY_4 or (key == KEY_F9 and _is_battle(current_location)):
		cycle_opponent()
	elif key == KEY_5:
		_goto_tavern_hotkey()
	elif HOTKEYS.has(key):
		travel_to(HOTKEYS[key])
	else:
		return
	get_viewport().set_input_as_handled()


func _goto_tavern_hotkey() -> void:
	if transitioning:
		return
	var scene := get_tree().current_scene
	# Already in Whisperwood Town: seamlessly warp into the in-world cutaway tavern with no fade!
	if scene != null and scene.has_method(&"teleport_to_tavern_inside"):
		scene.teleport_to_tavern_inside(false)
		return
	# From any other scene (Field / Battle): switch to Town and land inside the cutaway tavern.
	travel_to(&"tavern", 0, &"tavern_inside")


func _is_battle(location: StringName) -> bool:
	return location in [&"boss", &"snow_boss", &"snow_wild"] or location in FORMATION_STAGES


## The button, 4 and F9 share the same sequence. Skip the current wild lineup.
func cycle_opponent() -> void:
	travel_to(&"training", encounter_index + 1 if current_location in FORMATION_STAGES else 0)


func replay_battle() -> void:
	if _is_battle(current_location):
		travel_to(current_location, encounter_index, entry_point, true, _active_field_patrol)


func begin_field_patrol_encounter(patrol_id: StringName, formation: int) -> void:
	var destination: StringName = PATROL_STAGE_FOR.get(current_location, &"")
	if destination != &"" and not patrol_id.is_empty() and not is_field_patrol_defeated(patrol_id):
		travel_to(destination, formation, patrol_id, false, patrol_id)


func is_field_patrol_defeated(patrol_id: StringName) -> bool:
	return _defeated_field_patrols.has(patrol_id)


## Called only from the battle director's victory path, never on retreat or loss.
func record_field_patrol_win() -> void:
	if current_location in PATROL_BATTLES and not _active_field_patrol.is_empty():
		_defeated_field_patrols[_active_field_patrol] = true


func return_to_exploration() -> void:
	travel_to(exploration_origin, 0, &"after_battle")


func has_npc_gift_claimed(npc_id: StringName) -> bool:
	return npc_gifts_claimed.get(npc_id, false)


func claim_npc_gift(npc_id: StringName) -> Dictionary:
	if has_npc_gift_claimed(npc_id):
		return {}
	npc_gifts_claimed[npc_id] = true
	match npc_id:
		&"npc_baker":
			honey_bread += 2
			return {
				"title": "面包坊赠礼",
				"item": "森林蜂蜜面包 ×2",
				"icon": "res://assets/props/prop_bakery_display.png",
				"detail": "刚出炉的暖香干粮（当前持有：%d 个）\n战斗中按 [B] 或点击补给，可为未倒地的队友回复 180 HP 与 15 SP！" % honey_bread,
			}
		&"npc_old_sage":
			healing_items += 2
			boss_intel_revealed = true
			if not boss_revealed_weaknesses.has("slash"):
				boss_revealed_weaknesses.append("slash")
			return {
				"title": "守林长老馈赠与古树情报",
				"item": "林露急救药 ×2  +  鹿神弱点情报",
				"icon": "res://assets/ui/icon_potion.png",
				"sub_icon": "res://assets/ui/icon_elem_slash.png",
				"detail": "当前持有急救药：%d 瓶 · 已提前探明「苍林鹿神」初始隐藏弱点：【斩击】！" % healing_items,
			}
		&"npc_flower_girl":
			blessing_start_bp = true
			return {
				"title": "采花少女的祝福",
				"item": "萤火花环护符",
				"icon": "res://assets/ui/icon_bp_gem.png",
				"detail": "莉莉亲手编织的萤火花环已佩戴！\n下场战斗开场时，全队 4 人初始 BP 额外 +1！",
			}
		&"npc_blacksmith":
			blessing_sharpened = true
			return {
				"title": "格雷工坊免费锻磨",
				"item": "极光双刃 · 锋芒加持",
				"icon": "res://assets/ui/icon_elem_slash.png",
				"detail": "铁匠大叔为 7 号重新淬火开刃！\n下场战斗中，7 号的攻击力全程提升 15%！",
			}
		&"npc_bard":
			bard_ballad_claimed = true
			var tune := cycle_bard_tune()
			return {
				"title": "吟游诗人的旅途诗篇",
				"item": "♪ %s" % tune.title,
				"icon": "res://assets/ui/icon_burst.png",
				"detail": "%s\n（背景曲调已切换 · 再次交谈可继续点歌换曲）" % tune.verse,
			}
	return {}


func cycle_bard_tune() -> Dictionary:
	var tune: Dictionary = BARD_TUNES[posmod(bard_song_index, BARD_TUNES.size())]
	bard_song_index = (bard_song_index + 1) % BARD_TUNES.size()
	AudioManager.play_bgm(tune.bgm, 0.65)
	return tune


## Destination and encounter are available to the incoming scene in _ready().
func travel_to(destination: StringName, formation: int = 0, entry: StringName = &"",
		replay := false, field_patrol_id: StringName = &"") -> void:
	if transitioning or not LOCATIONS.has(destination):
		return
	if destination == &"tavern" and entry == &"":
		entry = &"tavern_inside"
	var index := posmod(formation, bestiary.encounters.size()) if destination in FORMATION_STAGES else 0
	if destination == &"snow_wild":
		index = formation if formation >= 0 and formation < SnowEncounters.FILES.size() else 0
	if current_location == destination and encounter_index == index and not replay:
		return
	var scene := load(LOCATIONS[destination]) as PackedScene
	if scene == null:
		push_error("Could not load scene for %s" % destination)
		return

	transitioning = true
	var first_entry := current_location == &""
	var battle := _is_battle(destination)
	# Cycling formations or retrying keeps the original exploration destination.
	if battle and not first_entry and not _is_battle(current_location):
		exploration_origin = current_location
		_formation_snapshot = get_tree().current_scene.get_node("Party").capture_formation()
	_curtain.material = _slash if battle else null
	_curtain.color.a = 1.0
	_set_cover(1.0 if first_entry else 0.0)
	_curtain.show()
	if battle:
		AudioManager.play_sfx(&"sfx_encounter_slash")
	if not first_entry:
		await _wipe(0.0, 1.0)

	var error := get_tree().change_scene_to_packed(scene)
	if error == OK:
		current_location = destination
		_active_field_patrol = field_patrol_id if destination in PATROL_BATTLES else &""
		if not battle and not PATROL_STAGE_FOR.has(destination):
			_defeated_field_patrols.clear()
		if battle and _hints_fade and _hints_fade.is_running():
			_hints_fade.kill()
			_hints.hide()
		_hints.position.y = 184.0 if battle else 28.0
		entry_point = entry
		encounter_index = index
		if not (first_entry and OS.has_feature("web")):
			_play_location_audio(destination)
		await get_tree().scene_changed
		if entry == &"after_battle" and destination == exploration_origin and not _formation_snapshot.is_empty():
			var exploration := get_tree().current_scene
			exploration.get_node("Party").restore_formation(_formation_snapshot)
			exploration.get_node("CameraRig").snap_to_target()
	else:
		push_error("Could not enter %s (%s)" % [destination, error_string(error)])

	await _wipe(1.0, 0.0)
	_curtain.hide()
	transitioning = false
	if first_entry and _hints.visible:
		_hints_fade = create_tween().set_ignore_time_scale(true)
		_hints_fade.tween_interval(4.0)
		_hints_fade.tween_property(_hints, "modulate:a", 0.0, 0.4)
		_hints_fade.tween_callback(_hints.hide)
	travel_finished.emit(current_location)
	if first_entry and OS.has_feature("web"):
		retain_web_materials(get_tree().current_scene)
		_play_location_audio(destination)
		JavaScriptBridge.eval("window.whisperwoodReady?.()")


func _play_location_audio(destination: StringName) -> void:
	AudioManager.play_bgm(MUSIC[destination])
	AudioManager.play_ambience(AMBIENCE.get(destination, &""))


func _wipe(from: float, to: float) -> void:
	var tween := create_tween().set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_set_cover, from, to, 0.20 if OS.has_feature("web") else 0.32)
	await tween.finished


func _set_cover(value: float) -> void:
	if _curtain.material:
		_slash.set_shader_parameter(&"progress", value)
	else:
		_curtain.color.a = value
