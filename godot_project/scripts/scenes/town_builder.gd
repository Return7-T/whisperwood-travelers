extends "res://scripts/scenes/stage.gd"
## Whisperwood Town (森荫镇) — 100% True-3D Blender Diorama + 2D Pixel Characters (Authentic HD-2D!).
## Features five linked elevations, seamless in-world cutaway Grand Tavern, lakeside ferry dock,
## 4 sculpted 3D tree species, and live Hotkey [T] Daylight / Golden Dusk / Rainy Night switching!

const Buildings := preload("res://scripts/scenes/buildings.gd")
const CutawayTavern := preload("res://scripts/scenes/cutaway_tavern.gd")

# ── Blender 3D Nature Kit ──
const GLB_OAK := preload("res://assets/models/town/tree_oak_green.glb")
const GLB_MAPLE := preload("res://assets/models/town/tree_maple_gold.glb")
const GLB_BLOSSOM := preload("res://assets/models/town/tree_blossom_pink.glb")
const GLB_WILLOW := preload("res://assets/models/town/tree_willow_pond.glb")
const GLB_PINE := preload("res://assets/models/town/tree_pine_forest.glb")
const GLB_BUSH := preload("res://assets/models/town/foliage_bush_flower.glb")
const GLB_FERN := preload("res://assets/models/town/foliage_fern_tuft.glb")
const GLB_GRASS := preload("res://assets/models/town/foliage_grass_cluster.glb")
const GLB_VERGE_THIN := preload("res://assets/models/town/town_verge_thin.glb")
const GLB_VERGE_MEADOW := preload("res://assets/models/town/town_verge_meadow.glb")
const GLB_VERGE_BRACKEN := preload("res://assets/models/town/town_verge_bracken.glb")
const GLB_LILY := preload("res://assets/models/town/water_lily_3d.glb")
const GLB_ROCK_TALL := preload("res://assets/models/town/cliff_rock_tall.glb")

# ── Blender 3D Street Furniture & Landmarks Kit ──
const GLB_IRON_FENCE := preload("res://assets/models/town/prop3d_iron_fence.glb")
const GLB_WOOD_FENCE := preload("res://assets/models/town/prop3d_wood_fence.glb")
const GLB_LAMP := preload("res://assets/models/town/prop3d_lamp_post.glb")
const GLB_BRAZIER := preload("res://assets/models/town/prop3d_brazier_pillar.glb")
const GLB_GARLAND := preload("res://assets/models/town/prop3d_garland.glb")
const GLB_FOUNTAIN := preload("res://assets/models/town/prop3d_fountain_carved.glb")
const GLB_NOTICE := preload("res://assets/models/town/prop3d_notice_kiosk.glb")
const GLB_MARKET := preload("res://assets/models/town/prop3d_market_stall.glb")
const GLB_WAGON := preload("res://assets/models/town/prop3d_wagon.glb")
const GLB_WELL := preload("res://assets/models/town/prop3d_well.glb")
const GLB_BENCH := preload("res://assets/models/town/prop3d_bench.glb")
const GLB_PLANTER := preload("res://assets/models/town/prop3d_planter_box.glb")
const GLB_CRATES := preload("res://assets/models/town/prop3d_crates_barrels.glb")
const GLB_BOAT := preload("res://assets/models/town/prop3d_boat.glb")
const GLB_WHEATFRONT := preload("res://assets/models/town/bld_bakery_wheatfront.glb")
const GLB_DOCK_PAVILION := preload("res://assets/models/town/bld_dock_pavilion.glb")
const GLB_WELCOME_ARCH := preload("res://assets/models/town/prop3d_welcome_arch.glb")
const GLB_SIGNPOST := preload("res://assets/models/town/prop3d_signpost.glb")
const GLB_SHRINE := preload("res://assets/models/town/prop3d_shrine.glb")
const GLB_HERB_RACK := preload("res://assets/models/town/prop3d_herb_rack.glb")

enum TimeMode { DAYLIGHT = 0, GOLDEN_DUSK = 1, RAINY_NIGHT = 2 }

const TAVERN_ORIGIN := Vector3(1.5, 3.0, -13.45)

# Authentic Octopath Traveler II antique misty atmosphere presets (matte, desaturated storybook haze!)
const MODE_PRESETS := {
	TimeMode.DAYLIGHT: {
		"label": "晴昼 · Octopath Mist Day",
		"sun_color": Color("f8e7cc"),
		"sun_energy": 1.44,
		"sun_rot": Vector3(-42.0, -142.0, 0.0),
		"ambient_color": Color("7d8d9a"),
		"ambient_energy": 0.64,
		"bg_color": Color("323d46"),
		"fog_color": Color("b0b6b8"),
		"fog_density": 0.0080,
		"depth_fog_density": 0.0026,
		"fog_albedo": Color("b8beba"),
		"fog_emission": Color("3c4548"),
		"fog_emission_e": 0.07,
		"exposure": 1.02,
		"saturation": 0.87,
		"contrast": 1.08,
		"brightness": 1.00,
		"bloom": 0.15,
		"water_tint": Color("3e9296"),
		"shallow_tint": Color("54a8a0"),
		"warm_reflect": 0.095,
		"lamp_scale": 0.36,
		"wetness": 0.0,
		"rain": false,
		"sunbeams": true,
		"hero_lantern": 0.0,
		"sky_tint": Color("bcc6c6"),
	},
	TimeMode.GOLDEN_DUSK: {
		"label": "薄暮 · Golden Dusk",
		"sun_color": Color("f6a862"),
		"sun_energy": 1.38,
		"sun_rot": Vector3(-28.0, -126.0, 0.0),
		"ambient_color": Color("5b637c"),
		"ambient_energy": 0.52,
		"bg_color": Color("222634"),
		"fog_color": Color("a09086"),
		"fog_density": 0.0098,
		"depth_fog_density": 0.0050,
		"fog_albedo": Color("a8988e"),
		"fog_emission": Color("443236"),
		"fog_emission_e": 0.16,
		"exposure": 1.03,
		"saturation": 0.90,
		"contrast": 1.09,
		"brightness": 0.99,
		"bloom": 0.18,
		"water_tint": Color("346c7a"),
		"shallow_tint": Color("42828a"),
		"warm_reflect": 0.62,
		"lamp_scale": 1.32,
		"wetness": 0.12,
		"rain": false,
		"sunbeams": true,
		"hero_lantern": 0.55,
		"sky_tint": Color("b09c92"),
	},
	TimeMode.RAINY_NIGHT: {
		"label": "雨夜提灯 · Rainy Night",
		"sun_color": Color("4e72aa"),
		"sun_energy": 0.30,
		"sun_rot": Vector3(-52.0, -150.0, 0.0),
		"ambient_color": Color("1c2a46"),
		"ambient_energy": 0.32,
		"bg_color": Color("0a1120"),
		"fog_color": Color("2f4566"),
		"fog_density": 0.0112,
		"depth_fog_density": 0.0058,
		"fog_albedo": Color("486284"),
		"fog_emission": Color("121e34"),
		"fog_emission_e": 0.16,
		"exposure": 0.94,
		"saturation": 0.90,
		"contrast": 1.11,
		"brightness": 0.98,
		"bloom": 0.21,
		"water_tint": Color("15304e"),
		"shallow_tint": Color("204668"),
		"warm_reflect": 0.95,
		"lamp_scale": 1.48,
		"wetness": 0.88,
		"rain": true,
		"sunbeams": false,
		"hero_lantern": 2.10,
		"sky_tint": Color("2c3f5e"),
	},
}

