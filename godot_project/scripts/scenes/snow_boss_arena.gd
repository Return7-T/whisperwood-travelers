extends "res://scripts/scenes/stage.gd"
## Wind-packed snow, stepped black moraine and pale pines create three planes
## of depth without making bright background props compete with the sprites.

const GROUND_SHADER := preload("res://shaders/snow_arena_ground.gdshader")
const WILD_CLEARING := preload("res://scripts/scenes/snow_wild_clearing.gd")
const WIND_SHADER := preload("res://shaders/snow_arena_warning.gdshader")
var _ring: ShaderMaterial
var _snow: GPUParticles3D
var _air: ParticleProcessMaterial
var _key: DirectionalLight3D
var _focus: OmniLight3D
var _charging := false
var _storm := false
var _entrance := false
var _strength := 0.0


func install(boss: bool, foot: Vector3) -> void:
	lighting(Color("7391b0"), Color("e0eaf1"), 0.97)
	_key = $Sun
	_key.rotation_degrees = Vector3(-39, -51, 0)
	_key.directional_shadow_max_distance = 46.0
	var env: Environment = $World.environment
	env.background_color = Color("30495f")
	env.ambient_light_color = Color("8ea8bc")
	env.ambient_light_energy = 0.55
	env.tonemap_exposure = 1.07
	env.glow_intensity = 0.44
	env.glow_bloom = 0.09
	env.fog_enabled = true
	env.fog_light_color = Color("8ba8bd")
	env.fog_light_energy = 0.72
	env.fog_density = 0.010
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.011
	env.volumetric_fog_albedo = Color("c4d6e6")
	if not boss:
		var clearing := WILD_CLEARING.new()
		clearing.name = "SnowPineClearing"
		add_child(clearing)
		clearing.build()
		# Light comes from a gap in the pines, not from crystal props.
		_key.light_color = Color("e6dfc7")
		_key.light_energy = 1.05
		_key.rotation_degrees = Vector3(-34.0, -52.0, 0.0)
		env.background_color = Color("3d4e62")
		env.ambient_light_color = Color("859bad")
		env.glow_bloom = 0.044
		env.fog_density = 0.0079
		env.volumetric_fog_density = 0.008
		_add_snow()
		_air.emission_box_extents = Vector3(13.0, 2.15, 9.5)
		_air.spread = 29.0
		_air.turbulence_noise_strength = 1.85
		_snow.amount_ratio = 0.48
		return

	var ground := ShaderMaterial.new()
	ground.shader = GROUND_SHADER
	surface(Vector3(0, -0.03, -5.5), Vector2(46.0, 44.0), ground).name = "WindPackedSnow"
	var rng := RandomNumberGenerator.new()
	rng.seed = 473820
	var stone := _mat("587083", 0.91)
	var deep_stone := _mat("324859", 0.97)
	var drift := _mat("c0d3dc", 0.94)
	var pine_dark := _mat("365368", 0.96)
	var pine_lit := _mat("95b2c2", 0.91)
	var trunk := _mat("35414b", 0.99)
	var glass := _mat("91c3d7", 0.52)

	for i in 21:
		var x := -23.0 + i * 2.25
		var z := -15.5 + 1.25 * cos(i * 0.53) + rng.randf_range(-1.35, 1.35)
		var width := rng.randf_range(1.6, 3.2)
		var height := rng.randf_range(1.9, 5.1) + absf(x) * 0.10
		_rock(Vector3(x, height * 0.25, z), Vector3(width, height, 2.90), deep_stone, rng, 6)
		_rock(Vector3(x + 0.14, height * 0.72, z - 0.2), Vector3(width * 0.85, height * 0.32, 2.46), drift, rng, 6)
	for i in 17:
		var x := -19.0 + i * 2.30
		var z := -11.6 + 1.05 * sin(i * 0.82) + rng.randf_range(-0.8, 0.8)
		var w := rng.randf_range(1.05, 1.85)
		var h := rng.randf_range(0.55, 1.65)
		if absf(x) < 4.5:
			h *= 0.72
		_rock(Vector3(x, h * 0.25, z), Vector3(w, h, 1.85), stone, rng)
		_rock(Vector3(x + 0.08, h * 0.87, z), Vector3(w * 0.92, h * 0.37, 1.66), drift, rng)
	for i in 31:
		var x := -22.0 + i * 1.47 + rng.randf_range(-0.44, 0.44)
		var z := -16.2 - rng.randf_range(0.0, 6.5)
		_pine(Vector3(x, 0.0, z), rng.randf_range(3.7, 8.1), trunk, pine_dark, pine_lit, rng)
	for pos in [
		Vector3(-14, 0, -9.0), Vector3(-10.8, 0, -8.0), Vector3(-8.9, 0, -10.5),
		Vector3(8.3, 0, -10.7), Vector3(10.0, 0, -8.7), Vector3(14.5, 0, -10.0),
		Vector3(-11.4, 0, -4.1), Vector3(12.0, 0, -4.5),
	]:
		_pine(pos, rng.randf_range(4.2, 5.5), trunk, pine_dark, pine_lit, rng)
	for i in 15:
		var flip := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(flip * rng.randf_range(8.7, 15.0), -0.07, rng.randf_range(-7.6, 8.5))
		var w := rng.randf_range(0.40, 1.30)
		_rock(p, Vector3(w, w * 0.64, w * 0.85), stone, rng)
		if i % 3 == 0:
			_rock(p + Vector3.UP * w * 0.41, Vector3(w * 0.84, w * 0.24, w * 0.71), drift, rng)
	# The rim has two quiet crystal markers, not a ring of glowing stage props.
	for p in [Vector3(-7.9, 0.0, -4.9), Vector3(7.7, 0.0, -6.4)]:
		for i in 4:
			var at: Vector3 = p + Vector3(rng.randf_range(-0.47, 0.47), 0, rng.randf_range(-0.38, 0.38))
			var h := rng.randf_range(0.58, 1.27)
			var spike := _prism(at + Vector3.UP * h * 0.35, 0.21, 0.04, h, glass)
			spike.rotation_degrees.z = rng.randf_range(-27.0, 28.0)

	if boss:
		_ring = ShaderMaterial.new()
		_ring.shader = WIND_SHADER
		surface(foot + Vector3.UP * 0.017, Vector2.ONE * 6.2, _ring).name = "BlizzardTelegraph"
		_focus = light(foot + Vector3(-0.45, 2.3, 0.45), Color("b2e4ff"), 0.18, 5.15)
		_focus.name = "FrostmaneFill"
	_add_snow()


