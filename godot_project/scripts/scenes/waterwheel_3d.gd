extends "res://scripts/scenes/stage.gd"
## Overshot wheel. Local +Z runs down the horizontal shaft, out of the mill's
## east wing. Only the rotor is animated. The bearing and millrace stay put.

const Stage := preload("res://scripts/scenes/stage.gd")
const WALNUT := preload("res://resources/materials/hd2d_v4/v4_timber_dark.tres")
const OAK := preload("res://resources/materials/hd2d_v4/v4_wood_plank.tres")
const HALF_WIDTH := 0.23 # fraction of rotor radius between paddle centre and cheeks
const SPOKES := 8
const PADDLES := 12
const FACETS := 24
const IMPACT_ANGLE := 1.0 # radians above the downstream horizontal

var _phase := 0.0
var _speed: float
var _spray: CPUParticles3D


func build_waterwheel_3d(center: Vector3, radius: float, wall_x: float,
		speed: float, spray_name: StringName) -> CPUParticles3D:
	var mill := get_parent() as Stage
	position = center
	_speed = speed
	# Keep the grain and the PBR normals locked to each turning piece.
	var dark := WALNUT.duplicate() as StandardMaterial3D
	dark.uv1_triplanar = true
	dark.uv1_scale = Vector3.ONE / 1.65
	var oak := OAK.duplicate() as StandardMaterial3D
	oak.uv1_triplanar = true
	oak.uv1_scale = Vector3.ONE / 2.1
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("e7a455")
	brass.metallic = 0.54
	brass.roughness = 0.43

	var cheek := _rim_mesh(radius)
	for side: int in [-1, 1]:
		var rim := MeshInstance3D.new()
		rim.name = "RimFront" if side > 0 else "RimRear"
		rim.mesh = cheek
		rim.position.z = side * HALF_WIDTH * radius
		add_child(rim)

	for i in SPOKES:
		var angle := TAU * i / SPOKES
		var radial := Vector3.RIGHT.rotated(Vector3.BACK, angle)
		var beam := block(radial * (radius * 0.475), Vector3(0.63, 0.09, 0.49) * radius, dark)
		beam.name = "Spoke%02d" % (i + 1)
		beam.rotation.z = angle
		# The tenon and its gilt pin sit proud of the front rim.
		var peg := block((radial * 0.825 + Vector3.BACK * 0.31) * radius,
			Vector3(0.11, 0.105, 0.04) * radius, dark)
		peg.rotation.z = angle
		block(peg.position + Vector3.BACK * (radius * 0.025), Vector3.ONE * radius * 0.045, brass)

	for i in PADDLES:
		var angle := TAU * i / PADDLES
		var radial := Vector3.RIGHT.rotated(Vector3.BACK, angle)
		# Broad radial boards span the clear width. A lip on the upstream side
		# of each board forms a shallow bucket without touching the next spoke.
		var board := block(radial * (radius * 0.91), Vector3(0.18, 0.052, 2.0 * HALF_WIDTH) * radius, oak)
		board.name = "Paddle%02d" % (i + 1)
		board.rotation.z = angle
		var toe := block((radial * 0.84 + Vector3.BACK.cross(radial) * 0.09) * radius,
			Vector3(0.04, 0.13, 2.0 * HALF_WIDTH) * radius, dark)
		toe.rotation.z = angle

	# The axle's rear face seats inside the fixed timber bearing on the wall.
	var bearing_z := center.z - radius * 0.54
	_shaft("Axle", -0.54, 0.43, 0.112, radius, dark)
	_shaft("Hub", -0.30, 0.32, 0.195, radius, oak)
	_shaft("HubBand", 0.32, 0.352, 0.168, radius, brass)
	_shaft("EndPin", 0.43, 0.45, 0.052, radius, brass)
	_mount(mill, center, wall_x, bearing_z, dark, oak)
	var hit := _millrace(mill, center, wall_x, radius, dark, oak)
	mill.light(center + Vector3(0.55, 1.9, 2.7), Color("ffcd91"), 3.5, 6.0)
	mill.light(center + Vector3(0.25, -1.2, 1.2), Color("69e5f1"), 1.7, 4.0)
	_spray = _splash(mill, hit, spray_name)
	return _spray


