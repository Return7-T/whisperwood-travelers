class_name HD2DCameraRig
extends Node3D
## Keep the rig unparented from the moving target. Its origin is the aim point.

@export var target: Node3D
@export var default_fov := 24.5
@export var pitch_degrees := -32.0
@export var focus_height := 1.05
@export var distance := 24.0
@export var follow_speed := 7.5
@export var focus_margin := 2.6
@export var blur_amount := 0.068
@export var near_transition := 4.2
@export var far_transition := 8.5
## Limit framing at the edge of a diorama without moving the focal plane.
@export var follow_bounds: Rect2

var camera := Camera3D.new()
var focus_bias := Vector3.ZERO
var _lens := CameraAttributesPractical.new()
var _zoom: Tween
var _bias_tween: Tween
var _move_tween: Tween
var _orbit_tween: Tween
var _base_focus_margin := 2.6
var _base_blur_amount := 0.068
var _base_near_transition := 4.2
var _base_far_transition := 8.5
var _focal_override := Vector3.ZERO
var _focal_blend := 0.0
var _shake_amplitude := 0.0
var _shake_duration := 0.0
var _shake_time := 0.0


func _ready() -> void:
	_base_focus_margin = focus_margin
	_base_blur_amount = blur_amount
	_base_near_transition = near_transition
	_base_far_transition = far_transition
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = default_fov
	camera.rotation_degrees.x = pitch_degrees
	camera.position = camera.basis.z * distance
	_lens.dof_blur_near_enabled = true
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_near_transition = near_transition
	_lens.dof_blur_far_transition = far_transition
	_lens.dof_blur_amount = blur_amount
	camera.attributes = _lens
	add_child(camera)
	camera.make_current()
	snap_to_target()


func snap_to_target() -> void:
	if not is_instance_valid(target):
		_focus(global_position)
		return
	var aim := target.global_position + Vector3.UP * focus_height + focus_bias
	global_position = _framing(aim)
	_focus(aim)


func _framing(aim: Vector3) -> Vector3:
	if follow_bounds.has_area():
		var xz := Vector2(aim.x, aim.z).clamp(follow_bounds.position, follow_bounds.end)
		return Vector3(xz.x, aim.y, xz.y)
	return aim


func _process(delta: float) -> void:
	camera.position = camera.basis.z * distance
	if is_instance_valid(target):
		var aim := target.global_position + Vector3.UP * focus_height + focus_bias
		global_position = global_position.lerp(_framing(aim), 1.0 - exp(-follow_speed * delta))
		_focus(aim)
	else:
		var dof_aim := global_position.lerp(_focal_override, _focal_blend)
		_focus(dof_aim)
	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		var amount := _shake_amplitude * pow(_shake_time / _shake_duration, 2)
		camera.h_offset = amount * sin(96.0 * _shake_time)
		camera.v_offset = amount * sin(137.0 * _shake_time)


func _focus(aim: Vector3) -> void:
	# DOF uses view-space depth, even when the tracked subject is off-centre.
	var depth := camera.global_basis.z.dot(camera.global_position - aim)
	_lens.dof_blur_near_distance = maxf(camera.near, depth - focus_margin)
	_lens.dof_blur_far_distance = maxf(camera.near, depth + focus_margin)


## Intensity is an offset in world units. Shake does not disturb the follow path.
func camera_shake(intensity: float, duration: float) -> void:
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	_shake_amplitude = maxf(0.0, intensity)
	_shake_duration = maxf(0.0, duration)
	_shake_time = _shake_duration


## A new zoom starts at the current angle. Pass default_fov to restore framing.
func focus_zoom(fov: float, duration: float) -> void:
	if _zoom:
		_zoom.kill()
	var angle := clampf(fov, 1.0, 179.0)
	if duration <= 0.0:
		camera.fov = angle
		return
	_zoom = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_zoom.tween_property(camera, "fov", angle, duration)


## Smoothly pan an unparented rig (e.g. battle camera) and zoom simultaneously.
func focus_point(world_pos: Vector3, fov: float, duration: float = 0.22) -> void:
	if _move_tween:
		_move_tween.kill()
	focus_zoom(fov, duration)
	if duration <= 0.0:
		position = world_pos
		_focus(global_position.lerp(_focal_override, _focal_blend))
		return
	_move_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_move_tween.tween_property(self, "position", world_pos, duration)


