class_name PartyController
extends CharacterBody3D
## The body tracks the leader's feet. All trail points are in world space.

const DIRECTIONS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
# Keep townspeople at the authored scale; only the playable party gets a small lift.
const PIXEL_SIZE := 0.025
const HERO_PIXEL_SIZE := PIXEL_SIZE * 1.07
# The 64px exploration cells have two transparent rows beneath the feet.
const FOOT_OFFSET_PIXELS := 30.0
const SPRITE_CENTER := Vector3.UP * FOOT_OFFSET_PIXELS * HERO_PIXEL_SIZE
const SPACING := 1.30
const FootstepCadence := preload("res://scripts/exploration/footstep_cadence.gd")
const SPRINT_ACCEL := 16.0
const STEP_SFX: Dictionary[StringName, StringName] = {
	&"stone": &"sfx_step_stone",
	&"wood": &"sfx_step_wood",
	&"grass": &"sfx_step_grass",
	&"water": &"sfx_step_water",
}
const SURFACE_DUST: Dictionary[StringName, Color] = {
	&"stone": Color("dfd6c3"),
	&"wood": Color("d5b38c"),
	&"grass": Color("bac89d"),
	&"water": Color("bdf5ff"),
}

@export var move_speed := 4.5
@export var run_speed := 7.4
## Scene-level policy. The input state never overrides a walking-only area.
@export var sprint_allowed := true
## Optional limits on the XZ plane. An empty rectangle allows free movement.
@export var walk_bounds: Rect2

var movement_enabled := true
var auto_run := false
var sprinting := false
var current_speed := 4.5
var last_surface: StringName = &"grass"
## Optional (world_x, world_z) -> height. Followers inherit Y from the recorded route.
var ground_height: Callable
## Optional (world_x, world_z) -> &"stone" | &"wood" | &"grass" | &"water".
var surface_at: Callable
const SILHOUETTE_SHADER := preload("res://shaders/occluded_silhouette.gdshader")
var members: Array[AnimatedSprite3D] = []
var _silhouettes: Array[ShaderMaterial] = []
var _dust_emitters: Array[CPUParticles3D] = []
var _dust_materials: Array[StandardMaterial3D] = []
var _trail: Array[Vector3] = []
var _footsteps := FootstepCadence.new()


func _ready() -> void:
	current_speed = move_speed
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.25
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)

	for hero in GameManager.party:
		var sprite := AnimatedSprite3D.new()
		sprite.name = hero.id
		sprite.sprite_frames = load(hero.explore_frames)
		sprite.pixel_size = HERO_PIXEL_SIZE
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		add_child(sprite)
		foot_shadow(sprite, true)
		_add_sprint_dust(sprite)
		_add_occluded_silhouette(sprite)
		members.append(sprite)
	reset_formation()


func _add_occluded_silhouette(actor: AnimatedSprite3D) -> void:
	# Lightweight QuadMesh (NOT a SpriteBase3D) showing warm hero rim outline ONLY behind 3D walls/trees!
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (64.0 * actor.pixel_size)
	var mat := ShaderMaterial.new()
	mat.shader = SILHOUETTE_SHADER
	q.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "OccludedSilhouette"
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(mi)
	_silhouettes.append(mat)


func _sync_silhouettes() -> void:
	for i in mini(members.size(), _silhouettes.size()):
		var actor := members[i]
		var mat := _silhouettes[i]
		var sf := actor.sprite_frames
		if sf == null or not sf.has_animation(actor.animation):
			continue
		var tex := sf.get_frame_texture(actor.animation, actor.frame)
		if tex is AtlasTexture:
			var at := tex as AtlasTexture
			var atlas := at.atlas
			if atlas:
				var sz := Vector2(atlas.get_width(), atlas.get_height())
				var r := at.region
				mat.set_shader_parameter(&"sprite_tex", atlas)
				mat.set_shader_parameter(&"region_uv", Vector4(r.position.x / sz.x, r.position.y / sz.y, r.size.x / sz.x, r.size.y / sz.y))
		elif tex:
			mat.set_shader_parameter(&"sprite_tex", tex)
			mat.set_shader_parameter(&"region_uv", Vector4(0.0, 0.0, 1.0, 1.0))
		mat.set_shader_parameter(&"flip_x", actor.flip_h)


