extends RefCounted
## A four-beat walk for the existing side-facing wolf sprites. The patrol root,
## contact radius, ground shadow and body anchor belong to the caller, not this rig.

const GAIT_SHADER := preload("res://shaders/wolf_patrol_gait.gdshader")

# Far rear, far front, near rear, near front. Each pair lists source bounds
# (x left/right at the shoulder, pixel Y of hip, pixel Y of planted paw), then
# the horizontal interval at the hoof. UV coordinates follow the original art.
const FOREST_BOUNDS := [
	[62.0, 80.0, 87.0, 114.0, 64.0, 83.0],
	[107.0, 131.0, 90.0, 116.0, 131.0, 151.0],
	[35.0, 60.0, 85.0, 119.0, 26.0, 44.0],
	[83.0, 108.0, 88.0, 125.0, 96.0, 117.0],
]
## Rime-specific legs on the new 128x96 left-facing painting: far rear,
## far fore, near rear, near fore. No borrowed limb; all four were drawn.
const SNOW_BOUNDS := [
	[68.0, 83.0, 69.0, 90.0, 66.0, 82.0],
	[37.0, 48.0, 70.0, 92.0, 28.0, 40.0],
	[81.0, 96.0, 68.0, 94.0, 91.0, 103.0],
	[49.0, 61.0, 70.0, 94.0, 46.0, 58.0],
]

# Eight discrete foot poses: plant and carry weight for five frames, then
# clear the ground, swing forward and set down. Four offsets create a walk,
# not the simultaneous hover/hop used by the old shared patrol renderer.
const CONTACTS := [
	Vector2(0.91,0.0), Vector2(0.57,0.0), Vector2(0.20,0.0), Vector2(-0.20,0.0),
	Vector2(-0.61,0.0), Vector2(-0.79,0.30), Vector2(-0.18,1.0), Vector2(0.55,0.66),
]
const LEG_PHASE := [4,6,0,2]

var material: ShaderMaterial
var frame_index := -1
var pose := PackedVector4Array()
var planted_paws := 0
var _stride := 0.7
var _advance_px := 12.0
var _rise_px := 7.0
var _direction := 1.0
var _phase := 0.0
var _moving := false


func setup(sprite: Sprite3D, snow_wolf := false) -> void:
	var bounds: Array = SNOW_BOUNDS if snow_wolf else FOREST_BOUNDS
	var shoulder := PackedVector4Array()
	var ankle := PackedVector4Array()
	for line in bounds:
		shoulder.append(Vector4(line[0],line[1],line[2],line[3]))
		ankle.append(Vector4(line[4],line[5],0.0,0.0))
	material = ShaderMaterial.new()
	material.shader = GAIT_SHADER
	material.set_shader_parameter(&"coat",sprite.texture)
	material.set_shader_parameter(&"sheet_px",Vector2(sprite.texture.get_size()))
	material.set_shader_parameter(&"leg_bounds",shoulder)
	material.set_shader_parameter(&"leg_toes",ankle)
	material.set_shader_parameter(&"snow_coat",snow_wolf)
	# The snow sprite faces left, the forest sprite faces right.
	_direction = -1.0 if snow_wolf else 1.0
	_advance_px = 11.1 if snow_wolf else 11.5
	_rise_px = 5.2 if snow_wolf else 7.5
	_stride = sprite.pixel_size * (35.0 if snow_wolf else 45.0)
	pose.resize(4)
	sprite.material_override = material
	stop()


func stop() -> void:
	if material != null:
		material.set_shader_parameter(&"walking",false)
	_moving = false
	frame_index = -1
	planted_paws = 4


func advance(travel_m: float) -> void:
	if travel_m <= 0.0005 or travel_m > 0.5:
		stop()
		return
	if not _moving:
		_moving = true
		material.set_shader_parameter(&"walking",true)
	_phase = fposmod(_phase + travel_m / _stride,1.0)
	var next := mini(CONTACTS.size() - 1, floori(_phase * CONTACTS.size()))
	if next == frame_index:
		return
	frame_index = next
	planted_paws = 0
	for leg in 4:
		var key: Vector2 = CONTACTS[(next + int(LEG_PHASE[leg])) % CONTACTS.size()]
		pose[leg] = Vector4(roundf(key.x * _advance_px * _direction),roundf(key.y * _rise_px),0.0,0.0)
		if is_zero_approx(pose[leg].y):
			planted_paws += 1
	material.set_shader_parameter(&"leg_pose",pose)
