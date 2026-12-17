extends "res://scripts/scenes/stage.gd"
## North is -Z. Five elevations from the sunken quayside to the shrine ridge.
## Rebuilt with clean V4 low-noise PBR materials, Blender 3D carved arch bridge,
## sculpted 3D faceted mossy cliff rocks, and 3D pier lanterns & fire braziers.

const ASHLAR := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const TREAD := preload("res://resources/materials/hd2d_v4/v4_plaza_flagstone.tres")
const FLAGSTONE := preload("res://resources/materials/hd2d_v4/v4_plaza_flagstone.tres")
const ALLEY := preload("res://resources/materials/hd2d_v4/v4_cobble_alley.tres")
const WOOD_STEP := preload("res://resources/materials/hd2d_v4/v4_wood_plank.tres")
const CLIFF := preload("res://resources/materials/hd2d_v4/v4_cliff_rock.tres")

const GLB_BRIDGE := preload("res://assets/models/town/bld_arch_bridge.glb")
const GLB_BRAZIER := preload("res://assets/models/town/prop3d_brazier_pillar.glb")
const GLB_STAIR_LANTERN := preload("res://assets/models/town/prop3d_stair_lantern.glb")
const GLB_ROCK_TALL := preload("res://assets/models/town/cliff_rock_tall.glb")
const GLB_ROCK_WIDE := preload("res://assets/models/town/cliff_rock_wide.glb")
const GLB_BOULDER := preload("res://assets/models/town/cliff_boulder_moss.glb")
const GLB_GRASS_BANK := preload("res://assets/models/town/cliff_grass_bank.glb")
const GLB_FERN := preload("res://assets/models/town/foliage_fern_tuft.glb")
const GLB_GRASS_TUFT := preload("res://assets/models/town/foliage_grass_cluster.glb")

const LANDINGS := [-11.5, -6.1]
const RIDGE_STAIRS := [-10.0, 10.25]
const QUAY_Y := -0.8
const RIDGE_Y := 5.4
const PATH_HALF := 1.35

const RISE := 1.50
const STAIR_RUN := 3.00
const STEPS := 10
const HALF_STAIRS := 2.10
const LOWER := Vector2(-3.0, -1.5) # centre of top step (Tier 0 -> Tier 1)
const UPPER := Vector2(1.5, -7.2) # centre of top step (Tier 1 -> Tier 2)
# The west flight fills the gap between the bakery and the tavern's west wall.
const GARDEN := Vector2(-7.4 + PATH_HALF, UPPER.y)

const WEST := 6.2
const EAST := 15.2
const BRIDGE_Z := 4.6
const HALF_DECK := 1.85
const BRIDGE_CROWN := 0.85
const WATER_Y := -1.25
const SEGMENTS := 22

const TAVERN_RECT := Rect2(-4.75, -17.7, 12.5, 8.5)

var _path := ShaderMaterial.new()
var water_mat := ShaderMaterial.new()
var _ashlar: StandardMaterial3D
var _tread: StandardMaterial3D
var _coping: StandardMaterial3D
var _cliff: StandardMaterial3D


func _stone(tile: StandardMaterial3D, tint: Color, uv_div := 3.2) -> StandardMaterial3D:
	var mat := tile.duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = false
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE / uv_div
	mat.albedo_color = tint
	return mat


