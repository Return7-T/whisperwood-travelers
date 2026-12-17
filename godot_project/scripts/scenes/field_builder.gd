extends "res://scripts/scenes/stage.gd"
## Glowwood Trail (荧光林道) — 100% True-3D Blender HD-2D Forest Canyon + 2D Pixel Actors!
## Descend from the ranger station, cross the twin-waterfall gorge, climb past the ancient
## watchtower & bioluminescent ruins, and enter the hollow tree sanctuary or summit Boss gate.

const Patrol := preload("res://scripts/exploration/field_patrol.gd")
const Landmarks := preload("res://scripts/scenes/field_landmarks.gd")
const VEIL_SHADER := preload("res://shaders/waterfall_veil.gdshader")

# ── True-3D Blender Forest, Ruin & Flora Kit ──
const GLB_PINE := preload("res://assets/models/town/tree_pine_forest.glb")
const GLB_OAK := preload("res://assets/models/town/tree_oak_green.glb")
const GLB_CLIFF_PINES := preload("res://assets/models/field/tree_cliff_pines.glb")
const GLB_DEAD_TREE := preload("res://assets/models/field/tree_dead_mossy.glb")

const GLB_MUSHROOM := preload("res://assets/models/field/prop3d_glow_mushroom_dome.glb")
const GLB_MUSHROOM_TALL := preload("res://assets/models/field/prop3d_glow_mushroom_tall.glb")
const GLB_CRYSTAL_FLORA := preload("res://assets/models/field/prop3d_glow_crystal_flora.glb")

const GLB_CAULDRON := preload("res://assets/models/field/prop3d_camp_cauldron.glb")
const GLB_WAGON := preload("res://assets/models/town/prop3d_wagon.glb")
const GLB_IRON_FENCE := preload("res://assets/models/town/prop3d_iron_fence.glb")
const GLB_VINE_LANTERN := preload("res://assets/models/field/prop3d_vine_lantern.glb")
const GLB_RUIN_ARCH := preload("res://assets/models/field/prop3d_ruin_arch.glb")
const GLB_RUNE_OBELISK := preload("res://assets/models/field/prop3d_rune_obelisk.glb")
const GLB_BOULDER := preload("res://assets/models/town/cliff_boulder_moss.glb")
const GLB_GORGE_SHELF := preload("res://assets/models/field/gorge_shelf_strata.glb")
const GLB_GORGE_LANTERNCAP := preload("res://assets/models/field/gorge_lanterncap_cluster.glb")
const GLB_TRAIL_SHADEBELL := preload("res://assets/models/field/gorge_shadebell_cluster.glb")
const GLB_FERN := preload("res://assets/models/town/foliage_fern_tuft.glb")
const GLB_BUSH := preload("res://assets/models/town/foliage_bush_flower.glb")
const GLB_GRASS := preload("res://assets/models/town/foliage_grass_cluster.glb")
const GLB_LILY := preload("res://assets/models/town/water_lily_3d.glb")
const GLB_SIGNPOST := preload("res://assets/models/town/prop3d_signpost.glb")
const GLB_CHEST := preload("res://assets/models/field/prop3d_treasure_chest.glb")
const GLB_BENCH := preload("res://assets/models/town/prop3d_bench.glb")
const GLB_CRATES := preload("res://assets/models/town/prop3d_crates_barrels.glb")
const GLB_PATH_SIGN := preload("res://assets/models/field/prop3d_direction_post.glb")
const GLB_SHRINE := preload("res://assets/models/town/prop3d_shrine.glb")
const GLB_MILESTONE := preload("res://assets/models/field/prop3d_milestone.glb")

const CLIFF_MAT := preload("res://resources/materials/hd2d_v4/v4_cliff_rock.tres")
const CLIFF_PIXEL_FACE := preload("res://assets/textures/tex_cliff_rock_face.png")
const CARVED_MAT := preload("res://resources/materials/tex_ruin_carved_floor.tres")
const ASHLAR_MAT := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const BARK_MAT := preload("res://resources/materials/hd2d_v4/v4_bark_gnarled.tres")
const POTION_ICON := preload("res://assets/ui/icon_potion.png")

const RETURN_SIGN := Vector3(-33.6, 3.16, 17.15)
const CAMP_FIRE := Vector3(-20.8, 3.16, 15.25)
const CHEST_POS := Vector3(32, 3.16, 8.2)
const BOSS_GATE := Vector3(35, 6.44, -20.8)

var _cliff_rock: StandardMaterial3D
var _carved_stone: StandardMaterial3D
var _ashlar_stone: StandardMaterial3D
var _wood_log: StandardMaterial3D
var _camp_light: OmniLight3D
var _beacon_light: OmniLight3D
var _chest_node: Node3D
var _chest_light: OmniLight3D
var _chest_sparkles: GPUParticles3D
var _scenic_zone: StringName = &"trail"
var _elapsed := 0.0

@onready var _ground := $Ground
@onready var _party: PartyController = $Party
@onready var _camera: HD2DCameraRig = $CameraRig
@onready var _actions := $Interactions
@onready var _patrols: Node3D = $Patrols


func _ready() -> void:
	vignette()
	_atmosphere()
	_cliff_rock = _pbr_mat(CLIFF_MAT, Color("7e9395"), 3.2)
	_carved_stone = _pbr_mat(CARVED_MAT, Color("99b0a6"), 2.6)
	_ashlar_stone = _pbr_mat(ASHLAR_MAT, Color("96a49e"), 2.8)
	_wood_log = _pbr_mat(BARK_MAT, Color("8e6d54"), 2.4)

	_backdrop_and_woods()
	_sky_gorge_and_waterfalls()
	_west_ranger_camp()
	_watchtower_plaza()
	_east_ruin_cloister_and_chest()
	_bioluminescent_flora_and_lanterns()
	_fireflies()
	_spawn_patrols()
	_register_interactions()

	_party.ground_height = _ground.height_at
	_party.surface_at = _ground.surface_at
	_party.position.y = _ground.height_at(_party.position.x, _party.position.z)
	_party.reset_formation(Vector3(-1.0, 0.0, 0.12))
	_update_scenic_camera(true)
	_camera.snap_to_target()


func _process(delta: float) -> void:
	_elapsed += delta
	if _camp_light:
		_camp_light.light_energy = 5.2 + 0.65 * sin(_elapsed * 7.8) + 0.30 * sin(_elapsed * 16.3)
	if _beacon_light:
		_beacon_light.light_energy = 6.8 + 0.55 * sin(_elapsed * 2.6) + 0.25 * sin(_elapsed * 6.4)
	if _chest_light and not GameManager.field_chest_opened:
		_chest_light.light_energy = 3.1 + 0.65 * sin(_elapsed * 3.1)
	_update_scenic_camera()


