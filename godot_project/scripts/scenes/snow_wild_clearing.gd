extends "res://scripts/scenes/stage.gd"
## Only the snow-trail patrol uses this set. Keep the main encounter canvas empty;
## the two berms, irregular windfalls and gaps in the canopy make the forest.

const FLOOR := preload("res://shaders/snow_clearing_floor.gdshader")
const FROST_ROCK := preload("res://shaders/snow_clearing_rock.gdshader")
const FIR_SHADER := preload("res://shaders/snow_trail_fir.gdshader")
const NEEDLES := preload("res://assets/textures/hd2d_v4/v4_leaf_pine.png")
const SHALE := preload("res://assets/textures/hd2d_v4/v4_cliff_rock.png")
const SOIL := preload("res://assets/textures/hd2d_v4/v4_dirt_verge.png")
const FIRS := preload("res://assets/models/town/tree_pine_forest.glb")
const ROCKS := preload("res://assets/models/town/cliff_rock_wide.glb")
const BLOCKS := preload("res://assets/models/town/cliff_rock_tall.glb")
const WINDFALL := preload("res://assets/models/field/prop3d_fallen_moss_log.glb")
const TWIG := preload("res://assets/models/town/foliage_fern_tuft.glb")

var _frost: Array[ShaderMaterial] = []
var _floor := ShaderMaterial.new()
var _slate := ShaderMaterial.new()


func build() -> void:
	_floor.shader = FLOOR
	_floor.set_shader_parameter(&"earth", SOIL)
	_floor.set_shader_parameter(&"shale", SHALE)
	_set_rock_material()
	surface(Vector3(0, -0.035, -7.4), Vector2(56.0, 52.0), _floor).name = "PackedSnowAndTrail"
	for frost in [0.35, 0.52, 0.68, 0.86]:
		var variant := ShaderMaterial.new()
		variant.shader = FIR_SHADER
		variant.set_shader_parameter(&"needles", NEEDLES)
		variant.set_shader_parameter(&"frost", frost)
		_frost.append(variant)

	var left := _group("LeftWindthrow")
	_fir(left, Vector3(-7.8, -0.05, -2.3), 1.40, 42, 3)
	_fir(left, Vector3(-10.2, -0.03, -3.8), 1.08, -25, 1)
	_fir(left, Vector3(-8.9, -0.05, -6.4), 1.24, 96, 2)
	_fir(left, Vector3(-6.2, -0.08, -6.2), 0.74, -50, 3)
	_drift(left, Vector3(-8.5,-0.125,-3.55), Vector3(2.45,0.36,1.47), -29)
	_drift(left, Vector3(-6.7,-0.12,-5.4), Vector3(1.74,0.27,1.4), 24)
	_rock(left, ROCKS, Vector3(-7.45,-0.26,-3.25), -51, Vector3(0.85,0.43,0.62))
	_rock(left, ROCKS, Vector3(-6.35,-0.27,-4.6), 8, Vector3(0.50,0.19,0.42))
	_log(left, Vector3(-7.9,-0.10,-4.95), -28.0, 0.87)
	_fern_cluster(left, Vector3(-6.6,0.0,-4.36), 0.83, -69)
	_fern_cluster(left, Vector3(-8.9,0.0,-2.37), 0.73, 31)

	var right := _group("RightGlacialBank")
	_rock(right, BLOCKS, Vector3(7.85,-0.42,-7.1), 37, Vector3(1.1,0.83,0.92))
	_rock(right, ROCKS, Vector3(6.83,-0.40,-6.34), -21, Vector3(1.02,0.56,0.70))
	_rock(right, ROCKS, Vector3(5.91,-0.32,-6.73), 14, Vector3(0.71,0.43,0.67))
	_rock(right, ROCKS, Vector3(8.76,-0.44,-8.8), 110, Vector3(1.38,0.72,0.84))
	_rock(right, ROCKS, Vector3(3.44,-0.27,-8.05), 72, Vector3(0.36,0.28,0.27))
	_rock(right, ROCKS, Vector3(4.42,-0.23,-8.76), -23, Vector3(0.67,0.45,0.56))
	_rock(right, ROCKS, Vector3(4.06,-0.095,-7.82), 42, Vector3(0.23,0.17,0.22))
	_drift(right, Vector3(7.72,-0.155,-6.14), Vector3(2.4,0.49,1.64), -14)
	_drift(right, Vector3(5.82,-0.195,-7.60), Vector3(1.26,0.48,0.81), 50)
	_fir(right, Vector3(9.37,0.0,-7.63), 1.20, -58, 2)
	_fir(right, Vector3(7.45,0.04,-10.43), 1.09, 45, 3)
	_fir(right, Vector3(10.80,-0.10,-10.30), 1.33, 14, 1)
	_fir(right, Vector3(8.81,0.04,-6.10), 0.66, -95, 3)
	_fern_cluster(right, Vector3(6.35,0.0,-5.5), 0.69, 37)

	var back := _group("TrailThroughThePines")
	# The trail curves through two offset clusters, not to an evenly spaced wall.
	for mark in [
		[-7.6,-12.4,1.16,2],[-6.3,-14.6,1.36,2],[-4.6,-11.9,0.81,3],
		[-2.7,-13.1,1.23,3],[-1.5,-15.25,1.35,1],[-4.65,-18.4,1.07,2],
		[0.1,-17.8,1.3,1],[0.8,-21.4,0.94,2],[5.78,-13.64,1.27,2],
		[4.39,-15.8,0.81,3],[7.58,-16.17,1.43,2],[4.96,-20.4,1.22,2],
		[-11.2,-11.7,1.41,2],[11.9,-13.0,1.21,3],[-15.3,-8.2,1.35,1],
		[-12.88,-15.37,1.55,2],[-16.8,-16.1,1.35,3],[14.23,-17.8,1.2,2],
	]:
		_fir(back, Vector3(mark[0],-0.1,mark[1]), mark[2], mark[0]*57.0 + mark[1]*37.0, mark[3], false)
	_drift(back, Vector3(-4.9,-0.20,-9.0), Vector3(4.6,0.60,1.8), -17)
	_drift(back, Vector3(7.1,-0.35,-13.0), Vector3(3.5,0.76,2.61), 27)
	_rock(back, ROCKS, Vector3(-4.7,-0.28,-8.7), 11, Vector3(1.07,0.39,0.6))
	_rock(back, ROCKS, Vector3(-3.89,-0.16,-6.32), 27, Vector3(0.62,0.38,0.47))
	_rock(back, ROCKS, Vector3(-4.43,-0.08,-5.86), -12, Vector3(0.25,0.20,0.22))
	_log(back, Vector3(-5.31,-0.23,-9.82), 94, 0.61)

	var rim := _group("ForegroundSilhouettes")
	# At the rim only: no props in the actor dashes / rally space.
	_fir(rim, Vector3(-11.68,-0.15,5.45), 1.44, 37, 0)
	_fir(rim, Vector3(12.8,-0.15,5.70), 1.22, -42, 0)
	_drift(rim, Vector3(-10.91,-0.21,6.21), Vector3(1.79,0.42,1.32), -42)
	_rock(rim, ROCKS, Vector3(-10.24,-0.16,6.35), 82, Vector3(0.82,0.48,0.57))
	_rock(rim, ROCKS, Vector3(11.71,-0.18,6.8), -37, Vector3(0.89,0.46,0.60))
	_log(rim, Vector3(12.44,-0.1,5.88), 61, 0.86)


