extends "res://scripts/scenes/stage.gd"
## Open south wall keeps the bar, the loft and the hearth in one shot.

const WOOD := preload("res://resources/materials/tex_tavern_wood.tres")
const TIMBER := preload("res://resources/materials/tex_timber_wall.tres")
const STONE := preload("res://resources/materials/tex_stone_cobble.tres")
const WINDOW := preload("res://assets/props/prop_window_lit.png")
const BARRELS := preload("res://assets/props/prop_wine_barrels.png")
const TABLE := preload("res://assets/props/prop_tavern_table.png")
const HEARTH := Vector3(5.75, 0, -4.18)
const TOAST_TABLE := Vector3(3.45, 0, 0.6)

var _oak := _stain(WOOD, "927b75")
var _walnut := _stain(WOOD, "645954")
var _stone := _stain(STONE, "997d71")
var _iron := _stain(null, "382727")
var _fire := OmniLight3D.new()
var _elapsed := 0.0


func _ready() -> void:
	vignette()
	lighting(Color("888499"), Color("efdabe"), 0.48)
	var env := get_world_3d().environment
	env.ssao_enabled = true
	env.ssao_light_affect = 0.8
	env.ssao_radius = 1.1
	env.ssao_intensity = 3.0
	_room()
	_loft()
	_bar()
	_fireplace()
	_chandelier(Vector3(-4.5, 4.05, -1.75))
	_chandelier(Vector3(2.8, 4.3, -1.05))
	_table(TOAST_TABLE)
	_table(Vector3(-3.6, 0, 3.7))
	_table(Vector3(5.8, 0, 4.0), true)
	for p in [Vector2(-7.8, 5.85), Vector2(7.8, -2.9)]:
		prop(BARRELS, p.x, p.y)
		obstacle(p - Vector2(0, 0.75), Vector2(2.35, 2.7))

	var actions := $Interactions
	actions.npc(&"npc_innkeeper", Vector3(-4, 0.12, -3.15), 2.4)
	actions.point(&"town", Vector3(0, 0, -5.2), "返回森荫镇", 1.9)
	# Reach the mugs from the front or sides so the table never hides the toast.
	actions.point(&"toast", TOAST_TABLE + Vector3(0, 0, 0.3), "举杯", 1.9)
	$Party.surface_at = func(_x: float, _z: float) -> StringName: return &"wood"


func _process(delta: float) -> void:
	_elapsed += delta
	_fire.light_energy = 4.6 + 0.45 * sin(_elapsed * 8.3) + 0.25 * sin(_elapsed * 17.1)


func _room() -> void:
	# A narrow stone plinth, dark forest floor and oak silhouettes frame the cutaway.
	tiles(_stain(preload("res://resources/materials/tex_grass_forest.tres"), "433a3a"),
			Vector2(54, 52), Vector3(0, -1.2, 0))
	block(Vector3(0, -0.62, 0.35), Vector3(18, 1.14, 11.9), _stone)
	tiles(_stone, Vector2(18, 1.1), Vector3(0, -0.65, 6.31), 2.25, true)
	tiles(_stain(WOOD, "aea3aa"), Vector2(18, 12), Vector3(0, 0, 0.35), 4.2)
	block(Vector3(0, -0.1, 6.34), Vector3(18.1, 0.22, 0.28), _walnut)
	var plaster := _stain(TIMBER, "b7a5a2")
	tiles(plaster, Vector2(18, 9), Vector3(0, 4.5, -5.65), 9, true)
	tiles(_stone, Vector2(18, 0.82), Vector3(0, 0.41, -5.6), 2.7, true)
	for x in [-8.9, -5.3, -1.42, 1.15, 3.88, 7.1, 8.9]:
		block(Vector3(x, 4.5, -5.52), Vector3(0.22, 9, 0.28), _walnut)
	for y in [0.24, 3.45, 6.6]:
		block(Vector3(0, y, -5.45), Vector3(18, 0.26, 0.32), _walnut)
	for side in [-1, 1]:
		var x: float = side * 8.88
		for z in [-8.0, -4.2, -0.7, 3.2, 7.0]:
			var oak := prop(preload("res://assets/props/prop_tree_oak.png"), x * 1.28, z, -1.1)
			oak.modulate = Color("707985")
		# Side walls end just ahead of the bar to leave the foreground open.
		block(Vector3(x, 2.9, -3.4), Vector3(0.2, 5.8, 4.5), plaster)
		block(Vector3(x, 2.9, -1.15), Vector3(0.28, 5.8, 0.28), _walnut)
		block(Vector3(x, 0.25, 2.55), Vector3(0.22, 0.5, 7.45), _oak)
		var rafter := block(Vector3(x * 0.67, 6.85, -3.4), Vector3(7, 0.26, 5.3), _oak)
		rafter.rotation_degrees.z = -side * 24
	for x in [-7.1, -3.3, 0, 8.04]:
		prop(WINDOW, x, -5.25, 1.4 if x > 7 else 4.32).shaded = false
	for z in [-3.85, -2.15]:
		var window := prop(WINDOW, 8.67, z, 1.95)
		window.rotation_degrees.y = -90
		window.shaded = false
	light(Vector3(8.26, 2.72, -3), Color("99d8ee"), 1.9, 4.3)
	prop(preload("res://assets/props/prop_door_red.png"), 0, -5.2)
	light(Vector3(-0.4, 2.2, -4.05), Color("ffc475"), 1.7, 3.5)