func _ready() -> void:
	_ashlar = _stone(ASHLAR, Color("d4d8d6"), 2.8)
	_tread = _stone(TREAD, Color("dcdad0"), 2.6)
	_coping = _stone(FLAGSTONE, Color("e5e3da"), 2.8)
	_cliff = _stone(CLIFF, Color("c4cdd2"), 3.4)

	_setup_ground_shader()
	_setup_water()

	# Tier 0 (0.0m): Zero-overlap orthogonal land blocks framing the pond & mill stream.
	_terrace(-34.0, -10.6, -16.0, 6.8, 0.0, false) # West & Smithy Yard
	_terrace(-16.0, -1.5, 6.2, 6.8, 0.0, false) # Central Commercial Plaza
	_terrace(-34.0, 6.8, -15.6, 19.0, 0.0, false) # West cottages
	_terrace(4.4, -7.2, 10.2, -1.5, 0.0, false) # Watermill Quay (North)
	_terrace(6.2, -1.5, 10.2, 2.8, 0.0, false) # Watermill Quay (South)
	_terrace(15.2, -18.6, 34.0, 19.0, 0.0, false) # East Bank & Welcome Arch Road
	_terrace(-34.0, 19.0, 34.0, 31.0, -0.85, false) # South Foreground Diorama Shelf

	# Tier 1 (1.5m): Bakery & Middle Plaza Terrace.
	_terrace(-16.0, -7.2, 4.4, -1.5, RISE, true)
	_terrace(-16.0, -10.6, -7.4, -7.2, RISE, true)

	# Tier 2 (3.0m): Grand Tavern & Scenic Overlook Terrace.
	_terrace(-7.4, -18.6, 12.4, -7.2, RISE * 2.0, true)
	_quayside()
	_herb_garden_and_ridge()

	# Carved stone coping ledges along major upper terrace drop-offs.
	_coping_strip(-16.0, -5.1, -1.5, RISE)
	_coping_strip(-0.9, 4.4, -1.5, RISE)
	_coping_strip(GARDEN.x + PATH_HALF, UPPER.x - HALF_STAIRS, UPPER.y, RISE * 2.0)
	_coping_strip(3.6, 12.4, -7.2, RISE * 2.0)
	_coping_strip_z(-16.0, -10.6, -1.5, RISE)
	_coping_strip_z(4.4, -7.2, -1.5, RISE)
	_coping_strip_z(-7.4, -10.6, -7.2, RISE * 2.0)
	_coping_strip_z(12.4, -18.6, -7.2, RISE * 2.0)

	# 4.2m wide grand orthogonal stone staircases with 3D braziers & 3D pier lanterns.
	_stairs(LOWER, 0.0, -16.0, 4.4)
	# Break the retaining wall once: the garden stair is the westmost span.
	_stairs(UPPER, RISE, GARDEN.x + PATH_HALF, 12.4)
	_flight(GARDEN.x, GARDEN.y, RISE * 2.0, RISE, STAIR_RUN, STEPS, _tread)

	# Collision boundaries matching retaining walls & water banks.
	_wall(-16.0, -10.6, -16.0, -1.5)
	_wall(4.4, -7.2, 4.4, -1.5)
	_wall(-7.4, -10.6, -7.4, -7.2)
	_wall(12.4, -18.6, 12.4, -7.2)
	_wall(10.2, -7.2, 10.2, 2.8)
	_wall(6.2, 2.8, 10.2, 2.8)
	_wall(WEST, 2.2, EAST, BRIDGE_Z - HALF_DECK + 0.28)
	_wall(WEST, BRIDGE_Z + HALF_DECK - 0.28, EAST, 13.0)
	_wall(-4.0, 6.75, WEST, 6.75)
	_wall(-25.0, 6.8, -15.6, 6.8)
	_wall(-25.0, -5.5, -16.0, -5.5)
	_wall(15.2, 7.1, 23.0, 7.1)
	_wall(15.2, 1.5, 23.0, 1.5)
	_wall(EAST, -18.0, EAST, BRIDGE_Z - HALF_DECK + 0.28)
	_wall(EAST, BRIDGE_Z + HALF_DECK - 0.28, EAST, 13.0)

	_bridge()
	_natural_shoreline()
	preload("res://scripts/scenes/town_terrace_seams.gd").install(self)


func set_wetness(w: float) -> void:
	_path.set_shader_parameter(&"wetness", clampf(w, 0.0, 1.0))