var time_mode: int = TimeMode.DAYLIGHT
var _mountains: MeshInstance3D
var _boat: Node3D
var _tavern: Node3D
var _bakery: Node3D
var _smithy: Node3D
var _watermill: Node3D
var _fg_buildings: Array[Node3D] = []
var _rain: CPUParticles3D
var _pollen: CPUParticles3D
var _sunbeam_nodes: Array[MeshInstance3D] = []
var _sunbeam_material: ShaderMaterial
var _garland_glass: Array[BaseMaterial3D] = []
var _garland_emission: Array[float] = []
var _hero_lantern: OmniLight3D
var _lamp_base_energies: Dictionary = {} # OmniLight3D instance_id -> base energy
var _atmosphere_tween: Tween
var _mode_toast: Label
var _mode_toast_tween: Tween
var _elapsed := 0.0

@onready var _ground := $Ground
@onready var _party: PartyController = $Party
@onready var _camera: HD2DCameraRig = $CameraRig
@onready var _actions := $Interactions


func _ready() -> void:
	vignette()
	_setup_atmosphere()
	_backdrop_and_forest()
	_build_architecture()
	_build_railings_and_lights()
	_build_plaza_and_waterfront()
	_build_quay()
	_build_north_paths()
	_build_snow_trail_gate()
	_build_town_verges()
	_build_people()
	_sunlight_pollen_and_rain()
	_register_night_lights()
	_build_hero_lantern()
	_apply_time_mode(TimeMode.DAYLIGHT, true)

	_party.ground_height = _ground.height_at
	_party.surface_at = _ground.surface_at
	if GameManager.entry_point == &"tavern_inside":
		teleport_to_tavern_inside(true)
	elif GameManager.entry_point == &"tavern_door":
		_party.position = Vector3(1.5, 3.0, -8.35)
		_party.reset_formation(Vector3(0.0, 0.0, 1.0))
		_camera.snap_to_target()
	elif GameManager.entry_point == &"from_snow":
		_party.position = Vector3(-1.0, _ground.RIDGE_Y, -23.05)
		_party.reset_formation(Vector3.LEFT)
		_camera.snap_to_target()
	elif GameManager.entry_point == &"field_gate":
		_party.position = Vector3(19.6, 0.0, 4.6)
		_party.reset_formation(Vector3(1.0, 0.0, 0.0))
		_camera.snap_to_target()
	else:
		_party.position.y = _ground.height_at(_party.position.x, _party.position.z)
		_party.reset_formation(Vector3(-0.92, 0.0, 0.35))
		_camera.snap_to_target()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		if not GameManager.transitioning:
			cycle_time_mode()


func cycle_time_mode() -> void:
	var next_mode := (time_mode + 1) % 3
	set_time_mode(next_mode, false)


func set_time_mode(mode: int, instant := false) -> void:
	time_mode = clampi(mode, 0, 2)
	_apply_time_mode(time_mode, instant)
	if not instant:
		_show_mode_toast(MODE_PRESETS[time_mode].label)


func _process(delta: float) -> void:
	_elapsed += delta
	_frame_terraces()
	if _boat:
		_boat.position.y = _ground.WATER_Y - 0.02 + 0.035 * sin(_elapsed * 1.9)
		_boat.rotation_degrees.z = 1.15 * sin(_elapsed * 1.4)
	if _hero_lantern and is_instance_valid(_party):
		_hero_lantern.global_position = _party.global_position + Vector3(0.0, 1.35, 0.45)
	if _rain and _rain.emitting and is_instance_valid(_party):
		_rain.global_position = Vector3(_party.global_position.x, _party.global_position.y + 11.5, _party.global_position.z)

	# Seamless in-world cutaway trigger as the leader walks in or out of the south tavern door.
	if _tavern and not GameManager.transitioning:
		var inside: bool = _tavern.contains_world_point(_party.global_position)
		if inside and not _tavern.is_open:
			_enter_tavern_cutaway(false, true)
		elif not inside and _tavern.is_open:
			_exit_tavern_cutaway(false)


func _setup_atmosphere() -> void:
	var p: Dictionary = MODE_PRESETS[TimeMode.DAYLIGHT]
	lighting(p.ambient_color, p.sun_color, p.sun_energy)
	$Sun.rotation_degrees = p.sun_rot
	$Sun.directional_shadow_max_distance = 78.0
	$Sun.shadow_blur = 1.6
	var env: Environment = $World.environment
	env.background_color = p.bg_color
	env.ambient_light_energy = p.ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = p.exposure
	env.adjustment_enabled = true
	env.adjustment_saturation = p.saturation
	env.adjustment_contrast = p.contrast
	env.adjustment_brightness = p.brightness
	env.ssao_enabled = true
	env.ssao_radius = 1.65
	env.ssao_intensity = 2.85
	env.glow_enabled = true
	env.glow_intensity = 0.60
	env.glow_bloom = p.bloom
	env.glow_hdr_threshold = 1.02
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = p.fog_color
	env.fog_density = p.depth_fog_density
	env.fog_aerial_perspective = 0.35
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = p.fog_density
	env.volumetric_fog_albedo = p.fog_albedo
	env.volumetric_fog_emission = p.fog_emission
	env.volumetric_fog_emission_energy = p.fog_emission_e
	env.volumetric_fog_length = 64.0
	env.volumetric_fog_anisotropy = 0.44


func _register_night_lights() -> void:
	for node in get_tree().get_nodes_in_group(&"town_night_light"):
		if node is OmniLight3D and is_ancestor_of(node):
			_lamp_base_energies[node.get_instance_id()] = (node as OmniLight3D).light_energy


func _build_hero_lantern() -> void:
	_hero_lantern = OmniLight3D.new()
	_hero_lantern.name = "HeroNightLantern"
	_hero_lantern.light_color = Color("ffbb64")
	_hero_lantern.light_energy = 0.0
	_hero_lantern.omni_range = 7.8
	_hero_lantern.shadow_enabled = false
	add_child(_hero_lantern)


