extends "res://scripts/scenes/stage.gd"
## Seamless In-World Cutaway Grand Tavern「翠影旅店」(12.5m x 8.5m, 100% True-3D Blender GLB Trio).
## Walking through the south archdoor dissolves the entire 3D exterior shell in 0.45s without cutting scenes,
## revealing the warm 3D bar, marble lobby, crimson rug, tables, hearth & chandeliers while town stays live!

signal cutaway_changed(open: bool)

const GLB_PERMANENT := preload("res://assets/models/town/bld_tavern_permanent.glb")
const GLB_INTERIOR := preload("res://assets/models/town/bld_tavern_interior.glb")
const GLB_SHELL := preload("res://assets/models/town/bld_tavern_shell.glb")

const WIDTH := 12.5
const DEPTH := 8.5
const HALF_W := WIDTH * 0.5
const HALF_D := DEPTH * 0.5
const DOOR_HALF := 1.32
const CUTAWAY_DURATION := 0.45

# Local interior interaction anchor points (converted to world via to_global).
const LOCAL_INNKEEPER := Vector3(-3.25, 0.14, -2.25)
const LOCAL_TOAST_TABLE := Vector3(2.55, 0.06, 1.05)
const LOCAL_ENTRY_SPOT := Vector3(0.0, 0.05, 1.85)
const LOCAL_HEARTH := Vector3(4.35, 0.05, -3.15)

var is_open := false
var is_occluding := false
var shell_opacity := 1.0

var _permanent := Node3D.new()
var _interior := Node3D.new()
var _exterior := Node3D.new()

var _shell_meshes: Array[MeshInstance3D] = []
var _shell_materials: Array[BaseMaterial3D] = []
var _shell_base_alphas: Array[float] = []
var _shell_base_emissive: Array[float] = []

var _interior_lights: Array[OmniLight3D] = []
var _interior_light_peaks: Array[float] = []
var _firelight := OmniLight3D.new()
var _hearth_sparks: GPUParticles3D
var _cutaway_tween: Tween
var _elapsed := 0.0


func _ready() -> void:
	_permanent.name = "Permanent"
	_interior.name = "Interior"
	_exterior.name = "ExteriorShell"
	add_child(_permanent)
	add_child(_interior)
	add_child(_exterior)

	_build_permanent_structure()
	_build_interior()
	_build_exterior_shell()
	_apply_interior_light_scale(0.32)


func _process(delta: float) -> void:
	_elapsed += delta
	var flicker := 1.0 + 0.11 * sin(_elapsed * 8.4) + 0.06 * sin(_elapsed * 17.6)
	var base := 4.8 if is_open else 1.4
	_firelight.light_energy = base * flicker


