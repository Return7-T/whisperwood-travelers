extends Node3D
## Whitehearth-only volumetric dressing. No geometry, gameplay, camera or lighting
## dependencies on the SnowTrail/Boss. Omit install() to restore the old profile.

const FLAKE := preload("res://shaders/snow_town_lit_flake.gdshader")
const MIST := preload("res://shaders/snow_town_lamp_mist.gdshader")
const MAX_PRACTICALS := 8

var _camera: Camera3D
var _party: Node3D
var _town: Node3D
var _lamp_candidates: Array[OmniLight3D] = []
var _lit_materials: Array[ShaderMaterial] = []
var _far: GPUParticles3D
var _street: GPUParticles3D
var _near: GPUParticles3D
var _palette_timer := 0.0
var _palette_center := Vector3.INF


static func install(town: Node3D, camera: Camera3D, party: Node3D) -> Node3D:
	var atmosphere := new()
	atmosphere.name = "SnowTownAtmosphere"
	atmosphere._town = town
	atmosphere._camera = camera
	atmosphere._party = party
	town.add_child(atmosphere)
	atmosphere._install()
	return atmosphere


func _install() -> void:
	var old := _town.get_node_or_null("SoftSnow")
	if old is CPUParticles3D:
		old.emitting = false
		old.hide()
	for light in _town.get_children():
		if light is OmniLight3D:
			_lamp_candidates.append(light)
	_grade_air()
	# Back trees: very small slow flakes. Street: a denser lower fall that
	# catches the warm lights. Foreground: sparse soft flakes with faster parallax.
	_far = _band("FarSilverbits", 248, Vector3(18.0, 2.95, 10.6), 7.3, 0.054, 0.40, 0.38,
			Vector3(0.47, -0.86, 0.12), Vector2(0.56,1.12), Vector2(0.65,1.22), Color("c2d5ec"), false, 1.20)
	_street = _band("StreetLampSnow", 328, Vector3(11.3, 3.35, 11.4), 7.2, 0.077, 0.55, 0.23,
			Vector3(0.40,-1.0,0.15), Vector2(0.73,1.50), Vector2(0.62,1.22), Color("dce8f4"), true, 1.73)
	_near = _band("NearSlowFlurries", 37, Vector3(5.6, 2.35, 4.8), 4.1, 0.129, 0.23, 0.10,
			Vector3(0.61,-1.0,0.10), Vector2(0.84,1.65), Vector2(0.71,1.20), Color("e5edf7"), true, 1.40)
	_track()
	_refresh_lamps()


func _grade_air() -> void:
	var world := _town.get_node_or_null("World") as WorldEnvironment
	if world == null or world.environment == null:
		return
	var env := world.environment
	# Lift the pale surfaces very lightly; keep the evening color, contrast,
	# exposure and contact shadows applied by SnowTownVisual.
	env.ambient_light_color = env.ambient_light_color.lerp(Color("c2ccdc"), 0.109)
	env.ambient_light_energy += 0.019
	# This profile uses the existing Forward+ volumetric grid rather than
	# a second fullscreen pass. Keep cheap fall usable in other renderers.
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = minf(env.volumetric_fog_density,0.0076)
	var bank := Node3D.new()
	bank.name = "LowMistAndPracticalPools"
	add_child(bank)
	for anchor in [
		[Vector3(-12.7,0.75,8.4),Vector3(8.0,1.7,6.2),0.026],
		[Vector3(13.9,0.95,-2.2),Vector3(6.0,2.15,8.2),0.025],
		[Vector3(-8.05,2.96,-12.1),Vector3(7.3,1.68,6.5),0.021],
		[Vector3(8.5,3.08,-17.7),Vector3(9.8,2.0,6.25),0.024],
	]:
		_mist(bank,anchor[0],anchor[1],anchor[2],Color("8ea8c2"),false)
	for lamp in _lamp_candidates:
		var p := lamp.position
		var arrival := p.z > 10.2 and p.z < 12.6 and absf(p.x) < 0.4
		var stairs := p.z > -7.55 and p.z < -7.0 and absf(p.x) < 3.4
		var chapel := p.z < -15.3 and absf(p.x) < 1.2
		if not (arrival or stairs or chapel):
			continue
		lamp.light_volumetric_fog_energy = maxf(lamp.light_volumetric_fog_energy,0.94)
		var center := p + Vector3(0.0,-0.88,0.15)
		var reach := 3.45 if stairs else 4.15
		_mist(bank,center,Vector3(reach,3.4,reach),0.057 if stairs else 0.067,
				Color("e4c397"),true)