## Octopath Traveler II cinematic skill camera: zoom in, gently orbit around the
## target center (yaw & pitch), and rack-focus the DOF plane onto the focal point
## so near subjects blur the far background and far subjects blur the foreground.
func orbit_focus(world_pos: Vector3, focal_point: Vector3, fov: float,
		yaw_deg: float = 0.0, pitch_delta_deg: float = 0.0,
		dof_margin: float = -1.0, dof_blur: float = -1.0,
		near_trans: float = -1.0, far_trans: float = -1.0,
		duration: float = 0.26) -> void:
	if _move_tween:
		_move_tween.kill()
	if _orbit_tween:
		_orbit_tween.kill()
	focus_zoom(fov, duration)
	var target_pitch := pitch_degrees + pitch_delta_deg
	var target_margin := dof_margin if dof_margin > 0.0 else _base_focus_margin
	var target_blur := dof_blur if dof_blur > 0.0 else _base_blur_amount
	var target_near := near_trans if near_trans > 0.0 else _base_near_transition
	var target_far := far_trans if far_trans > 0.0 else _base_far_transition
	if duration <= 0.0:
		position = world_pos
		rotation_degrees.y = yaw_deg
		camera.rotation_degrees.x = target_pitch
		camera.position = camera.basis.z * distance
		focus_margin = target_margin
		_lens.dof_blur_amount = target_blur
		_lens.dof_blur_near_transition = target_near
		_lens.dof_blur_far_transition = target_far
		_focal_override = focal_point
		_focal_blend = 1.0
		_focus(focal_point)
		return
	if _focal_blend < 0.05:
		_focal_override = global_position
	_orbit_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_orbit_tween.tween_property(self, "position", world_pos, duration)
	_orbit_tween.tween_property(self, "rotation_degrees:y", yaw_deg, duration)
	_orbit_tween.tween_property(camera, "rotation_degrees:x", target_pitch, duration)
	_orbit_tween.tween_property(self, "focus_margin", target_margin, duration)
	_orbit_tween.tween_property(_lens, "dof_blur_amount", target_blur, duration)
	_orbit_tween.tween_property(_lens, "dof_blur_near_transition", target_near, duration)
	_orbit_tween.tween_property(_lens, "dof_blur_far_transition", target_far, duration)
	_orbit_tween.tween_property(self, "_focal_override", focal_point, duration)
	_orbit_tween.tween_property(self, "_focal_blend", 1.0, duration)


## Smoothly return an orbited battle rig back to its resting angle, framing, and DOF.
func reset_orbit(world_pos: Vector3, fov: float = 30.0, duration: float = 0.30) -> void:
	if _move_tween:
		_move_tween.kill()
	if _orbit_tween:
		_orbit_tween.kill()
	focus_zoom(fov, duration)
	if duration <= 0.0:
		position = world_pos
		rotation_degrees.y = 0.0
		camera.rotation_degrees.x = pitch_degrees
		camera.position = camera.basis.z * distance
		focus_margin = _base_focus_margin
		_lens.dof_blur_amount = _base_blur_amount
		_lens.dof_blur_near_transition = _base_near_transition
		_lens.dof_blur_far_transition = _base_far_transition
		_focal_blend = 0.0
		_focus(global_position)
		return
	_orbit_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_orbit_tween.tween_property(self, "position", world_pos, duration)
	_orbit_tween.tween_property(self, "rotation_degrees:y", 0.0, duration)
	_orbit_tween.tween_property(camera, "rotation_degrees:x", pitch_degrees, duration)
	_orbit_tween.tween_property(self, "focus_margin", _base_focus_margin, duration)
	_orbit_tween.tween_property(_lens, "dof_blur_amount", _base_blur_amount, duration)
	_orbit_tween.tween_property(_lens, "dof_blur_near_transition", _base_near_transition, duration)
	_orbit_tween.tween_property(_lens, "dof_blur_far_transition", _base_far_transition, duration)
	_orbit_tween.tween_property(self, "_focal_blend", 0.0, duration)


## Smoothly offset the aim point (e.g. centering on a cutaway interior).
func set_focus_bias(bias: Vector3, duration: float = 0.45) -> void:
	if _bias_tween:
		_bias_tween.kill()
	if duration <= 0.0:
		focus_bias = bias
		return
	_bias_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bias_tween.tween_property(self, "focus_bias", bias, duration)