func _apply_time_mode(mode: int, instant: bool) -> void:
	var p: Dictionary = MODE_PRESETS[mode]
	var sun: DirectionalLight3D = $Sun
	var env: Environment = $World.environment
	var indoor_mult := 0.65 if (_tavern != null and _tavern.is_open) else 1.0
	var target_sun_e: float = p.sun_energy * indoor_mult
	var target_amb_e: float = p.ambient_energy * (0.78 if indoor_mult < 1.0 else 1.0)

	if _atmosphere_tween:
		_atmosphere_tween.kill()

	var dur := 0.0 if instant else 0.75
	if dur <= 0.0:
		sun.light_color = p.sun_color
		sun.light_energy = target_sun_e
		sun.rotation_degrees = p.sun_rot
		env.ambient_light_color = p.ambient_color
		env.ambient_light_energy = target_amb_e
		env.background_color = p.bg_color
		env.tonemap_exposure = p.exposure
		env.adjustment_saturation = p.saturation
		env.adjustment_contrast = p.contrast
		env.adjustment_brightness = p.brightness
		env.glow_bloom = p.bloom
		env.fog_light_color = p.fog_color
		env.fog_density = p.depth_fog_density
		env.volumetric_fog_density = p.fog_density
		env.volumetric_fog_albedo = p.fog_albedo
		env.volumetric_fog_emission = p.fog_emission
		env.volumetric_fog_emission_energy = p.fog_emission_e
		if _hero_lantern:
			_hero_lantern.light_energy = p.hero_lantern
	else:
		_atmosphere_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_atmosphere_tween.tween_property(sun, "light_color", p.sun_color, dur)
		_atmosphere_tween.tween_property(sun, "light_energy", target_sun_e, dur)
		_atmosphere_tween.tween_property(sun, "rotation_degrees", p.sun_rot, dur)
		_atmosphere_tween.tween_property(env, "ambient_light_color", p.ambient_color, dur)
		_atmosphere_tween.tween_property(env, "ambient_light_energy", target_amb_e, dur)
		_atmosphere_tween.tween_property(env, "background_color", p.bg_color, dur)
		_atmosphere_tween.tween_property(env, "tonemap_exposure", p.exposure, dur)
		_atmosphere_tween.tween_property(env, "adjustment_saturation", p.saturation, dur)
		_atmosphere_tween.tween_property(env, "adjustment_contrast", p.contrast, dur)
		_atmosphere_tween.tween_property(env, "adjustment_brightness", p.brightness, dur)
		_atmosphere_tween.tween_property(env, "glow_bloom", p.bloom, dur)
		_atmosphere_tween.tween_property(env, "fog_light_color", p.fog_color, dur)
		_atmosphere_tween.tween_property(env, "fog_density", p.depth_fog_density, dur)
		_atmosphere_tween.tween_property(env, "volumetric_fog_density", p.fog_density, dur)
		_atmosphere_tween.tween_property(env, "volumetric_fog_albedo", p.fog_albedo, dur)
		_atmosphere_tween.tween_property(env, "volumetric_fog_emission", p.fog_emission, dur)
		_atmosphere_tween.tween_property(env, "volumetric_fog_emission_energy", p.fog_emission_e, dur)
		if _hero_lantern:
			_atmosphere_tween.tween_property(_hero_lantern, "light_energy", p.hero_lantern, dur)

	# Update water palette, wet cobblestone roughness, sky backdrop, sunbeams, rain & lamps!
	_ground.set_wetness(p.wetness)
	_ground.water_mat.set_shader_parameter(&"water_tint", p.water_tint)
	_ground.water_mat.set_shader_parameter(&"shallow_tint", p.shallow_tint)
	_ground.water_mat.set_shader_parameter(&"warm_reflect_strength", p.warm_reflect)
	if _mountains and _mountains.mesh and _mountains.mesh.material is StandardMaterial3D:
		(_mountains.mesh.material as StandardMaterial3D).albedo_color = p.sky_tint
	var is_daylight := mode == TimeMode.DAYLIGHT
	_sunbeam_material.set_shader_parameter(&"strength", 0.56 if is_daylight else 1.0)
	for i in _sunbeam_nodes.size():
		_sunbeam_nodes[i].visible = p.sunbeams and (not is_daylight or i % 2 == 1)
	for i in _garland_glass.size():
		_garland_glass[i].emission_energy_multiplier = _garland_emission[i] * (0.22 if is_daylight else 1.0)
	if _rain:
		_rain.emitting = p.rain
	if _pollen:
		_pollen.emitting = not p.rain
	var lamp_scale: float = p.lamp_scale
	for id_val in _lamp_base_energies:
		var l := instance_from_id(id_val) as OmniLight3D
		if is_instance_valid(l):
			var target_e: float = float(_lamp_base_energies[id_val]) * lamp_scale
			if dur <= 0.0:
				l.light_energy = target_e
			else:
				_atmosphere_tween.tween_property(l, "light_energy", target_e, dur)


func _show_mode_toast(text: String) -> void:
	if _mode_toast == null:
		var layer := CanvasLayer.new()
		layer.layer = 50
		add_child(layer)
		_mode_toast = Label.new()
		_mode_toast.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_mode_toast.offset_left = -360
		_mode_toast.offset_top = 34
		_mode_toast.offset_right = -32
		_mode_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_mode_toast.add_theme_font_size_override("font_size", 24)
		_mode_toast.add_theme_color_override("font_color", Color("fff0c8"))
		_mode_toast.add_theme_color_override("font_outline_color", Color("101824eb"))
		_mode_toast.add_theme_constant_override("outline_size", 5)
		layer.add_child(_mode_toast)
	_mode_toast.text = text
	_mode_toast.modulate.a = 1.0
	if _mode_toast_tween:
		_mode_toast_tween.kill()
	_mode_toast_tween = create_tween()
	_mode_toast_tween.tween_interval(1.8)
	_mode_toast_tween.tween_property(_mode_toast, "modulate:a", 0.0, 0.55)


func _backdrop_and_forest() -> void:
	# Panoramic mountain forest canopy backdrop
	var sky := StandardMaterial3D.new()
	sky.albedo_texture = preload("res://assets/backdrops/bg_town_canopy.png")
	sky.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color("c8d8dc")
	_mountains = surface(Vector3(0.0, -5.5, -39.0), Vector2(94.0, 35.25), sky, true)
	_mountains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var rng := RandomNumberGenerator.new()
	rng.seed = 202605
	# Distant northern alpine forest skyline (sculpted 3D pines & oaks receding into atmospheric haze!)
	for row in 2:
		for i in 18:
			var x := -34.0 + i * 4.0 + rng.randf_range(-0.7, 0.7)
			var z := -31.8 + row * 3.2 + rng.randf_range(-0.6, 0.6)
			if x > -15.5 and x < 17.5:
				continue
			var scene: PackedScene = GLB_PINE if (i + row) % 3 != 0 else (GLB_MAPLE if i % 6 == 0 else GLB_OAK)
			_tree3d(scene, x, z, 1.35, rng.randf_range(1.10, 1.48), rng.randf_range(0.0, 360.0))

	# Rich multi-species sculpted 3D trees framing the village (Oak + Gold Maple + Pink Blossom + Willow!)
	var town_trees := [
		# West flank behind & around Smithy
		{"s": GLB_MAPLE, "p": Vector3(-24.6, 0.0, -5.0), "sc": 1.12},
		{"s": GLB_OAK, "p": Vector3(-25.8, 0.0, -0.8), "sc": 1.18},
		{"s": GLB_PINE, "p": Vector3(-26.4, 0.0, 3.6), "sc": 1.15},
		{"s": GLB_BLOSSOM, "p": Vector3(-23.8, 0.0, 7.6), "sc": 1.02},
		{"s": GLB_PINE, "p": Vector3(-28.0, 0.0, -8.2), "sc": 1.32},
		{"s": GLB_BLOSSOM, "p": Vector3(-17.8, 3.0, -13.6), "sc": 1.08},
		{"s": GLB_OAK, "p": Vector3(-18.6, 3.0, -17.8), "sc": 1.24},
		# Accent Golden Maple & Pink Blossom framing Tier 1/2 Tavern & Stairs (just like Huaidu!)
		{"s": GLB_BLOSSOM, "p": Vector3(-2.82, 1.5, -6.4), "sc": 0.69},
		{"s": GLB_MAPLE, "p": Vector3(14.8, 3.0, -11.4), "sc": 1.15},
		{"s": GLB_OAK, "p": Vector3(15.6, 0.0, -16.6), "sc": 1.25},
		# East Watermill & Welcome Arch lush mixed woodland
		{"s": GLB_OAK, "p": Vector3(16.8, 0.0, -5.2), "sc": 1.18},
		{"s": GLB_MAPLE, "p": Vector3(17.9, 0.0, -0.8), "sc": 1.06},
		{"s": GLB_PINE, "p": Vector3(20.8, 0.0, -4.4), "sc": 1.28},
		{"s": GLB_PINE, "p": Vector3(23.8, 0.0, -1.8), "sc": 1.35},
		{"s": GLB_BLOSSOM, "p": Vector3(22.65, 0.0, 0.55), "sc": 0.78},
		{"s": GLB_OAK, "p": Vector3(26.7, 0.0, 9.45), "sc": 1.01},
		{"s": GLB_PINE, "p": Vector3(29.3, 0.0, 2.95), "sc": 1.08},
		# Plaza warm autumn focal maple (kept clear of Smithy front view!)
		{"s": GLB_MAPLE, "p": Vector3(-21.8, 0.0, 8.8), "sc": 0.96},
		# Cascading 3D Weeping Willows overhanging the emerald lotus pond!
		{"s": GLB_WILLOW, "p": Vector3(-15.75, 0.0, 10.6), "sc": 1.08},
		{"s": GLB_WILLOW, "p": Vector3(16.7, 0.0, 10.2), "sc": 1.15},
		{"s": GLB_WILLOW, "p": Vector3(12.8, -0.85, 19.6), "sc": 1.02},
	]
	for i in town_trees.size():
		var item: Dictionary = town_trees[i]
		var pos: Vector3 = item.p
		_tree3d(item.s, pos.x, pos.z, pos.y, item.sc, float(i * 53) + 15.0)

	# Keep the turn beyond the east arch visible between trunks, rather
	# than aiming the road at a tree. These all sit outside the walk limit.
	_tree3d(GLB_PINE, 25.70, -5.46, 0.0, 0.85, 76.0)
	_tree3d(GLB_OAK, 28.56, -7.46, 0.0, 1.10, 203.0)
	_tree3d(GLB_PINE, 32.36, -9.67, 0.0, 1.22, 31.0)
	glb(GLB_FERN, Vector3(24.34, 0.0, 0.45), 156.0, Vector3.ONE * 0.84)
	glb(GLB_FERN, Vector3(27.71, 0.0, 1.49), 83.0, Vector3.ONE * 1.12)
	glb(GLB_BUSH, Vector3(25.13, -0.04, -2.48), 45.0, Vector3.ONE * 0.92)

	# Foreground Blurred Diorama Trees framing the bottom edge (authentic miniature peep-box depth!)
	for fg in [
		{"s": GLB_PINE, "p": Vector3(-22.5, -0.85, 22.8), "sc": 1.15},
		{"s": GLB_OAK, "p": Vector3(-15.2, -0.85, 23.4), "sc": 1.05},
		{"s": GLB_MAPLE, "p": Vector3(-3.8, -0.85, 23.2), "sc": 0.96},
		{"s": GLB_PINE, "p": Vector3(4.2, -0.85, 23.8), "sc": 1.12},
		{"s": GLB_OAK, "p": Vector3(11.4, -0.85, 23.2), "sc": 1.08},
		{"s": GLB_PINE, "p": Vector3(22.4, 0.0, 17.8), "sc": 1.18},
	]:
		var pos: Vector3 = fg.p
		_tree3d(fg.s, pos.x, pos.z, pos.y, fg.sc, pos.x * 13.0)


