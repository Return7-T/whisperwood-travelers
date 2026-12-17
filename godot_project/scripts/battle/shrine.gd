extends "res://scripts/scenes/stage.gd"
## An altar in the forest beyond the gate on Glowwood Trail.

const MOSS := preload("res://resources/materials/tex_moss_ruin_stone.tres")
const BARK := preload("res://resources/materials/tex_bark_ancient.tres")
const PILLAR := preload("res://assets/props/prop_ruin_pillar.png")
const OAK := preload("res://assets/props/prop_tree_oak.png")
const LANTERNS := preload("res://assets/props/prop_banner_garland.png")
const RADIUS := 9.4
const CENTER := Vector3(0, 0, -2.0)

var _dial := ShaderMaterial.new()
var _stone := MOSS.duplicate() as StandardMaterial3D
var _sky_mat: StandardMaterial3D
var _pillar_lights: Array[OmniLight3D] = []
var _fireflies: GPUParticles3D
var _aurora_storm: GPUParticles3D
var _phase_two := false
var _spin_angle := 0.0
var _p2_intensity := 0.0


func _ready() -> void:
	lighting(Color("739fb7"), Color("c2daec"), 0.79)
	var env: Environment = $World.environment
	env.glow_intensity = 0.67
	env.glow_bloom = 0.05
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.007
	env.volumetric_fog_length = 46.0
	env.volumetric_fog_albedo = Color("356486")
	env.volumetric_fog_emission = Color("0d2734")
	env.volumetric_fog_emission_energy = 0.32
	_sky_backdrop()
	_platform()
	_woods()
	_dust()
	_build_aurora_storm()


func _process(delta: float) -> void:
	if _phase_two:
		# Reverse-accelerate the engraved rune clock once the Stag God awakens P2.
		_spin_angle -= delta * (1.85 + 0.55 * _p2_intensity)
		_dial.set_shader_parameter(&"spin_angle", _spin_angle)


func intro() -> void:
	var sweep := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sweep.tween_method(_arrival, 0.0, 1.0, 2.2)


func is_phase_two() -> bool:
	return _phase_two


## Real-time Phase 2 weather shift: deep aurora cyan-violet ambiance, reversed
## accelerating rune clock, and erupting aurora storm particles.
func enter_phase_two() -> void:
	if _phase_two:
		return
	_phase_two = true
	var env: Environment = $World.environment
	var sun: DirectionalLight3D = $Sun
	var shift := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	shift.tween_property(env, "ambient_light_color", Color("332463"), 0.85)
	shift.tween_property(env, "ambient_light_energy", 0.72, 0.85)
	shift.tween_property(env, "background_color", Color("07051a"), 0.85)
	shift.tween_property(env, "volumetric_fog_density", 0.010, 0.85)
	shift.tween_property(env, "volumetric_fog_albedo", Color("2a6f94"), 0.85)
	shift.tween_property(env, "volumetric_fog_emission", Color("261452"), 0.85)
	shift.tween_property(env, "volumetric_fog_emission_energy", 0.52, 0.85)
	shift.tween_property(env, "glow_intensity", 0.72, 0.85)
	shift.tween_property(env, "glow_bloom", 0.075, 0.85)
	shift.tween_property(sun, "light_color", Color("96dcff"), 0.85)
	shift.tween_property(sun, "light_energy", 0.62, 0.85)
	if _sky_mat:
		shift.tween_property(_sky_mat, "albedo_color", Color("6c70c8"), 0.85)
	shift.tween_method(_set_p2_intensity, 0.0, 1.0, 0.75)
	for i in _pillar_lights.size():
		var lamp := _pillar_lights[i]
		var tint := Color("4ef8d8") if i % 2 == 0 else Color("a866ff")
		shift.tween_property(lamp, "light_color", tint, 0.75)
		shift.tween_property(lamp, "light_energy", 3.8, 0.75)
	if _fireflies:
		_fireflies.speed_scale = 2.6
	if _aurora_storm:
		_aurora_storm.emitting = true