func _setup_ground_shader() -> void:
	_path.shader = preload("res://shaders/town_paths.gdshader")
	_path.set_shader_parameter(&"grass", preload("res://assets/textures/hd2d_v4/v4_grass_meadow.png"))
	_path.set_shader_parameter(&"grass_normal", preload("res://assets/textures/hd2d_v4/normals/v4_grass_meadow_normal.png"))
	_path.set_shader_parameter(&"leaf_floor", preload("res://assets/textures/hd2d_v4/v4_grass_meadow.png"))
	_path.set_shader_parameter(&"leaf_normal", preload("res://assets/textures/hd2d_v4/normals/v4_grass_meadow_normal.png"))
	_path.set_shader_parameter(&"plaza", preload("res://assets/textures/hd2d_v4/v4_plaza_flagstone.png"))
	_path.set_shader_parameter(&"plaza_normal", preload("res://assets/textures/hd2d_v4/normals/v4_plaza_flagstone_normal.png"))
	_path.set_shader_parameter(&"cobble", preload("res://assets/textures/hd2d_v4/v4_cobble_street.png"))
	_path.set_shader_parameter(&"cobble_normal", preload("res://assets/textures/hd2d_v4/normals/v4_cobble_street_normal.png"))
	_path.set_shader_parameter(&"soil", preload("res://assets/textures/hd2d_v4/v4_dirt_verge.png"))
	_path.set_shader_parameter(&"soil_normal", preload("res://assets/textures/hd2d_v4/normals/v4_dirt_verge_normal.png"))
	_path.set_shader_parameter(&"wetness", 0.0)


func _setup_water() -> void:
	water_mat.shader = WATER
	# Keep canonical tex_water_clear_deep.png binding with clean emerald-turquoise palette (Huaidu f_054s!)
	water_mat.set_shader_parameter(&"base_texture", preload("res://assets/textures/tex_water_clear_deep.png"))
	water_mat.set_shader_parameter(&"normal_texture", preload("res://assets/textures/normals/tex_water_clear_deep_normal.png"))
	water_mat.set_shader_parameter(&"uv_scale", Vector2(10.0, 10.0))
	water_mat.set_shader_parameter(&"speed", 0.92)
	water_mat.set_shader_parameter(&"ripple_pixels", 1.10)
	water_mat.set_shader_parameter(&"pond_bank", false)
	water_mat.set_shader_parameter(&"roughness", 0.34)
	water_mat.set_shader_parameter(&"water_tint", Color("48b8be"))
	water_mat.set_shader_parameter(&"shallow_tint", Color("66cfc4"))
	water_mat.set_shader_parameter(&"foam_color", Color("e8fbfa"))
	water_mat.set_shader_parameter(&"warm_reflect_color", Color("ffbe62"))
	water_mat.set_shader_parameter(&"warm_reflect_strength", 0.24)
	water_mat.set_shader_parameter(&"town_shore_foam", true)
	water_mat.set_shader_parameter(&"pixel_density", 36.0)
	var pond := surface(Vector3(5.6, WATER_Y, 2.0), Vector2(39.0, 42.0), water_mat)
	pond.name = "TownWater"
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _wall(x0: float, z0: float, x1: float, z1: float) -> void:
	obstacle(Vector2(x0 + x1, z0 + z1) * 0.5, Vector2(maxf(0.14, absf(x1 - x0)), maxf(0.14, absf(z1 - z0))))


func _terrace(x0: float, z0: float, x1: float, z1: float, y: float, is_masonry: bool) -> void:
	var center := Vector3(x0 + x1, 2.0 * y, z0 + z1) * 0.5
	var size := Vector2(x1 - x0, z1 - z0)
	surface(center, size, _path)
	var wall_mat: StandardMaterial3D = _ashlar if is_masonry else _cliff
	var height := RISE + 0.08 if is_masonry else 1.85
	var middle := center - Vector3.UP * (height * 0.5)
	var south := wall_mat.duplicate() as StandardMaterial3D
	south.uv1_triplanar = false
	south.uv1_scale = Vector3(size.x / 2.8, height / 2.8, 1.0)
	surface(Vector3(middle.x, middle.y, z1), Vector2(size.x, height), south, true)
	for edge: int in [-1, 1]:
		var side := wall_mat.duplicate() as StandardMaterial3D
		side.uv1_triplanar = false
		side.uv1_scale = Vector3(size.y / 2.8, height / 2.8, 1.0)
		var at := middle + Vector3.RIGHT * (edge * size.x * 0.5)
		surface(at, Vector2(size.y, height), side, true).rotation_degrees.y = 90.0 * edge