func _tree3d(scene: PackedScene, x: float, z: float, y: float, scale_factor: float, rot_y: float) -> Node3D:
	return glb(scene, Vector3(x, y, z), rot_y, Vector3.ONE * scale_factor)



# Densest scrub against the terrain break; thin groundcover fringes into the
# lawn. Authored coordinates are outside the marked path; no new collision.
func _build_town_verges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 930172
	# Each row: [style (thin / flowers / bracken), x, height, z, count,
	#                 width radius, depth radius, nominal tuft scale].
	# Split by camera-sized zones so unseen GPU batches can be culled together.
	var districts := {
		"HerbMeadow": [
			[2, -29.1, 3.0, -13.85, 9, 2.6, 1.3, 1.20],
			[2, -26.3, 3.0, -17.1, 7, 1.9, 0.8, 1.14],
			[1, -23.05, 3.0, -14.2, 6, 1.8, 1.10, 1.18],
			[1, -19.84, 3.0, -11.5, 7, 1.4, 0.60, 1.24],
			[0, -23.8, 3.0, -12.1, 8, 2.0, 0.85, 1.12],
			[0, -20.2, 3.0, -16.1, 7, 1.95, 1.30, 0.98],
			[0, -17.42, 3.0, -15.6, 4, 0.64, 1.02, 0.94],
			[2, -25.05, 3.0, -10.92, 5, 1.7, 0.38, 1.33],
			[2, -27.18, 0.0, -6.46, 5, 1.0, 1.7, 1.16],
			[1, -25.7, 0.0, 1.65, 7, 0.56, 2.2, 1.11],
			[0, -28.7, 0.0, 2.11, 7, 1.95, 2.1, 1.04],
		],
		"NorthRidgeWest": [
			[2, -15.54, 5.4, -24.98, 5, 1.0, 0.30, 1.07],
			[0, -12.35, 5.4, -25.12, 5, 1.4, 0.24, 0.90],
			[1, -12.96, 5.4, -22.15, 6, 1.35, 0.49, 1.17],
			[2, -13.9, 5.4, -20.1, 5, 1.75, 1.02, 1.25],
			[0, -12.44, 5.4, -19.72, 6, 1.11, 0.73, 1.02],
			[1, -7.55, 5.4, -21.34, 5, 0.84, 0.78, 1.26],
			[0, -7.65, 5.4, -19.56, 5, 0.75, 0.49, 1.14],
			[2, -3.8, 5.4, -25.17, 6, 2.6, 0.27, 0.99],
			[1, -1.7, 5.4, -24.97, 5, 1.8, 0.36, 1.00],
		],
		"NorthRidgeEast": [
			[2, 14.62, 5.4, -25.07, 5, 1.16, 0.27, 1.04],
			[1, 12.04, 5.4, -24.97, 5, 1.11, 0.43, 1.04],
			[2, 14.9, 5.4, -21.52, 7, 1.54, 1.17, 1.25],
			[1, 13.32, 5.4, -21.92, 9, 1.65, 0.71, 1.24],
			[0, 13.25, 5.4, -19.68, 7, 1.33, 0.54, 1.12],
			[1, 6.96, 5.4, -21.72, 5, 0.83, 0.47, 1.18],
			[0, 7.21, 5.4, -19.81, 5, 0.95, 0.7, 1.02],
		],
		"Quayside": [
			[1, -16.92, 0.0, 11.41, 9, 0.22, 1.87, 1.08],
			[0, -17.7, 0.0, 12.03, 8, 0.82, 1.66, 1.05],
			[2, -19.15, 0.0, 12.99, 10, 1.35, 2.32, 1.20],
			[0, -20.95, 0.0, 15.05, 8, 1.47, 1.50, 1.23],
			[1, -16.95, 0.0, 15.84, 8, 0.33, 1.09, 1.10],
			[2, -17.80, 0.0, 17.35, 8, 1.8, 0.70, 1.25],
			[0, -14.25, -0.85, 20.8, 10, 2.55, 0.45, 1.20],
			[1, -5.38, -0.85, 20.62, 8, 2.03, 0.36, 1.17],
			[2, -1.40, -0.85, 20.85, 10, 2.22, 0.51, 1.25],
		],
		"GateAndPond": [
			[1, 17.65, 0.0, 1.37, 6, 1.15, 0.32, 1.06],
			[0, 20.93, 0.0, 1.13, 6, 1.40, 0.50, 1.00],
			[2, 23.28, 0.0, 0.61, 7, 1.16, 0.75, 1.20],
			[1, 19.87, 0.0, 7.62, 8, 1.45, 0.32, 1.22],
			[0, 22.74, 0.0, 7.72, 8, 1.42, 0.57, 1.06],
			[2, 26.21, 0.0, 8.30, 8, 2.60, 1.24, 1.22],
			[1, 2.70, 0.0, 6.17, 5, 1.05, 0.08, 0.43],
			[0, 7.99, 0.0, 2.13, 4, 0.98, 0.09, 0.51],
			# Glimpses of bracken on the two outside banks, never across the turn.
			[0, 23.57, 0.0, 6.83, 5, 0.56, 0.17, 0.70],
			[2, 24.04, 0.0, 1.63, 4, 0.53, 0.23, 0.68],
			[1, 25.91, 0.0, 5.28, 6, 0.49, 0.33, 0.85],
			[2, 27.60, 0.0, 2.92, 7, 0.32, 0.75, 0.87],
			[0, 24.55, 0.0, -0.54, 7, 0.26, 0.70, 0.82],
			[2, 26.53, 0.0, -4.13, 6, 0.54, 0.29, 0.98],
		],
	}
	var modules: Array[Mesh] = []
	for source: PackedScene in [GLB_VERGE_THIN, GLB_VERGE_MEADOW, GLB_VERGE_BRACKEN]:
		var instance := source.instantiate()
		var surface_node := instance as MeshInstance3D
		if surface_node == null:
			surface_node = instance.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		modules.append(surface_node.mesh)
		instance.free()
	var verge := Node3D.new()
	verge.name = "TownVergeMeadows"
	add_child(verge)
	for district: String in districts:
		var batches: Array = [[], [], []]
		for row: Array in districts[district]:
			var batch: Array = batches[int(row[0])]
			for i in int(row[4]):
				var bearing := rng.randf_range(0.0, TAU)
				var radius := sqrt(rng.randf())
				var size := float(row[7]) * rng.randf_range(0.72, 1.25)
				# Lower height at the vague edge; gaps between groups stay visible.
				var height := size * lerpf(1.22, 0.70, radius)
				var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(size, height, size))
				var position := Vector3(
					float(row[1]) + cos(bearing) * radius * float(row[5]),
					float(row[2]) + 0.006,
					float(row[3]) + sin(bearing) * radius * float(row[6]))
				batch.append(Transform3D(basis, position))
		for style in modules.size():
			var transforms: Array = batches[style]
			if transforms.is_empty():
				continue
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = modules[style]
			multi.instance_count = transforms.size()
			for i in multi.instance_count:
				multi.set_instance_transform(i, transforms[i])
			var renderer := MultiMeshInstance3D.new()
			renderer.name = "%s_%d" % [district, style]
			renderer.multimesh = multi
			# Sub-foot-height foliage does not need a separate dense shadow pass.
			renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			verge.add_child(renderer)