func _add_sprint_dust(actor: AnimatedSprite3D) -> void:
	var dust := CPUParticles3D.new()
	dust.name = "SprintDust"
	dust.position = -SPRITE_CENTER + Vector3(0.0, 0.06, 0.04)
	dust.local_coords = false
	dust.emitting = false
	dust.amount = 10
	dust.lifetime = 0.36
	dust.explosiveness = 0.28
	dust.randomness = 0.35
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.15, 0.03, 0.09)
	dust.direction = Vector3(0.0, 0.85, 0.15)
	dust.spread = 48.0
	dust.initial_velocity_min = 0.42
	dust.initial_velocity_max = 0.92
	dust.gravity = Vector3(0.0, -1.65, 0.0)
	dust.scale_amount_min = 0.55
	dust.scale_amount_max = 1.10
	dust.color_ramp = Gradient.new()
	dust.color_ramp.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.72), Color(1.0, 1.0, 1.0, 0.0)])
	dust.scale_amount_curve = Curve.new()
	dust.scale_amount_curve.add_point(Vector2(0.0, 0.52))
	dust.scale_amount_curve.add_point(Vector2(0.32, 1.08))
	dust.scale_amount_curve.add_point(Vector2(1.0, 0.14))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = SURFACE_DUST[&"grass"]
	var speck := QuadMesh.new()
	speck.size = Vector2(0.105, 0.105)
	speck.material = mat
	dust.mesh = speck
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(dust)
	_dust_emitters.append(dust)
	_dust_materials.append(mat)


static func to_idle_animation(anim: StringName) -> StringName:
	var text := String(anim)
	if text.begins_with("walk_"):
		return StringName("idle_" + text.trim_prefix("walk_"))
	if text.begins_with("run_"):
		return StringName("idle_" + text.trim_prefix("run_"))
	return anim


func is_sprint_requested() -> bool:
	return sprint_allowed and (auto_run or Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_SHIFT))


func _unhandled_input(event: InputEvent) -> void:
	if not movement_enabled or GameManager.transitioning:
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
		return
	var key: Key = event.keycode if event.keycode else event.physical_keycode
	if key == KEY_R and sprint_allowed:
		auto_run = not auto_run
		AudioManager.play_sfx(&"sfx_ui_move", -11.0, 1.12 if auto_run else 0.90)
		get_viewport().set_input_as_handled()


## A small contact patch keeps feet grounded in shade and under the bar lights.
static func foot_shadow(actor: AnimatedSprite3D, is_party := false) -> void:
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/foot_shadow.gdshader")
	var ratio := actor.pixel_size / PIXEL_SIZE if is_party else 1.0
	# A slightly broader, heavier contact patch for the party. NPCs keep their original.
	shade.set_shader_parameter(&"opacity", 0.67 if is_party else 0.62)
	var patch := QuadMesh.new()
	patch.size = Vector2(1.1, 0.63) * lerpf(1.0, ratio, 0.7)
	patch.orientation = PlaneMesh.FACE_Y
	patch.material = shade
	var shadow := MeshInstance3D.new()
	shadow.mesh = patch
	shadow.name = "FootContact"
	# NPCs still use the smaller baseline. Derive the patch from the actual actor.
	shadow.position = Vector3.UP * (0.018 - FOOT_OFFSET_PIXELS * actor.pixel_size)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(shadow)


## Call after teleporting the leader to discard the old route.
func reset_formation(direction := Vector3(-1, 0, -0.28)) -> void:
	var behind := direction.normalized() * SPACING
	_trail = [global_position, global_position + behind * members.size()]
	_footsteps.reset()
	sprinting = false
	current_speed = move_speed
	for i in members.size():
		members[i].global_position = global_position + behind * i + SPRITE_CENTER
		members[i].play(&"idle_s")
	_set_dust(false, last_surface)


## Save only the short leader-to-tail route, never nodes from the outgoing scene.
func capture_formation() -> Dictionary:
	var facing: Array[StringName] = []
	for member in members:
		facing.append(to_idle_animation(member.animation))
	return {"trail": _trail.duplicate(), "facing": facing}