func _update_scenic_camera(instant := false) -> void:
	var p := _party.position
	var zone := &"trail"
	if p.x < -18 and p.z > 12:
		zone = &"camp"
	elif p.x > -12.5 and p.x < -5.1 and p.z > 7.2:
		zone = &"overlook"
	elif p.x > -7.2 and p.x < 6.4:
		zone = &"gorge"
	elif p.x > 11.5 and p.x < 20.9 and p.z > -5.85 and p.z < -4.2:
		zone = &"bridge_view"
	elif p.x > 15.8 and p.x < 24.2 and p.z > -14.65 and p.z < -13.6:
		zone = &"tower_view"
	elif p.x > 11.5 and p.x < 24.4 and p.z < -10.3:
		zone = &"watchtower"
	elif p.x > 11.5 and p.x < 25.5 and p.z < 3.6:
		zone = &"ascent"
	elif p.x >= 28 and p.z < -13.6:
		zone = &"summit"
	elif p.x >= 26 and p.z > 6.5:
		zone = &"hollow"
	if zone == _scenic_zone and not instant:
		return
	_scenic_zone = zone
	var dur := 0.0 if instant else 0.72
	match zone:
		&"camp":
			_camera.set_focus_bias(Vector3(0, 0.55, -0.95), dur)
			_camera.focus_zoom(26, dur)
		&"gorge":
			_camera.set_focus_bias(Vector3(0.0, 1.55, -1.6), dur)
			_camera.focus_zoom(26.4, dur)
		&"overlook":
			_camera.set_focus_bias(Vector3(3.8, 0, -4.75), dur)
			_camera.focus_zoom(36.5, dur)
		&"bridge_view":
			_camera.set_focus_bias(Vector3(-4.5, -1.4, 3.0), dur)
			_camera.focus_zoom(35.7, dur)
		&"tower_view":
			_camera.set_focus_bias(Vector3(0.8, -1.7, 4.6), dur)
			_camera.focus_zoom(36.5, dur)
		&"ascent":
			_camera.set_focus_bias(Vector3(0, 1.05, -2.45), dur)
			_camera.focus_zoom(31.75, dur)
		&"watchtower":
			_camera.set_focus_bias(Vector3(0.2, 2.45, -1.7), dur)
			_camera.focus_zoom(32.5, dur)
		&"summit":
			_camera.set_focus_bias(Vector3(0, 1.45, -1.2), dur)
			_camera.focus_zoom(27, dur)
		&"hollow":
			_camera.set_focus_bias(Vector3(0.55, 0.25, 0), dur)
			_camera.focus_zoom(21.5, dur)
		_:
			_camera.set_focus_bias(Vector3.ZERO, dur)
			_camera.focus_zoom(_camera.default_fov, dur)


func _atmosphere() -> void:
	# Crisp breathable Octopath II twilight forest lighting (clean depth mist, zero muddy grey haze!)
	lighting(Color("4c7b84"), Color("a6daf0"), 0.82)
	$Sun.rotation_degrees = Vector3(-42.0, -128.0, 0.0)
	$Sun.directional_shadow_max_distance = 80.0
	var env: Environment = $World.environment
	env.background_color = Color("0c1b26")
	env.ambient_light_energy = 0.66
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.92
	env.adjustment_contrast = 1.08
	env.adjustment_brightness = 1.00
	env.ssao_enabled = true
	env.ssao_radius = 1.25
	env.ssao_intensity = 1.95
	env.glow_enabled = true
	env.glow_intensity = 0.68
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 1.02
	env.fog_enabled = true
	env.fog_light_color = Color("3a6e76")
	env.fog_density = 0.0042
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0095
	env.volumetric_fog_albedo = Color("46898d")
	env.volumetric_fog_emission = Color("0a222a")
	env.volumetric_fog_emission_energy = 0.24
	env.volumetric_fog_length = 58.0
	env.volumetric_fog_anisotropy = 0.48
	for p in [Vector3(-15, 4.8, 5.1), Vector3(15.4, 3.4, -1.4), Vector3(19.5, 5.6, -10.4),
			Vector3(25.4, 4.5, 5.6), Vector3(23, 6.4, -14.25), Vector3(2.75, 2.1, 12.4)]:
		light(p, Color("8adba4"), 1.75, 7.8)
	light(Vector3(-11.3, 4.88, 16.6), Color("ffb86d"), 2.6, 5.6)


func _pbr_mat(source: StandardMaterial3D, tint: Color, uv_div := 3.0) -> StandardMaterial3D:
	var mat := source.duplicate() as StandardMaterial3D
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE / uv_div
	mat.albedo_color = tint
	mat.roughness = maxf(mat.roughness, 0.94)
	mat.metallic_specular = minf(mat.metallic_specular, 0.05)
	return mat