func intro() -> void:
	_entrance = true
	await get_tree().create_timer(0.8).timeout
	_entrance = false


func set_charging(value: bool) -> void:
	if value == _charging:
		return
	_charging = value
	_update_wind()


func burst_wind(value: bool) -> void:
	_storm = value
	_update_wind()


func _update_wind() -> void:
	_air.direction = Vector3(0.8, -0.35, 0.0) if _storm else Vector3(0.30, -1.0, 0.14)
	_air.initial_velocity_min = 4.0 if _storm else 1.1
	_air.initial_velocity_max = 7.4 if _storm else (2.65 if _charging else 1.8)
	_air.scale_max = 1.75 if _storm else 1.0
	_snow.amount_ratio = 1.0 if _storm else (0.83 if _charging else 0.62)


func _process(delta: float) -> void:
	if _ring == null:
		return
	var desired := (1.38 if _storm else (1.04 if _charging else (0.25 if _entrance else 0.0)))
	_strength = lerpf(_strength, desired, 1.0 - exp(-10.0 * delta))
	_ring.set_shader_parameter("strength", _strength)
	_focus.light_energy = 0.18 + _strength * 0.72


func _mat(hex: String, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic_specular = 0.12
	return m


func _prism(p: Vector3, base: float, top: float, h: float, m: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = base
	mesh.top_radius = top
	mesh.height = h
	mesh.radial_segments = 7
	mesh.rings = 0
	mesh.material = m
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.position = p
	add_child(shape)
	return shape


func _rock(pos: Vector3, dim: Vector3, material: Material, rng: RandomNumberGenerator,
		sides := 7) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.rings = 0
	mesh.height = 1.0
	mesh.bottom_radius = 0.56
	mesh.top_radius = 0.36
	mesh.material = material
	var shape := MeshInstance3D.new()
	shape.position = pos
	shape.mesh = mesh
	shape.scale = dim
	shape.rotation_degrees = Vector3(rng.randf_range(-12.0, 12.0), rng.randf_range(0, 360), rng.randf_range(-14.0, 14.0))
	add_child(shape)


func _pine(foot: Vector3, h: float, bark: Material, branch: Material, snow: Material,
		rng: RandomNumberGenerator) -> void:
	_prism(foot + Vector3.UP * h * 0.24, h * 0.041, h * 0.019, h * 0.47, bark)
	for i in 4:
		var t := float(i) / 4.0
		var y := 0.27 + t * 0.65
		var spread := h * (0.235 - t * 0.184)
		var pos := foot + Vector3(rng.randf_range(-0.075, 0.075) * h, h * y, 0)
		var foliage := _prism(pos, spread, spread * 0.13, h * (0.42 - t * 0.10), branch)
		foliage.rotation_degrees.y = i * 23.0 + foot.x * 11.0
		var cap := _prism(pos + Vector3.UP * h * 0.095, spread * 0.82, 0.025, h * (0.27 - t * 0.07), snow)
		cap.rotation_degrees.y = foliage.rotation_degrees.y + 4.0


func _add_snow() -> void:
	var flake := StandardMaterial3D.new()
	flake.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.albedo_color = Color("c8e4ee")
	flake.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.019, 0.026)
	quad.material = flake
	_air = ParticleProcessMaterial.new()
	_air.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(12.0, 2.9, 9.5)
	_air.gravity = Vector3(0, -0.36, 0)
	_air.spread = 20.0
	_air.scale_min = 0.48
	_air.turbulence_enabled = true
	_air.turbulence_noise_strength = 1.1
	_snow = GPUParticles3D.new()
	_snow.name = "Paleblow"
	_snow.amount = 235
	_snow.lifetime = 5.2
	_snow.preprocess = 5.2
	_snow.position = Vector3(0.0, 4.5, -1.5)
	_snow.draw_pass_1 = quad
	_snow.process_material = _air
	_snow.visibility_aabb = AABB(Vector3(-17,-12,-14), Vector3(34, 22, 32))
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_snow)
	_update_wind()