func _coping_strip(x0: float, x1: float, z: float, y: float) -> void:
	var w := x1 - x0
	if w <= 0.1:
		return
	block(Vector3((x0 + x1) * 0.5, y - 0.07, z + 0.04), Vector3(w + 0.04, 0.16, 0.28), _coping)


func _coping_strip_z(x: float, z0: float, z1: float, y: float) -> void:
	var d := z1 - z0
	if d <= 0.1:
		return
	block(Vector3(x, y - 0.07, (z0 + z1) * 0.5), Vector3(0.28, 0.16, d + 0.04), _coping)


func _stairs(top: Vector2, base: float, west_limit: float, east_limit: float) -> void:
	_wall(west_limit, top.y, top.x - HALF_STAIRS, top.y)
	_wall(top.x + HALF_STAIRS, top.y, east_limit, top.y)
	var step := Vector2(STAIR_RUN, RISE) / STEPS
	# The plaza-facing stair follows the same flagstone pitch as its landings.
	var tread := _stone(TREAD, Color("dcdad0"), 3.3) if top == LOWER else _tread
	for i in STEPS:
		var at := Vector3(top.x, base + RISE - step.y * i, top.y + step.x * (i + 0.5))
		var h := RISE - step.y * i
		block(at - Vector3.UP * (h * 0.5), Vector3(HALF_STAIRS * 2.0, h, step.x), _ashlar)
		block(at + Vector3(0.0, -0.032, 0.025), Vector3(HALF_STAIRS * 2.0 + 0.06, 0.075, step.x + 0.03), tread)
		for side: int in [-1, 1]:
			var cheek_x := top.x + (HALF_STAIRS + 0.14) * side
			block(Vector3(cheek_x, base + h * 0.5 + 0.14, at.z), Vector3(0.34, h + 0.28, step.x + 0.02), _ashlar)
			block(Vector3(cheek_x, base + h + 0.30, at.z), Vector3(0.42, 0.11, step.x + 0.04), _coping)

	# Heavy stone newels topped with 100% True-3D Blender braziers & pier lanterns!
	for side: int in [-1, 1]:
		var px := top.x + (HALF_STAIRS + 0.22) * side
		block(Vector3(px, base + RISE + 0.24, top.y + 0.12), Vector3(0.62, 0.52, 0.62), _ashlar)
		block(Vector3(px, base + RISE + 0.54, top.y + 0.12), Vector3(0.72, 0.12, 0.72), _coping)
		block(Vector3(px, base + 0.22, top.y + STAIR_RUN + 0.12), Vector3(0.56, 0.44, 0.56), _ashlar)
		block(Vector3(px, base + 0.48, top.y + STAIR_RUN + 0.12), Vector3(0.66, 0.11, 0.66), _coping)

		var brazier := glb(GLB_BRAZIER, Vector3(px, base + RISE + 0.60, top.y + 0.12))
		brazier.name = ("Inn" if top == UPPER else "Plaza") + ("WestBrazier" if side < 0 else "EastBrazier")
		obstacle(Vector2(px, top.y + 0.12), Vector2(0.72, 0.72))
		obstacle(Vector2(px, top.y + STAIR_RUN + 0.12), Vector2(0.66, 0.66))
		var bl := light(Vector3(px, base + RISE + 2.65, top.y + 0.38), Color("ff9338"), 2.1, 6.2)
		bl.add_to_group(&"town_night_light")

		glb(GLB_STAIR_LANTERN, Vector3(px, base + 0.535, top.y + STAIR_RUN + 0.12)).name = "StairLantern_%d_%d" % [int(top.x), side]
		var ll := light(Vector3(px, base + 1.55, top.y + STAIR_RUN + 0.35), Color("ffba58"), 1.65, 5.2)
		ll.add_to_group(&"town_night_light")
	for x in [top.x - HALF_STAIRS, top.x + HALF_STAIRS]:
		_wall(x, top.y, x, top.y + STAIR_RUN)


