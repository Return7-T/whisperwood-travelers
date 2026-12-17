extends Node3D
## The visually compact snow trail and PartyController share this exact surface.

const PATH_SHADER := preload("res://shaders/snow_trail_floor.gdshader")
const SOUTH := Vector2(-2.25, 14.35)
const TURN_A := Vector2(-2.8, 8.0)
const TURN_B := Vector2(2.75, 1.6)
const CROSS := Vector2(3.2, -5.1)
const UPPER := Vector2(-1.2, -11.5)
const FORK := Vector2(-2.1, -17.65)
const TOWN := Vector2(7.8, -28.1)
const ALTAR := Vector2(-9.35, -25.65)


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = PATH_SHADER
	mat.set_shader_parameter(&"moss", preload("res://assets/textures/hd2d_v4/v4_grass_meadow.png"))
	mat.set_shader_parameter(&"earthen", preload("res://assets/textures/hd2d_v4/v4_dirt_verge.png"))
	mat.set_shader_parameter(&"stone", preload("res://assets/textures/hd2d_v4/v4_cliff_rock.png"))
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	var subdivisions := Vector2i(124, 147)
	var x0 := -31.0
	var z0 := -49.0
	for iz in range(subdivisions.y + 1):
		for ix in range(subdivisions.x + 1):
			var x := x0 + float(ix) * 0.5
			var z := z0 + float(iz) * 0.5
			verts.append(Vector3(x, height_at(x, z), z))
	var row := subdivisions.x + 1
	for iz in subdivisions.y:
		for ix in subdivisions.x:
			var key := iz * row + ix
			indices.append_array(PackedInt32Array([key, key + 1, key + row, key + 1, key + row + 1, key + row]))
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var normals := PackedVector3Array()
	for v in verts:
		var rx := height_at(v.x + 0.12, v.z) - height_at(v.x - 0.12, v.z)
		var rz := height_at(v.x, v.z + 0.12) - height_at(v.x, v.z - 0.12)
		normals.append(Vector3(-rx, 0.24, -rz).normalized())
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "ThawToSnowSurface"
	ground.mesh = mesh
	ground.material_override = mat
	add_child(ground)


func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var delta := b - a
	return p.distance_to(a + delta * clampf((p - a).dot(delta) / delta.length_squared(), 0.0, 1.0))


func distance_from_path(v: Vector2) -> float:
	var d := minf(_seg(v, SOUTH, TURN_A), _seg(v, TURN_A, TURN_B))
	d = minf(d, _seg(v, TURN_B, CROSS))
	d = minf(d, _seg(v, CROSS, UPPER))
	d = minf(d, _seg(v, UPPER, FORK))
	d = minf(d, _seg(v, FORK, TOWN))
	return minf(d, _seg(v, FORK, ALTAR))


func stream_distance(x: float, z: float) -> float:
	return absf(z + 7.1 + 0.57 * sin(x * 0.40))


func height_at(x: float, z: float) -> float:
	var verge := smoothstep(1.3, 5.8, distance_from_path(Vector2(x, z)))
	var lift := maxf(0.0, 15.0 - z) * 0.033
	var uneven := (0.24 * sin(x * 0.38 + z * 0.31) + 0.19 * cos(x * 0.63 - z * 0.37)) * verge
	var stream := 1.0 - smoothstep(0.68, 1.85, stream_distance(x, z))
	return lift + uneven - stream * verge * 0.58


func world_at(v: Vector2) -> Vector3:
	return Vector3(v.x, height_at(v.x, v.y), v.y)


func surface_at(x: float, z: float) -> StringName:
	if (distance_from_path(Vector2(x, z)) < 1.38 and stream_distance(x, z) < 1.45):
		return &"wood"
	if (distance_from_path(Vector2(x, z)) < 1.5 and (z < -21.0 or z > 11.4)):
		return &"stone"
	return &"grass"