func _build_architecture() -> void:
	# 1. Prototype 1: Bakery Cottage (True 3D GLB with Octopath auto-transparency!)
	var bakery := Buildings.new()
	bakery.name = "Bakery"
	bakery.position = Vector3(-11.4, 1.5, -5.2)
	add_child(bakery)
	bakery.build_bakery()
	# Keep the decorative shopfront in the shell's occlusion fade, not its collision.
	var shopfront := bakery.glb(GLB_WHEATFRONT, Vector3.ZERO)
	shopfront.name = "Wheatfront"
	bakery._track_fade_model(shopfront)
	_bakery = bakery

	# 2. Prototype 2: 2-Story Jettied Smithy + Open 3D Forge Shed & Anvil
	var smithy := Buildings.new()
	smithy.name = "Smithy"
	smithy.position = Vector3(-21.6, 0.0, -0.8)
	add_child(smithy)
	smithy.build_smithy()
	_smithy = smithy

	# 3. Prototype 3: 2-Story Riverside Watermill + Spinning 3D Waterwheel
	var mill := Buildings.new()
	mill.name = "Watermill"
	mill.position = Vector3(7.4, 0.0, -1.4)
	add_child(mill)
	mill.build_watermill()
	_watermill = mill

	# 4. Prototype 4 (Crown Jewel): Seamless In-World Cutaway Grand Tavern「翠影旅店」(True 3D Trio!)
	_tavern = CutawayTavern.new()
	_tavern.name = "Tavern"
	_tavern.position = TAVERN_ORIGIN
	add_child(_tavern)

	# 5. Prototype 5: True 3D Foreground Diorama Rooftops framing the bottom edges under near-DOF!
	var fg_specs := [
		{"name": "ForegroundWest", "pos": Vector3(-19.4, -0.2, 15.25), "w": 6.6, "d": 4.4, "roof": &"slate"},
		{"name": "ForegroundCenter", "pos": Vector3(-9.5, -1.62, 26.0), "w": 6.0, "d": 4.2, "roof": &"terracotta"},
		{"name": "ForegroundEast", "pos": Vector3(19.4, -1.55, 13.5), "w": 6.0, "d": 4.2, "roof": &"slate"},
	]
	for spec in fg_specs:
		var fg := Buildings.new()
		fg.name = spec.name
		fg.position = spec.pos
		add_child(fg)
		fg.build_foreground_roof(spec.w, spec.d, spec.roof)
		_fg_buildings.append(fg)


func _build_railings_and_lights() -> void:
	# True 3D wrought-iron terrace balustrades along every elevation drop-off!
	for x in [-14.4, -11.55, -8.7, -6.7, 0.85, 3.0]:
		glb(GLB_IRON_FENCE, Vector3(x, 1.5, -1.62), 0.0, Vector3(0.96, 1.0, 1.0))
	for x in [-3.05, 5.8, 8.65, 11.0]:
		glb(GLB_IRON_FENCE, Vector3(x, 3.0, -7.32), 0.0, Vector3(0.96, 1.0, 1.0))
	for x in [-14.15, -8.8, -2.3, 0.65, 3.6]:
		glb(GLB_IRON_FENCE, Vector3(x, 0.0, 6.52), 0.0, Vector3(0.96, 0.96, 1.0))
	for p in [Vector2(-23.2, 6.2), Vector2(-20.1, 6.2), Vector2(18.0, 6.8), Vector2(21.1, 6.8)]:
		glb(GLB_WOOD_FENCE, Vector3(p.x, 0.0, p.y))
		obstacle(p, Vector2(2.9, 0.2))

	# True 3D wrought-iron & oak street lamps glowing softly by day and blazing warmly at dusk/night!
	var lamps: Array[Vector3] = [
		Vector3(-15.4, 0.0, 1.2),
		Vector3(-13.38, 0.0, 6.36),
		Vector3(3.6, 0.0, 1.6),
		Vector3(5.1, 0.0, 6.15),
		Vector3(-15.0, 1.5, -2.2),
		Vector3(-7.25, 1.5, -1.95),
		Vector3(-7.24, 3.0, -7.63),
		Vector3(11.86, 3.0, -7.66),
		Vector3(16.6, 0.0, 2.4),
	]
	for p in lamps:
		glb(GLB_LAMP, p, 0.0 if p.x < 0.0 else 180.0)
		var l := light(p + Vector3(0.25 if p.x < 0.0 else -0.25, 2.35, 0.25), Color("ffba58"), 1.9, 6.2)
		l.add_to_group(&"town_night_light")
		obstacle(Vector2(p.x, p.z), Vector2(0.32, 0.32))

	# True 3D stone fire braziers guarding the East Welcome Arch
	for bp in [Vector3(19.6, 0.0, 2.5), Vector3(19.6, 0.0, 6.5)]:
		glb(GLB_BRAZIER, bp)
		var bl := light(bp + Vector3(0.0, 2.35, 0.25), Color("ff8c34"), 2.2, 6.4)
		bl.add_to_group(&"town_night_light")
		obstacle(Vector2(bp.x, bp.z), Vector2(0.75, 0.70))

	# True 3D catenary lantern garlands strung overhead!
	for g in [Vector3(-9.2, 3.65, 0.5), Vector3(-3.0, 4.66, -1.38), Vector3(1.5, 5.95, -7.05)]:
		var garland := glb(GLB_GARLAND, g)
		# Keep the lowest pendant above the leader's face at the split.
		if is_equal_approx(g.x, _ground.LOWER.x):
			garland.scale.y = 0.82
		for mesh: MeshInstance3D in garland.find_children("*", "MeshInstance3D", true, false):
			if not mesh.mesh:
				continue
			for surface_index in mesh.mesh.get_surface_count():
				var source := mesh.get_active_material(surface_index) as BaseMaterial3D
				if source == null or not source.emission_enabled:
					continue
				var glass := source.duplicate() as BaseMaterial3D
				mesh.set_surface_override_material(surface_index, glass)
				_garland_glass.append(glass)
				_garland_emission.append(glass.emission_energy_multiplier)