func _set_rock_material() -> void:
	_slate.shader = FROST_ROCK
	_slate.set_shader_parameter(&"stone", SHALE)


func _group(label: String) -> Node3D:
	var group := Node3D.new()
	group.name = label
	add_child(group)
	return group


func _fir(host: Node3D, pos: Vector3, height: float, yaw: float, cold: int,
		shadow := true) -> void:
	var tree := glb(FIRS, pos, yaw, Vector3.ONE * height, host)
	for mesh: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
		if not shadow:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var src := mesh.get_active_material(i) as BaseMaterial3D
			if src != null and src.resource_name.begins_with("M_LeafCard"):
				mesh.set_surface_override_material(i, _frost[cold])


func _rock(host: Node3D, prefab: PackedScene, pos: Vector3, yaw: float, scale_to: Vector3) -> void:
	var form := glb(prefab, pos, yaw, scale_to, host)
	for mesh: MeshInstance3D in form.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _slate


func _drift(host: Node3D, pos: Vector3, dims: Vector3, yaw: float) -> void:
	var bank := SphereMesh.new()
	bank.radius = 0.5
	bank.height = 1.0
	bank.radial_segments = 14
	bank.rings = 7
	bank.material = _floor
	var mound := MeshInstance3D.new()
	mound.mesh = bank
	mound.position = pos
	mound.rotation_degrees.y = yaw
	mound.scale = dims
	host.add_child(mound)


func _log(host: Node3D, pos: Vector3, yaw: float, size: float) -> void:
	glb(WINDFALL, pos, yaw, Vector3.ONE * size, host)
	_drift(host, pos + Vector3(0.33,0.13,-0.05),
			Vector3(1.28,0.37,0.50) * size, yaw - 2.0)


func _fern_cluster(host: Node3D, foot: Vector3, size: float, yaw: float) -> void:
	# Muted dry needles at sheltered feet; use a few embedded tufts, not flower beds.
	var fern := glb(TWIG, foot - Vector3.UP * 0.10, yaw, Vector3.ONE * size, host)
	for mesh: MeshInstance3D in fern.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(i) as BaseMaterial3D
			if source == null:
				continue
			var base := source.duplicate() as BaseMaterial3D
			base.albedo_color = Color("77837c")
			mesh.set_surface_override_material(i, base)

