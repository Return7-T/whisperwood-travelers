extends Node3D
## Gate watch and chapel bell. West-lane clues live with the innkeeper in SnowInnLoop. There are no new navigational blockers or rewards.

const WATCH := preload("res://assets/npcs/snow_town/white_furnace_watch.svg")
const WATCH_AT := Vector2(-1.9, 12.75)
const BELL_AT := Vector2(-4.86, -12.08)
const BELL_ID := &"snow_chapel_bell"

var _host: Node3D
var _actions: Node
var _lamp: OmniLight3D
var _bell: Node3D
var _bell_sound: AudioStreamPlayer3D
var _glass: StandardMaterial3D
var _lit := false
var _motion: Tween
var _lamp_transition: Tween


static func install(town: Node3D, actions: Node) -> void:
	if town.has_node("SnowTownInteractions"):
		return
	var extras = load("res://scripts/exploration/snow_town_interactions.gd").new()
	extras.name = "SnowTownInteractions"
	town.add_child(extras)
	extras._setup(town, actions)


func _setup(town: Node3D, actions: Node) -> void:
	_host = town
	_actions = actions
	_register_watch()
	_register_bell()


func _foot(at: Vector2) -> Vector3:
	var ground_node: Node = _host
	if not ground_node.has_method(&"height_at"):
		ground_node = _host.get_node("Ground")
	return Vector3(at.x, float(ground_node.call(&"height_at", at.x, at.y)), at.y)


func _register_watch() -> void:
	var foot := _foot(WATCH_AT)
	var actor := Sprite3D.new()
	actor.name = "WhiteFurnaceWatch"
	actor.texture = WATCH
	actor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	actor.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	actor.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	actor.pixel_size = 0.0275
	# Authored guard silhouette ends at row 61 on its 64px paper.
	actor.position = foot + Vector3.UP * (30.0 * actor.pixel_size + 0.02)
	actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(actor)
	if _host.has_method(&"npc_grounding"):
		_host.npc_grounding(actor, foot, .24)
	_actions.point(&"snow_town_gate_watch", foot, "与守夜人交谈", 2.05,
		func():
			_actions.show_notice("南门守夜人 · 艾斯", [
				"雪大就别追脚印了。先沿雪坡向左，上中街的石台。到了中街就往钟声那边迎着宽石阶走。",
				"要回初雪林道，从我身后的南门走。木桥还通；青蓝色发亮的那一面是薄冰，不是石路。"
			], WATCH))
 

func _register_bell() -> void:
	var foot := _foot(BELL_AT)
	var slate := _matte(Color("818b8c"))
	var oak := _matte(Color("4d4141"))
	var bronze := _matte(Color("b28b55"))
	_glass = _matte(Color("9a876d"))
	_glass.emission = Color("f9bc74")
	_glass.emission_energy_multiplier = 1.06
	_box("BellLanternPlinth", foot + Vector3(0, 0.10, 0), Vector3(0.55, 0.2, 0.49), slate, self)
	_box("BellLanternPost", foot + Vector3(-0.15, 0.94, 0), Vector3(0.12, 1.72, 0.12), oak, self)
	_box("BellLanternHook", foot + Vector3(0.08, 1.76, 0), Vector3(0.61, 0.11, 0.14), oak, self)
	_bell = Node3D.new()
	_bell.name = "ChapelWindbell"
	_bell.position = foot + Vector3(0.32, 1.65, 0)
	add_child(_bell)
	var cup := CylinderMesh.new()
	cup.top_radius = 0.094
	cup.bottom_radius = 0.192
	cup.height = 0.255
	cup.radial_segments = 12
	cup.material = bronze
	var body := MeshInstance3D.new()
	body.mesh = cup
	body.position.y = -0.183
	_bell.add_child(body)
	_box("BellStrike", Vector3(0, -0.39, 0), Vector3(0.071, 0.22, 0.081), bronze, _bell)
	_box("ChapelLanternGlass", foot + Vector3(-0.15, 0.98, 0.082), Vector3(0.13, 0.31, 0.094), _glass, self)
	_lamp = OmniLight3D.new()
	_lamp.name = "ChapelWatchlight"
	_lamp.position = foot + Vector3(-0.14, 1.06, 0.31)
	_lamp.light_color = Color("ffc587")
	_lamp.light_energy = 0.0
	_lamp.omni_range = 4.4
	add_child(_lamp)
	_bell_sound = AudioStreamPlayer3D.new()
	_bell_sound.name = "ChapelBellSound"
	_bell_sound.stream = _bronze_chime()
	_bell_sound.position = foot + Vector3(0.32, 1.48, 0)
	_bell_sound.volume_db = -11.0
	_bell_sound.max_distance = 11.0
	add_child(_bell_sound)
	_actions.point(BELL_ID, foot, "摇响风铃并点亮引路灯", 1.92, _toggle_bell_lantern)


func _toggle_bell_lantern() -> void:
	_lit = not _lit
	_glass.emission_enabled = _lit
	_glass.albedo_color = Color("ffe0a6") if _lit else Color("9a876d")
	_actions.points[BELL_ID].hint = "熄灭引路灯" if _lit else "摇响风铃并点亮引路灯"
	if _lamp_transition:
		_lamp_transition.kill()
	_lamp_transition = create_tween()
	_lamp_transition.tween_property(_lamp, "light_energy", 2.75 if _lit else 0.0, 0.18)
	if not _lit:
		return
	_bell_sound.play()
	if _motion:
		_motion.kill()
	_motion = create_tween()
	_motion.tween_property(_bell, "rotation_degrees:z", -17.0, 0.09).set_trans(Tween.TRANS_SINE)
	_motion.tween_property(_bell, "rotation_degrees:z", 11.0, 0.15).set_trans(Tween.TRANS_SINE)
	_motion.tween_property(_bell, "rotation_degrees:z", -5.0, 0.13).set_trans(Tween.TRANS_SINE)
	_motion.tween_property(_bell, "rotation_degrees:z", 0.0, 0.16).set_trans(Tween.TRANS_SINE)


func _matte(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.94
	mat.metallic_specular = 0.075
	return mat


func _box(label: String, at: Vector3, extent: Vector3, mat: StandardMaterial3D, parent: Node3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = extent
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


func _bronze_chime() -> AudioStreamWAV:
	# Authored synthesis, not a recording: a brief soft strike with decaying bronze partials.
	const RATE := 22050
	var audio := AudioStreamWAV.new()
	audio.mix_rate = RATE
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var length := roundi(RATE * 0.76)
	data.resize(length * 2)
	for i in length:
		var t := float(i) / RATE
		var rise := smoothstep(0.0, 0.008, t)
		var stop := 1.0 - smoothstep(0.55, 0.755, t)
		var wave := 0.31 * sin(TAU * 481.0 * t) * exp(-4.60*t) + 0.18 * sin(TAU * 972.0 * t) * exp(-6.7*t)
		wave += 0.074 * sin(TAU * 1570.0 * t) * exp(-9.5*t) + 0.027 * sin(TAU * 2440.0 * t) * exp(-15.7*t)
		data.encode_s16(i * 2, roundi(wave * 30000.0 * rise * stop))
	audio.data = data
	return audio