func _build_plaza_and_waterfront() -> void:
	# 1. Carved limestone fountain with a flush matte apron and quieter water.
	var fpos := Vector3(-9.2, 0.0, 3.35)
	var fountain := glb(GLB_FOUNTAIN, fpos)
	fountain.name = "PlazaFountain3D"
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/plaza_fountain_water.gdshader")
	for geometry: MeshInstance3D in fountain.find_children("*", "MeshInstance3D", true, false):
		if geometry.mesh == null:
			continue
		for surface_index in geometry.mesh.get_surface_count():
			var source := geometry.get_active_material(surface_index)
			if source != null and source.resource_name == "M_WaterQuietCopperBasin":
				geometry.set_surface_override_material(surface_index, water)
	obstacle(Vector2(fpos.x, fpos.z - 0.1), Vector2(2.65, 2.05))
	var fl := light(fpos + Vector3(0.0, 1.35, 0.25), Color("a3c3ac"), 0.38, 2.40)
	fl.add_to_group(&"town_night_light")
	_build_fountain_particles(fpos + Vector3(0.0, 1.85, 0.05))

	# 2. True 3D Notice Kiosk, Market Stall, Supply Wagon, Stone Well & Street Furniture
	glb(GLB_NOTICE, Vector3(-6.52, 0.0, 3.35)).name = "PlazaNotices"
	obstacle(Vector2(-6.52, 3.35), Vector2(2.08, 0.56))

	glb(GLB_MARKET, Vector3(-13.1, 0.0, 0.95)).name = "PlazaMarketStall"
	obstacle(Vector2(-13.1, 0.75), Vector2(3.45, 1.35))

	glb(GLB_WAGON, Vector3(-15.8, 0.0, 5.35), -8.0).name = "SupplyWagon"
	obstacle(Vector2(-15.8, 5.25), Vector2(3.05, 1.45))

	glb(GLB_WELL, Vector3(-20.2, 0.0, 5.25)).name = "VillageWell"
	obstacle(Vector2(-20.2, 5.05), Vector2(2.2, 1.55))

	for b in [Vector3(1.8, 0.0, 5.97), Vector3(-2.96, 1.5, -5.63)]:
		glb(GLB_BENCH, b)
		obstacle(Vector2(b.x, b.z), Vector2(1.75, 0.65))

	for pl in [Vector3(-10.8, 0.0, 1.16), Vector3(-7.5, 0.0, 1.16), Vector3(-0.1, 0.0, 6.1),
			Vector3(3.85, 0.0, 6.1), Vector3(-13.8, 1.5, -2.35), Vector3(3.25, 1.5, -2.11),
			Vector3(16.8, 0.0, 5.8)]:
		glb(GLB_PLANTER, pl)
		obstacle(Vector2(pl.x, pl.z), Vector2(1.82, 0.45))

	glb(GLB_CRATES, Vector3(-22.8, 0.0, 5.32), 12.0)
	obstacle(Vector2(-22.8, 5.32), Vector2(2.0, 0.96))

	# 3D Floating Water Lilies & Pink Lotus Blossoms across the turquoise pond!
	for i in 10:
		var pts := [Vector2(-2.6, 9.8), Vector2(-0.8, 11.1), Vector2(2.6, 8.2),
			Vector2(4.4, 10.6), Vector2(7.6, 9.4), Vector2(10.8, 8.1),
			Vector2(12.6, 10.7), Vector2(6.4, 15.2), Vector2(3.5, 17.3), Vector2(0.3, 10.2)]
		var lp: Vector2 = pts[i]
		glb(GLB_LILY, Vector3(lp.x, _ground.WATER_Y + 0.02, lp.y), float(i * 43), Vector3.ONE * (0.95 + 0.25 * (i % 3)))

	# 3D Flowering Shrubs & Ferns softening corners across all elevations
	for i in 7:
		var fbs := [Vector3(-17.85, 0.0, 5.8), Vector3(-3.85, 0.0, 6.39), Vector3(4.92, 0.0, 1.55),
			Vector3(16.2, 0.0, 1.4), Vector3(17.8, 0.0, 6.1), Vector3(-15.0, 3.0, -11.45),
			Vector3(11.75, 3.0, -10.7)]
		glb(GLB_BUSH, fbs[i], float(i * 15 - 25), Vector3.ONE * 0.85)
	for i in 5:
		var fns := [Vector3(-21.6, 0.0, 4.8), Vector3(-15.8, 0.0, -1.1), Vector3(16.0, 0.0, -2.0),
			Vector3(22.4, 0.0, 2.2), Vector3(22.6, 0.0, 6.8)]
		glb(GLB_FERN, fns[i], float(i * 73), Vector3.ONE * 1.05)

	# 4. East Forest Welcome Arch (True 3D GLB!) & Glowwood Trail Exit
	var arch_pos := Vector3(21.4, 0.0, 4.6)
	glb(GLB_WELCOME_ARCH, arch_pos, 90.0).name = "EastWelcomeArch"
	var al := light(arch_pos + Vector3(-0.35, 3.05, 0.0), Color("ffba58"), 2.1, 6.8)
	al.add_to_group(&"town_night_light")

	var sign_pos := Vector3(20.1, 0.0, 3.15)
	glb(GLB_SIGNPOST, sign_pos, -15.0)
	obstacle(Vector2(sign_pos.x, sign_pos.z), Vector2(0.45, 0.40))
	_actions.point(&"field", Vector3(20.6, 0.0, 4.6), "前往荧光林道", 2.55)


func _build_fountain_particles(at: Vector3) -> void:
	var spray := CPUParticles3D.new()
	spray.name = "FountainSpray"
	spray.position = at
	spray.amount = 28
	spray.lifetime = 0.57
	spray.preprocess = 0.57
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	spray.emission_sphere_radius = 0.066
	spray.direction = Vector3.UP
	spray.spread = 38.0
	spray.initial_velocity_min = 0.97
	spray.initial_velocity_max = 1.82
	spray.gravity = Vector3(0.0, -7.8, 0.0)
	spray.scale_amount_min = 0.021
	spray.scale_amount_max = 0.037
	var drop := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("a9c6bc")
	drop.material = mat
	spray.mesh = drop
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)


func _build_people() -> void:
	# 5 Outdoor 2D Pixel NPCs standing in the 100% True-3D World!
	_actions.npc(&"npc_baker", Vector3(-12.6, 1.5, -3.55), 2.15)
	_actions.npc(&"npc_bard", Vector3(2.8, 0.0, 1.65), 2.05)
	_actions.npc(&"npc_blacksmith", Vector3(-17.45, 0.0, -0.05), 2.35)
	_actions.npc(&"npc_flower_girl", Vector3(-1.97, 0.0, 5.95), 2.05)
	_actions.npc(&"npc_old_sage", Vector3(17.4, 0.0, 3.35), 2.15)

	# In-world Cutaway Tavern NPC + Return7 Toast interaction
	var inside_only := func() -> bool: return _tavern != null and _tavern.is_open
	_actions.npc(&"npc_innkeeper", _tavern.world_innkeeper_pos(), 2.75, inside_only)
	_actions.point(&"toast", _tavern.world_toast_pos() + Vector3(0.0, 0.0, 0.25), "举杯", 2.25,
		Callable(), inside_only)


