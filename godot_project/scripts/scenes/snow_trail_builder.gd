extends "res://scripts/scenes/stage.gd"
## From the old northern ridge into compact first-snow forest; north forks to town and altar.

const TrailPatrol := preload("res://scripts/exploration/snow_trail_patrol.gd")
const TrailEncounters := preload("res://scripts/exploration/snow_trail_encounters.gd")
const COLD_FIR := preload("res://shaders/snow_trail_fir.gdshader")
const NEEDLES := preload("res://assets/textures/hd2d_v4/v4_leaf_pine.png")
const DEEPWHITE := preload("res://assets/models/snow_region/snow_tree_deepwhite.glb")
const GREEN_SHELF := preload("res://assets/models/snow_region/snow_tree_green_shelf.glb")
const FIRS := preload("res://assets/models/town/tree_pine_forest.glb")
const OAK := preload("res://assets/models/town/tree_oak_green.glb")
const BOULDERS := preload("res://assets/models/town/cliff_rock_wide.glb")
const ARCH := preload("res://assets/models/field/prop3d_ruin_arch.glb")
const LANTERN := preload("res://assets/models/field/prop3d_vine_lantern.glb")
const POST := preload("res://assets/models/field/prop3d_direction_post.glb")
const BOARD := preload("res://resources/materials/hd2d_v4/v4_wood_plank.tres")
const PATROL_ID := &"snow_wolf_patrol"
const SOUTH_SPAWN := Vector2(-2.25, 12.0)
const TOWN_SPAWN := Vector2(7.8, -24.7)
const ALTAR_SPAWN := Vector2(-8.5, -23.6)

var _snowfall: GPUParticles3D
var _frost_materials: Array[ShaderMaterial] = []

@onready var _ground = $Ground
@onready var _party = $Party
@onready var _camera = $CameraRig
@onready var _actions = $Interactions


func _ready() -> void:
	_atmosphere()
	vignette()
	_build_forest()
	_bridge()
	_waystones()
	preload("res://scripts/scenes/snow_trail_landscape.gd").install(self, _ground)
	_snow()
	_party.ground_height = _ground.height_at
	_party.surface_at = _ground.surface_at
	var entry := SOUTH_SPAWN
	var heading := Vector3(0.0,0.0,1.0)
	match GameManager.entry_point:
		&"from_town":
			entry = TOWN_SPAWN
			heading = Vector3(0.0,0.0,-1.0)
		&"from_boss":
			entry = ALTAR_SPAWN
			heading = Vector3(0.0,0.0,-1.0)
	_party.position = _ground.world_at(entry)
	_party.reset_formation(heading)
	_camera.snap_to_target()
	_actions.point(&"snow_ridge_return", _ground.world_at(_ground.SOUTH), "返回森荫镇北脊", 2.15,
		func(): GameManager.travel_to(&"town", 0, &"from_snow"))
	_actions.point(&"snow_town_gate", _ground.world_at(_ground.TOWN), "前往白炉镇", 2.25,
		func(): GameManager.travel_to(&"snow_town", 0, &"from_trail"))
	_actions.point(&"snow_boss_gate", _ground.world_at(_ground.ALTAR), "登上寒月祭坛", 2.2,
		func(): GameManager.travel_to(&"snow_boss", 0, &"from_trail"))
	if not GameManager.is_field_patrol_defeated(PATROL_ID):
		var patrol := TrailPatrol.new()
		patrol.name = "RimeWolfPatrol"
		$Patrols.add_child(patrol)
		patrol.setup(_party, _ground)
	for config: Dictionary in TrailEncounters.SIDE_PATROLS:
		var file := TrailEncounters.file_for(config.index)
		var monster: Dictionary = file.data.monsters.front()
		if GameManager.is_field_patrol_defeated(StringName(monster.id)):
			continue
		var neighbor := TrailPatrol.new()
		neighbor.name = config.node
		$Patrols.add_child(neighbor)
		neighbor.setup(_party, _ground, config, monster)


func _process(_delta: float) -> void:
	if _snowfall:
		_snowfall.position.x = _party.position.x
		_snowfall.position.z = _party.position.z - 1.8
		# First flakes are encountered after the moss belt, not at the entry.
		_snowfall.emitting = _party.position.z < 3.5
		_snowfall.amount_ratio = 0.30 + 0.70 * (1.0 - smoothstep(-20.0, 3.5, _party.position.z))


func _atmosphere() -> void:
	lighting(Color("8caabc"), Color("ffe3b6"), 1.24)
	$Sun.rotation_degrees = Vector3(-33.0, -56.0, 0.0)
	$Sun.directional_shadow_max_distance = 63.0
	$Sun.shadow_blur = 1.4
	var env: Environment = $World.environment
	env.background_color = Color("546779")
	env.ambient_light_energy = 0.71
	env.tonemap_exposure = 1.03
	env.glow_intensity = 0.42
	env.glow_bloom = 0.11
	env.fog_enabled = true
	env.fog_density = 0.0097
	env.fog_light_color = Color("829faf")
	env.ssao_enabled = true
	env.ssao_radius = 1.18
	env.ssao_intensity = 1.32


