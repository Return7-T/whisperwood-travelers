extends "res://scripts/scenes/stage.gd"
## True-3D Blender HD-2D Landmarks for Glowwood Trail (荧光林道):
## 1. Forest Ranger Cabin (West Camp) — bld_ranger_cabin.glb
## 2. Old Timber Gorge Watermill & Rotating 3D Waterwheel — bld_gorge_watermill.glb
## 3. Ancient Forest Watchtower with Slate Spire & Golden Beacon — bld_watchtower.glb

const Waterwheel := preload("res://scripts/scenes/waterwheel_3d.gd")

const GLB_CABIN := preload("res://assets/models/field/bld_ranger_cabin.glb")
const GLB_MILL := preload("res://assets/models/field/bld_gorge_watermill.glb")
const GLB_WATCHTOWER := preload("res://assets/models/field/bld_watchtower.glb")
const GLB_BRAZIER := preload("res://assets/models/town/prop3d_brazier_pillar.glb")
const GLB_CRATES := preload("res://assets/models/town/prop3d_crates_barrels.glb")
const GLB_BENCH := preload("res://assets/models/town/prop3d_bench.glb")
const GLB_BOULDER := preload("res://assets/models/town/cliff_boulder_moss.glb")
const GLB_FERN := preload("res://assets/models/town/foliage_fern_tuft.glb")


## Landmark 1: Cozy True-3D Forest Ranger Cabin at West Camp.
func build_ranger_cabin() -> void:
	glb(GLB_CABIN, Vector3.ZERO).name = "RangerCabinModel"
	light(Vector3(1.25, 4.25, -0.25), Color("ffba58"), 1.6, 4.2)
	light(Vector3(1.45, 1.95, 1.05), Color("ffb44c"), 3.6, 6.8)

	# Leave the western porch clear for the supply wagon.
	glb(GLB_CRATES, Vector3(2.65, 0.0, 0.65), -14.0, Vector3.ONE * 0.96)
	glb(GLB_BENCH, Vector3(0.55, 0.0, 0.88), 0.0, Vector3.ONE * 0.86)
	glb(GLB_FERN, Vector3(-3.45, 0.0, 0.95), 24.0, Vector3.ONE * 0.95)
	glb(GLB_FERN, Vector3(3.35, 0.0, 0.55), -35.0, Vector3.ONE * 0.92)

	_chimney_smoke(Vector3(-1.75, 7.22, -2.35))
	obstacle(Vector2(0.0, -2.2), Vector2(6.8, 4.8))
	obstacle(Vector2(1.5, 0.72), Vector2(3.8, 0.85))


## Landmark 2: Old Forest Timber Watermill & Turning 3D Waterwheel beside the Suspension Bridge.
func build_gorge_watermill() -> Dictionary:
	glb(GLB_MILL, Vector3.ZERO).name = "GorgeWatermillModel"
	light(Vector3(0.4, 2.35, 0.95), Color("ffae48"), 3.2, 6.4)

	var wheel := Waterwheel.new()
	wheel.name = "FieldWaterwheel"
	add_child(wheel)
	var spray := wheel.build_waterwheel_3d(Vector3(5.32, 0.15, 0.35), 2.42,
		2.2, 0.42, &"FieldMillSplash")

	glb(GLB_CRATES, Vector3(-1.55, 0.0, 0.58), 16.0, Vector3.ONE * 0.94)
	glb(GLB_CRATES, Vector3(0.85, 0.0, 0.58), -22.0, Vector3.ONE * 0.84)
	glb(GLB_BOULDER, Vector3(-2.45, -0.08, 0.35), 28.0, Vector3.ONE * 0.95)
	glb(GLB_FERN, Vector3(-2.15, 0.0, 0.85), -18.0, Vector3.ONE * 1.0)

	obstacle(Vector2(0.0, -2.0), Vector2(4.8, 4.3))
	return {"wheel": wheel, "splash": spray}