func restore_formation(snapshot: Dictionary) -> void:
	_footsteps.reset()
	_trail.assign(snapshot.trail)
	global_position = _trail.front()
	_follow_trail(false)
	for i in members.size():
		var idle: StringName = snapshot.facing[i]
		members[i].play(idle if members[i].sprite_frames.has_animation(idle) else &"idle_s")
	_set_dust(false, last_surface)


func _process(_delta: float) -> void:
	_sync_silhouettes()


func _physics_process(delta: float) -> void:
	var previous := global_position
	velocity = Vector3.ZERO
	var want_sprint := is_sprint_requested()
	if movement_enabled and not GameManager.transitioning:
		var axis := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if not axis.is_zero_approx():
			var target_speed := run_speed if want_sprint else move_speed
			current_speed = move_toward(current_speed, target_speed, SPRINT_ACCEL * delta)
			velocity = Vector3(axis.x, 0, axis.y) * current_speed
			move_and_slide()
			if walk_bounds.has_area():
				var xz := Vector2(global_position.x, global_position.z)
				xz = xz.clamp(walk_bounds.position, walk_bounds.end)
				global_position = Vector3(xz.x, global_position.y, xz.y)
			if ground_height.is_valid():
				global_position.y = ground_height.call(global_position.x, global_position.z)
		else:
			current_speed = move_speed
	else:
		current_speed = move_speed

	var motion := global_position - previous
	if motion.is_zero_approx():
		_footsteps.pause(delta)
		sprinting = false
		current_speed = move_speed
		_set_dust(false, last_surface)
		for sprite in members:
			var idle := to_idle_animation(sprite.animation)
			if sprite.animation != idle:
				sprite.play(idle)
		return

	sprinting = want_sprint
	var surface := _sample_surface(global_position.x, global_position.z)
	last_surface = surface
	_move_sprite(members[0], motion, sprinting)
	_trail.push_front(global_position)
	_follow_trail(sprinting)
	_set_dust(sprinting, surface)

	# Count the single leader after collision and terrain-height projection.
	# A stair's vertical change is not a second contact, and companions stay quiet.
	var across_ground := Vector2(motion.x, motion.z).length()
	var exertion := clampf((current_speed - move_speed) / maxf(0.01, run_speed - move_speed), 0.0, 1.0)
	if _footsteps.advance(across_ground, exertion, delta):
		var softness := -0.7 if surface == &"wood" else 0.0
		AudioManager.play_sfx(STEP_SFX[surface], _footsteps.gain_db + softness, _footsteps.pitch_scale)


func _sample_surface(world_x: float, world_z: float) -> StringName:
	if surface_at.is_valid():
		var sampled: StringName = surface_at.call(world_x, world_z)
		if STEP_SFX.has(sampled):
			return sampled
	return &"grass"


func _set_dust(active: bool, surface: StringName) -> void:
	var tint: Color = SURFACE_DUST.get(surface, SURFACE_DUST[&"grass"])
	for i in _dust_emitters.size():
		if _dust_emitters[i].emitting != active:
			_dust_emitters[i].emitting = active
		_dust_materials[i].albedo_color = tint


func _follow_trail(running: bool) -> void:
	# Sample by arc length so turns, collisions and frame rate never alter the gap.
	var member := 1
	var distance := 0.0
	for i in range(1, _trail.size()):
		var newer := _trail[i - 1]
		var older := _trail[i]
		var length := newer.distance_to(older)
		while member < members.size() and member * SPACING <= distance + length:
			var point := newer.move_toward(older, member * SPACING - distance)
			members[member].global_position = point + SPRITE_CENTER
			_move_sprite(members[member], newer - older, running)
			member += 1
		if member == members.size():
			_trail.resize(i + 1)
			break
		distance += length


func _move_sprite(sprite: AnimatedSprite3D, motion: Vector3, running: bool) -> void:
	# +Z points down-screen. Octants start at south and turn toward +X (east).
	var octant := roundi(atan2(motion.x, motion.z) / (PI / 4.0))
	var dir: String = DIRECTIONS[posmod(octant, 8)]
	var animation := StringName(("run_" if running else "walk_") + dir)
	if running and not sprite.sprite_frames.has_animation(animation):
		animation = StringName("walk_" + dir)
	if sprite.animation == animation:
		return
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(animation)
	sprite.set_frame_and_progress(frame, progress)
