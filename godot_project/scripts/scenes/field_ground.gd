extends "res://scripts/scenes/stage.gd"
## Glowwood Trail. The stair top, width and rise drive both meshes and the party's height.
## A south-facing pair descends from camp. The east bank has a three-turn ascent and a side spur.

const BANK := 5.2
const DECK_Z := 0.75
const BRIDGE_HALF := 1.68
const TIER1_Y := 1.52
const TIER2_Y := 3.16
const TIER3_Y := 4.80
const SUMMIT_Y := 6.44
const RUN := 3.6
const HALF := 1.70

const GRASS_WALL := preload("res://resources/materials/tex_cliff_grass_wall.tres")
const WOOD_TREAD := preload("res://resources/materials/tex_wood_stair_tread.tres")
const CLIFF := preload("res://resources/materials/hd2d_v4/v4_cliff_rock.tres")
const ASHLAR := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const TREAD := preload("res://resources/materials/hd2d_v4/v4_plaza_flagstone.tres")
const MOSS := preload("res://resources/materials/tex_moss_ruin_stone.tres")
const DARK_TIMBER := preload("res://resources/materials/hd2d_v4/v4_timber_dark.tres")
const PLANK := preload("res://resources/materials/hd2d_v4/v4_wood_plank.tres")

const GLB_GARLAND := preload("res://assets/models/town/prop3d_garland.glb")
const GLB_VINE_LANTERN := preload("res://assets/models/field/prop3d_vine_lantern.glb")
const GLB_STAIR_LANTERN := preload("res://assets/models/town/prop3d_stair_lantern.glb")
const GLB_IRON_FENCE := preload("res://assets/models/town/prop3d_iron_fence.glb")
const GLB_BOULDER := preload("res://assets/models/town/cliff_boulder_moss.glb")
const GLB_GRASS_BANK := preload("res://assets/models/town/cliff_grass_bank.glb")
const GLB_FERN := preload("res://assets/models/town/foliage_fern_tuft.glb")
const GLB_GRASS := preload("res://assets/models/town/foliage_grass_cluster.glb")
const GLB_BUSH := preload("res://assets/models/town/foliage_bush_flower.glb")
const GLB_LOG := preload("res://assets/models/field/prop3d_fallen_moss_log.glb")

var _path := ShaderMaterial.new()
var _cliff: StandardMaterial3D
var _ashlar: StandardMaterial3D
var _tread: StandardMaterial3D
var _moss: StandardMaterial3D
var _wood: StandardMaterial3D
var _log_tread: StandardMaterial3D
var _terraces: Array[Dictionary] = []
var flights: Array[Dictionary] = []
var _rope := StandardMaterial3D.new()