func _build_forest() -> void:
	var woods := Node3D.new()
	woods.name = "FrostFirShelves"
	add_child(woods)
	for i in 5:
		var fir := ShaderMaterial.new()
		fir.shader = COLD_FIR
		fir.set_shader_parameter(&"needles", NEEDLES)
		fir.set_shader_parameter(&"frost", float(i) / 4.0)
		_frost_materials.append(fir)
	# Marks deliberately frame the route and leave the stream and fork readable.
	var shots := [
		Vector2(-7.3,12.0), Vector2(3.3,13.0), Vector2(-7.7,6.85), Vector2(1.5,7.7),
		Vector2(-2.65,2.9), Vector2(7.8,3.65), Vector2(-5.3,-1.3), Vector2(8.35,-2.8),
		Vector2(-6.3,-5.7), Vector2(8.1,-10.2), Vector2(-6.6,-11.9), Vector2(3.1,-14.8),
		Vector2(-7.8,-16.2), Vector2(4.9,-18.0), Vector2(-2.4,-21.3), Vector2(-3.8,-27.0),
		Vector2(11.3,-22.6), Vector2(11.65,-27.0), Vector2(-12.15,-22.0), Vector2(-11.2,-28.5)
	]
	for i in shots.size():
		var p: Vector2 = shots[i]
		var size := 0.84 + 0.31 * sin(float(i) * 5.17 + 1.0)
		_fir(woods, p, size, float(i * 39), true)
	for p: Vector2 in [Vector2(-9.6,8.2),Vector2(4.8,12.7),Vector2(-5.6,13.7)]:
		var oak := glb(OAK, _ground.world_at(p), 35.0 + p.x * 6.0, Vector3.ONE * 1.17, woods)
		oak.name = "OldRidgeOak"
		obstacle(p, Vector2(0.82,0.75))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1428
	for band in 2:
		for i in 24:
			var p := Vector2(rng.randf_range(-26.5,26.0), rng.randf_range(-44.5,19.4))
			if band == 0:
				p.x = (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(13.15,26.5)
			elif p.y > -34.0:
				p.y = -34.0 - rng.randf_range(0.0,9.0)
			_fir(woods, p, rng.randf_range(0.72,1.45), rng.randf_range(0.0,360.0), false)
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color("b7cbd4")
	snow.roughness = 0.98
	for i in 24:
		var p := Vector2(rng.randf_range(-15.0,15.0),rng.randf_range(-32.0,14.0))
		if _ground.distance_from_path(p) < 2.05:
			continue
		var foot: Vector3 = _ground.world_at(p)
		var width := rng.randf_range(0.58,1.23)
		glb(BOULDERS, foot - Vector3.UP * 0.18, rng.randf_range(0,360), Vector3(width,0.59,width))
		var cold := 1.0 - smoothstep(-16.0,3.4,p.y)
		if cold > 0.37:
			_snow_cushion(foot + Vector3.UP * 0.30, Vector3(width,cold * 0.58,0.61), snow)


func _fir(woods: Node3D, at: Vector2, scale_factor: float, yaw: float, solid: bool) -> void:
	var cold := 1.0 - smoothstep(-16.5,5.8,at.y)
	var model := FIRS
	var near_or_sample := solid or (fposmod(absf(at.x) + absf(at.y), 3.1) < 0.80)
	if near_or_sample and cold > 0.34:
		var loaded := cold > 0.70 and fposmod(yaw + at.x * 13.0, 97.0) < 57.0
		model = DEEPWHITE if loaded else GREEN_SHELF
	var fir := glb(model, _ground.world_at(at), yaw, Vector3.ONE * scale_factor, woods)
	var material := _frost_materials[clampi(roundi(cold * 4.0),0,4)]
	for mi: MeshInstance3D in fir.find_children("*","MeshInstance3D",true,false):
		if not solid:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh == null or model != FIRS:
			continue
		for i in mi.mesh.get_surface_count():
			var source := mi.get_active_material(i) as BaseMaterial3D
			if source != null and source.resource_name.begins_with("M_LeafCard"):
				mi.set_surface_override_material(i,material)
	if solid:
		obstacle(at,Vector2(0.69,0.69) * scale_factor)


func _snow_cushion(at: Vector3, dimensions: Vector3, material: StandardMaterial3D) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 9
	mesh.rings = 4
	mesh.material = material
	var cap := MeshInstance3D.new()
	cap.mesh = mesh
	cap.position = at
	cap.scale = dimensions
	add_child(cap)


func _bridge() -> void:
	var bridge := Node3D.new()
	bridge.name = "FrozenRunFootbridge"
	add_child(bridge)
	var deck := BOARD.duplicate() as StandardMaterial3D
	deck.albedo_color = Color("95877c")
	deck.uv1_triplanar = true
	deck.uv1_world_triplanar = true
	deck.uv1_scale = Vector3.ONE * 0.71
	for i in 11:
		var z := -8.7 + 0.31 * i
		var x: float = lerpf(_ground.UPPER.x, _ground.CROSS.x, inverse_lerp(_ground.UPPER.y, _ground.CROSS.y, z))
		var at: Vector3 = _ground.world_at(Vector2(x,z))
		var plank := block(at - Vector3.UP * 0.027, Vector3(2.65,0.095,0.29), deck)
		plank.reparent(bridge)
		for side in [-1.0,1.0]:
			if i % 5 == 0:
				var rail := block(at + Vector3(side * 1.31,0.38,0.0), Vector3(0.16,0.82,0.17), deck)
				rail.reparent(bridge)
	var lamp_at: Vector3 = _ground.world_at(Vector2(4.9,-6.4))
	var lamp := glb(LANTERN,lamp_at,13.0,Vector3.ONE * 0.83)
	lamp.name = "StreamLantern"
	light(lamp_at + Vector3(0.15,1.82,0.24),Color("ffcb8e"),2.25,5.2)


func _waystones() -> void:
	for pair in [
		[Vector2(-4.3,13.75), "OldRidgeLantern", 0.9],
		[Vector2(-1.6,3.95), "MossEdgeLantern", 0.92],
		[Vector2(-4.55,-18.9), "PassForkLantern", 1.0],
		[Vector2(9.45,-26.0), "TownWayLantern", 0.88],
	]:
		var p: Vector2 = pair[0]
		var foot: Vector3 = _ground.world_at(p)
		var node := glb(LANTERN,foot,10.0,Vector3.ONE * float(pair[2]))
		node.name = pair[1]
		light(foot + Vector3(0.22,1.93,0.25),Color("ffbd79"),2.45,5.3)
		obstacle(p,Vector2(0.34,0.34))
	var marker := glb(POST,_ground.world_at(Vector2(0.1,-17.15)),18.0,Vector3.ONE)
	marker.name = "WhiteFurnaceFork"
	_sign("← 寒月祭坛     白炉镇 →",_ground.world_at(Vector2(0.0,-17.02)) + Vector3.UP * 2.85)
	var altar := glb(ARCH,_ground.world_at(Vector2(-10.55,-26.7)),11.0,Vector3.ONE * 1.36)
	altar.name = "MoonAltarPass"
	_sign("寒月祭坛",_ground.world_at(Vector2(-10.55,-26.5)) + Vector3.UP * 3.55)
	_sign("白炉镇",_ground.world_at(Vector2(8.15,-28.20)) + Vector3.UP * 1.77)
	var marker_w := glb(POST,_ground.world_at(Vector2(-4.05,14.65)),-16.0,Vector3.ONE)
	marker_w.name = "WhisperwoodRidgeReturn"
	_sign("森荫镇北脊",_ground.world_at(Vector2(-4.1,14.77)) + Vector3.UP * 2.46)


func _sign(caption: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = caption
	label.position = at
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.012
	label.font_size = 38
	label.outline_size = 10
	label.outline_modulate = Color("232a2dea")
	label.modulate = Color("f0e8ce")
	add_child(label)


func _snow() -> void:
	var style := StandardMaterial3D.new()
	style.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	style.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	style.albedo_color = Color("c3e0ec")
	var flake := QuadMesh.new()
	flake.size = Vector2(0.047,0.045)
	flake.material = style
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(12.8,3.2,12.8)
	proc.direction = Vector3(0.35,-1.0,0.15)
	proc.spread = 14.0
	proc.initial_velocity_min = 0.31
	proc.initial_velocity_max = 0.48
	proc.gravity = Vector3(0.035,-0.085,0.014)
	proc.scale_min = 0.48
	proc.scale_max = 1.06
	_snowfall = GPUParticles3D.new()
	_snowfall.name = "TrailSnow"
	_snowfall.position = Vector3(0,5.6,-5)
	_snowfall.amount = 150
	_snowfall.lifetime = 8.0
	_snowfall.preprocess = 5.6
	_snowfall.local_coords = false
	_snowfall.visibility_aabb = AABB(Vector3(-16,-9,-18),Vector3(32,17,36))
	_snowfall.process_material = proc
	_snowfall.draw_pass_1 = flake
	_snowfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_snowfall.emitting = false
	add_child(_snowfall)
