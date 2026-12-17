extends "res://scripts/scenes/stage.gd"

const RimeArt := preload("res://scripts/core/rime_wolf_texture.gd")
const WolfGait := preload("res://scripts/exploration/wolf_patrol_gait.gd")
const STATS := preload("res://data/snow/snow_trail_encounter.json")
const START := Vector2(-3.0, -13.35)
const END := Vector2(0.85, -13.35)

var _party
var _ground
var _start := START
var _end := END
var _toward := END
var _patrol_id := &"snow_wolf_patrol"
var _formation := 0
var _speed := 1.11
var _radius := 1.10
var _stride := 0.75
var _walk_distance := 0.0
var _sprite := Sprite3D.new()
var _alert := Label3D.new()
var _wolf_gait: WolfGait
var _clock := 0.0
var _grace := 0.0


func setup(party, terrain, variant := {}, monster := {}) -> void:
	_party = party
	_ground = terrain
	var is_wolf: bool = variant.is_empty()
	var definition: Dictionary = STATS.data.monsters.front() if is_wolf else monster
	_patrol_id = StringName(definition.id)
	_formation = int(variant.get("index", 0))
	_start = variant.get("start", START)
	_end = variant.get("end", END)
	_toward = _end
	_speed = float(variant.get("speed", 1.11))
	_stride = float(variant.get("stride", 0.75))
	_radius = float(variant.get("radius", 1.10))
	position = _ground.world_at(_start)
	_sprite.name = _patrol_id
	_sprite.texture = RimeArt.from_path(definition.get("patrol_texture", definition.texture))
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.hframes = maxi(1, int(definition.get("patrol_frames", 1)))
	_sprite.flip_h = is_wolf or (not is_wolf and _end.x < _start.x)
	paper(_sprite, Vector3.ZERO, _sprite.texture.get_height(), float(definition.pixel_size) * 0.9)
	var shadow_size := Vector2(2.22, 0.84)
	if is_wolf:
		_wolf_gait = WolfGait.new()
		_wolf_gait.setup(_sprite, true)
	else:
		# Natural alpha padding differs between original pixel sprites and model output.
		# Align their feet once; neither receives a whole-sprite hopping offset.
		var used := _sprite.texture.get_image().get_used_rect()
		_sprite.offset.y = -float(_sprite.texture.get_height() - used.end.y - 2)
		var width := float(_sprite.texture.get_width()) / _sprite.hframes * _sprite.pixel_size
		shadow_size = Vector2(width * 0.91, width * 0.34)
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/foot_shadow.gdshader")
	var shadow := surface(Vector3.UP * 0.019,shadow_size,shade)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_alert.name = "PatrolAlert"
	_alert.text = "!"
	_alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert.font_size = 52
	_alert.pixel_size = 0.016
	_alert.outline_size = 12
	_alert.outline_modulate = Color("291924")
	_alert.modulate = Color("ffaf78")
	_alert.hide()
	add_child(_alert)
	_grace = 2.15 if GameManager.entry_point == &"after_battle" else 0.0


func _physics_process(delta: float) -> void:
	if _party == null or GameManager.transitioning or not _party.movement_enabled:
		if _wolf_gait != null:
			_wolf_gait.stop()
		return
	_grace = maxf(0, _grace-delta)
	var here := Vector2(position.x, position.z)
	if _speed > 0.0:
		if here.distance_to(_toward) < 0.04:
			_toward = _start if _toward == _end else _end
		_sprite.flip_h = (_toward.x < here.x) if _wolf_gait == null else (_toward.x >= here.x)
		var next := here.move_toward(_toward, delta * _speed)
		position = _ground.world_at(next)
		var distance_walked := here.distance_to(next)
		if _wolf_gait != null:
			_wolf_gait.advance(distance_walked)
		elif _sprite.hframes > 1:
			_walk_distance = fposmod(_walk_distance + distance_walked, _stride)
			_sprite.frame = mini(_sprite.hframes - 1, floori(_walk_distance / _stride * _sprite.hframes))
	_clock += delta * 6.0
	var distance: float = position.distance_to(_party.position)
	_alert.visible = distance < 3.2 and _grace <= 0.0
	_alert.position.y = _sprite.position.y * 2.0 + 0.32 + 0.12 * sin(_clock)
	if distance < _radius and _grace <= 0.0:
		GameManager.begin_field_patrol_encounter(_patrol_id,_formation)