func _ready() -> void:
	_cliff = _pbr(CLIFF, Color("849697"), 3.2)
	_ashlar = _pbr(ASHLAR, Color("9ba5a0"), 2.8)
	_tread = _pbr(TREAD, Color("b4c2bc"), 2.4)
	_moss = _pbr(MOSS, Color("9bb6a8"), 3.0)
	_wood = _pbr(DARK_TIMBER, Color("a98566"), 2.4)
	_log_tread = _pbr(WOOD_TREAD, Color("f6dfb4"), 2.4)
	_rope.albedo_color = Color("9f7d54")
	_rope.roughness = 0.92

	_setup_ground_shader()

	# Camp and the two balcony landings sit above the far side of the gorge.
	_shelf(-56, -18, -36, 34, TIER2_Y)
	_shelf(-18, -BANK, 14, 34, TIER2_Y)
	_shelf(-18, -BANK, 6, 14, TIER1_Y)
	_shelf(-18, -BANK, -36, 6, 0)
	# North-facing steps on the east bank lead past the waterfall to the watchtower.
	_shelf(BANK, 11.4, -4.2, 34, 0)
	_shelf(11.4, 26, -4.2, 34, TIER1_Y)
	_shelf(26, 56, -4.2, 34, TIER2_Y)
	_shelf(BANK, 56, -13.6, -4.2, TIER2_Y)
	_shelf(-BANK, 28, -36, -13.6, TIER3_Y)
	_shelf(28, 56, -36, -13.6, SUMMIT_Y)

	# Each rim runs along a drop. Its only opening is the width of its stairway.
	_rim(Vector3(-18, TIER2_Y, 14), Vector3(-BANK, TIER2_Y, 14), TIER1_Y, -9, true)
	_rim(Vector3(-18, TIER1_Y, 6), Vector3(-BANK, TIER1_Y, 6), 0, -14.6, true)
	_rim(Vector3(-18, TIER2_Y, -6), Vector3(-18, TIER2_Y, 6), 0, INF, true)
	_rim(Vector3(-18, TIER2_Y, 6), Vector3(-18, TIER2_Y, 14), TIER1_Y, INF, true)
	_rim(Vector3(11.4, TIER1_Y, -4.2), Vector3(11.4, TIER1_Y, 12), 0, DECK_Z)
	_rim(Vector3(26, TIER2_Y, -4.2), Vector3(26, TIER2_Y, 18), TIER1_Y, 10)
	_rim(Vector3(BANK, TIER2_Y, -4.2), Vector3(11.4, TIER2_Y, -4.2), 0)
	_rim(Vector3(11.4, TIER2_Y, -4.2), Vector3(26, TIER2_Y, -4.2), TIER1_Y, 23)
	_rim(Vector3(10, TIER3_Y, -13.6), Vector3(28, TIER3_Y, -13.6), TIER2_Y, 14)
	_rim(Vector3(28, SUMMIT_Y, -26), Vector3(28, SUMMIT_Y, -13.6), TIER3_Y, -17)
	# The taller sanctuary sits over a second layer of crags.
	_rim(Vector3(28, SUMMIT_Y, -13.6), Vector3(43, SUMMIT_Y, -13.6), TIER2_Y)

	_stair(Vector3(-9, TIER2_Y, 14), Vector3.BACK, TIER1_Y, true)
	_stair(Vector3(-14.6, TIER1_Y, 6), Vector3.BACK, 0)
	_stair(Vector3(11.4, TIER1_Y, DECK_Z), Vector3.RIGHT, 0)
	_stair(Vector3(23, TIER2_Y, -4.2), Vector3.FORWARD, TIER1_Y, true)
	_stair(Vector3(14, TIER3_Y, -13.6), Vector3.FORWARD, TIER2_Y, true)
	_stair(Vector3(28, SUMMIT_Y, -17), Vector3.RIGHT, TIER3_Y)
	_stair(Vector3(26, TIER2_Y, 10), Vector3.RIGHT, TIER1_Y, true)

	# Canyon, woodland boundaries and the bends of the hidden trail.
	_fence(-BANK, -26, BANK, DECK_Z - BRIDGE_HALF + 0.22)
	_fence(-BANK, DECK_Z + BRIDGE_HALF - 0.22, BANK, 25)
	_fence(-40, -26, -18, 13)
	_fence(-18, -26, -BANK, -2.8)
	# Standing room at the foot of each south bluff stays in front of the skyline.
	_fence(-12.9, 4.1, -BANK, 6)
	_fence(-18, 4.1, -16.3, 6)
	_fence(-18, 11.6, -10.7, 14)
	_fence(-7.3, 11.6, -BANK, 14)
	_fence(-10.6, -2.8, -5.3, -1.86)
	_fence(BANK, -4.2, 11.4, -3.17)
	_fence(-37, 13, -31.7, 16.6)
	_fence(-37, 20.25, -31.7, 24)
	_fence(-6, 5.75, -BANK, 25)
	_fence(BANK, 4.7, 11.4, 25)
	_fence(BANK, -26, 11.6, -4.2)
	_fence(11.6, -26, 28, -19.3)
	_fence(11.4, 4.9, 17.6, 25)
	_fence(17.6, 12.7, 40, 25)
	_fence(22.5, 3.3, 26, 7.6)
	_fence(26, -13.6, 40, 6.5)
	_fence(36.6, 6.5, 40, 12.7)

	_bridge()
	_west_culvert()
	_mask_all_cliffs_and_banks()
	_gorge_edges()