func _mist(host: Node3D, at: Vector3, extent: Vector3, density: float, tint: Color,
		lamp_pool: bool) -> void:
	var vol := FogVolume.new()
	vol.name = "WarmPractical" if lamp_pool else "LowBlueMist"
	vol.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	vol.size = extent
	vol.position = at
	var m := ShaderMaterial.new()
	m.shader = MIST
	m.set_shader_parameter("mist_tint", tint)
	m.set_shader_parameter("mist_density",density)
	m.set_shader_parameter("upper_cutoff", 0.97 if lamp_pool else 0.87)
	m.set_shader_parameter("lamp_pool",lamp_pool)
	vol.material = m
	host.add_child(vol)


func _band(label: String, count: int, half_box: Vector3, seconds: float, diameter: float,
		alpha: float, softness: float, dir: Vector3, speed: Vector2, scale_range: Vector2,
		tint: Color, lamp_lit: bool, turbulence: float) -> GPUParticles3D:
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = half_box
	proc.direction = dir
	proc.spread = 26.0 if lamp_lit else 34.0
	proc.initial_velocity_min = speed.x
	proc.initial_velocity_max = speed.y
	proc.gravity = Vector3(0.016,-0.125,-0.008)
	proc.turbulence_enabled = lamp_lit and count > 100
	proc.turbulence_noise_strength = turbulence
	proc.turbulence_noise_scale = 0.83 if lamp_lit else 0.58
	proc.turbulence_noise_speed_random = 0.18
	proc.scale_min = scale_range.x
	proc.scale_max = scale_range.y
	var color_curve := Gradient.new()
	color_curve.offsets = PackedFloat32Array([0.0,0.12,0.76,1.0])
	color_curve.colors = PackedColorArray([Color(1,1,1,0),Color.WHITE,Color(1,1,1,0.82),Color(1,1,1,0)])
	var life := GradientTexture1D.new()
	life.gradient = color_curve
	proc.color_ramp = life
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * diameter
	var mat := ShaderMaterial.new()
	mat.shader = FLAKE
	mat.set_shader_parameter("rim_tint",tint)
	mat.set_shader_parameter("density_alpha",alpha)
	mat.set_shader_parameter("fleck_softness",softness)
	if lamp_lit:
		_lit_materials.append(mat)
	quad.material = mat
	var drop := GPUParticles3D.new()
	drop.name = label
	drop.amount = count
	drop.lifetime = seconds
	drop.preprocess = seconds
	drop.randomness = 0.24
	drop.local_coords = false
	drop.fixed_fps = 24
	drop.interpolate = true
	drop.process_material = proc
	drop.draw_pass_1 = quad
	drop.visibility_aabb = AABB(-half_box-Vector3(12,15,12),half_box*2.0+Vector3(24,24,24))
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drop)
	return drop


func _process(dt: float) -> void:
	_track()
	_palette_timer -= dt
	if _palette_timer <= 0.0 and _palette_center.distance_squared_to(_party.position) >= 4.0:
		_refresh_lamps()


func _track() -> void:
	var p := _party.position
	var deep := p + Vector3(0,8.5,-13.3)
	var in_street := p + Vector3(-0.55,6.7,-2.65)
	var near_lens := _camera.global_position - _camera.global_basis.z * 9.65 + Vector3.UP * 0.73
	_far.position = _grid(deep,3.5)
	_street.position = _grid(in_street,2.45)
	_near.global_position = _grid(near_lens,1.5)


func _grid(v: Vector3, step: float) -> Vector3:
	return Vector3(snappedf(v.x,step),v.y,snappedf(v.z,step))


func _refresh_lamps() -> void:
	_palette_timer = 0.56
	_palette_center = _party.position
	_lamp_candidates.sort_custom(func(a: OmniLight3D,b: OmniLight3D) -> bool:
		return a.position.distance_squared_to(_palette_center) < b.position.distance_squared_to(_palette_center))
	var positions := PackedVector4Array()
	var tints := PackedVector4Array()
	var count := mini(_lamp_candidates.size(),MAX_PRACTICALS)
	for i in MAX_PRACTICALS:
		if i >= count:
			positions.append(Vector4(0,0,0,1.0))
			tints.append(Vector4.ZERO)
			continue
		var source := _lamp_candidates[i]
		var p := source.global_position
		var lumen := source.light_color.srgb_to_linear()
		positions.append(Vector4(p.x,p.y,p.z,source.omni_range*1.02))
		tints.append(Vector4(lumen.r,lumen.g,lumen.b,minf(0.85,0.30+source.light_energy*0.16)))
	for film in _lit_materials:
		film.set_shader_parameter("practical_positions",positions)
		film.set_shader_parameter("practical_tints",tints)
		film.set_shader_parameter("practical_count",count)