func _backdrop_and_woods() -> void:
	# Wide panoramic misty twilight woods & waterfall mountain vista spanning the 76m trail.
	var sky := StandardMaterial3D.new()
	sky.albedo_texture = preload("res://assets/backdrops/bg_field_mist_woods.png")
	sky.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color("bdd6da")
	var backdrop := surface(Vector3(2.0, 12.2, -37.5), Vector2(148.0, 55.5), sky, true)
	backdrop.name = "MistBackdrop"
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var rng := RandomNumberGenerator.new()
	rng.seed = 50407
	# Three depth-layered True-3D cupped-leaf forest bands framing the canyon skyline!
	for row in 3:
		var count := 22 if row < 2 else 26
		for i in count:
			var x := -50.0 + i * (100.0 / float(count)) + rng.randf_range(-0.85, 0.85)
			var z := -33.5 + row * 3.1 + rng.randf_range(-0.65, 0.65)
			var y: float = _ground.height_at(x, z)
			var pick := (i + row * 3) % 7
			var scene: PackedScene = GLB_CLIFF_PINES if (pick == 0 or pick == 4) else (
					GLB_DEAD_TREE if pick == 2 else (GLB_OAK if pick == 5 else GLB_PINE))
			var s := rng.randf_range(0.95, 1.38)
			glb(scene, Vector3(x, y - 0.12, z), rng.randf_range(-24.0, 24.0), Vector3.ONE * s)

	# 3D Forest islands framing trail bends, keeping sightlines clear from both balconies!
	for row in [
		[Vector2(-39, 14), Vector2(-24, 6), 5],
		[Vector2(-37, 9), Vector2(-20, 7), 6],
		[Vector2(-19.4, 2), Vector2(-20.2, 11.9), 4],
		[Vector2(-18, -8), Vector2(-11.4, -7.8), 3],
		[Vector2(-41, 26.5), Vector2(-7, 28.4), 9],
		[Vector2(10, -22), Vector2(27.2, -23.4), 5],
		[Vector2(26.8, -25.4), Vector2(42, -26.4), 5],
		[Vector2(40.9, -22), Vector2(42.2, -12.5), 4],
		[Vector2(28.6, -5.5), Vector2(39.8, -6.8), 4],
		[Vector2(27.4, 3.5), Vector2(40, 3.2), 5],
		[Vector2(37.8, 6.2), Vector2(39, 12), 3],
		[Vector2(29.5, 19.5), Vector2(8, 16.2), 7],
		[Vector2(12, 8.6), Vector2(15.5, 9.6), 3],
		[Vector2(9.45, -15.8), Vector2(-4, -17.5), 5],
		[Vector2(-4, -25.6), Vector2(12.3, -21.35), 7],
		[Vector2(8.4, -21.4), Vector2(10.25, -14.55), 3],
		[Vector2(27.65, -11), Vector2(27.34, 5.6), 5],
		[Vector2(7, 8.4), Vector2(8.15, 18.8), 5],
		[Vector2(-18.95, -4.45), Vector2(-19.6, 3.55), 3],
		[Vector2(-17.35, -3.55), Vector2(-12.85, -4.95), 3],
	]:
		for i in row[2]:
			var p: Vector2 = row[0].lerp(row[1], float(i) / maxf(1.0, float(row[2] - 1)))
			p.y += rng.randf_range(-0.45, 0.45)
			var scene: PackedScene = [GLB_CLIFF_PINES, GLB_OAK, GLB_PINE, GLB_DEAD_TREE][rng.randi_range(0, 3)]
			var s := rng.randf_range(0.84, 1.18)
			glb(scene, Vector3(p.x, _ground.height_at(p.x, p.y) - 0.08, p.y), rng.randf_range(-24.0, 24.0), Vector3.ONE * s)

	# 3D undergrowth tufts, ferns & wildflower bushes softening trail edges!
	for at in [
		Vector2(-31.5, 15.7), Vector2(-28.2, 21.8), Vector2(-23.5, 21.2),
		Vector2(-17.4, 14.6), Vector2(-15.8, 19.8), Vector2(-12.7, 14.6),
		Vector2(-10.2, 19.5), Vector2(-6.1, 14.45), Vector2(-6, 8.1), Vector2(-11.4, 6.25),
		Vector2(-16.9, -1.4), Vector2(-11.2, -1.35), Vector2(-7.2, 4.8),
		Vector2(6.6, -3.35), Vector2(9, 4.45), Vector2(12.7, -3.55),
		Vector2(16.6, 5.5), Vector2(18.1, 6.2), Vector2(18.2, 10.3),
		Vector2(22.45, 4.8), Vector2(20.1, 12.55), Vector2(26.9, 7.8),
		Vector2(29, 12.45), Vector2(30.8, 7.95), Vector2(35.7, 7.45),
		Vector2(12.2, -5.1), Vector2(17.9, -9.8), Vector2(25.25, -8.9),
		Vector2(12.05, -18.4), Vector2(25.8, -14.35), Vector2(27.4, -20),
		Vector2(29.5, -14.1), Vector2(32.4, -14.6), Vector2(38.95, -18.3),
		Vector2(-17.8, 3.5), Vector2(-17.8, 8.5), Vector2(-17.7, 11.6), Vector2(-14.5, 10.9),
		Vector2(-11.45, 4.16), Vector2(-8.75, 4.8), Vector2(-6.52, 19.8),
		Vector2(26.5, -6.3), Vector2(26.4, -2.85), Vector2(26.8, 1.6),
		Vector2(18.7, -13.14), Vector2(17.8, -3.95), Vector2(12.4, -16.7),
		Vector2(33.6, 12.92), Vector2(35.85, 11.48), Vector2(34.92, 7.25)
	]:
		for i in 2:
			var x: float = at.x + (i - 0.5) * 0.92
			var z: float = at.y + rng.randf_range(-0.36, 0.36)
			var pick := rng.randi_range(0, 2)
			var scene: PackedScene = [GLB_GRASS, GLB_FERN, GLB_BUSH][pick]
			var sc := rng.randf_range(0.75, 1.12) if pick < 2 else rng.randf_range(0.55, 0.78)
			glb(scene, Vector3(x, _ground.height_at(x, z), z), rng.randf_range(0.0, 360.0), Vector3.ONE * sc)


# Only the rocks beside the bridge reuse the earlier pixel texture.
# A surface override keeps the Blender mesh, moss vertex colors, and shared material intact.
func _gorge_boulder(at: Vector3, yaw: float, scale_factor: float) -> void:
	var rock := glb(GLB_BOULDER, at, yaw, Vector3.ONE * scale_factor)
	for mesh: MeshInstance3D in rock.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh:
			continue
		for surface_index in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface_index) as StandardMaterial3D
			if source == null or not (source.resource_name.begins_with("M_CliffRock") or source.resource_name.begins_with("M_RockVCol")):
				continue
			var pixel_stone := source.duplicate() as StandardMaterial3D
			pixel_stone.albedo_texture = CLIFF_PIXEL_FACE
			pixel_stone.uv1_triplanar = true
			pixel_stone.uv1_world_triplanar = true
			pixel_stone.uv1_scale = Vector3.ONE * 0.45
			# The baked V4 normal describes a different pattern.
			pixel_stone.normal_enabled = false
			mesh.set_surface_override_material(surface_index, pixel_stone)