func height_at(x: float, z: float) -> float:
	if z >= 6.8 and x >= -15.6 and x <= 0.6:
		for sx: float in LANDINGS:
			if absf(x - sx) <= PATH_HALF:
				return QUAY_Y * clampf((z - 6.8) / 2.4, 0.0, 1.0)
		return QUAY_Y
	if z <= -18.6:
		return RIDGE_Y
	if z < -15.0:
		for sx: float in RIDGE_STAIRS:
			if absf(x - sx) <= PATH_HALF:
				return lerpf(3.0, RIDGE_Y, (-z - 15.0) / 3.6)
	if x < -7.4 and z <= -10.6:
		return 3.0
	if x >= WEST and x <= EAST and absf(z - BRIDGE_Z) <= HALF_DECK:
		return _crown((x - WEST) / (EAST - WEST))
	if x >= -7.4 and x <= 12.4 and z <= UPPER.y:
		if TAVERN_RECT.has_point(Vector2(x, z)):
			return RISE * 2.0 + 0.05
		return RISE * 2.0
	if _on_upper_steps(x, z):
		return RISE + RISE * clampf(1.0 - (z - UPPER.y) / STAIR_RUN, 0.0, 1.0)
	if x >= -16.0 and x < -7.4 and z <= LOWER.y:
		return RISE
	if x >= -16.0 and x <= 4.4 and z <= LOWER.y and z > UPPER.y:
		return RISE
	if z > LOWER.y and z <= LOWER.y + STAIR_RUN and absf(x - LOWER.x) <= HALF_STAIRS:
		return RISE * clampf(1.0 - (z - LOWER.y) / STAIR_RUN, 0.0, 1.0)
	return 0.0


func _on_upper_steps(x: float, z: float) -> bool:
	return z > UPPER.y and z <= UPPER.y + STAIR_RUN and (
			absf(x - UPPER.x) <= HALF_STAIRS or absf(x - GARDEN.x) <= PATH_HALF)