func _set_p2_intensity(value: float) -> void:
	_p2_intensity = value
	_dial.set_shader_parameter(&"p2_intensity", value)


func _arrival(amount: float) -> void:
	_dial.set_shader_parameter(&"progress", amount)


func _sky_backdrop() -> void:
	_sky_mat = StandardMaterial3D.new()
	_sky_mat.albedo_texture = preload("res://assets/backdrops/bg_boss_shrine_depths.png")
	_sky_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sky := surface(Vector3(0, -1.2, -16.8), Vector2(56, 20), _sky_mat, true)
	sky.name = "ShrineBackdrop"
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _platform() -> void:
	_stone.uv1_triplanar = true
	_stone.uv1_world_triplanar = true
	_stone.uv1_scale = Vector3.ONE / 3.2
	_stone.roughness = 0.94
	_stone.metallic_specular = 0.05
	_tier(10.35, -2.8, 1.5)
	_tier(9.90, -1.4, 1.3)
	_tier(9.54, -0.2, 0.38)
	_dial.shader = preload("res://shaders/shrine_dial.gdshader")
	_dial.set_shader_parameter(&"blocks", MOSS.albedo_texture)
	_dial.set_shader_parameter(&"radius", RADIUS)
	var disk := surface(CENTER, Vector2.ONE * RADIUS * 2, _dial)
	disk.name = "RuneClock"
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_balustrade()
	for i in 5:
		block(Vector3(0, -0.14 - i * 0.2, 7.25 + 0.44 * i), Vector3(5.0, 0.25, 0.6), _stone)
	for side: int in [-1, 1]:
		prop(PILLAR, side * 8.75, -6.95, -0.8 if side < 0 else 0.0)
		prop(PILLAR, side * 9.30, -1.55)
		prop(PILLAR, side * 7.45, 3.65, -1.82)
		_pillar_lights.append(light(Vector3(side * 8.2, 1.6, -5.8), Color("57d4fd"), 3.0, 5.4))
		var rope := prop(LANTERNS, side * 5.75, -8.35, 2.32)
		rope.rotation.y = -side * 0.35
		rope.shaded = false
		rope.modulate = Color(1.7, 1.58, 1.39)
		light(Vector3(side * 5.35, 2.95, -7.8), Color("ffb53b"), 2.3, 4.2)
	light(Vector3(1.5, 4.1, -0.8), Color("ffecad"), 6.0, 8.8)
	_pillar_lights.append(light(Vector3(-4.0, 3.1, -2.5), Color("6de4ff"), 5.6, 8.0))


func _tier(radius: float, y: float, height: float) -> void:
	var drum := CylinderMesh.new()
	drum.radial_segments = 72
	drum.top_radius = radius
	drum.bottom_radius = radius
	drum.height = height
	drum.material = _stone
	var tier := MeshInstance3D.new()
	tier.mesh = drum
	tier.position = CENTER + Vector3.UP * y
	add_child(tier)