func _sky_gorge_and_waterfalls() -> void:
	# 1. Towering 9.4m Granite Waterfall Canyon Headwall behind the Suspension Bridge!
	var west_massif := block(Vector3(-8.4, 4.5, -11.4), Vector3(7.6, 9.8, 5.6), _cliff_rock)
	west_massif.rotation.x = 0.08
	var outlet := Vector3(-4.82, 3.43, -8.53)
	for side: int in [-1, 1]:
		block(outlet + Vector3(side * 0.56, 0.09, 0), Vector3(0.29, 1.04, 0.74), _ashlar_stone)
	block(outlet + Vector3(0, -0.44, 0), Vector3(1.52, 0.22, 0.88), _ashlar_stone)
	block(outlet + Vector3(0, 0.72, 0), Vector3(1.56, 0.26, 0.92), _carved_stone)
	var shade := _cliff_rock.duplicate() as StandardMaterial3D
	shade.albedo_color = Color("1e3137")
	block(outlet + Vector3(0, 0.29, 0.1), Vector3(0.86, 0.6, 0.1), shade)
	glb(GLB_FERN, Vector3(outlet.x - 0.13, outlet.y + 0.8, outlet.z + 0.34), 15.0, Vector3.ONE * 0.85)
	light(outlet + Vector3(0, 0.78, 1.24), Color("75c7b8"), 1.8, 3.5)

	var east_massif := block(Vector3(6.2, 4.6, -11.8), Vector3(4.2, 10.0, 5.2), _cliff_rock)
	east_massif.rotation = Vector3(0.08, -0.06, -0.08)
	var east_step := block(Vector3(9.0, 2.8, -11.4), Vector3(4.4, 6.2, 5.0), _cliff_rock)
	east_step.rotation = Vector3(0.14, -0.10, -0.16)
	block(Vector3(0.0, 4.2, -12.6), Vector3(11.4, 9.8, 2.8), _cliff_rock)
	block(Vector3(-0.1, 4.8, -10.55), Vector3(1.6, 8.6, 1.4), _cliff_rock)
	var shelf := glb(GLB_GORGE_SHELF, Vector3(-0.06, 0.72, -8.84), 6.0)
	shelf.name = "GorgeStrataSpine"
	glb(GLB_FERN, Vector3(-0.15, 2.85, -8.40), 0.0, Vector3.ONE * 1.25)
	glb(GLB_CLIFF_PINES, Vector3(-0.10, 6.85, -9.75), 10.0, Vector3.ONE * 0.86)

	# Crown the 9.4m sky-high cliffs & east Watchtower flank with 3D pine copses, dead oaks & boulders!
	glb(GLB_CLIFF_PINES, Vector3(-7.8, 9.1, -10.4), -12.0, Vector3.ONE * 1.22)
	glb(GLB_CLIFF_PINES, Vector3(6.2, 9.2, -10.4), 16.0, Vector3.ONE * 1.24)
	glb(GLB_CLIFF_PINES, Vector3(9.1, 5.5, -10.2), -8.0, Vector3.ONE * 1.28)
	glb(GLB_PINE, Vector3(10.6, 5.4, -11.2), 20.0, Vector3.ONE * 1.22)
	glb(GLB_CLIFF_PINES, Vector3(-3.8, 9.0, -12.4), 14.0, Vector3.ONE * 1.12)
	glb(GLB_CLIFF_PINES, Vector3(3.9, 9.0, -12.2), -18.0, Vector3.ONE * 1.16)
	glb(GLB_CLIFF_PINES, Vector3(8.8, 3.10, -8.2), 8.0, Vector3.ONE * 1.26)
	glb(GLB_CLIFF_PINES, Vector3(10.4, 3.10, -9.2), -15.0, Vector3.ONE * 1.18)
	glb(GLB_DEAD_TREE, Vector3(-5.6, 5.1, -8.8), -12.0, Vector3.ONE * 0.92)
	glb(GLB_DEAD_TREE, Vector3(6.4, 5.3, -8.6), 18.0, Vector3.ONE * 0.96)
	for lip_p in [
		Vector3(-4.4, 9.0, -10.6), Vector3(-0.2, 8.3, -9.9), Vector3(4.5, 9.1, -10.6),
		Vector3(-0.15, 3.8, -8.9), Vector3(-4.4, 1.25, -8.2), Vector3(-0.15, 1.20, -8.1),
		Vector3(4.5, 1.25, -8.0), Vector3(8.6, 5.7, -9.4),
		Vector3(9.4, 3.12, -6.2), Vector3(10.5, 3.12, -7.2),
	]:
		if lip_p.x >= 8.6:
			_gorge_boulder(lip_p, lip_p.x * 23.0, 1.10)
		else:
			glb(GLB_BOULDER, lip_p, lip_p.x * 23.0, Vector3.ONE * 1.10)
	for fp in [Vector3(9.6, 3.16, -5.4), Vector3(10.4, 3.16, -6.5)]:
		glb(GLB_FERN, fp, fp.x * 19.0, Vector3.ONE * 1.15)

	# 2. Sky-High Multi-Layer Twin Waterfalls
	_double_cascade("HighSkyFallWest", Vector3(-2.65, 5.10, -9.45), Vector2(3.95, 7.95), 11.0, 0.78, 1.42)
	_double_cascade("HighSkyFallEast", Vector3(2.45, 5.10, -9.45), Vector2(4.35, 7.95), 11.0, 0.84, 1.50)
	_stream_pool("HighPlungePool", Vector3(0.0, 1.20, -7.05), Vector2(10.6, 5.6), Color("589da0"), 1.35)

	_double_cascade("UpperWaterfall", Vector3(-2.45, -0.48, -4.75), Vector2(5.15, 3.75), 14.0, 0.86, 1.46)
	_double_cascade("UpperWaterfallEast", Vector3(2.45, -0.48, -4.75), Vector2(5.15, 3.75), 14.0, 0.92, 1.54)
	glb(GLB_BOULDER, Vector3(-0.1, 1.08, -4.95), 18.0, Vector3.ONE * 1.12)
	glb(GLB_BOULDER, Vector3(-4.35, 1.08, -4.85), -24.0, Vector3.ONE * 1.08)
	glb(GLB_BOULDER, Vector3(4.35, 1.08, -4.85), 32.0, Vector3.ONE * 1.08)

	_stream_pool("BridgePool", Vector3(0.0, -2.15, -0.05), Vector2(10.8, 9.8), Color("4f9498"), 1.05)
	_double_cascade("LowerWaterfall", Vector3(0.0, -2.90, 4.65), Vector2(10.2, 1.95), 16.0, 0.94, 1.48)
	_stream_pool("LowerPool", Vector3(0.0, -3.65, 19.1), Vector2(11.0, 29.8), Color("45858c"), 0.92)

	light(Vector3(0.0, 3.0, -7.8), Color("8ecec7"), 2.1, 8.4)
	light(Vector3(0.0, -0.65, -3.6), Color("7fbdb7"), 1.8, 6.6)
	light(Vector3(0.0, -2.35, 5.4), Color("7db9b4"), 1.25, 5.2)

	_water_mist("HighFallsMist", Vector3(0.0, 1.45, -8.25), Vector3(4.3, 0.38, 0.65), 55, 1.07)
	_water_mist("WaterfallMist", Vector3(0.0, -1.95, -4.15), Vector3(4.3, 0.31, 0.55), 52, 0.96)
	_water_mist("LowerFallsMist", Vector3(0.0, -3.45, 5.25), Vector3(4.1, 0.24, 0.45), 42, 0.86)

	# 3D floating water lilies in lower gorge pool
	for p in [Vector2(-2.9, 6.9), Vector2(2.5, 7.6), Vector2(-1.4, 9.2), Vector2(3.1, 9.6), Vector2(-3.2, 10.8)]:
		glb(GLB_LILY, Vector3(p.x, -3.62, p.y), p.x * 41.0, Vector3.ONE * 1.12)

	# 3. True-3D Gorge Timber Watermill & Rotating 3D Waterwheel
	var mill := Landmarks.new()
	mill.name = "GorgeWatermill"
	mill.position = Vector3(-8.05, 0.0, -3.45)
	add_child(mill)
	mill.build_gorge_watermill()


