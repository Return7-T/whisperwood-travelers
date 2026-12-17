extends "res://scripts/scenes/stage.gd"
## Local origin is the middle of the front threshold. +Z faces out.

const TIMBER := preload("res://resources/materials/tex_timber_wall.tres")
const THATCH := preload("res://resources/materials/tex_thatch_roof.tres")
const BRICK := preload("res://resources/materials/tex_moss_ruin_stone.tres")
const WINDOW := preload("res://resources/materials/tex_cottage_window_lit.tres")
const DOOR := preload("res://resources/materials/tex_cottage_door_red.tres")
const DEPTH := 4.6
const EAVE := 2.85
const PEAK := 5.35

var _wood := preload("res://resources/materials/tex_tavern_wood.tres").duplicate() as StandardMaterial3D


func build(width: float, mirror: int, straw: Color) -> void:
	_wood.albedo_color = Color("624338")
	var half := width * 0.5
	var wall := TIMBER.duplicate() as StandardMaterial3D
	wall.uv1_scale = Vector3(0.75, 0.5, 1)
	block(Vector3(0, EAVE * 0.5, -DEPTH / 2), Vector3(width, EAVE, DEPTH), wall)
	block(Vector3(0, 0.18, -DEPTH / 2), Vector3(width + 0.16, 0.37, DEPTH + 0.16), BRICK)
	for x in [-half, 0, half]:
		block(Vector3(x, EAVE / 2, 0), Vector3(0.19, EAVE, 0.24), _wood)
	block(Vector3(0, EAVE, 0), Vector3(width, 0.2, 0.25), _wood)
	_gables(half, wall)
	_roof(half, straw)
	_chimney(mirror * half * 0.51)

	# The source tiles contain several staggered cottages. Isolate one opening.
	var door := _crop(DOOR, Rect2(10, 5, 36, 43))
	var door_x := -mirror * half * 0.48
	surface(Vector3(door_x, 1.23, 0.135), Vector2(1.83, 2.46), door, true)
	block(Vector3(door_x, 0.065, 0.25), Vector3(1.93, 0.13, 0.5), BRICK)
	var lit := _crop(WINDOW, Rect2(21, 21, 22, 24))
	lit.emission_enabled = true
	lit.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	lit.emission_texture = lit.albedo_texture
	lit.emission = Color("ffb052")
	lit.emission_energy_multiplier = 1.25
	var wx := mirror * half * 0.47
	surface(Vector3(wx, 1.56, 0.14), Vector2(1.46, 1.55), lit, true)
	block(Vector3(wx, 0.76, 0.2), Vector3(1.7, 0.13, 0.4), _wood)
	surface(Vector3(0, 3.68, 0.15), Vector2(0.84, 0.92), lit, true)
	var shutters := _wood.duplicate() as StandardMaterial3D
	shutters.albedo_color = Color("526148") if mirror == 1 else Color("805136")
	for side: int in [-1, 1]:
		var sx := wx + side * 0.88
		block(Vector3(sx, 1.6, 0.09), Vector3(0.3, 1.4, 0.14), shutters)
		for y in [1.08, 2.1]:
			block(Vector3(sx, y, 0.16), Vector3(0.32, 0.09, 0.06), _wood)
		var glass := prop(preload("res://assets/props/prop_window_lit.png"), side * (half + 0.04), -1.88, 0.8)
		glass.rotation_degrees.y = 90 * side
		glass.shaded = false
	light(Vector3(wx, 1.55, 0.68), Color("ffac4c"), 1.2, 2.65)
	obstacle(Vector2(0, -DEPTH * 0.5), Vector2(width, DEPTH))


func _crop(tile: StandardMaterial3D, pixels: Rect2) -> StandardMaterial3D:
	var mat := tile.duplicate() as StandardMaterial3D
	mat.uv1_offset = Vector3(pixels.position.x, pixels.position.y, 0) / 128
	mat.uv1_scale = Vector3(pixels.size.x, pixels.size.y, 1) / 128
	return mat