func _add_interior_light(at: Vector3, color: Color, peak_energy: float, radius: float,
		shadows := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = peak_energy
	l.omni_range = radius
	l.shadow_enabled = shadows
	_interior.add_child(l)
	_interior_lights.append(l)
	_interior_light_peaks.append(peak_energy)
	return l


func _build_permanent_structure() -> void:
	glb(GLB_PERMANENT, Vector3.ZERO, 0.0, Vector3.ONE, _permanent).name = "PermanentModel"
	_build_chimney_smoke(Vector3(LOCAL_HEARTH.x, 9.25, -3.65))

	# Front flower planter collisions flanking the south doorstep
	for side: int in [-1, 1]:
		obstacle(Vector2(side * 4.55, HALF_D + 0.32), Vector2(1.85, 0.45))

	# Permanent perimeter collision walls (leaving 2.64m south doorway completely walkable!)
	var sw_w := HALF_W - DOOR_HALF
	var sw_cx := DOOR_HALF + sw_w * 0.5
	obstacle(Vector2(0.0, -HALF_D - 0.12), Vector2(WIDTH + 0.3, 0.45)) # North wall
	obstacle(Vector2(-HALF_W - 0.08, 0.0), Vector2(0.42, DEPTH + 0.2)) # West wall
	obstacle(Vector2(HALF_W + 0.08, 0.0), Vector2(0.42, DEPTH + 0.2)) # East wall
	obstacle(Vector2(-sw_cx, HALF_D + 0.02), Vector2(sw_w, 0.45)) # South-West wall
	obstacle(Vector2(sw_cx, HALF_D + 0.02), Vector2(sw_w, 0.45)) # South-East wall


func _build_interior() -> void:
	glb(GLB_INTERIOR, Vector3.ZERO, 0.0, Vector3.ONE, _interior).name = "InteriorModel"

	# Collisions matching our Blender 3D bar, bookshelf, hearth & 3 round feast tables
	obstacle(Vector2(-3.35, -2.45), Vector2(4.45, 2.85)) # Bar counter & back bar
	obstacle(Vector2(1.25, -3.65), Vector2(1.90, 0.72)) # Bookshelf
	obstacle(Vector2(LOCAL_HEARTH.x, -3.35), Vector2(2.75, 1.55)) # Hearth fireplace
	obstacle(Vector2(LOCAL_TOAST_TABLE.x, LOCAL_TOAST_TABLE.z - 0.06), Vector2(1.65, 1.35)) # Toast table
	obstacle(Vector2(3.55, -1.45), Vector2(1.50, 1.35)) # Hearth lounge table
	obstacle(Vector2(-3.85, 1.95), Vector2(1.50, 1.35)) # West lounge table

	# Warm golden interior lights (bar + dual wrought-iron candle chandeliers)
	_add_interior_light(Vector3(-3.2, 2.25, -1.35), Color("ffbf6c"), 3.2, 6.6)
	for cx in [-2.45, 2.45]:
		_add_interior_light(Vector3(cx, 3.15, -0.35), Color("ffc974"), 3.9, 8.8, false)

	_firelight.name = "Firelight"
	_firelight.position = LOCAL_HEARTH + Vector3(0.0, 1.05, 1.15)
	_firelight.light_color = Color("ff7c2e")
	_firelight.light_energy = 1.4
	_firelight.omni_range = 7.4
	_firelight.shadow_enabled = true
	_interior.add_child(_firelight)

	# Rising hearth sparks GPUParticles3D
	var ember_mat := StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.albedo_color = Color(2.8, 1.5, 0.45)
	ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(0.04, 0.065)
	spark_mesh.material = ember_mat
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.45, 0.12, 0.10)
	proc.direction = Vector3.UP
	proc.spread = 22.0
	proc.initial_velocity_min = 0.55
	proc.initial_velocity_max = 1.65
	proc.gravity = Vector3(0.10, 0.42, 0.0)
	proc.scale_min = 0.4
	proc.scale_max = 1.15
	_hearth_sparks = GPUParticles3D.new()
	_hearth_sparks.name = "HearthSparks"
	_hearth_sparks.position = LOCAL_HEARTH + Vector3(0.0, 0.78, 0.32)
	_hearth_sparks.amount = 30
	_hearth_sparks.lifetime = 1.45
	_hearth_sparks.preprocess = 1.45
	_hearth_sparks.process_material = proc
	_hearth_sparks.draw_pass_1 = spark_mesh
	_hearth_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hearth_sparks.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	_interior.add_child(_hearth_sparks)


func _build_exterior_shell() -> void:
	var shell_node := glb(GLB_SHELL, Vector3.ZERO, 0.0, Vector3.ONE, _exterior)
	shell_node.name = "ShellModel"
	# Clone every surface material on the 3D shell so we can smoothly dissolve alpha 1.0 -> 0.0!
	for mi: MeshInstance3D in shell_node.find_children("*", "MeshInstance3D", true, false):
		_shell_meshes.append(mi)
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.get_active_material(s)
			if src is BaseMaterial3D:
				var unique := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				unique.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mi.set_surface_override_material(s, unique)
				_shell_materials.append(unique)
				_shell_base_alphas.append(unique.albedo_color.a)
				_shell_base_emissive.append(unique.emission_energy_multiplier)

	# Warm exterior porch & facade window glow (fades when cutaway opens)
	var porch_l := light(Vector3(0.0, 2.75, HALF_D + 1.35), Color("ffbe68"), 1.65, 6.0)
	porch_l.add_to_group(&"town_night_light")


