extends "res://scripts/scenes/stage.gd"
## Origin is the accessible point in front of the gate, facing south (+Z).
## Shared by Glowwood Trail summit altar and the Boss Shrine backdrop.

const BARK := preload("res://resources/materials/tex_bark_ancient.tres")
const CARVED := preload("res://resources/materials/tex_ruin_carved_floor.tres")
const ASHLAR := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const GLB_OBELISK := preload("res://assets/models/field/prop3d_rune_obelisk.glb")
const GLB_BRAZIER := preload("res://assets/models/town/prop3d_brazier_pillar.glb")
const SIDES := 10

var _vertices := 0


func _ready() -> void:
	_altar()
	_tree()
	var seal := ShaderMaterial.new()
	seal.shader = preload("res://shaders/ancient_gate.gdshader")
	var portal := surface(Vector3(0, 2.48, -1.96), Vector2(4.4, 5.2), seal, true)
	portal.name = "Portal"
	portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light(Vector3(0, 2.42, -1.5), Color("72ffdc"), 6.2, 6.8)
	light(Vector3(0, 0.77, -1.18), Color("31ffe8"), 2.6, 4.0)
	_motes()


func _altar() -> void:
	# Preserve V3 Sobel PBR normal maps on carved temple floor & ashlar risers.
	var carved := CARVED.duplicate() as StandardMaterial3D
	carved.uv1_triplanar = true
	carved.uv1_world_triplanar = true
	carved.uv1_scale = Vector3.ONE / 2.8
	var stone := ASHLAR.duplicate() as StandardMaterial3D
	stone.uv1_triplanar = true
	stone.uv1_world_triplanar = true
	stone.uv1_scale = Vector3.ONE / 2.8
	stone.albedo_color = Color("96a69e")
	for i in 3:
		var w := 5.4 - i * 0.46
		var d := 3.5 - i * 0.28
		var z := -2.17 - 0.13 * i
		block(Vector3(0, 0.08 + 0.16 * i, z), Vector3(w, 0.15, d), stone)
		block(Vector3(0, 0.16 + 0.16 * i, z), Vector3(w + 0.04, 0.04, d + 0.04), carved)
	obstacle(Vector2(0, -2.18), Vector2(5.3, 3.4))
	# Flanking glowing 3D rune obelisks + warm 3D stone brazier pillars!
	for side: int in [-1, 1]:
		glb(GLB_OBELISK, Vector3(side * 3.65, 0.0, -2.18), side * -18.0, Vector3.ONE * 1.04)
		obstacle(Vector2(side * 3.65, -2.25), Vector2(1.25, 1.35))
		light(Vector3(side * 3.45, 2.05, -1.45), Color("58ffe0"), 2.2, 4.6)

		glb(GLB_BRAZIER, Vector3(side * 2.55, 0.0, -0.52), 0.0, Vector3.ONE * 0.96)
		obstacle(Vector2(side * 2.55, -0.52), Vector2(0.75, 0.72))
		light(Vector3(side * 2.55, 2.25, -0.15), Color("ffa442"), 2.6, 5.2)