func _gables(half: float, mat: Material) -> void:
	var triangle := SurfaceTool.new()
	triangle.begin(Mesh.PRIMITIVE_TRIANGLES)
	triangle.set_material(mat)
	for z in [0.0, -DEPTH]:
		for corner in [Vector2(-half, EAVE), Vector2(0, PEAK), Vector2(half, EAVE)]:
			triangle.set_uv(Vector2(corner.x / (2 * half) + 0.5, (PEAK - corner.y) / 3.75))
			triangle.add_vertex(Vector3(corner.x, corner.y, z))
	triangle.generate_normals()
	var facade := MeshInstance3D.new()
	facade.mesh = triangle.commit()
	add_child(facade)
	block(Vector3(0, (EAVE + PEAK) / 2, 0), Vector3(0.17, PEAK - EAVE, 0.19), _wood)
	for side: int in [-1, 1]:
		block(Vector3(side * half * 0.43, EAVE + 0.61, 0.035), Vector3(0.13, 1.6, 0.18), _wood).rotation.z = side * 0.7


func _roof(half: float, color: Color) -> void:
	var thatch := THATCH.duplicate() as StandardMaterial3D
	thatch.albedo_color = color
	thatch.uv1_scale = Vector3(1.7, 1.12, 1.0)
	var pitch := atan2(PEAK - EAVE, half)
	var run := half + 0.42
	var length := run / cos(pitch)
	# The local Y of each textured roof plane points uphill, so straw courses
	# remain horizontal on both pitches, even on the rotated mill.
	for side: int in [-1, 1]:
		var at := Vector3(side * run / 2, PEAK - run * tan(pitch) / 2, -DEPTH / 2)
		var angle := -side * pitch
		block(at, Vector3(length, 0.4, DEPTH + 0.84), thatch).rotation.z = angle
		block(Vector3(at.x, at.y - 0.2, 0.21), Vector3(length, 0.18, 0.22), _wood).rotation.z = angle
		var shingle := surface(at, Vector2(DEPTH + 0.86, length), thatch, true)
		shingle.basis = Basis(Vector3.BACK, angle) * Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.BACK, side * PI / 2)
		shingle.position += shingle.basis.z * 0.204
	block(Vector3(0, PEAK + 0.1, -DEPTH / 2), Vector3(0.52, 0.52, DEPTH + 0.94), thatch).rotation.z = PI / 4


func _chimney(x: float) -> void:
	var brick := BRICK.duplicate() as StandardMaterial3D
	brick.uv1_scale = Vector3(0.27, 0.68, 1)
	var tip := Vector3(x, PEAK + 0.3, -2.6)
	block(tip - Vector3.UP * 1.1, Vector3(0.72, 2.2, 0.76), brick)
	block(tip, Vector3(0.92, 0.2, 0.96), BRICK)
	var smoke := CPUParticles3D.new()
	smoke.name = "ChimneySmoke"
	smoke.position = tip + Vector3.UP * 0.12
	smoke.amount = 20
	smoke.lifetime = 3.4
	smoke.preprocess = 3.4
	smoke.direction = Vector3.UP
	smoke.spread = 16
	smoke.initial_velocity_min = 0.75
	smoke.initial_velocity_max = 1.25
	smoke.gravity = Vector3(0.24, 0.12, 0)
	smoke.scale_amount_min = 0.38
	smoke.scale_amount_max = 0.78
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color(1, 1, 1, 0.24), Color(1, 1, 1, 0)])
	smoke.scale_amount_curve = Curve.new()
	smoke.scale_amount_curve.add_point(Vector2(0, 0.48))
	smoke.scale_amount_curve.add_point(Vector2(1, 1))
	var puff := QuadMesh.new()
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://shaders/chimney_smoke.gdshader")
	puff.material = haze
	smoke.mesh = puff
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