func _stream_pool(id: String, at: Vector3, size: Vector2, tint: Color, speed: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter(&"base_texture", preload("res://assets/textures/tex_water_clear_deep.png"))
	mat.set_shader_parameter(&"normal_texture", preload("res://assets/textures/normals/tex_water_clear_deep_normal.png"))
	mat.set_shader_parameter(&"uv_scale", size / 3.8)
	mat.set_shader_parameter(&"speed", speed)
	mat.set_shader_parameter(&"ripple_pixels", 1.15)
	mat.set_shader_parameter(&"pond_bank", false)
	mat.set_shader_parameter(&"town_shore_foam", false)
	mat.set_shader_parameter(&"field_gorge_foam", true)
	mat.set_shader_parameter(&"roughness", 0.42)
	mat.set_shader_parameter(&"water_tint", tint)
	mat.set_shader_parameter(&"shallow_tint", Color("3e9a98"))
	mat.set_shader_parameter(&"foam_color", Color("dcf8f6"))
	mat.set_shader_parameter(&"warm_reflect_color", Color("ffb54e"))
	mat.set_shader_parameter(&"warm_reflect_strength", 0.36)
	mat.set_shader_parameter(&"pixel_density", 34.0)
	var mesh := surface(at, size, mat, false)
	mesh.name = id
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _double_cascade(id: String, at: Vector3, size: Vector2, tilt: float,
		core_speed: float, veil_speed: float) -> void:
	var core_mat := ShaderMaterial.new()
	core_mat.shader = FALLS
	core_mat.set_shader_parameter(&"base_texture", preload("res://assets/textures/tex_waterfall_foam.png"))
	core_mat.set_shader_parameter(&"uv_scale", Vector2(maxf(1.2, size.x / 3.2), maxf(1.0, size.y / 2.8)))
	core_mat.set_shader_parameter(&"speed", core_speed)
	var core := surface(at, size, core_mat, true)
	core.name = id
	core.rotation_degrees.x = tilt
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var veil_mat := ShaderMaterial.new()
	veil_mat.shader = VEIL_SHADER
	veil_mat.set_shader_parameter(&"base_texture", preload("res://assets/textures/tex_waterfall_foam.png"))
	veil_mat.set_shader_parameter(&"uv_scale", Vector2(maxf(1.4, size.x / 2.6), maxf(1.2, size.y / 2.4)))
	veil_mat.set_shader_parameter(&"speed", veil_speed)
	veil_mat.set_shader_parameter(&"opacity", 0.52)
	var veil := surface(at + Vector3(0.0, 0.0, 0.24), size * Vector2(1.04, 1.02), veil_mat, true)
	veil.name = id + "Veil"
	veil.rotation_degrees.x = tilt + 2.0
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _water_mist(id: String, at: Vector3, extents: Vector3, count: int, puff_scale := 1.0) -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.84, 0.99, 1.0, 0.40), Color(0.68, 0.95, 0.98, 0.16), Color(0.68, 0.95, 0.98, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	var disc := GradientTexture2D.new()
	disc.gradient = grad
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	disc.width = 32
	disc.height = 32
	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mist_mat.albedo_texture = disc
	mist_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var puff := QuadMesh.new()
	puff.size = Vector2(0.95, 0.95) * puff_scale
	puff.material = mist_mat
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = extents
	proc.direction = Vector3(0.0, 0.85, 0.48)
	proc.spread = 46.0
	proc.initial_velocity_min = 0.52
	proc.initial_velocity_max = 1.25
	proc.gravity = Vector3(0.0, -0.18, 0.14)
	proc.scale_min = 0.72
	proc.scale_max = 1.65
	var particles := GPUParticles3D.new()
	particles.name = id
	particles.position = at
	particles.amount = count
	particles.lifetime = 1.85
	particles.preprocess = 1.85
	particles.process_material = proc
	particles.draw_pass_1 = puff
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-7, -2, -4), Vector3(14, 7, 8))
	add_child(particles)