func surface_at(x: float, z: float) -> StringName:
	if TAVERN_RECT.has_point(Vector2(x, z)):
		return &"wood"
	if x >= -4.0 and x <= 0.65 and z >= 12.85 and z <= 15.55:
		return &"wood"
	if z >= -18.6 and z < -15.0:
		for sx: float in RIDGE_STAIRS:
			if absf(x - sx) <= PATH_HALF:
				return &"wood"

	if x >= WEST and x <= EAST and absf(z - BRIDGE_Z) <= HALF_DECK:
		return &"stone"

	if (x >= 10.2 and x <= EAST and z >= -7.2 and z <= 19.0) \
			or (x >= -4.0 and x <= EAST and z >= 6.8 and z <= 19.0) \
			or (x >= 6.2 and x <= 10.2 and z >= 2.8 and z <= 6.8):
		return &"water"
	if x >= -4.0 and x <= WEST and z >= 6.12 and z <= 6.8:
		return &"water"
	if x >= 6.2 and x <= 10.2 and z >= 2.05 and z <= 2.8:
		return &"water"
	if x >= 9.25 and x <= 10.2 and z >= -2.4 and z <= 2.8:
		return &"water"
	if x >= -4.75 and x <= -4.0 and z >= 7.2 and z <= 17.5 and (z < 12.85 or z > 15.55):
		return &"water"
	if x >= EAST and x <= 15.95 and z >= 1.5 and z <= 7.1 and absf(z - BRIDGE_Z) > HALF_DECK:
		return &"water"

	if z > LOWER.y and z <= LOWER.y + STAIR_RUN and absf(x - LOWER.x) <= HALF_STAIRS:
		return &"stone"
	if _on_upper_steps(x, z):
		return &"stone"
	if z >= 6.8 and x >= -15.6 and x <= -4.0:
		return &"stone"

	var y := height_at(x, z)
	if y > 4.4:
		if (x >= -12.5 and x <= 14.5 and z >= -24.2 and z <= -22.75) \
				or (x >= -11.0 and x <= -9.0 and z >= -23.5 and z <= -18.6) \
				or (x >= 9.1 and x <= 11.4 and z >= -23.5 and z <= -18.6):
			return &"stone"
		return &"grass"
	if y > 2.3:
		if (x >= -7.05 and x <= 11.45 and z >= -15.0 and z <= -7.2) \
				or (x >= -15.1 and x <= -6.4 and z >= -14.45 and z <= -12.6) \
				or (x >= -11.0 and x <= -9.0 and z >= -15.0 and z <= -14.0):
			return &"stone"
		return &"grass"
	if y > 0.8:
		if x >= -15.8 and x <= 4.3 and z >= -6.4 and z <= -1.5:
			return &"stone"
		return &"grass"
	if (x >= -22.5 and x <= 6.2 and z >= 0.2 and z <= 6.2) \
			or (x >= -23.2 and x <= -15.5 and z >= -2.5 and z <= 4.5) \
			or (x >= 3.8 and x <= 9.8 and z >= -1.6 and z <= 2.7) \
			or (x >= 15.0 and x <= 26.0 and z >= 2.4 and z <= 6.8):
		return &"stone"
	return &"grass"


func _crown(t: float) -> float:
	return BRIDGE_CROWN * 4.0 * t * (1.0 - t)


func _bridge() -> void:
	# 100% True-3D Blender Carved Stone Arch Bridge spanning exact WEST..EAST (6.2..15.2)!
	var mid_x := (WEST + EAST) * 0.5
	glb(GLB_BRIDGE, Vector3(mid_x, 0.0, BRIDGE_Z)).name = "StoneArchBridge3D"
	# Warm glowing lights inside the 4 bridge pier lanterns (boosted at Dusk/Night!)
	for x in [WEST + 0.22, EAST - 0.22]:
		for side: int in [-1, 1]:
			var z := BRIDGE_Z + side * (HALF_DECK - 0.16)
			var bl := light(Vector3(x, 1.75, z + side * 0.22), Color("ffba58"), 1.55, 5.8)
			bl.add_to_group(&"town_night_light")