func _setup_ground_shader() -> void:
	_path.shader = preload("res://shaders/glowwood_path.gdshader")
	_path.set_shader_parameter(&"leaf_floor", preload("res://assets/textures/tex_forest_leaf_floor.png"))
	_path.set_shader_parameter(&"leaf_normal", preload("res://assets/textures/normals/tex_forest_leaf_floor_normal.png"))
	_path.set_shader_parameter(&"grass", preload("res://assets/textures/tex_grass_forest.png"))
	_path.set_shader_parameter(&"grass_normal", preload("res://assets/textures/normals/tex_grass_forest_normal.png"))
	_path.set_shader_parameter(&"dirt", preload("res://assets/textures/tex_dirt_trail.png"))
	_path.set_shader_parameter(&"dirt_normal", preload("res://assets/textures/normals/tex_dirt_trail_normal.png"))
	_path.set_shader_parameter(&"cobble", preload("res://assets/textures/tex_cobble_mossy.png"))
	_path.set_shader_parameter(&"cobble_normal", preload("res://assets/textures/normals/tex_cobble_mossy_normal.png"))
	_path.set_shader_parameter(&"ruin_floor", preload("res://assets/textures/tex_ruin_carved_floor.png"))
	_path.set_shader_parameter(&"ruin_normal", preload("res://assets/textures/normals/tex_ruin_carved_floor_normal.png"))


func _pbr(source: StandardMaterial3D, tint: Color, uv_div := 3.0) -> StandardMaterial3D:
	# Duplicate preserves Sobel pixel normal maps while keeping dead-matte Octopath II roughness.
	var mat := source.duplicate() as StandardMaterial3D
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE / uv_div
	mat.albedo_color = tint
	mat.roughness = maxf(mat.roughness, 0.94)
	mat.metallic_specular = minf(mat.metallic_specular, 0.05)
	return mat


func _shelf(x0: float, x1: float, z0: float, z1: float, h: float) -> void:
	_terraces.append({"bounds": Rect2(x0, z0, x1 - x0, z1 - z0), "height": h})
	var center := Vector3((x0 + x1) * 0.5, h, (z0 + z1) * 0.5)
	surface(center, Vector2(x1 - x0, z1 - z0), _path)
	var depth := h + 5.2
	block(center - Vector3.UP * (depth * 0.5 + 0.015),
		Vector3(x1 - x0 - 0.02, depth, z1 - z0 - 0.02), _cliff)


func _fence(x0: float, z0: float, x1: float, z1: float) -> void:
	# The summit is higher than the standard 6 m obstacle top. Keep the bridge sag in range too.
	var barrier := obstacle(Vector2(x0 + x1, z0 + z1) * 0.5,
		Vector2(maxf(0.14, absf(x1 - x0)), maxf(0.14, absf(z1 - z0))))
	barrier.position.y = 3.8


func _rim(start: Vector3, end: Vector3, base: float, opening := INF, reverse := false) -> void:
	var axis := Vector3.AXIS_Z if start.x == end.x else Vector3.AXIS_X
	if is_finite(opening):
		var dir := (end - start).normalized()
		_rim(start, start + dir * (opening - HALF - start[axis]), base, INF, reverse)
		_rim(start + dir * (opening + HALF - start[axis]), end, base, INF, reverse)
		return
	_fence(start.x, start.z, end.x, end.z)
	var length := start.distance_to(end)
	var height := start.y - base
	var yaw := (-PI / 2.0 if axis == Vector3.AXIS_Z else 0.0) + (PI if reverse else 0.0)
	var out := Vector3.BACK.rotated(Vector3.UP, yaw)
	var wall := tiles(GRASS_WALL, Vector2(length, height), (start + end) * 0.5 + out * 0.014
			- Vector3.UP * height * 0.5, 2.6, true)
	wall.rotation.y = yaw
	var count := ceili(length / 3.1)
	for i in count:
		var at := start.lerp(end, (i + 0.5) / count) + out * 0.08
		if i % 2 == 0 and not reverse:
			var lip := glb(GLB_GRASS_BANK, Vector3(at.x, at.y - 0.36, at.z), rad_to_deg(yaw),
					Vector3(clampf(length / (count * 2.5), 0.72, 1.15), 0.70, 0.68))
			lip.rotation.y = yaw
		if i % 3 != 0 and not reverse:
			var plant := at - out * 0.35
			glb(GLB_GRASS if i % 2 == 1 else GLB_BUSH, Vector3(plant.x, plant.y, plant.z),
					float(i) * 47.0, Vector3.ONE * (0.82 if i % 2 == 1 else 0.58))