func _west_ranger_camp() -> void:
	glb(GLB_SIGNPOST, RETURN_SIGN, 8.0, Vector3.ONE * 1.04)
	obstacle(Vector2(RETURN_SIGN.x, RETURN_SIGN.z), Vector2(0.46, 0.42))
	glb(GLB_VINE_LANTERN, Vector3(-31.8, 3.16, 16.35), 0.0, Vector3.ONE * 1.02)
	light(Vector3(-31.5, 5.36, 16.65), Color("ffb652"), 3.2, 6.2)

	# True-3D Forest Ranger Cabin
	var cabin := Landmarks.new()
	cabin.name = "RangerCabin"
	cabin.position = Vector3(-26.8, 3.16, 12.75)
	add_child(cabin)
	cabin.build_ranger_cabin()

	# True-3D Traveler Supply Wagon
	glb(GLB_WAGON, Vector3(-30.65, 3.16, 14.85), -14.0, Vector3.ONE * 0.92)
	obstacle(Vector2(-30.65, 14.85), Vector2(2.9, 1.45))

	# True-3D Bubbling Tripod Campfire Cauldron
	var cauldron := glb(GLB_CAULDRON, CAMP_FIRE, 0.0, Vector3.ONE * 1.08)
	cauldron.name = "CampCauldron"
	obstacle(Vector2(CAMP_FIRE.x, CAMP_FIRE.z), Vector2(1.55, 1.15))

	_camp_log(Vector3(-22.4, 3.37, 16.35), 1.45, 0.19, 18.0)
	_camp_log(Vector3(-19.0, 3.37, 14.75), 1.35, 0.19, -52.0)
	glb(GLB_BUSH, Vector3(-22.52, 3.16, 13.92), 24.0, Vector3.ONE * 0.72)

	obstacle(Vector2(-22.4, 16.35), Vector2(1.38, 0.62))
	obstacle(Vector2(-19, 14.75), Vector2(1, 1.1))
	obstacle(Vector2(-28.75, 13.25), Vector2(2.2, 1.2))
	for x in [-16.45, -13.5, -6.57]:
		glb(GLB_IRON_FENCE, Vector3(x, 3.16, 14.18), 0.0, Vector3.ONE * 0.92)
	var signpost := glb(GLB_PATH_SIGN, Vector3(-12.31, 3.16, 14.6), -12.0, Vector3.ONE * 0.88)
	signpost.name = "OverlookSign"
	obstacle(Vector2(-12.31, 14.6), Vector2(0.48, 0.42))

	_camp_light = OmniLight3D.new()
	_camp_light.name = "CampfireLight"
	_camp_light.position = CAMP_FIRE + Vector3(0.0, 1.65, 0.45)
	_camp_light.light_color = Color("ff8c38")
	_camp_light.light_energy = 5.2
	_camp_light.omni_range = 8.8
	_camp_light.shadow_enabled = true
	add_child(_camp_light)

	var ember_mat := StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.albedo_color = Color(2.9, 1.5, 0.35)
	ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(0.048, 0.078)
	spark_mesh.material = ember_mat
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.45, 0.14, 0.34)
	proc.direction = Vector3.UP
	proc.spread = 26.0
	proc.initial_velocity_min = 0.65
	proc.initial_velocity_max = 1.75
	proc.gravity = Vector3(0.16, 0.38, 0.0)
	proc.scale_min = 0.45
	proc.scale_max = 1.25
	var sparks := GPUParticles3D.new()
	sparks.name = "CampSparks"
	sparks.position = CAMP_FIRE + Vector3(0.0, 1.15, 0.05)
	sparks.amount = 38
	sparks.lifetime = 1.55
	sparks.preprocess = 1.55
	sparks.process_material = proc
	sparks.draw_pass_1 = spark_mesh
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	add_child(sparks)


func _camp_log(at: Vector3, length: float, radius: float, yaw_deg: float) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 1.06
	cyl.height = length
	cyl.radial_segments = 8
	cyl.material = _wood_log
	var mesh := MeshInstance3D.new()
	mesh.mesh = cyl
	mesh.position = at
	mesh.rotation_degrees = Vector3(0.0, yaw_deg, 90.0)
	add_child(mesh)


func _watchtower_plaza() -> void:
	var tower := Landmarks.new()
	tower.name = "AncientWatchtower"
	tower.position = Vector3(18, 4.8, -19.8)
	add_child(tower)
	_beacon_light = tower.build_watchtower().beacon_light
	obstacle(Vector2(18, -16.98), Vector2(5.3, 1.14))
	for x in [17.5, 20.45, 23.4]:
		glb(GLB_IRON_FENCE, Vector3(x, 4.8, -13.74), 0.0, Vector3.ONE * 0.90)
	for x in [13.1, 16.05]:
		glb(GLB_IRON_FENCE, Vector3(x, 1.52, 4.81), 0.0, Vector3.ONE * 0.94)
	for x in [13.6, 16.55, 19.5]:
		glb(GLB_IRON_FENCE, Vector3(x, 3.16, -4.31), 0.0, Vector3.ONE * 0.88)

	glb(GLB_BENCH, Vector3(21.9, 4.8, -18.8), 0.0, Vector3.ONE * 0.94)
	obstacle(Vector2(21.9, -18.8), Vector2(1.96, 0.65))
	glb(GLB_CRATES, Vector3(23.95, 4.8, -19.65), -18.0, Vector3.ONE * 0.90)
	var fork := glb(GLB_PATH_SIGN, Vector3(21.95, 1.52, 3.86), 8.0, Vector3.ONE * 0.92)
	fork.name = "ForkSign"
	obstacle(Vector2(21.95, 3.86), Vector2(0.47, 0.42))
	light(Vector3(21.68, 3.25, 4.23), Color("ffbe61"), 2.2, 4.7)


func _east_ruin_cloister_and_chest() -> void:
	var arches := [Vector3(32, 3.16, 6.82), Vector3(29.1, 6.44, -22.6), Vector3(24.8, 4.8, -21.7)]
	for i in arches.size():
		var p: Vector3 = arches[i]
		var arch := glb(GLB_RUIN_ARCH, p, 12.0 if i == 1 else (-6.0 if i == 2 else 0.0), Vector3.ONE * 1.06)
		arch.name = "RuinBrokenArch_%d" % i
	for i in 2:
		var p := Vector3(29.42, 6.44, -19.82 if i == 0 else -14.88)
		var ob := glb(GLB_RUNE_OBELISK, p, 22.0 if i == 0 else -18.0, Vector3.ONE * 0.96)
		ob.name = "RuneObelisk_%d" % i
		light(p + Vector3(0, 1.9, 0.5), Color("52ffe0"), 2.4, 5.0)
		obstacle(Vector2(p.x, p.z), Vector2(1, 1)).position.y = p.y

	_hollow_tree()
	var shrine := glb(GLB_SHRINE, Vector3(34.6, 3.16, 8.0), -10.0, Vector3.ONE * 1.05)
	shrine.name = "HollowShrine"
	obstacle(Vector2(34.6, 8.0), Vector2(1.84, 0.78))
	light(Vector3(34.65, 4.4, 8.42), Color("ffaf48"), 2.8, 4.4)
	glb(GLB_MILESTONE, Vector3(21.9, 1.52, 7.3), 12.0, Vector3.ONE * 0.92).name = "GroveMilestone"
	obstacle(Vector2(21.9, 7.3), Vector2(1, 0.58))

	# Carved ancient temple floor dais & glowing True-3D treasure chest under RuinBrokenArch_0!
	block(CHEST_POS + Vector3(0.0, 0.06, 0.0), Vector3(2.2, 0.12, 1.65), _ashlar_stone)
	block(CHEST_POS + Vector3(0.0, 0.14, 0.0), Vector3(1.88, 0.06, 1.38), _carved_stone)
	_chest_node = glb(GLB_CHEST, CHEST_POS + Vector3(0.0, 0.17, 0.0), 0.0, Vector3.ONE * 1.06)
	_chest_node.name = "TreasureChest"
	obstacle(Vector2(CHEST_POS.x, CHEST_POS.z), Vector2(2.20, 1.65))

	_chest_light = OmniLight3D.new()
	_chest_light.name = "ChestGlow"
	_chest_light.position = CHEST_POS + Vector3(0.0, 1.25, 0.45)
	_chest_light.light_color = Color("ffd35c")
	_chest_light.light_energy = 3.1
	_chest_light.omni_range = 5.2
	add_child(_chest_light)

	var glint_mat := StandardMaterial3D.new()
	glint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glint_mat.albedo_color = Color(2.8, 2.2, 0.65)
	glint_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var glint_quad := QuadMesh.new()
	glint_quad.size = Vector2(0.06, 0.09)
	glint_quad.material = glint_mat
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.78, 0.35, 0.48)
	proc.direction = Vector3.UP
	proc.spread = 35.0
	proc.initial_velocity_min = 0.35
	proc.initial_velocity_max = 0.95
	proc.gravity = Vector3(0.0, 0.25, 0.0)
	proc.scale_min = 0.4
	proc.scale_max = 1.2
	_chest_sparkles = GPUParticles3D.new()
	_chest_sparkles.name = "ChestSparkles"
	_chest_sparkles.position = CHEST_POS + Vector3(0.0, 0.95, 0.0)
	_chest_sparkles.amount = 28
	_chest_sparkles.lifetime = 1.6
	_chest_sparkles.preprocess = 1.6
	_chest_sparkles.process_material = proc
	_chest_sparkles.draw_pass_1 = glint_quad
	_chest_sparkles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chest_sparkles.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	add_child(_chest_sparkles)
	_sync_chest_visual()