func _process(delta: float) -> void:
	# Reconstruct from a bounded angle to avoid drift or shear over long runs.
	_phase = fposmod(_phase - _speed * delta, TAU)
	basis = Basis(Vector3.BACK, _phase)
	# Water mists continually, with a stronger kick as each paddle catches it.
	var contact := maxf(0.0, cos(PADDLES * (_phase - IMPACT_ANGLE)))
	_spray.initial_velocity_max = 1.72 + 1.18 * contact * contact


func _shaft(id: String, start: float, end: float, width: float, radius: float, mat: Material) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 12
	cylinder.rings = 1
	cylinder.top_radius = radius * width
	cylinder.bottom_radius = radius * width
	cylinder.height = radius * (end - start)
	cylinder.material = mat
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = cylinder
	part.position.z = radius * (start + end) * 0.5
	part.rotation.x = PI / 2.0
	add_child(part)


func _rim_mesh(radius: float) -> ArrayMesh:
	# A closed, bevelled annulus. Mitred sectors meet exactly at their edges.
	# UV runs lengthwise along each plank, including its end grain.
	var wood := OAK.duplicate() as StandardMaterial3D
	wood.vertex_color_use_as_albedo = true
	var profile := [Vector2(0.735, -0.045), Vector2(0.758, -0.07), Vector2(0.91, -0.07),
		Vector2(0.935, -0.045), Vector2(0.935, 0.045), Vector2(0.91, 0.07),
		Vector2(0.758, 0.07), Vector2(0.735, 0.045)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(wood)
	st.set_smooth_group(-1)
	for i in FACETS:
		for j in profile.size():
			var tint := Color("ffdea7") if j == 1 or j == 5 else Color("977154")
			st.set_color(tint if i % 2 == 0 else tint.darkened(0.14))
			for corner: Vector2 in [Vector2.ZERO, Vector2.DOWN, Vector2.ONE,
					Vector2.ZERO, Vector2.ONE, Vector2.RIGHT]:
				var p: Vector2 = profile[(j + int(corner.y)) % profile.size()]
				var a := TAU * (i + corner.x - 0.5) / FACETS
				st.set_uv(Vector2(0.15 + 0.65 * corner.x, (corner.y + i % 6) / 6.0))
				st.add_vertex(Vector3(cos(a) * p.x, sin(a) * p.x, p.y) * radius)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


func _mount(mill: Stage, c: Vector3, wall_x: float, z: float, dark: Material, oak: Material) -> void:
	# Cantilevered timber bent, rigidly tied back into the east side wall.
	var span := c.x - wall_x
	var reach := Vector2(span, 1.35)
	mill.block(Vector3(wall_x, c.y + 0.8, z), Vector3(0.42, 3.5, 0.56), dark)
	mill.block(Vector3(wall_x + span * 0.5, c.y, z), Vector3(span, 0.48, 0.55), dark)
	var brace := mill.block(Vector3(wall_x + span * 0.5, c.y + 0.675, z),
		Vector3(reach.length(), 0.24, 0.32), dark)
	brace.rotation.z = -reach.angle()
	var bearing := mill.block(Vector3(c.x, c.y, z), Vector3(0.8, 0.85, 0.64), oak)
	bearing.name = "AxleBearing"


func _millrace(mill: Stage, c: Vector3, wall_x: float, r: float, dark: Material, oak: Material) -> Vector3:
	# An L-shaped elevated sluice from upstream, cantilevered over the wheel.
	var y := c.y + r + 0.86
	var bend := wall_x + 1.03
	var start := bend - 0.40
	var end := c.x + 0.16 * r
	var length := end - start
	var x := (start + end) * 0.5
	var feed_length := 5.64
	var feed_z := c.z - 0.40 - feed_length * 0.5
	mill.block(Vector3(bend, y - 0.22, feed_z), Vector3(0.8, 0.20, feed_length), dark)
	mill.block(Vector3(x, y - 0.22, c.z), Vector3(length, 0.20, 0.8), dark)
	for side: int in [-1, 1]:
		mill.block(Vector3(bend + side * 0.33, y + 0.015, feed_z), Vector3(0.14, 0.27, feed_length), oak)
		var cut := 0.8 if side < 0 else 0.0
		mill.block(Vector3(x + cut * 0.5, y + 0.015, c.z + side * 0.33),
			Vector3(length - cut, 0.27, 0.14), oak)
	mill.block(Vector3(start + 0.07, y + 0.015, c.z), Vector3(0.14, 0.27, 0.54), oak)
	for offset in [1.45, 3.65, 5.6]:
		mill.block(Vector3(bend, (y - 2.82) * 0.5, c.z - offset), Vector3(0.25, y + 2.18, 0.25), dark)
		mill.block(Vector3(bend, y - 0.41, c.z - offset), Vector3(1.08, 0.18, 0.24), oak)

	# The ballistic sheet and spray share the same strike point on the rim.
	var water_mat := ShaderMaterial.new()
	water_mat.shader = preload("res://shaders/mill_flow.gdshader")
	water_mat.set_shader_parameter(&"foam", preload("res://assets/textures/tex_waterfall_foam.png"))
	var feeder := mill.surface(Vector3(bend, y, feed_z), Vector2(0.52, feed_length), water_mat)
	feeder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hit := c + Vector3.RIGHT.rotated(Vector3.BACK, IMPACT_ANGLE) * r
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(water_mat)
	# Give the pouring stream a front face; a single horizontal sheet would
	# become edge-on as it turns vertical in the south-facing game camera.
	for i in range(-1, 11):
		var t := maxf(i * 0.1, 0.0)
		var p := Vector3(lerpf(end, hit.x, t), lerpf(y, hit.y, t * t), c.z)
		if i == -1:
			p.x = start + 0.14
		var normal := Vector3(2.0 * t * (y - hit.y), hit.x - end, 0.0).normalized()
		var lower := p - normal * 0.12
		if i == 10:
			lower = c + (lower - c).normalized() * r
		var edge := Vector3.BACK * lerpf(0.26, 0.22, t)
		var section := [p - edge, p + edge, lower + edge, lower - edge]
		var u := [0.0, 1.0, 1.24, 0.0]
		for k in 4:
			st.set_uv(Vector2(u[k], p.x - start + t * t * 0.65))
			st.add_vertex(section[k])
		if i >= 0:
			# Inside the flume only the top face is exposed.
			for k in (1 if i == 0 else 4):
				var a := i * 4 + k
				var b := i * 4 + (k + 1) % 4
				for index in [a, b, a + 4, b, b + 4, a + 4]:
					st.add_index(index)
	var jet := MeshInstance3D.new()
	jet.name = "Millrace"
	jet.mesh = st.commit()
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mill.add_child(jet)
	return hit


func _splash(mill: Stage, at: Vector3, id: StringName) -> CPUParticles3D:
	var spray := CPUParticles3D.new()
	spray.name = id
	spray.position = at
	spray.amount = 58
	spray.lifetime = 0.58
	spray.preprocess = 0.58
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(0.09, 0.025, 0.22)
	spray.direction = Vector3(0.68, 0.85, 0.0)
	spray.spread = 54.0
	spray.initial_velocity_min = 1.15
	spray.initial_velocity_max = 2.55
	spray.gravity = Vector3(0.0, -9.8, 0.18)
	spray.scale_amount_min = 0.022
	spray.scale_amount_max = 0.055
	var foam := StandardMaterial3D.new()
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.albedo_color = Color("d8ffff")
	var drop := BoxMesh.new()
	drop.material = foam
	spray.mesh = drop
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mill.add_child(spray)
	return spray