func height_at(x: float, z: float) -> float:
	if absf(x) < BANK and z >= -13.6:
		return _sag(x)
	var point := Vector2(x, z)
	for flight in flights:
		var delta: Vector2 = flight.head - point
		var along := delta.dot(flight.dir)
		if along >= 0 and along <= RUN and absf(delta.cross(flight.dir)) <= HALF:
			return flight.top - flight.rise * along / RUN
	for terrace in _terraces:
		if terrace.bounds.has_point(point):
			return terrace.height
	return 0.0


func surface_at(x: float, z: float) -> StringName:
	# 1. Suspension wood bridge across the twin-waterfall gorge.
	if absf(x) <= BANK + 0.15 and absf(z - DECK_Z) <= BRIDGE_HALF + 0.15:
		return &"wood"

	# 2. Seven stair flights: timber log flights return &"wood", carved stone flights return &"stone".
	var point := Vector2(x, z)
	for flight in flights:
		var delta: Vector2 = flight.head - point
		var along := delta.dot(flight.dir)
		if along >= 0.0 and along <= RUN and absf(delta.cross(flight.dir)) <= HALF:
			return &"wood" if flight.get("timber", false) else &"stone"

	# 3. Ranger cabin front timber porch & threshold.
	if x >= -29.8 and x <= -23.8 and z >= 12.6 and z <= 14.35:
		return &"wood"

	# 4. Gorge stream & walkable shallow creek edges beside the bridge heads and watermill.
	if absf(x) < BANK and z >= -13.6:
		return &"water"
	var y := height_at(x, z)
	if y < 0.25:
		if (x >= -6.35 and x <= -BANK + 0.15 and z >= -2.2 and z <= 4.5 and absf(z - DECK_Z) > BRIDGE_HALF - 0.1) \
				or (x >= BANK - 0.15 and x <= 6.25 and z >= -3.3 and z <= 4.7 and absf(z - DECK_Z) > BRIDGE_HALF - 0.1):
			return &"water"

	# 5. Stone: west culvert bridge, gorge stone landings, watchtower court, hollow shrine dais, summit ruins.
	if x <= -31.8 and z >= 16.5 and z <= 20.3:
		return &"stone"
	if y > 6.0 and ((x >= 28.0 and x <= 39.0 and z >= -25.0 and z <= -14.8) \
			or point.distance_to(Vector2(35.0, -20.8)) <= 4.6):
		return &"stone"
	if y > 4.0 and y < 6.0 and x >= 12.4 and x <= 25.2 and z >= -19.2 and z <= -13.8:
		return &"stone"
	if y > 2.8 and y < 3.6 and x >= 28.8 and x <= 35.4 and z >= 6.4 and z <= 11.2:
		return &"stone"
	if y < 0.25 and ((x >= -9.6 and x <= -BANK and z >= -2.9 and z <= 2.1) \
			or (x >= BANK and x <= 11.4 and absf(z - DECK_Z) <= 1.65)):
		return &"stone"

	# 6. Forest dirt trail, moss & leaf floor.
	return &"grass"


func _sag(x: float) -> float:
	return 0.62 * (pow(x / BANK, 2) - 1.0)


