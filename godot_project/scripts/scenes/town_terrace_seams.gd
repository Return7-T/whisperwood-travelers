extends RefCounted
## Render-only dressing for the two central town retaining terraces.
## Coordinates intentionally omit all stair mouths, the fountain and every walk surface.

const SEAM_SHADER := preload("res://shaders/town_retaining_seam.gdshader")
const MASONRY := preload("res://assets/textures/hd2d_v4/v4_ashlar_wall.png")
const SHALE := preload("res://assets/textures/tex_cliff_rock_face.png")
const EARTH := preload("res://assets/textures/hd2d_v4/v4_dirt_verge.png")
const MOSS := preload("res://assets/textures/hd2d_v4/v4_grass_meadow.png")
const RUNS := [
	# x start, outer x, south face z, crest y, toe y, optional east return length.
	[-12.75, -5.53, -1.50, 1.50, 0.00, 0.00],
	[-0.42, 4.40, -1.50, 1.50, 0.00, 2.55],
	[-4.36, -0.94, -7.20, 3.00, 1.50, 0.00],
]
# Displacement in meters, bottom to crest. The plinth blends into a worn footer;
# the cap alternates shallow mortar and projecting stones instead of a box lip.
const FRACTIONS := [0.00, 0.15, 0.39, 0.67, 0.86, 1.00]
const SECTION_DEPTH := [0.065, 0.19, 0.13, 0.09, 0.18, 0.19]

static func install(ground: Node3D) -> void:
	if ground.has_node("TerraceSeamDressing"):
		return
	var holder := Node3D.new()
	holder.name = "TerraceSeamDressing"
	ground.add_child(holder)
	var material := ShaderMaterial.new()
	material.shader = SEAM_SHADER
	material.set_shader_parameter(&"masonry", MASONRY)
	material.set_shader_parameter(&"shale", SHALE)
	material.set_shader_parameter(&"verge", EARTH)
	material.set_shader_parameter(&"moss", MOSS)
	var rubble_material := StandardMaterial3D.new()
	rubble_material.albedo_color = Color("969683")
	rubble_material.albedo_texture = SHALE
	rubble_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	rubble_material.roughness = 0.98
	rubble_material.metallic_specular = 0.04
	for i in RUNS.size():
		_add_shell(holder, material, RUNS[i], i)
		_add_rubble(holder, rubble_material, RUNS[i], i)

static func _add_shell(holder: Node3D, material: ShaderMaterial, run: Array, seed: int) -> void:
	var x0: float = run[0]
	var x1: float = run[1]
	var z: float = run[2]
	var top: float = run[3]
	var base: float = run[4]
	var turn: float = run[5]
	var width: float = x1 - x0
	var end: float = width + turn
	var axes: Array[Vector2] = []
	var outward: Array[Vector2] = []
	var lengths: Array[float] = []
	var count := ceili(width / 0.33)
	for i in range(count + 1):
		var u := float(i) / float(count)
		axes.append(Vector2(lerpf(x0, x1, u), z))
		outward.append(Vector2.DOWN)
		lengths.append(width * u)
	if turn > 0.05:
		for i in range(1, 6):
			var angle := PI * 0.1 * float(i)
			axes.append(Vector2(x1, z))
			outward.append(Vector2(sin(angle), cos(angle)))
			lengths.append(width + 0.11 * angle)
		var wraps := ceili(turn / 0.34)
		for i in range(1, wraps + 1):
			var q := turn * float(i) / float(wraps)
			axes.append(Vector2(x1, z - q))
			outward.append(Vector2.RIGHT)
			lengths.append(width + q)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(axes.size() - 1):
		for j in FRACTIONS.size() - 1:
			for index in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1),
					Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				var col: int = index.x
				var row: int = index.y
				var axis := axes[col]
				var n := outward[col]
				var distance := lengths[col]
				var ratio: float = FRACTIONS[row]
				var taper := smoothstep(0.0, 0.57, minf(distance, end - distance))
				var offset: float = SECTION_DEPTH[row] * taper + 0.012
				offset += taper * (0.032 * sin(distance * 9.5 + row * 1.4 + seed) + 0.020 * sin(distance * 4.0 + row * 2.3))
				var y := lerpf(base + 0.018, top + 0.014, ratio)
				if row > 0 and row < FRACTIONS.size() - 1:
					y += taper * 0.035 * sin(distance * 9.7 + 0.8 * row)
				surface.set_color(Color(ratio, taper, 0.0, 1.0))
				surface.set_normal(Vector3(n.x, -0.12 if row <= 1 else 0.10 if row >= 4 else 0.0, n.y).normalized())
				surface.add_vertex(Vector3(axis.x + n.x * offset, y, axis.y + n.y * offset))
		# Bridge the narrow visual gap between the old coping and the outer relief.
		for item in [Vector2i(i, 0), Vector2i(i + 1, 0), Vector2i(i + 1, 1),
				Vector2i(i, 0), Vector2i(i + 1, 1), Vector2i(i, 1)]:
			var col: int = item.x
			var axis := axes[col]
			var n := outward[col]
			var distance := lengths[col]
			var taper := smoothstep(0.0, 0.57, minf(distance, end - distance))
			var offset: float = (SECTION_DEPTH[5] + 0.032 * sin(distance * 9.5 + 7.0 + seed)
					+ 0.020 * sin(distance * 4.0 + 11.5)) * taper + 0.012
			var depth := offset if item.y == 1 else -0.075 * taper
			surface.set_color(Color(1.0, taper, 1.0, 1.0))
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(axis.x + n.x * depth, top + 0.014, axis.y + n.y * depth))
	var instance := MeshInstance3D.new()
	instance.name = "StoneAndVerge_%d" % seed
	instance.mesh = surface.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(instance)

## Short groups of embedded toe chips. The center of each chip is over the original
## wall footprint, not the stair or the walkable path.
static func _add_rubble(holder: Node3D, material: StandardMaterial3D, run: Array, seed: int) -> void:
	var x0: float = run[0]
	var x1: float = run[1]
	var z: float = run[2]
	var base: float = run[4]
	var rng := RandomNumberGenerator.new()
	rng.seed = 131 + seed * 71
	var chip := SphereMesh.new()
	chip.radial_segments = 7
	chip.rings = 3
	chip.material = material
	for anchor in [lerpf(x0, x1, 0.30), lerpf(x0, x1, 0.76)]:
		for i in 3:
			var rock := MeshInstance3D.new()
			rock.mesh = chip
			rock.position = Vector3(anchor + (i - 1) * 0.21, base + 0.017, z + rng.randf_range(0.15, 0.22))
			rock.scale = Vector3(rng.randf_range(0.19, 0.32), rng.randf_range(0.06, 0.12),
				rng.randf_range(0.15, 0.23))
			rock.rotation_degrees.y = rng.randf_range(-53.0, 53.0)
			rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(rock)