func _build_chimney_smoke(at: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	smoke.name = "ChimneySmoke"
	smoke.position = at
	smoke.amount = 24
	smoke.lifetime = 3.8
	smoke.preprocess = 3.8
	smoke.direction = Vector3.UP
	smoke.spread = 18.0
	smoke.initial_velocity_min = 0.78
	smoke.initial_velocity_max = 1.35
	smoke.gravity = Vector3(0.25, 0.12, 0.0)
	smoke.scale_amount_min = 0.42
	smoke.scale_amount_max = 0.85
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color(0.96, 0.97, 0.99, 0.24), Color(0.96, 0.97, 0.99, 0.0)])
	smoke.scale_amount_curve = Curve.new()
	smoke.scale_amount_curve.add_point(Vector2(0.0, 0.45))
	smoke.scale_amount_curve.add_point(Vector2(1.0, 1.0))
	var puff := QuadMesh.new()
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://shaders/chimney_smoke.gdshader")
	puff.material = haze
	smoke.mesh = puff
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_permanent.add_child(smoke)


## Smoothly dissolve (open=true) or restore (open=false) the entire 3D exterior shell in 0.45s!
func set_cutaway(open: bool, instant := false) -> void:
	if is_open == open and not instant:
		return
	is_open = open
	if open:
		is_occluding = false
	if _cutaway_tween:
		_cutaway_tween.kill()

	var target_alpha := 0.0 if open else (0.22 if is_occluding else 1.0)
	if open or is_occluding:
		_prepare_transparent_shell()
	else:
		_exterior.visible = true

	if instant:
		_apply_shell_opacity(target_alpha)
		_apply_interior_light_scale(1.0 if open else 0.32)
		if open or not is_occluding:
			_finalize_shell_state(open)
	else:
		_cutaway_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_cutaway_tween.tween_method(_apply_shell_opacity, shell_opacity, target_alpha, CUTAWAY_DURATION)
		var from_light := 0.32 if open else 1.0
		var to_light := 1.0 if open else 0.32
		_cutaway_tween.tween_method(_apply_interior_light_scale, from_light, to_light, CUTAWAY_DURATION)
		if open or not is_occluding:
			_cutaway_tween.chain().tween_callback(_finalize_shell_state.bind(open))

	cutaway_changed.emit(open)


## Gently ghost the Tavern exterior roof when heroes explore behind it on the North Ridge!
func set_occlude_fade(occluded: bool, instant := false) -> void:
	if is_open:
		return
	if is_occluding == occluded and not instant:
		return
	is_occluding = occluded
	if _cutaway_tween:
		_cutaway_tween.kill()
	var target_alpha := 0.20 if occluded else 1.0
	if occluded:
		_prepare_transparent_shell()
	if instant:
		_apply_shell_opacity(target_alpha)
		if not occluded:
			_finalize_shell_state(false)
		return
	_cutaway_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cutaway_tween.tween_method(_apply_shell_opacity, shell_opacity, target_alpha, 0.24)
	if not occluded:
		_cutaway_tween.tween_callback(_finalize_shell_state.bind(false))


func _prepare_transparent_shell() -> void:
	_exterior.visible = true
	for mesh in _shell_meshes:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mat in _shell_materials:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _apply_shell_opacity(alpha: float) -> void:
	shell_opacity = clampf(alpha, 0.0, 1.0)
	for i in _shell_materials.size():
		var mat := _shell_materials[i]
		mat.albedo_color.a = _shell_base_alphas[i] * shell_opacity
		mat.emission_energy_multiplier = _shell_base_emissive[i] * shell_opacity


func _finalize_shell_state(open: bool) -> void:
	if open:
		_exterior.visible = false
	else:
		_exterior.visible = true
		for mesh in _shell_meshes:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for mat in _shell_materials:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED


func _apply_interior_light_scale(factor: float) -> void:
	for i in _interior_lights.size():
		_interior_lights[i].light_energy = _interior_light_peaks[i] * factor


## Check whether a world XZ position should trigger entering or exiting the cutaway (with hysteresis).
func contains_world_point(world_pos: Vector3) -> bool:
	var local := to_local(world_pos)
	var z_thresh := HALF_D + 0.35 if is_open else HALF_D - 0.15
	return absf(local.x) < HALF_W - 0.15 and local.z > -HALF_D and local.z < z_thresh


func world_innkeeper_pos() -> Vector3:
	return to_global(LOCAL_INNKEEPER)


func world_toast_pos() -> Vector3:
	return to_global(LOCAL_TOAST_TABLE)


func world_entry_pos() -> Vector3:
	return to_global(LOCAL_ENTRY_SPOT)