func _stair(top: Vector3, uphill: Vector3, base_y: float, timber := false) -> void:
	var rise := top.y - base_y
	flights.append({"head": Vector2(top.x, top.z), "dir": Vector2(uphill.x, uphill.z),
		"top": top.y, "rise": rise, "timber": timber})
	var crossway := uphill.cross(Vector3.UP)
	var yaw := PI * 0.5 if uphill == Vector3.RIGHT else 0.0
	var count := 12
	var tread_len := RUN / count
	var tread := _log_tread if timber else _tread
	for i in count:
		var center := top - uphill * (i + 0.5) * tread_len - Vector3.UP * (i + 0.5) * rise / count
		var h := rise * (count - i - 0.5) / count
		block(center - Vector3.UP * (h * 0.5), Vector3(HALF * 2.0, h, tread_len), _wood if timber else _cliff).rotation.y = yaw
		block(center - Vector3.UP * 0.032 - uphill * 0.015,
			Vector3(HALF * 2.0 + 0.06, 0.075, tread_len + 0.02), tread).rotation.y = yaw
		for side: int in [-1, 1]:
			var edge := center + crossway * side * (HALF + 0.08)
			block(edge + Vector3.UP * 0.14, Vector3(0.36, 0.42, tread_len + 0.02), _wood if timber else _ashlar).rotation.y = yaw
			block(edge + Vector3.UP * 0.37, Vector3(0.42, 0.09, tread_len + 0.03), tread if timber else _moss).rotation.y = yaw
			if i % 3 == 1:
				var rune := StandardMaterial3D.new()
				rune.emission_enabled = true
				rune.emission = Color("56ffd4")
				rune.emission_energy_multiplier = 2.6
				block(edge + Vector3.UP * 0.425, Vector3(0.11, 0.014, 0.11), rune).rotation.y = PI * 0.25
	# Guarded stair cheeks, stone newel lanterns at stair feet, and warm/emerald accents.
	for side: int in [-1, 1]:
		var edge_top := top + crossway * HALF * side
		var edge_foot := edge_top - uphill * RUN
		_fence(minf(edge_top.x, edge_foot.x), minf(edge_top.z, edge_foot.z),
			maxf(edge_top.x, edge_foot.x), maxf(edge_top.z, edge_foot.z))
		# Short carved stone lantern at stair bottom corners
		var foot_post := edge_foot + crossway * side * 0.20 - uphill * 0.12
		_fence(foot_post.x - 0.27, foot_post.z - 0.27, foot_post.x + 0.27, foot_post.z + 0.27)
		block(Vector3(foot_post.x, base_y + 0.22, foot_post.z), Vector3(0.52, 0.44, 0.52), _ashlar)
		glb(GLB_STAIR_LANTERN, Vector3(foot_post.x, base_y + 0.44, foot_post.z), 0.0, Vector3.ONE * 0.78)
		if side == 1:
			light(Vector3(foot_post.x, base_y + 1.45, foot_post.z + 0.35), Color("ffb654"), 2.4, 5.2)
		light(edge_top - uphill * RUN * 0.5 + Vector3.UP * 0.4, Color("52ffd2"), 1.5, 3.8)