func _sunlight_pollen_and_rain() -> void:
	_sunbeam_material = ShaderMaterial.new()
	_sunbeam_material.shader = preload("res://shaders/sunbeams.gdshader")
	for at in [
		Vector3(-13.5, 6.4, -3.2),
		Vector3(-5.5, 6.0, 1.2),
		Vector3(9.6, 6.5, -3.4),
		Vector3(15.2, 6.0, 1.5),
	]:
		var shaft := surface(at, Vector2(4.6, 15.5), _sunbeam_material, true)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaft.rotation_degrees.z = 30.0
		_sunbeam_nodes.append(shaft)

	_pollen = CPUParticles3D.new()
	_pollen.name = "Pollen"
	_pollen.position = Vector3(0.0, 3.2, -2.0)
	_pollen.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pollen.emission_box_extents = Vector3(24.0, 3.8, 22.0)
	_pollen.amount = 180
	_pollen.lifetime = 7.4
	_pollen.preprocess = 7.4
	_pollen.direction = Vector3.UP
	_pollen.spread = 70.0
	_pollen.initial_velocity_min = 0.09
	_pollen.initial_velocity_max = 0.22
	_pollen.gravity = Vector3(0.05, -0.05, 0.0)
	_pollen.scale_amount_min = 0.018
	_pollen.scale_amount_max = 0.048
	_pollen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var speck := QuadMesh.new()
	var dust := StandardMaterial3D.new()
	dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.albedo_color = Color(2.1, 1.92, 1.25)
	speck.material = dust
	_pollen.mesh = speck
	add_child(_pollen)

	# Slanted 3D Pixel Rain Streaks for Rainy Night mode (Hotkey T)!
	_rain = CPUParticles3D.new()
	_rain.name = "NightRain"
	_rain.position = Vector3(0.0, 12.0, 0.0)
	_rain.emitting = false
	_rain.amount = 340
	_rain.lifetime = 1.15
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(16.0, 1.5, 14.0)
	_rain.direction = Vector3(-0.18, -1.0, 0.04).normalized()
	_rain.spread = 2.5
	_rain.initial_velocity_min = 14.5
	_rain.initial_velocity_max = 18.5
	_rain.gravity = Vector3.ZERO
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drop := BoxMesh.new()
	drop.size = Vector3(0.022, 0.58, 0.022)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.albedo_color = Color(0.74, 0.88, 1.0, 0.44)
	drop.material = drop_mat
	_rain.mesh = drop
	_rain.rotation_degrees.z = -10.0
	add_child(_rain)


## Seamless Hotkey-5 warp directly into the in-world cutaway Grand Tavern!
func teleport_to_tavern_inside(instant := false) -> void:
	_party.position = _tavern.to_global(Vector3(0.45, 0.05, 0.45))
	_party.reset_formation(Vector3(-0.75, 0.0, 0.66))
	_enter_tavern_cutaway(instant, not instant)
	_camera.snap_to_target()


func _enter_tavern_cutaway(instant: bool, play_door_sfx: bool) -> void:
	if play_door_sfx:
		AudioManager.play_sfx(&"sfx_door_open")
	_tavern.set_cutaway(true, instant)
	GameManager.current_location = &"tavern"
	var dur := 0.0 if instant else CutawayTavern.CUTAWAY_DURATION
	_camera.focus_zoom(21.5, dur)
	_camera.set_focus_bias(Vector3(0.0, 0.15, -0.95), dur)
	var p: Dictionary = MODE_PRESETS[time_mode]
	_tween_atmosphere(p.sun_energy * 0.50, p.ambient_energy * 0.72, dur)
	AudioManager.play_bgm(&"bgm_tavern_cozy", 0.0 if instant else 0.65)
	AudioManager.play_ambience(&"sfx_fire_crackle", 0.0 if instant else 0.55)


func _exit_tavern_cutaway(instant: bool) -> void:
	AudioManager.play_sfx(&"sfx_door_open", -4.0)
	_tavern.set_cutaway(false, instant)
	GameManager.current_location = &"town"
	var dur := 0.0 if instant else CutawayTavern.CUTAWAY_DURATION
	_camera.focus_zoom(_camera.default_fov, dur)
	_camera.set_focus_bias(Vector3.ZERO, dur)
	var p: Dictionary = MODE_PRESETS[time_mode]
	_tween_atmosphere(p.sun_energy, p.ambient_energy, dur)
	AudioManager.play_bgm(&"bgm_town_forest", 0.0 if instant else 0.65)
	AudioManager.play_ambience(&"sfx_waterwheel_ambience", 0.0 if instant else 0.55)


func _tween_atmosphere(sun_energy: float, ambient_energy: float, duration: float) -> void:
	if _atmosphere_tween:
		_atmosphere_tween.kill()
	var sun: DirectionalLight3D = $Sun
	var env: Environment = $World.environment
	if duration <= 0.0:
		sun.light_energy = sun_energy
		env.ambient_light_energy = ambient_energy
		return
	_atmosphere_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_atmosphere_tween.tween_property(sun, "light_energy", sun_energy, duration)
	_atmosphere_tween.tween_property(env, "ambient_light_energy", ambient_energy, duration)


func _build_quay() -> void:
	var y: float = _ground.QUAY_Y
	# Lakeside Ferry Shelter Pavilion over the wooden jetty + moored 3D wooden skiff boat!
	glb(GLB_DOCK_PAVILION, Vector3(-1.45, y, 14.2)).name = "QuayFerryPavilion"
	var dock_l := light(Vector3(-0.1, y + 2.25, 15.2), Color("ffba58"), 2.2, 7.2)
	dock_l.add_to_group(&"town_night_light")

	_boat = glb(GLB_BOAT, Vector3(2.15, _ground.WATER_Y - 0.02, 13.65), -14.0)
	_boat.name = "PondBoat"
	var boat_l := light(Vector3(3.55, _ground.WATER_Y + 1.05, 13.95), Color("ffba58"), 1.35, 4.8)
	boat_l.add_to_group(&"town_night_light")

	for cargo in [Vector2(-14.2, 8.25), Vector2(-13.95, 14.45), Vector2(-5.25, 11.6)]:
		glb(GLB_CRATES, Vector3(cargo.x, y, cargo.y), cargo.x * 9.0)
		obstacle(cargo, Vector2(2.1, 1.05))
	for barrel in [Vector2(-11.35, 14.6), Vector2(-14.45, 16.45)]:
		glb(GLB_CRATES, Vector3(barrel.x, y, barrel.y), 95.0, Vector3.ONE * 0.78)
		obstacle(barrel, Vector2(1.55, 0.74))
	for lp in [Vector2(-7.96, 7.25), Vector2(-4.42, 16.45), Vector2(-15.0, 12.8)]:
		glb(GLB_LAMP, Vector3(lp.x, y, lp.y))
		obstacle(lp, Vector2(0.32, 0.32))
		var l := light(Vector3(lp.x + 0.35, y + 2.32, lp.y + 0.25), Color("ffb454"), 2.1, 6.8)
		l.add_to_group(&"town_night_light")
	for z in [10.2, 13.8, 16.95]:
		glb(GLB_GRASS, Vector3(-15.15, y, z), z * 23.0, Vector3.ONE * 1.15)
		glb(GLB_BUSH, Vector3(-14.6, y, z + 0.35), z * 17.0, Vector3.ONE * 0.65)
	glb(GLB_SIGNPOST, Vector3(-9.48, y, 9.42), 18.0)
	obstacle(Vector2(-9.48, 9.42), Vector2(0.38, 0.35))
	_tree3d(GLB_WILLOW, -6.25, 18.85, -0.85, 0.92, 145.0)
	_tree3d(GLB_WILLOW, 6.6, 19.2, -0.85, 1.15, -35.0)
	for x in [-14.0, -11.2, -8.4, -5.6]:
		glb(GLB_GRASS, Vector3(x + 0.3, y, 17.3), x * 19.0, Vector3.ONE * 1.10)