## Batch the railings around the expanded 9.4m cathedral floor, leaving openings at front steps & gate.
func _balustrade() -> void:
	var segments: Array[Transform3D] = []
	var count := 40
	for i in count:
		if i in [0, 1, 19, 20, 21, 39]:
			continue
		var axis := Basis(Vector3.UP, TAU * i / count)
		var center := CENTER + axis.z * 9.32
		for y: float in [0.08, 0.72]:
			var rail := axis.scaled_local(Vector3(1.48, 0.18, 0.34))
			segments.append(Transform3D(rail, center + Vector3.UP * y))
		for offset: float in [-0.45, 0, 0.45]:
			var post := axis.scaled_local(Vector3(0.17, 0.63, 0.18))
			segments.append(Transform3D(post, center + axis * Vector3(offset, 0.4, 0)))
	var railing := MultiMesh.new()
	railing.transform_format = MultiMesh.TRANSFORM_3D
	railing.mesh = BoxMesh.new()
	railing.mesh.material = _stone
	railing.instance_count = segments.size()
	for i in segments.size():
		railing.set_instance_transform(i, segments[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = railing
	node.name = "StoneRailing"
	add_child(node)


func _woods() -> void:
	var gate := preload("res://scripts/scenes/ancient_gate.gd").new()
	gate.name = "ForestGate"
	gate.position = Vector3(0.95, -0.24, -9.95)
	gate.scale = Vector3.ONE * 0.86
	add_child(gate)
	gate.get_node("Portal").hide()
	gate.get_node("DriftingGold").amount = 22
	for glow: OmniLight3D in gate.find_children("*", "OmniLight3D", false, false):
		glow.light_energy *= 0.6
	var shafts := ShaderMaterial.new()
	shafts.shader = preload("res://shaders/sunbeams.gdshader")
	for x: float in [-5.2, -0.8]:
		var rays := surface(Vector3(x, 4.4, -2.6), Vector2(6.4, 15.0), shafts, true)
		rays.rotation.z = 0.52
		rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var roots := _roots()
	for side: int in [-1, 1]:
		for i in 5:
			var oak := prop(OAK, side * (2.8 + i * 3.2), -14.6 + sin(i * 2.4), -2.55)
			oak.modulate = Color("446d81")
			oak.flip_h = i % 2 == 0
			oak.scale = Vector3.ONE * (1.14 + 0.19 * cos(i * 5.0))
		var front := prop(OAK, side * 6.85, 10.4, -0.69 + 0.18 * side)
		front.modulate = Color("63917f")
		front.flip_h = side < 0
		var canopy := prop(OAK, side * 7.55, 9.8, 4.75 - 0.2 * side)
		canopy.modulate = Color("3c6f60")
		canopy.rotation.z = PI
		var tree := MeshInstance3D.new()
		tree.mesh = roots
		tree.scale = Vector3(side * 1.24, 1.12, 1.24)
		tree.rotation.y = 0.036 * side + 0.048
		add_child(tree)
		var rope := prop(LANTERNS, side * 10.1, -5.45, 2.55)
		rope.shaded = false
		rope.modulate = Color(1.7, 1.58, 1.39)
		rope.rotation.y = -side * 0.59
		light(Vector3(side * 9.8, 2.9, -4.0), Color("ffaf39"), 4.6, 6.6)


## Gnarly buttresses taper into roots that reach across the parapet.
func _roots() -> ArrayMesh:
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_material(BARK)
	_branch(wood, [
		Vector4(9.05, -9, -2.9, 2.82), Vector4(8.7, 0.25, -2.82, 1.48),
		Vector4(9.07, 2.22, -2.64, 0.92), Vector4(8.82, 4.35, -3.25, 0.88),
		Vector4(9.28, 6.26, -3.85, 0.91), Vector4(8.55, 9.36, -3.6, 0.71)])
	_branch(wood, [
		Vector4(8.9, 4.2, -3.3, 0.62), Vector4(7.83, 5.32, -3.5, 0.54),
		Vector4(6.42, 5.49, -3.63, 0.4), Vector4(4.97, 6.58, -4.45, 0.18),
		Vector4(4.46, 7.22, -4.71, 0.04)])
	_branch(wood, [
		Vector4(8.82, 3.82, -2.82, 0.62), Vector4(8.93, 2.37, -1.94, 0.50),
		Vector4(8.26, 1.41, -1.34, 0.43), Vector4(7.17, 1.07, -0.66, 0.37),
		Vector4(6.55, 0.17, -0.55, 0.21), Vector4(5.33, -0.16, -0.12, 0.02)])
	_branch(wood, [
		Vector4(8.82, 2.64, -2.8, 0.69), Vector4(7.79, 1.61, -3.37, 0.51),
		Vector4(7.26, 1.25, -4.33, 0.37), Vector4(6.57, 0.91, -4.72, 0.31),
		Vector4(5.84, 0.23, -4.45, 0.26), Vector4(4.54, -0.18, -4.67, 0.04)])
	wood.generate_normals()
	return wood.commit()


func _branch(wood: SurfaceTool, points: Array[Vector4]) -> void:
	var length := 0.0
	var previous: Array[Vector3] = []
	var previous_v := 0.0
	for i in points.size():
		var knot := points[i]
		var axis := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var tangent := Vector3(axis.x, axis.y, axis.z).normalized()
		var right := tangent.cross(Vector3.BACK).normalized()
		var back := tangent.cross(right)
		var ring: Array[Vector3] = []
		if i > 0:
			length += knot.distance_to(points[i - 1])
		for j in 11:
			var angle := TAU * j / 10
			var normal := right * cos(angle) + back * sin(angle)
			ring.append(Vector3(knot.x, knot.y, knot.z) + normal * knot.w * (1.0 + 0.1 * sin(angle * 3 + i)))
			if i > 0 and j > 0:
				for corner in [0, 2, 3, 0, 3, 1]:
					var u: int = j - 1 + corner % 2
					var v := length / 3.2 if corner >= 2 else previous_v
					wood.set_uv(Vector2(float(u) / 10, v))
					wood.add_vertex(ring[u] if corner >= 2 else previous[u])
		previous = ring
		previous_v = length / 3.2


func _dust() -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(2.4, 2.1, 0.87)
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mote := QuadMesh.new()
	mote.size = Vector2(0.036, 0.045)
	mote.material = glow
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(10, 1.45, 6.4)
	drift.direction = Vector3(-0.52, 1, 0)
	drift.gravity = Vector3.ZERO
	drift.initial_velocity_min = 0.22
	drift.initial_velocity_max = 0.58
	drift.spread = 35
	drift.scale_min = 0.38
	drift.scale_max = 1.32
	_fireflies = GPUParticles3D.new()
	_fireflies.name = "DriftingFireflies"
	_fireflies.amount = 95
	_fireflies.lifetime = 8.5
	_fireflies.preprocess = 8.5
	_fireflies.position = Vector3(0, 1.0, -2.3)
	_fireflies.draw_pass_1 = mote
	_fireflies.process_material = drift
	_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fireflies.visibility_aabb = AABB(Vector3(-14, -2, -10), Vector3(28, 9, 20))
	add_child(_fireflies)


func _build_aurora_storm() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(0.42, 1.38, 1.32, 0.65)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.vertex_color_use_as_albedo = true
	var streak := QuadMesh.new()
	streak.size = Vector2(0.052, 0.28)
	streak.material = mat
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.24, 0.95, 0.82, 0.0), Color(0.32, 1.0, 0.88, 0.85), Color(0.68, 0.42, 1.0, 0.72), Color(0.42, 0.22, 0.95, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.68, 1.0])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	var surge := ParticleProcessMaterial.new()
	# Keep aurora wisps concentrated across the shrine mid/rear plane so they stay crisp in DOF.
	surge.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	surge.emission_box_extents = Vector3(8.5, 0.45, 3.6)
	surge.direction = Vector3(-0.18, 1.0, 0.0)
	surge.spread = 22.0
	surge.gravity = Vector3(0.0, 0.95, 0.0)
	surge.initial_velocity_min = 1.6
	surge.initial_velocity_max = 3.8
	surge.turbulence_enabled = true
	surge.turbulence_noise_strength = 0.85
	surge.scale_min = 0.55
	surge.scale_max = 1.15
	surge.color_ramp = ramp_tex
	_aurora_storm = GPUParticles3D.new()
	_aurora_storm.name = "AuroraStorm"
	_aurora_storm.amount = 110
	_aurora_storm.lifetime = 2.4
	_aurora_storm.position = Vector3(0.0, 0.35, -3.4)
	_aurora_storm.draw_pass_1 = streak
	_aurora_storm.process_material = surge
	_aurora_storm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aurora_storm.visibility_aabb = AABB(Vector3(-12, -2, -10), Vector3(24, 14, 20))
	_aurora_storm.emitting = false
	add_child(_aurora_storm)