func _natural_shoreline() -> void:
	# Sculpted faceted 3D mossy rock formations & 3D ferns masking EVERY hard box embankment!
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	# 1. North lotus pond shoreline (X in [-4.0, 6.2], Z = 6.8)
	for x in [-3.1, -0.8, 1.6, 4.1, 5.8]:
		glb(GLB_ROCK_WIDE, Vector3(x, WATER_Y + 0.18, 7.08 + rng.randf_range(-0.15, 0.15)),
			rng.randf_range(-16.0, 16.0), Vector3(rng.randf_range(0.75, 0.96), rng.randf_range(0.85, 1.15), 0.72))
		glb(GLB_FERN, Vector3(x + rng.randf_range(-0.4, 0.4), 0.0, 6.56),
			rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.75, 1.05))

	# 2. Quay western edge mossy boulders (with opening for wooden ferry pier at Z 12.9..15.5)
	for z in [7.7, 9.5, 11.4, 16.5, 17.8]:
		glb(GLB_BOULDER, Vector3(-3.88, WATER_Y + 0.05, z), rng.randf_range(0.0, 360.0), Vector3.ONE * 0.72)

	# 3. East river & gorge rocky cliffs (sculpted multi-tier mossy granite rocks like Huaidu f_054s!)
	for z: float in [-7.8, -5.2, -2.8, 0.8, 8.2, 10.8, 13.4, 16.2]:
		var big: bool = (z < -2.0 or z > 10.0)
		var scene: PackedScene = GLB_ROCK_TALL if big else GLB_ROCK_WIDE
		var scl := Vector3(rng.randf_range(0.85, 1.15), rng.randf_range(0.75, 1.18), rng.randf_range(0.85, 1.10))
		glb(scene, Vector3(15.25 + rng.randf_range(-0.25, 0.35), WATER_Y + 0.10, z),
			rng.randf_range(-25.0, 25.0), scl)
		if z > -6.0 and z < 12.0:
			glb(GLB_FERN, Vector3(15.65, 0.0, z + 0.3), rng.randf_range(0.0, 360.0), Vector3.ONE * 0.92)

	# 4. Watermill quay rocky embankment (X = 10.2 & Z = 2.8)
	for z in [-5.8, -3.4, 1.4]:
		glb(GLB_BOULDER, Vector3(10.35, WATER_Y + 0.20, z), rng.randf_range(0.0, 360.0), Vector3.ONE * 0.92)
	for x in [7.2, 9.2]:
		glb(GLB_BOULDER, Vector3(x, WATER_Y + 0.25, 2.96), rng.randf_range(-30.0, 30.0), Vector3.ONE * 0.88)
		glb(GLB_FERN, Vector3(x, 0.0, 2.55), rng.randf_range(0.0, 360.0), Vector3.ONE * 0.82)

	# 5. South far pond bank (Z = 19.0, X in [-15.0, 15.0])
	for i in 12:
		var x := -14.2 + i * 2.65
		glb(GLB_ROCK_WIDE if i % 2 == 0 else GLB_BOULDER,
			Vector3(x, WATER_Y + 0.12, 19.05 + rng.randf_range(-0.25, 0.25)),
			rng.randf_range(-22.0, 22.0), Vector3.ONE * rng.randf_range(0.85, 1.15))
		glb(GLB_FERN, Vector3(x + 0.4, -0.85, 19.45), rng.randf_range(0.0, 360.0), Vector3.ONE * 1.05)


func _quayside() -> void:
	var paving := _stone(ALLEY, Color("c8d0d6"), 2.75)
	var planks := _stone(WOOD_STEP, Color("d4b898"), 2.3)
	block(Vector3(-9.8, QUAY_Y - 0.41, 12.15), Vector3(11.6, 0.82, 10.7), paving).name = "QuayAlley"
	_wall(-15.6, 6.8, -15.6, 17.5)
	_wall(-4.0, 6.8, -4.0, 12.9)
	_wall(-4.0, 15.5, -4.0, 17.5)
	# Walkable timber ferry jetty reaching the moored boat
	for i in 14:
		var x := -4.0 + 4.6 * (i + 0.5) / 14.0
		block(Vector3(x, QUAY_Y - 0.09, 14.2), Vector3(4.6 / 14.0 - 0.008, 0.18, 2.6), planks)
	for z in [12.9, 15.5]:
		_wall(-4.0, z, 0.6, z)
		block(Vector3(-1.7, QUAY_Y - 0.26, z), Vector3(4.6, 0.24, 0.18), planks)
		for x in [-3.7, -1.8, 0.4]:
			block(Vector3(x, QUAY_Y - 0.25, z), Vector3(0.22, 1.4, 0.22), planks)
			block(Vector3(x, QUAY_Y + 0.34, z), Vector3(0.25, 0.07, 0.25), _ashlar)
	_wall(0.6, 12.9, 0.6, 15.5)
	var start := -15.6
	for x: float in LANDINGS:
		_wall(start, 6.8, x - PATH_HALF, 6.8)
		_coping_strip(start, x - PATH_HALF, 6.8, 0.0)
		_flight(x, 6.8, 0.0, QUAY_Y, 2.4, 7, _tread)
		start = x + PATH_HALF
	_wall(start, 6.8, -4.0, 6.8)