func _build_north_paths() -> void:
	var y: float = _ground.RIDGE_Y
	# Northwest Herb Garden: 3D Timber Herb-Drying Racks + Flower Bushes!
	for pos in [Vector2(-14.9, -15.7), Vector2(-12.85, -15.7), Vector2(-14.9, -11.7)]:
		glb(GLB_HERB_RACK, Vector3(pos.x, 3.0, pos.y))
		glb(GLB_GRASS, Vector3(pos.x, 3.0, pos.y + 0.45), pos.x * 11.0, Vector3.ONE * 1.05)
		obstacle(pos, Vector2(1.9, 0.85))

	preload("res://scripts/scenes/ridge_waymarks.gd").install(self, _ground.GARDEN, y)
	for p in [Vector3(11.75, 3.0, -13.0),
			Vector3(-13.9, y, -20.2), Vector3(12.95, y, -19.35)]:
		glb(GLB_SIGNPOST, p, p.x * 7.0)
		obstacle(Vector2(p.x, p.z), Vector2(0.4, 0.32))

	for p in [Vector3(-12.2, 3.0, -17.9), Vector3(8.5, 3.0, -17.5),
			Vector3(-14.6, y, -24.6), Vector3(15.3, y, -22.0)]:
		glb(GLB_LAMP, p, 0.0 if p.x < 0.0 else 180.0)
		obstacle(Vector2(p.x, p.z), Vector2(0.32, 0.32))
		var l := light(p + Vector3(0.0, 2.34, 0.28), Color("ffbc64"), 2.0, 6.4)
		l.add_to_group(&"town_night_light")

	# North Ridge Overlook Forest Shrine + Scenic Park Benches!
	var shrine := glb(GLB_SHRINE, Vector3(10.6, y, -24.42))
	shrine.name = "ForestShrine"
	preload("res://scripts/scenes/ridge_shrine.gd").install(shrine, _actions)
	obstacle(Vector2(10.6, -24.42), Vector2(1.8, 0.92))
	var sl := light(Vector3(10.6, y + 1.25, -23.6), Color("ffac47"), 2.2, 5.2)
	sl.add_to_group(&"town_night_light")

	for spot in [Vector2(13.8, -24.42), Vector2(-12.4, -24.25)]:
		glb(GLB_BENCH, Vector3(spot.x, y, spot.y))
		obstacle(spot, Vector2(2.1, 0.61))

	# Soft organic northern cliff rim bushes & recessed valley pines breaking up the straight horizon line!
	for x in [-15.6, -13.1, -10.2, -7.4, -4.2, -1.6, 1.4, 4.2, 7.1, 9.25, 12.04, 15.2]:
		glb(GLB_GRASS, Vector3(x, y, -25.65), x * 29.0, Vector3.ONE * 1.15)
		glb(GLB_BUSH, Vector3(x - 0.35, y - 0.08, -26.25), x * 11.0, Vector3.ONE * 0.95)
	for px in [-14.2, -10.4, -5.2, -1.2, 2.8, 6.8, 12.6]:
		_tree3d(GLB_PINE if int(absf(px)) % 2 == 0 else GLB_OAK, px, -28.4, 1.15, 1.02, px * 23.0)

	for x in [-4.25, -1.5, 1.25, 4.0, 6.75]:
		glb(GLB_WOOD_FENCE, Vector3(x, y, -22.05))
		glb(GLB_GRASS, Vector3(x, y, -22.35), x * 31.0, Vector3.ONE * 1.0)

	for t in [
		{"s": GLB_MAPLE, "p": Vector3(-16.85, y, -23.86)},
		{"s": GLB_BLOSSOM, "p": Vector3(-15.15, y, -19.7)},
		{"s": GLB_OAK, "p": Vector3(-7.0, y, -25.64)},
		{"s": GLB_MAPLE, "p": Vector3(4.2, y, -25.64)},
		{"s": GLB_BLOSSOM, "p": Vector3(16.72, y, -24.6)},
	]:
		var pos: Vector3 = t.p
		_tree3d(t.s, pos.x, pos.z, pos.y, 1.06, sin(pos.x) * 18.0)
		if pos.z > -25.0:
			obstacle(Vector2(pos.x, pos.z), Vector2(0.8, 0.72))

	# Dramatic sculpted 3D granite outcrops framing the northern overlook cliffs
	glb(GLB_ROCK_TALL, Vector3(-18.2, y - 0.6, -24.8), 25.0, Vector3.ONE * 1.1)
	glb(GLB_ROCK_TALL, Vector3(17.8, y - 0.6, -24.2), -30.0, Vector3.ONE * 1.15)


func _build_snow_trail_gate() -> void:
	# A blue trail light picks out the passage without moving the existing shrine/paths.
	var h: float = _ground.RIDGE_Y
	var at := Vector3(-1.95, h, -24.65)
	var route_lamp := glb(GLB_LAMP, at)
	route_lamp.name = "NorthTrailLamp"
	obstacle(Vector2(at.x, at.z), Vector2(0.32, 0.32))
	var trail_light := light(at+Vector3(0.25,2.12,0.41), Color("a5d3ff"), 1.46, 4.0)
	trail_light.add_to_group(&"town_night_light")
	var board := Label3D.new()
	board.name = "SnowTrailWaymark"
	board.text = "初雪林道"
	board.font_size = 40
	board.pixel_size = 0.0063
	board.outline_size = 7
	board.modulate = Color("d5eeff")
	board.outline_modulate = Color("202d40")
	board.position = at + Vector3(0.03,1.12,0.28)
	add_child(board)
	_actions.point(&"snow_ridge_gate", Vector3(-0.95,h,-24.12), "前往初雪林道", 1.68,
		func(): GameManager.travel_to(&"snow_trail",0,&"from_ridge"))


func _frame_terraces() -> void:
	# Authentic Octopath II handling: NEVER tilt the camera steeply top-down (which flattens 2D sprites!).
	# Instead, keep the heroic diorama pitch locked at _camera.pitch_degrees, elevate the northern ridge,
	# and smoothly fade any occluding building to translucent whenever heroes walk directly behind its roof!
	var p := _party.position
	if _bakery:
		var behind_bakery := (p.z < -7.6 and p.z > -17.5 and p.x > -17.2 and p.x < -5.2)
		_bakery.set_occlude_fade(behind_bakery)
	if _tavern:
		var behind_tavern: bool = (not _tavern.is_open and p.z < -19.5 and p.x > -7.5 and p.x < 10.8)
		_tavern.set_occlude_fade(behind_tavern)
	if _watermill:
		var behind_mill := (p.z < -4.5 and p.z > -13.5 and p.x > 3.2 and p.x < 12.2)
		_watermill.set_occlude_fade(behind_mill)
	if _smithy:
		var behind_smithy := (p.z < -3.6 and p.z > -11.5 and p.x < -15.5)
		_smithy.set_occlude_fade(behind_smithy)
	for fg in _fg_buildings:
		var rel := p - fg.position
		var behind_fg := (rel.z < -1.0 and rel.z > -15.5 and absf(rel.x) < 6.4 and p.y < fg.position.y + 2.8)
		fg.set_occlude_fade(behind_fg)

	var bridge := smoothstep(3.2, 7.5, p.x) * (1.0 - smoothstep(14.0, 18.0, p.x))
	_camera.focus_margin = 2.35 + 2.8 * bridge * smoothstep(0.0, 3.5, p.z)
	var cam := _camera.camera
	cam.rotation_degrees.x = _camera.pitch_degrees
	cam.position = cam.basis.z * _camera.distance
