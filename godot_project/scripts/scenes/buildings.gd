extends "res://scripts/scenes/stage.gd"
## True-3D Blender HD-2D architectural prototypes (100% sculptural .glb meshes + antique matte PBR).
## Supports smooth Octopath-style auto-transparency when the party walks behind a building's roof!

const Waterwheel := preload("res://scripts/scenes/waterwheel_3d.gd")

const GLB_BAKERY := preload("res://assets/models/town/bld_bakery.glb")
const GLB_SMITHY := preload("res://assets/models/town/bld_smithy.glb")
const GLB_WATERMILL := preload("res://assets/models/town/bld_watermill.glb")
const GLB_FG_SLATE := preload("res://assets/models/town/bld_fg_cottage_slate.glb")
const GLB_FG_TERRA := preload("res://assets/models/town/bld_fg_cottage_terracotta.glb")
const GLB_CRATES := preload("res://assets/models/town/prop3d_crates_barrels.glb")

var is_occluding := false
var occlude_alpha := 1.0
var _fade_meshes: Array[MeshInstance3D] = []
var _fade_mats: Array[BaseMaterial3D] = []
var _fade_base_alphas: Array[float] = []
var _fade_base_emissive: Array[float] = []
var _fade_base_trans: Array[int] = []
var _fade_tween: Tween


func _track_fade_model(model: Node3D) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_fade_meshes.append(mi)
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			if src is BaseMaterial3D:
				var unique := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				mi.set_surface_override_material(s, unique)
				_fade_mats.append(unique)
				_fade_base_alphas.append(unique.albedo_color.a)
				_fade_base_emissive.append(unique.emission_energy_multiplier)
				_fade_base_trans.append(unique.transparency)


## Smoothly ghost a building to translucent (alpha 0.22) whenever heroes walk behind it!
func set_occlude_fade(occluded: bool, instant := false) -> void:
	if is_occluding == occluded and not instant:
		return
	is_occluding = occluded
	if _fade_tween:
		_fade_tween.kill()
	var target := 0.22 if occluded else 1.0
	if occluded:
		for m in _fade_meshes:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for mat in _fade_mats:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if instant:
		_apply_fade(target)
		if not occluded:
			_restore_opaque()
		return
	_fade_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_method(_apply_fade, occlude_alpha, target, 0.24)
	if not occluded:
		_fade_tween.tween_callback(_restore_opaque)


func _apply_fade(a: float) -> void:
	occlude_alpha = clampf(a, 0.0, 1.0)
	for i in _fade_mats.size():
		_fade_mats[i].albedo_color.a = _fade_base_alphas[i] * occlude_alpha
		_fade_mats[i].emission_energy_multiplier = _fade_base_emissive[i] * occlude_alpha


func _restore_opaque() -> void:
	for m in _fade_meshes:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in _fade_mats.size():
		_fade_mats[i].transparency = _fade_base_trans[i]


## Prototype 1: 7.6m European Half-Timber Double-Dormer Bakery Cottage (True 3D GLB).
func build_bakery() -> void:
	var model := glb(GLB_BAKERY, Vector3.ZERO)
	model.name = "BakeryModel"
	_track_fade_model(model)
	var l1 := light(Vector3(1.65, 1.85, 1.05), Color("ffbe66"), 1.45, 5.0)
	l1.add_to_group(&"town_night_light")
	var l2 := light(Vector3(-2.50, 2.35, 0.72), Color("ffbd64"), 1.15, 4.2)
	l2.add_to_group(&"town_night_light")
	_chimney_smoke(Vector3(-2.25, 7.65, -2.75))
	obstacle(Vector2(0.0, -2.4), Vector2(7.8, 5.0))
	obstacle(Vector2(1.65, 0.94), Vector2(2.45, 0.98))