func _bridge() -> void:
	var count := 34
	var dx := BANK * 2.0 / count
	for i in count:
		var x := -BANK + (i + 0.5) * dx
		var plank := PLANK.duplicate() as StandardMaterial3D
		plank.uv1_scale = Vector3(1.0, dx / 3.2, 1.0)
		plank.uv1_offset.y = i * dx / 3.2
		var deck := block(Vector3(x, _sag(x) - 0.08, DECK_Z),
			Vector3(BRIDGE_HALF * 2.0, 0.16, dx - 0.011), plank)
		deck.basis = Basis(Vector3.BACK, atan(1.24 * x / (BANK * BANK))) * Basis(Vector3.UP, PI * 0.5)

	# Heavy timber abutment anchor beams gripping both mossy canyon lips
	for side_x: int in [-1, 1]:
		block(Vector3(side_x * (BANK + 0.22), -0.14, DECK_Z), Vector3(0.85, 0.36, BRIDGE_HALF * 2.2), _ashlar)
		block(Vector3(side_x * (BANK + 0.18), -0.45, DECK_Z), Vector3(0.68, 0.95, BRIDGE_HALF * 2.05), _cliff)

	for side: int in [-1, 1]:
		var rail_z := DECK_Z + side * (BRIDGE_HALF - 0.12)
		var prev := Vector3.ZERO
		for i in 15:
			var x := lerpf(-BANK, BANK, i / 14.0)
			var base := Vector3(x, _sag(x), rail_z)
			var is_end := i == 0 or i == 14
			var cap := base + Vector3.UP * (1.28 if is_end else 0.92)
			_beam(base - Vector3.UP * 0.28, cap + Vector3.UP * 0.15, 0.24 if is_end else 0.055,
				_wood if is_end else _rope)
			if is_end:
				for h in [0.24, 0.35, 1.06, 1.16]:
					block(base + Vector3.UP * h, Vector3(0.30, 0.06, 0.30), _rope)
			if i > 0:
				_beam(prev, cap, 0.084, _rope)
				_beam(prev - Vector3.UP * 0.92, cap - Vector3.UP * 0.92, 0.14, _wood)
			prev = cap

	# Overhead suspension arch posts & lush warm orange bulb garlands spanning the gorge!
	for x in [-BANK + 0.1, 0.0, BANK - 0.1]:
		var top_y := 2.95 if absf(x) > 1.0 else 2.65
		var base_y := _sag(x) - 0.2
		_beam(Vector3(x, base_y, DECK_Z - BRIDGE_HALF - 0.12),
			Vector3(x, top_y, DECK_Z - BRIDGE_HALF - 0.12), 0.14, _wood)
	for g_spec in [
		{"x": -3.1, "y": 2.45, "z": DECK_Z - BRIDGE_HALF - 0.14, "rz": -0.05, "s": 0.92},
		{"x": 0.0, "y": 2.28, "z": DECK_Z - BRIDGE_HALF - 0.10, "rz": 0.0, "s": 0.96},
		{"x": 3.1, "y": 2.45, "z": DECK_Z - BRIDGE_HALF - 0.14, "rz": 0.05, "s": 0.92},
	]:
		var lights := glb(GLB_GARLAND, Vector3(g_spec.x, g_spec.y, g_spec.z), 0.0, Vector3.ONE * g_spec.s)
		lights.rotation.z = g_spec.rz
		light(Vector3(g_spec.x, g_spec.y + 0.12, DECK_Z - 0.6), Color("ffad48"), 2.8, 5.4)

	# Hanging vine firefly lantern posts (3D GLB) at all 4 bridge entrances!
	for x in [-BANK - 0.45, BANK + 0.45]:
		for side: int in [-1, 1]:
			var z := DECK_Z + side * (BRIDGE_HALF + 0.48)
			glb(GLB_VINE_LANTERN, Vector3(x, 0.0, z), 180.0 if x > 0.0 else 0.0, Vector3.ONE * 1.02)
			if side < 0:
				light(Vector3(x, 2.25, z + 0.45), Color("ffba52"), 3.4, 6.2)
			else:
				light(Vector3(x, 2.05, z - 0.25), Color("ffa846"), 2.2, 4.8)


func _west_culvert() -> void:
	# West stone approach bridge / culvert with 3D wrought-iron railings framing the Whisperwood exit.
	for side: int in [-1, 1]:
		var z := 18.4 + side * 1.9
		block(Vector3(-34.2, TIER2_Y + 0.16, z), Vector3(4.8, 0.32, 0.36), _ashlar)
		block(Vector3(-34.2, TIER2_Y + 0.35, z), Vector3(4.92, 0.10, 0.44), _tread)
		for x in [-35.4, -33.0]:
			glb(GLB_IRON_FENCE, Vector3(x, TIER2_Y + 0.4, z), 0.0, Vector3(0.78, 0.86, 0.86))
		for x in [-36.5, -31.9]:
			block(Vector3(x, TIER2_Y + 0.38, z), Vector3(0.46, 0.76, 0.46), _ashlar)
			glb(GLB_BOULDER, Vector3(x, TIER2_Y - 0.05, z + side * 0.76), x * 17.0, Vector3.ONE * 0.92)