func _hollow_tree() -> void:
	var origin := Vector3(32, 3.16, 4.46)
	var bark := _pbr_mat(BARK_MAT, Color("968577"), 2.6)
	var shadow := _pbr_mat(BARK_MAT, Color("2b373e"), 2.9)
	block(origin + Vector3.UP * 1.8, Vector3(3.4, 3.6, 1.2), shadow)
	for side: int in [-1, 1]:
		var root := block(origin + Vector3(side * 1.82, 1.55, 0.26), Vector3(1.45, 4.2, 2.0), bark)
		root.rotation.z = side * 0.29
		var shoulder := block(origin + Vector3(side * 1.16, 3.72, 0.36), Vector3(1.75, 2.72, 1.9), bark)
		shoulder.rotation.z = side * 0.69
		glb(GLB_BOULDER, Vector3(32 + side * 1.86, 3.12, 6.96), side * 24.0, Vector3.ONE * 0.85)
	var trunk := CylinderMesh.new()
	trunk.radial_segments = 9
	trunk.top_radius = 1.20
	trunk.bottom_radius = 2.08
	trunk.height = 3.8
	trunk.material = bark
	var oak := MeshInstance3D.new()
	oak.name = "HollowOak"
	oak.mesh = trunk
	oak.position = origin + Vector3.UP * 5.6
	add_child(oak)
	glb(GLB_OAK, Vector3(32.1, 6.5, 4.3), 12.0, Vector3.ONE * 1.55)
	light(Vector3(31.65, 8.35, 7.8), Color("89cec0"), 2.2, 6.0)
	for x in [30.4, 33.6]:
		obstacle(Vector2(x, 6.9), Vector2(1.18, 0.72))


# Local glow budget: preserve the crystals that mark distant ruins, and keep the
# west approach subdued so the fire, lanterns and then the bridge lead the eye.
func _shade_west_trail_crystal(crystal: Node3D, amount: float) -> void:
	for mesh: MeshInstance3D in crystal.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh:
			continue
		for surface_index in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface_index) as BaseMaterial3D
			if source == null or not source.resource_name.begins_with("M_CrystalIce"):
				continue
			var local_glass := source.duplicate() as BaseMaterial3D
			local_glass.emission_energy_multiplier *= amount
			local_glass.roughness = maxf(local_glass.roughness, 0.72)
			local_glass.metallic_specular = 0.08
			mesh.set_surface_override_material(surface_index, local_glass)