func _tree() -> void:
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_material(BARK)
	for side: int in [-1, 1]:
		# The trunks braid into a single crown above the opening.
		_limb(wood, side, [
			Vector4(2.1, -0.25, -2.63, 1.06), Vector4(2.17, 1.42, -2.4, 0.81),
			Vector4(2.38, 2.75, -2.54, 0.7), Vector4(1.7, 4.23, -2.47, 0.66),
			Vector4(0.23, 5.1, -2.65 + 0.28 * side, 0.92),
			Vector4(-0.58, 6.46, -2.68, 0.97), Vector4(-0.83, 8, -3.15, 0.75)])
		_limb(wood, side, [
			Vector4(0.4, 4.93, -2.55, 0.45), Vector4(1.87, 5.65, -2.67, 0.56),
			Vector4(2.81, 5.69 + 0.24 * side, -2.72, 0.47),
			Vector4(3.96, 6.6, -2.95, 0.3), Vector4(4.9, 6.98, -3.25, 0.02)])
		_limb(wood, side, [
			Vector4(2.68, 5.66, -2.73, 0.25), Vector4(3.22, 6.61, -2.48, 0.2),
			Vector4(3.15, 7.52, -2.61, 0.02)])
		_limb(wood, side, [
			Vector4(2.3, 2.46, -2.47, 0.42), Vector4(2.54, 1.56, -1.79, 0.36),
			Vector4(2.17, 0.7, -1.31, 0.29), Vector4(2.72, 0.26, -0.78, 0.19),
			Vector4(3.83, -0.08, -0.42, 0.025)])
		_limb(wood, side, [
			Vector4(2.07, 3.65, -2.27, 0.35), Vector4(2.82, 2.78, -2.48, 0.36),
			Vector4(2.95, 1.15, -2.71, 0.32), Vector4(3.58, 0.49, -2.01, 0.24),
			Vector4(4.89, -0.12, -1.58, 0.055)])
		_limb(wood, side, [
			Vector4(2.02, 1.7, -2.14, 0.45), Vector4(1.72, 1.14, -1.66, 0.31),
			Vector4(1.36, 0.64, -1.36, 0.2), Vector4(0.46, 0.45, -1.11, 0.028)])
	var trunk := MeshInstance3D.new()
	trunk.name = "AncientTree"
	trunk.mesh = wood.commit()
	add_child(trunk)


## Sweep tapered, uneven sections along a branch. W is radius in metres.
func _limb(wood: SurfaceTool, side: int, knots: Array[Vector4]) -> void:
	var offset := _vertices
	_vertices += knots.size() * (SIDES + 1)
	var length := 0.0
	var previous := Vector3.ZERO
	for i in knots.size():
		var knot := knots[i]
		var origin := Vector3(knot.x * side, knot.y, knot.z)
		var delta := knots[mini(i + 1, knots.size() - 1)] - knots[maxi(i - 1, 0)]
		var tangent := Vector3(delta.x * side, delta.y, delta.z).normalized()
		var right := tangent.cross(Vector3.BACK).normalized()
		var back := tangent.cross(right)
		if i > 0:
			length += previous.distance_to(origin)
		previous = origin
		for j in SIDES + 1:
			var a := TAU * j / SIDES
			var normal := right * cos(a) + back * sin(a)
			wood.set_uv(Vector2(float(j) / SIDES, length / 3.2))
			wood.set_normal(normal)
			wood.add_vertex(origin + normal * knot.w * (1.0 + 0.09 * sin(a * 4 + i)))
			if i > 0 and j < SIDES:
				var a0 := offset + (i - 1) * (SIDES + 1) + j
				var b0 := a0 + SIDES + 1
				for v in [a0, b0, b0 + 1, a0, b0 + 1, a0 + 1]:
					wood.add_index(v)


func _motes() -> void:
	var dust := StandardMaterial3D.new()
	dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.albedo_color = Color(2.5, 1.75, 0.6)
	dust.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var star := QuadMesh.new()
	star.size = Vector2(0.05, 0.08)
	star.material = dust
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(2.17, 0.75, 0.53)
	drift.gravity = Vector3(0, 0.42, 0)
	drift.direction = Vector3.UP
	drift.spread = 55
	drift.initial_velocity_min = 0.45
	drift.initial_velocity_max = 1.02
	drift.scale_min = 0.35
	drift.scale_max = 1.15
	var motes := GPUParticles3D.new()
	motes.name = "DriftingGold"
	motes.amount = 58
	motes.lifetime = 3.3
	motes.preprocess = 3.3
	motes.position = Vector3(0, 1.18, -1.68)
	motes.process_material = drift
	motes.draw_pass_1 = star
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.visibility_aabb = AABB(Vector3(-4, -1, -3), Vector3(8, 7, 6))
	add_child(motes)