func _mask_all_cliffs_and_banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5026

	# 1. River Gorge West & East Canyon Walls (X = +/-5.2, clear of bridge opening Z in [-1.15, +2.65])
	for side: int in [-1, 1]:
		var bx := side * BANK
		var north_batter := block(Vector3(bx - side * 0.45, -1.55, -9.65), Vector3(1.25, 2.55, 8.7), _cliff)
		north_batter.rotation.z = side * 0.24
		var south_batter := block(Vector3(bx - side * 0.52, -2.35, 9.4), Vector3(1.30, 3.55, 13.0), _cliff)
		south_batter.rotation.z = side * 0.22
		for i in 22:
			var z := -11.5 + i * 1.18
			if z > -5.45 and z < -1.55 and side < 0:
				continue
			if z > DECK_Z - BRIDGE_HALF - 0.55 and z < DECK_Z + BRIDGE_HALF + 0.55:
				continue
			var rock_y := -1.45 if z < 4.4 else -2.75
			var rh := rng.randf_range(1.15, 2.15)
			var r := block(
				Vector3(bx - side * rng.randf_range(0.22, 0.72), minf(-0.22 - rh * 0.5, rock_y + rh * 0.15), z),
				Vector3(rng.randf_range(0.95, 1.55), rh, rng.randf_range(0.95, 1.55)),
				_cliff if i % 3 != 0 else _moss
			)
			r.rotation = Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(-0.45, 0.45), side * rng.randf_range(0.14, 0.34))
		# Staggered 3D mossy boulders & 3D ferns hugging waterline and upper lip!
		for z in [-8.2, -5.8, -3.4, -2.0, 3.3, 4.9, 6.6, 8.5, 10.6]:
			if side < 0 and z > -5.45 and z < -1.55:
				continue
			var s_b := rng.randf_range(0.92, 1.28)
			var wy := -2.12 if z < 4.5 else -3.60
			glb(GLB_BOULDER, Vector3(bx - side * 0.45, wy, z), rng.randf_range(0.0, 360.0), Vector3.ONE * s_b)
			if z > -4.0 and z < 5.5:
				glb(GLB_BOULDER, Vector3(bx + side * 0.32, -0.10, z + 0.2), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.84, 1.16))
				glb(GLB_FERN, Vector3(bx + side * 0.85, 0.0, z - 0.25), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.88, 1.18))

	# 2. East Gorge North Cliff Face (Z = -4.2, X in [5.2, 11.4], drop from 3.16m -> 0.00m)
	var eg_batter := block(Vector3(8.3, 1.22, -4.05), Vector3(6.4, 3.15, 1.15), _cliff)
	eg_batter.rotation.x = 0.26
	for x in [6.0, 7.6, 9.3, 10.7]:
		var crag := block(Vector3(x, rng.randf_range(0.75, 1.35), -3.88 + rng.randf_range(-0.15, 0.18)),
			Vector3(rng.randf_range(1.2, 1.75), rng.randf_range(1.5, 2.35), rng.randf_range(0.9, 1.35)), _cliff)
		crag.rotation = Vector3(rng.randf_range(0.16, 0.30), rng.randf_range(-0.28, 0.28), rng.randf_range(-0.12, 0.12))
		glb(GLB_BOULDER, Vector3(x, -0.06, -3.35), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.92, 1.22))
		glb(GLB_FERN, Vector3(x + 0.35, 0.0, -3.05), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.90, 1.18))
		glb(GLB_BOULDER, Vector3(x - 0.15, TIER2_Y - 0.08, -4.35), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.74, 0.96))
		glb(GLB_FERN, Vector3(x + 0.25, TIER2_Y, -4.45), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.88, 1.18))

	# Sparse sloped rock toes & 3D fallen mossy logs
	for p in [
		Vector3(13, TIER1_Y, -3.9), Vector3(18, TIER1_Y, -3.85), Vector3(20, TIER1_Y, -3.9),
		Vector3(17.5, TIER2_Y, -13.3), Vector3(21.5, TIER2_Y, -13.15), Vector3(24.8, TIER2_Y, -13.2),
		Vector3(25.7, TIER1_Y, -2), Vector3(25.7, TIER1_Y, 3.3), Vector3(25.5, TIER1_Y, 6.5),
		Vector3(27.8, TIER3_Y, -14.5), Vector3(-17.7, 0, -1.2), Vector3(-17.75, TIER1_Y, 8.5)
	]:
		var rock := block(p + Vector3.UP * 0.36, Vector3(1.65, 1.0, 1.05), _moss)
		rock.rotation = Vector3(0.18, rng.randf_range(-0.5, 0.5), rng.randf_range(-0.22, 0.2))
		glb(GLB_BOULDER, Vector3(p.x - 0.28, p.y - 0.04, p.z + 0.4), rng.randf_range(0.0, 360.0), Vector3.ONE * 0.72)
		glb(GLB_FERN, Vector3(p.x + 0.64, p.y, p.z + 0.57), rng.randf_range(0.0, 360.0), Vector3.ONE * 0.90)
		_fence(p.x - 0.9, p.z - 0.48, p.x + 0.9, p.z + 0.72)
	for p in [
		Vector3(-19.8, TIER2_Y, 21.65), Vector3(-10.2, 0, -1.9),
		Vector3(14.2, TIER1_Y, 4.75), Vector3(16.8, TIER1_Y, 9.8),
		Vector3(19.5, TIER2_Y, -12.35), Vector3(29.1, TIER2_Y, 7.2),
		Vector3(37.5, SUMMIT_Y, -14.4)
	]:
		glb(GLB_LOG, p, 14.0 if p.x > 0 else -12.0, Vector3.ONE * 0.92)
		_fence(p.x - 1.1, p.z - 0.22, p.x + 1.1, p.z + 0.22)


