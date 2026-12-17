extends "res://scripts/scenes/stage.gd"
## The patrol origin and encounter stay on the ground. Wolves articulate paws;
## the other authored hover and bounce cues do not lift the contact shadow.

const WolfGait := preload("res://scripts/exploration/wolf_patrol_gait.gd")
const ALERT_RADIUS := 3.5
const CONTACT_RADIUS := 0.9
const PATROL_SCALE := 0.82

var actor := Sprite3D.new()
var alert := Label3D.new()
var _party: PartyController
var _formation: int
var _start: Vector3
var _end: Vector3
var _goal: Vector3
var _pace: float
var _hover: float
var _center: float
var _phase := 0.0
var _alert_time := 0.0
var _wolf_gait: RefCounted
var encounter_grace := 0.0


func setup(party: PartyController, monster_id: StringName, formation_index: int,
		start: Vector3, end: Vector3) -> void:
	var stats: Dictionary
	for monster in GameManager.bestiary.monsters:
		if monster.id == monster_id:
			stats = monster
			break
	if stats.is_empty():
		push_error("Unknown patrol monster: %s" % monster_id)
		set_physics_process(false)
		return
	_party = party
	if GameManager.entry_point == &"after_battle":
		encounter_grace = 2.5
	_formation = formation_index
	_start = start
	_end = end
	_goal = end
	global_position = start
	_pace = stats.spd * 0.012
	_hover = stats.hover_amp
	actor.name = monster_id
	actor.texture = load(stats.texture)
	actor.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	actor.flip_h = end.x < start.x
	var patrol_ppu: float = float(stats.pixel_size) * PATROL_SCALE
	paper(actor, Vector3.ZERO, actor.texture.get_height(), patrol_ppu)
	_center = actor.position.y
	if monster_id == &"thorn_wolf":
		_wolf_gait = WolfGait.new()
		_wolf_gait.setup(actor)

	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/foot_shadow.gdshader")
	var width := actor.texture.get_width() * actor.pixel_size * 0.73
	var shadow := surface(Vector3.UP * 0.018, Vector2(width, width * 0.46), shade)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	alert.name = "Alert"
	alert.text = "!"
	alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alert.font_size = 60
	alert.pixel_size = 0.02
	alert.modulate = Color("ff3b32")
	alert.outline_modulate = Color("300811")
	alert.outline_size = 12
	alert.hide()
	add_child(alert)


func _physics_process(delta: float) -> void:
	if GameManager.transitioning or not _party.movement_enabled:
		if _wolf_gait:
			_wolf_gait.stop()
		return
	if global_position.is_equal_approx(_goal):
		_goal = _start if _goal == _end else _end
	if not is_equal_approx(_start.x, _end.x):
		actor.flip_h = _goal.x < global_position.x
	var previous := global_position
	global_position = global_position.move_toward(_goal, _pace * delta)

	if _wolf_gait:
		var traveled := global_position - previous
		_wolf_gait.advance(Vector2(traveled.x, traveled.z).length())
	else:
		_phase += delta * (3.0 + _pace * 1.5)
		var bob := sin(_phase)
		actor.position.y = _center + (_hover * (1.5 + bob) if _hover > 0 else 0.13 * absf(bob))
	var distance := global_position.distance_to(_party.global_position)
	alert.visible = distance <= ALERT_RADIUS
	_alert_time = _alert_time + delta if alert.visible else 0.0
	var hop := sin(PI * minf(_alert_time / 0.32, 1.0))
	alert.position.y = actor.position.y + _center + 0.38 + 0.45 * hop
	# Keep patrols moving while the party clears the return point.
	encounter_grace = maxf(0.0, encounter_grace - delta)
	if distance <= CONTACT_RADIUS and encounter_grace == 0.0:
		GameManager.begin_field_patrol_encounter(actor.name, _formation)