## Prototype 2: 2-Story Forward-Jettied Half-Timber Smithy + Open 3D Forge Shed & Anvil.
func build_smithy() -> void:
	var model := glb(GLB_SMITHY, Vector3.ZERO)
	model.name = "SmithyModel"
	_track_fade_model(model)
	var forge_glow := light(Vector3(4.35, 1.55, -1.65), Color("ff762b"), 3.0, 6.0)
	forge_glow.add_to_group(&"town_night_light")
	var win_glow := light(Vector3(0.0, 3.85, 1.25), Color("ffbe68"), 1.25, 4.8)
	win_glow.add_to_group(&"town_night_light")
	glb(GLB_CRATES, Vector3(-3.65, 0.0, 0.25), 14.0, Vector3.ONE * 0.92).name = "SmithyCargo"
	obstacle(Vector2(-3.65, 0.25), Vector2(1.65, 0.95))
	_chimney_smoke(Vector3(4.15, 6.85, -2.75))
	obstacle(Vector2(0.0, -2.4), Vector2(6.0, 5.1))
	obstacle(Vector2(4.55, -1.55), Vector2(3.45, 3.65))


## Prototype 3: L-Shaped 2-Story Riverside Stone & Timber Watermill + 3D Spinning Overshot Wheel.
func build_watermill() -> Dictionary:
	var model := glb(GLB_WATERMILL, Vector3.ZERO)
	model.name = "WatermillModel"
	_track_fade_model(model)
	var win_glow := light(Vector3(0.45, 2.35, 1.05), Color("ffbe64"), 1.40, 5.2)
	win_glow.add_to_group(&"town_night_light")
	glb(GLB_CRATES, Vector3(1.55, 0.0, 0.88), -12.0, Vector3.ONE * 0.88).name = "MillCargo"
	obstacle(Vector2(1.55, 0.88), Vector2(1.75, 0.92))

	var wheel := Waterwheel.new()
	wheel.name = "Waterwheel"
	add_child(wheel)
	var spray := wheel.build_waterwheel_3d(Vector3(5.20, 0.60, 0.35), 1.98,
		2.55, 0.48, &"MillSpray")

	_chimney_smoke(Vector3(-1.25, 9.25, -3.25))
	obstacle(Vector2(0.0, -2.7), Vector2(5.2, 5.5))
	obstacle(Vector2(-2.35, 0.35), Vector2(2.55, 2.45))
	return {"wheel": wheel, "spray": spray}


## Prototype 5: Foreground Diorama Rooftop Cottage framing the bottom edge under near-DOF.
func build_foreground_roof(width: float, depth: float, roof_kind: StringName) -> void:
	var scene: PackedScene = GLB_FG_SLATE if roof_kind == &"slate" else GLB_FG_TERRA
	var sx := width / 6.2
	var sz := depth / 4.4
	var model := glb(scene, Vector3(0.0, 0.0, -depth * 0.5), 0.0, Vector3(sx, 1.0, sz))
	model.name = "ForegroundModel"
	_track_fade_model(model)
	_chimney_smoke(Vector3(1.85 * sx, 6.85, -depth * 0.5 - 0.45 * sz))


func _chimney_smoke(tip: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	smoke.name = "ChimneySmoke"
	smoke.position = tip
	smoke.amount = 20
	smoke.lifetime = 3.5
	smoke.preprocess = 3.5
	smoke.direction = Vector3.UP
	smoke.spread = 16.0
	smoke.initial_velocity_min = 0.72
	smoke.initial_velocity_max = 1.25
	smoke.gravity = Vector3(0.22, 0.10, 0.0)
	smoke.scale_amount_min = 0.36
	smoke.scale_amount_max = 0.76
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color(0.92, 0.92, 0.90, 0.22), Color(0.92, 0.92, 0.90, 0.0)])
	smoke.scale_amount_curve = Curve.new()
	smoke.scale_amount_curve.add_point(Vector2(0.0, 0.45))
	smoke.scale_amount_curve.add_point(Vector2(1.0, 1.0))
	var puff := QuadMesh.new()
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://shaders/chimney_smoke.gdshader")
	puff.material = haze
	smoke.mesh = puff
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