func _loft() -> void:
	# The upper gallery is scenery. Keep the playable route to the door at floor level.
	block(Vector3(-2.55, 3.38, -4.6), Vector3(12.6, 0.25, 1.9), _walnut)
	for x in [-8.5, -1.6]:
		block(Vector3(x, 2.95, -3.62), Vector3(0.27, 5.9, 0.27), _oak)
		block(Vector3(x, 0.22, -3.62), Vector3(0.4, 0.44, 0.4), _stone)
		var direction := 1 if x < -5 else -1
		var brace := block(Vector3(x + 0.56 * direction, 2.88, -3.62), Vector3(1.38, 0.16, 0.2), _oak)
		brace.rotation_degrees.z = 38 * direction
	block(Vector3(-3.9, 3.25, -3.55), Vector3(9.85, 0.16, 0.28), _oak)
	block(Vector3(-3.9, 4.23, -3.63), Vector3(9.85, 0.13, 0.15), _oak)
	for i in 25:
		block(Vector3(-8.7 + 0.4 * i, 3.83, -3.63), Vector3(0.09, 0.68, 0.1), _walnut)
	for i in 12:
		var h := (i + 1) * 0.29
		var z := -1.94 - 0.2 * i
		block(Vector3(2.45, h * 0.5, z), Vector3(2.16, h, 0.22), _walnut)
		block(Vector3(2.45, h + 0.034, z), Vector3(2.21, 0.07, 0.25), _oak)
		if i % 3 == 0:
			for x in [1.43, 3.47]:
				block(Vector3(x, h + 0.46, z), Vector3(0.12, 0.92, 0.12), _walnut)
	for x in [1.43, 3.47]:
		var rail := block(Vector3(x, 2.8, -3.04), Vector3(0.18, 0.14, 4.12), _oak)
		rail.rotation.x = atan2(0.29, 0.2)
	obstacle(Vector2(2.45, -3.66), Vector2(2.2, 3.7))


func _bar() -> void:
	block(Vector3(-5.12, 0.05, -3.7), Vector3(7.25, 0.14, 3.66), _oak)
	for x in [-5.13, -2.98]:
		prop(preload("res://assets/props/prop_bookshelf.png"), x, -4.9, 0.12)
	prop(BARRELS, -7.45, -4.22, 0.12)
	block(Vector3(-5.1, 0.46, -2.13), Vector3(7.0, 0.9, 0.7), _oak)
	for i in 8:
		block(Vector3(-8.42 + i * 0.95, 0.46, -1.77), Vector3(0.1, 0.86, 0.06), _walnut)
	block(Vector3(-5.1, 0.93, -2.13), Vector3(7.2, 0.15, 0.9), WOOD)
	var foam := _stain(null, "f5d3a4")
	for x in [-7.7, -7.28, -5.2, -3.05, -2.58]:
		_round(Vector3(x, 1.16, -2.12), 0.12, 0.31, _oak)
		_round(Vector3(x, 1.32, -2.12), 0.125, 0.04, foam)
		block(Vector3(x + 0.15, 1.18, -2.12), Vector3(0.105, 0.13, 0.055), _walnut)
	for x in [-7.6, -6.1, -2.28]:
		_stool(Vector3(x, 0, -1.22))
		obstacle(Vector2(x, -1.22), Vector2(0.67, 0.66))
	obstacle(Vector2(-5.12, -3.6), Vector2(7.25, 3.78))
	light(Vector3(-3.85, 2.02, -2.05), Color("ffb565"), 2.6, 5.2)