func _gorge_edges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 10617
	for side: int in [-1, 1]:
		for i in 12:
			var z := 6.4 + i * 1.46
			var x := side * BANK
			var y := height_at(x + side * 0.01, z)
			var depth := y + 4.45
			var crag := block(Vector3(x - side * 0.32, y - depth * 0.55, z),
				Vector3(rng.randf_range(1.15, 1.8), depth, 1.96), _cliff if i % 3 == 0 else _moss)
			crag.rotation = Vector3(0.06, rng.randf_range(-0.34, 0.34), -side * rng.randf_range(0.1, 0.27))
			glb(GLB_BOULDER, Vector3(x, y - 0.52, z), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.84, 1.22))
			glb(GLB_GRASS if i % 2 == 1 else GLB_FERN, Vector3(x + side * 0.24, y, z + 0.16), rng.randf_range(0.0, 360.0), Vector3.ONE * 0.92)
			if i % 2 == 1:
				glb(GLB_BOULDER, Vector3(x - side * 1.12, -3.76, z), rng.randf_range(0.0, 360.0), Vector3.ONE * 0.94)
	for p in [
		Vector2(-17.95, 2.3), Vector2(-17.75, 5.6), Vector2(-17.9, 9.3),
		Vector2(-17.84, 12.75), Vector2(25.9, 1.5), Vector2(25.67, 4.15),
		Vector2(25.8, 7.0), Vector2(25.9, 12.6), Vector2(27.92, -21.0)
	]:
		var y := height_at(p.x, p.y)
		_fence(p.x - 0.8, p.y - 0.33, p.x + 0.8, p.y + 0.33)
		glb(GLB_BOULDER, Vector3(p.x, y - 0.05, p.y), p.x * 23.0, Vector3.ONE * 0.96)
		glb(GLB_GRASS, Vector3(p.x + 0.44, y, p.y + 0.36), p.y * 19.0, Vector3.ONE * 0.98)


func _beam(a: Vector3, b: Vector3, width: float, mat: Material) -> void:
	var v := b - a
	var piece := block((a + b) * 0.5, Vector3(v.length(), width, width), mat)
	piece.rotation.z = atan2(v.y, v.x)