## Landmark 3: Towering Ancient Forest Watchtower (Blender 3D Stone + Slate Spire + Golden Beacon).
func build_watchtower() -> Dictionary:
	var model := glb(GLB_WATCHTOWER, Vector3.ZERO)
	model.name = "WatchtowerModel"
	# Expose SlateSpire directly under AncientWatchtower so existing contracts & tools resolve cleanly.
	var spire := model.find_child("SlateSpire", true, false)
	if spire:
		spire.get_parent().remove_child(spire)
		add_child(spire)

	# Blazing Warm Golden Watchtower Beacon Core shining clearly from the open timber belfry!
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_mat.albedo_color = Color(3.8, 2.55, 0.88)
	var beacon_core := MeshInstance3D.new()
	var b_cyl := SphereMesh.new()
	b_cyl.radius = 0.46
	b_cyl.height = 0.86
	b_cyl.radial_segments = 12
	b_cyl.rings = 8
	b_cyl.material = beacon_mat
	beacon_core.mesh = b_cyl
	beacon_core.name = "WatchtowerBeaconCore"
	beacon_core.position = Vector3(0.0, 6.45, 0.92)
	beacon_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beacon_core)

	var beacon_light := OmniLight3D.new()
	beacon_light.name = "WatchtowerBeaconLight"
	beacon_light.position = Vector3(0.0, 6.55, 1.35)
	beacon_light.light_color = Color("ffc254")
	beacon_light.light_energy = 7.2
	beacon_light.omni_range = 17.5
	add_child(beacon_light)

	# Soft warm golden shafts fanning out from the watchtower lantern through the cool green mist!
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = preload("res://shaders/sunbeams.gdshader")
	for side_b: int in [-1, 1]:
		var beam := surface(Vector3(side_b * 1.9, 5.2, 2.1), Vector2(3.8, 8.8), beam_mat, true)
		beam.rotation_degrees = Vector3(12.0, side_b * 18.0, -side_b * 28.0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Drifting golden beacon embers
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color = Color(2.8, 1.95, 0.55)
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var sq := QuadMesh.new()
	sq.size = Vector2(0.06, 0.085)
	sq.material = spark_mat
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.95, 0.25, 0.95)
	proc.direction = Vector3.UP
	proc.spread = 38.0
	proc.initial_velocity_min = 0.45
	proc.initial_velocity_max = 1.15
	proc.gravity = Vector3(0.18, 0.15, 0.0)
	proc.scale_min = 0.45
	proc.scale_max = 1.25
	var sparks := GPUParticles3D.new()
	sparks.name = "WatchtowerSparks"
	sparks.position = Vector3(0.0, 6.55, 0.0)
	sparks.amount = 36
	sparks.lifetime = 2.1
	sparks.preprocess = 2.1
	sparks.process_material = proc
	sparks.draw_pass_1 = sq
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	add_child(sparks)

	# Warm glowing window bounce & guarding 3D stone fire braziers
	light(Vector3(0.0, 4.0, 3.15), Color("ffba58"), 3.2, 6.8)
	light(Vector3(3.15, 3.8, 0.0), Color("ffb650"), 2.4, 5.4)
	for side: int in [-1, 1]:
		glb(GLB_BRAZIER, Vector3(side * 1.95, 0.0, 2.91), 0.0, Vector3.ONE * 0.92)
		light(Vector3(side * 1.95, 2.05, 3.23), Color("ff9338"), 3.1, 6.2)

	glb(GLB_BOULDER, Vector3(-2.85, -0.06, 2.15), 18.0, Vector3.ONE * 1.04)
	glb(GLB_BOULDER, Vector3(2.95, -0.06, 1.95), -26.0, Vector3.ONE * 0.96)
	glb(GLB_FERN, Vector3(-2.55, 0.0, 2.75), 12.0, Vector3.ONE * 1.02)
	glb(GLB_FERN, Vector3(2.65, 0.0, 2.55), -32.0, Vector3.ONE * 0.96)

	obstacle(Vector2(0.0, 0.0), Vector2(5.2, 5.3))
	return {"beacon_light": beacon_light, "beacon_sparks": sparks}


func _chimney_smoke(tip: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	smoke.name = "ChimneySmoke"
	smoke.position = tip
	smoke.amount = 20
	smoke.lifetime = 3.5
	smoke.preprocess = 3.5
	smoke.direction = Vector3.UP
	smoke.spread = 16.0
	smoke.initial_velocity_min = 0.72
	smoke.initial_velocity_max = 1.25
	smoke.gravity = Vector3(0.22, 0.10, 0.0)
	smoke.scale_amount_min = 0.36
	smoke.scale_amount_max = 0.76
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color(0.95, 0.98, 1.0, 0.22), Color(0.95, 0.98, 1.0, 0.0)])
	smoke.scale_amount_curve = Curve.new()
	smoke.scale_amount_curve.add_point(Vector2(0.0, 0.45))
	smoke.scale_amount_curve.add_point(Vector2(1.0, 1.0))
	var puff := QuadMesh.new()
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://shaders/chimney_smoke.gdshader")
	puff.material = haze
	smoke.mesh = puff
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