func _bioluminescent_flora_and_lanterns() -> void:
	# STRICT ANTI-CLONE 3D FLORA BUDGET across the 76m map:
	# - GlowMushroom_0..4 (dome): 5 placements
	# - GlowMushroomTall_0..4 (amethyst): 5 placements
	# - GlowFloraCrystal_0..5 (ice crystals): 6 placements
	var round_mushrooms := [
		{"pos": Vector3(-15.8, 3.16, 21.52), "s": 0.96, "light": Color("48ffd4"), "e": 2.9, "r": 5.2},
		{"pos": Vector3(-6.45, 1.52, 6.65), "s": 0.76, "light": Color("40eeff"), "e": 2.4, "r": 4.6},
		{"pos": Vector3(6.6, 0.0, -2.85), "s": 1.18, "light": Color("7bddbd"), "e": 1.6, "r": 3.3, "lanterncap": true},
		{"pos": Vector3(12.6, 1.52, 3.55), "s": 0.84, "light": Color("42ffd2"), "e": 2.6, "r": 4.8},
		{"pos": Vector3(33.45, 6.44, -14.4), "s": 1.10, "light": Color("4effdc"), "e": 3.0, "r": 5.4},
	]
	for i in round_mushrooms.size():
		var m: Dictionary = round_mushrooms[i]
		var p: Vector3 = m.pos
		var model := GLB_GORGE_LANTERNCAP if m.get("lanterncap", false) else GLB_MUSHROOM
		var node := glb(model, p, i * 67.0, Vector3.ONE * m.s)
		node.name = "GlowMushroom_%d" % i
		light(p + Vector3(0.0, 1.25 * m.s, 0.35), m.light, m.e, m.r)

	var tall_mushrooms := [
		{"pos": Vector3(-29.2, 3.16, 21.4), "s": 0.94, "light": Color("a895c5"), "e": 1.18, "r": 2.9, "shadebell": true},
		{"pos": Vector3(-11.7, 0.0, -2.75), "s": 1.20, "light": Color("a89cbd"), "e": 1.17, "r": 2.85, "shadebell": true},
		{"pos": Vector3(6.2, 0.0, 4.15), "s": 0.80, "light": Color("a99dca"), "e": 1.45, "r": 3.2},
		{"pos": Vector3(12.15, 3.16, -5.55), "s": 1.06, "light": Color("6cc8ff"), "e": 3.1, "r": 5.6},
		{"pos": Vector3(29.8, 3.16, 8.12), "s": 0.72, "light": Color("9096ff"), "e": 2.4, "r": 4.6},
	]
	for i in tall_mushrooms.size():
		var m: Dictionary = tall_mushrooms[i]
		var p: Vector3 = m.pos
		var model := GLB_TRAIL_SHADEBELL if m.get("shadebell", false) else GLB_MUSHROOM_TALL
		var node := glb(model, p, i * 73.0 + 18.0, Vector3.ONE * m.s)
		node.name = "GlowMushroomTall_%d" % i
		light(p + Vector3(0.0, 1.55 * m.s, 0.35), m.light, m.e, m.r)

	var crystal_clusters := [
		{"pos": Vector3(-33.0, 3.16, 15.4), "s": 0.88, "light": Color("86bab5"), "e": 1.02, "r": 3.1, "glow_scale": 0.34},
		{"pos": Vector3(-6.1, 3.16, 16.3), "s": 1.22, "light": Color("86bebd"), "e": 1.48, "r": 3.35, "glow_scale": 0.42},
		{"pos": Vector3(9.4, 0.0, -3.05), "s": 0.70, "light": Color("8bd1d6"), "e": 1.35, "r": 3.0},
		{"pos": Vector3(19.2, 1.52, -2.65), "s": 1.04, "light": Color("54e8ff"), "e": 2.9, "r": 5.2},
		{"pos": Vector3(22.65, 3.16, -10.75), "s": 0.94, "light": Color("62f2ff"), "e": 2.8, "r": 5.0},
		{"pos": Vector3(27.25, 4.80, -19.8), "s": 1.14, "light": Color("56ffea"), "e": 3.2, "r": 5.6},
	]
	for i in crystal_clusters.size():
		var c: Dictionary = crystal_clusters[i]
		var p: Vector3 = c.pos
		var node := glb(GLB_CRYSTAL_FLORA, p, i * 59.0 - 15.0, Vector3.ONE * c.s)
		node.name = "GlowFloraCrystal_%d" % i
		if c.has("glow_scale"):
			_shade_west_trail_crystal(node, c.glow_scale)
		light(p + Vector3(0.0, 1.15 * c.s, 0.35), c.light, c.e, c.r)

	for p in [
		Vector3(-16.7, 3.16, 14.7),
		Vector3(-6.05, 1.52, 9.35),
		Vector3(18.1, 1.52, 7.35),
		Vector3(24.7, 3.16, -8.9),
	]:
		glb(GLB_VINE_LANTERN, p, 180.0 if p.x > 0.0 else 0.0, Vector3.ONE)
		light(p + Vector3(0.25, 2.15, 0.35), Color("ffb54f"), 3.0, 5.4)
		obstacle(Vector2(p.x, p.z), Vector2(0.32, 0.32))


func _fireflies() -> void:
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = Color(2.1, 2.85, 1.08)
	glow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var speck := QuadMesh.new()
	speck.size = Vector2(0.068, 0.068)
	speck.material = glow_mat
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(40.0, 5.2, 22.0)
	proc.direction = Vector3(0.2, 1.0, 0.0)
	proc.spread = 110.0
	proc.initial_velocity_min = 0.14
	proc.initial_velocity_max = 0.44
	proc.gravity = Vector3(0.0, 0.04, 0.0)
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = 0.85
	proc.turbulence_noise_scale = 2.2
	proc.scale_min = 0.36
	proc.scale_max = 1.28
	var flies := GPUParticles3D.new()
	flies.name = "Fireflies"
	flies.position = Vector3(2.0, 4.2, -1.6)
	flies.amount = 400
	flies.lifetime = 6.2
	flies.preprocess = 6.2
	flies.process_material = proc
	flies.draw_pass_1 = speck
	flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flies.visibility_aabb = AABB(Vector3(-44, -6, -26), Vector3(88, 16, 52))
	add_child(flies)


func _spawn_patrols() -> void:
	var routes := [
		{"id": &"thorn_wolf", "formation": 1,
			"start": Vector3(-19.1, 3.16, 20.0), "end": Vector3(-12.2, 3.16, 20.0)},
		{"id": &"mimic_stump", "formation": 3,
			"start": Vector3(-12.55, 0.0, -1.37), "end": Vector3(-16.4, 0.0, -1.37)},
		{"id": &"forest_wisp", "formation": 0,
			"start": Vector3(7.52, 0.0, -1.98), "end": Vector3(10.0, 0.0, -1.98)},
		{"id": &"vine_mantis", "formation": 4,
			"start": Vector3(13.4, 1.52, -1.45), "end": Vector3(19.9, 1.52, -1.45)},
		{"id": &"owl_bear", "formation": 5,
			"start": Vector3(17.65, 3.16, -9.15), "end": Vector3(21.32, 3.16, -9.15)},
	]
	for route in routes:
		if GameManager.is_field_patrol_defeated(route.id):
			continue
		var patrol := Patrol.new()
		patrol.name = "Patrol_" + String(route.id)
		_patrols.add_child(patrol)
		patrol.setup(_party, route.id, route.formation, route.start, route.end)


func _register_interactions() -> void:
	_actions.point(&"town_from_field", RETURN_SIGN, "返回森荫镇", 2.55)
	_actions.point(&"boss", BOSS_GATE, "古树遗迹 · 挑战苍林鹿神", 2.55)
	if not GameManager.field_chest_opened:
		_actions.point(&"chest", CHEST_POS, "开启宝箱", 2.45, _open_chest)


func _open_chest() -> void:
	if GameManager.field_chest_opened:
		return
	GameManager.field_chest_opened = true
	GameManager.healing_items += 3
	AudioManager.play_sfx(&"sfx_chest_open")
	_actions.points.erase(&"chest")
	_sync_chest_visual()
	_actions.show_notice(
		"发现森林秘宝",
		["开启荧光宝箱，获得了「林露急救药 ×3」！\n（当前持有：%d 瓶，可在林道遭遇战与鹿神决战中救急）" % GameManager.healing_items],
		POTION_ICON,
		false
	)


func _sync_chest_visual() -> void:
	var opened := GameManager.field_chest_opened
	if _chest_node:
		_chest_node.scale = Vector3.ONE * (0.98 if opened else 1.06)
	if _chest_light:
		_chest_light.visible = not opened
	if _chest_sparkles:
		_chest_sparkles.emitting = not opened