func _table(at: Vector3, bench := false) -> void:
	var table := prop(TABLE, at.x, at.z)
	table.flip_h = bench
	obstacle(Vector2(at.x, at.z - 0.3), Vector2(2.42, 2.3))
	if bench:
		block(at + Vector3(0, 0.5, 0.77), Vector3(2.36, 0.14, 0.46), _oak)
		for x in [-0.85, 0.85]:
			block(at + Vector3(x, 0.22, 0.77), Vector3(0.18, 0.44, 0.4), _walnut)
	else:
		_stool(at + Vector3(-0.9, 0, 0.65))
		_stool(at + Vector3(0.9, 0, 0.65))
	light(at + Vector3(-0.24, 2, 0.65), Color("ffc176"), 1.3, 3.4)


func _stool(at: Vector3) -> void:
	_round(at + Vector3.UP * 0.52, 0.32, 0.13, WOOD)
	for i in 3:
		var leg := Vector3(0.22, 0.22, 0).rotated(Vector3.UP, TAU * i / 3)
		block(at + leg, Vector3(0.1, 0.47, 0.1), _walnut)


func _chandelier(at: Vector3) -> void:
	block(at + Vector3(0, 1.75, -1.9), Vector3(0.2, 0.22, 4.3), _walnut)
	block(at + Vector3.UP * 0.9, Vector3(0.045, 1.8, 0.045), _iron)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.65
	ring.outer_radius = 0.79
	ring.rings = 16
	ring.ring_segments = 6
	ring.material = _iron
	var fixture := MeshInstance3D.new()
	fixture.mesh = ring
	fixture.position = at
	add_child(fixture)
	var glow := _stain(null, "ffdf95")
	glow.emission_enabled = true
	glow.emission = Color("ffc165")
	glow.emission_energy_multiplier = 5.5
	var wax := _stain(null, "ffe6ae")
	for i in 6:
		var socket := Vector3(0.72, 0, 0).rotated(Vector3.UP, TAU * i / 6)
		if i % 2 == 0:
			var spoke := block(at + socket * 0.5, Vector3(0.75, 0.065, 0.065), _iron)
			spoke.rotation.y = TAU * i / 6
		_round(at + socket + Vector3.UP * 0.18, 0.064, 0.31, wax)
		_round(at + socket + Vector3.UP * 0.42, 0.042, 0.15, glow)
	var candlelight := OmniLight3D.new()
	candlelight.position = at + Vector3.DOWN * 0.45
	candlelight.light_color = Color("ffd493")
	candlelight.light_energy = 2.6
	candlelight.omni_range = 7.5
	candlelight.shadow_enabled = true
	add_child(candlelight)


func _fireplace() -> void:
	block(HEARTH + Vector3(0, 1.38, -0.75), Vector3(2.75, 2.76, 1.04), _stone)
	block(HEARTH + Vector3(0, 4.72, -0.75), Vector3(1.7, 4.4, 1.05), _stone)
	block(HEARTH + Vector3(0, 2.89, -0.75), Vector3(2.16, 0.42, 1.09), _stone)
	prop(preload("res://assets/props/prop_fireplace.png"), HEARTH.x, HEARTH.z)
	obstacle(Vector2(HEARTH.x, -4.65), Vector2(3.15, 2.3))
	_fire.name = "Firelight"
	_fire.position = HEARTH + Vector3(0, 1, 1)
	_fire.omni_range = 5.6
	_fire.shadow_enabled = true
	_fire.light_color = Color("ff792d")
	add_child(_fire)

	var ember := _stain(null, "ffce78")
	ember.emission_enabled = true
	ember.emission = Color("ff7e24")
	ember.emission_energy_multiplier = 6
	ember.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var spark := QuadMesh.new()
	spark.size = Vector2(0.035, 0.06)
	spark.material = ember
	var plume := ParticleProcessMaterial.new()
	plume.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	plume.emission_box_extents = Vector3(0.5, 0.12, 0.08)
	plume.gravity = Vector3(0.12, 0.45, 0)
	plume.direction = Vector3.UP
	plume.spread = 19
	plume.initial_velocity_min = 0.55
	plume.initial_velocity_max = 1.7
	plume.scale_min = 0.4
	plume.scale_max = 1.15
	var sparks := GPUParticles3D.new()
	sparks.name = "HearthSparks"
	sparks.position = HEARTH + Vector3(0, 0.77, 0.28)
	sparks.amount = 28
	sparks.lifetime = 1.42
	sparks.preprocess = sparks.lifetime
	sparks.process_material = plume
	sparks.draw_pass_1 = spark
	sparks.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	add_child(sparks)


func _round(at: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 10
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.material = material
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = at
	add_child(item)


func _stain(source: StandardMaterial3D, tint: Color) -> StandardMaterial3D:
	var mat := source.duplicate() as StandardMaterial3D if source else StandardMaterial3D.new()
	mat.albedo_color = tint
	return mat