func _herb_garden_and_ridge() -> void:
	_terrace(-34.0, -35.0, -18.6, -18.6, 1.35, false)
	_terrace(17.8, -35.0, 34.0, -18.6, 1.35, false)
	_terrace(-34.0, -18.6, -7.4, -10.6, 3.0, false)
	_terrace(-18.6, -26.4, 17.8, -18.6, RIDGE_Y, false)
	for run in [Vector3(-34, -16, -10.6), Vector3(10.2, 12.4, -7.2), Vector3(12.4, 17.8, -18.6)]:
		var h: float = RIDGE_Y if run.x > 12.0 else 3.0
		var size := Vector2(run.y - run.x, h + 1.6)
		tiles(_cliff, size, Vector3((run.x + run.y) * 0.5, h - size.y * 0.5, run.z - 0.035), 3.2, true)
	_wall(-17.0, -10.6, -7.4, -10.6)
	_wall(-17.0, -26.0, -17.0, -10.6)
	_wall(16.0, -26.0, 16.0, -18.6)
	_wall(12.4, -18.6, 16.0, -18.6)
	_wall(-5.4, -22.3, 8.45, -18.0)
	_grass_face(-17.0, -7.4, -10.6, 3.0, 1.5)
	var wood := _stone(WOOD_STEP, Color("d8b994"), 2.1)
	var start := -17.0
	for x: float in RIDGE_STAIRS:
		_wall(start, -18.6, x - PATH_HALF, -18.6)
		_grass_face(start, x - PATH_HALF, -18.6, RIDGE_Y, RIDGE_Y - 3.0)
		_flight(x, -18.6, RIDGE_Y, 3.0, 3.6, 12, wood)
		start = x + PATH_HALF
	_wall(start, -18.6, 12.4, -18.6)
	_grass_face(start, 16.0, -18.6, RIDGE_Y, RIDGE_Y - 3.0)


func _grass_face(x0: float, x1: float, z: float, y: float, h: float) -> void:
	# Sculpted 3D mossy rocky embankment ledges replacing flat vertical grass quads!
	var w := x1 - x0
	var count := maxi(1, ceili(w / 3.4))
	var step := w / count
	for i in count:
		var cx := x0 + (i + 0.5) * step
		glb(GLB_GRASS_BANK, Vector3(cx, y - h - 0.06, z + 0.05),
			0.0 if i % 2 == 0 else 180.0, Vector3(step / 3.2, h / 1.38, 0.85))
		glb(GLB_GRASS_TUFT, Vector3(cx, y, z - 0.12), float(i * 47), Vector3.ONE * 0.95)


func _flight(x: float, z: float, top: float, base: float, run: float,
		count: int, mat: StandardMaterial3D) -> void:
	var step := run / count
	for i in count:
		var h := (top - base) * (1.0 - (i + 0.5) / count)
		var center := Vector3(x, base + h, z + (i + 0.5) * step)
		block(center - Vector3.UP * (h * 0.5 + 0.03), Vector3(2.0 * PATH_HALF, h + 0.06, step), mat)
		for side in [-1, 1]:
			block(center + Vector3(side * PATH_HALF, 0.07, 0.0), Vector3(0.16, 0.20, step), mat)
	for side in [-1, 1]:
		var edge: float = x + side * PATH_HALF
		_wall(edge, z, edge, z + run)
		if top > 0.0:
			for t in [0.0, 0.5, 1.0]:
				block(Vector3(edge, lerpf(top, base, t) + 0.32, z + run * t), Vector3(0.16, 0.84, 0.16), mat)
			var beam := block(Vector3(edge, (top + base) * 0.5 + 0.68, z + run * 0.5),
				Vector3(0.12, 0.12, Vector2(run, top - base).length()), mat)
			beam.rotation.x = atan2(top - base, run)
