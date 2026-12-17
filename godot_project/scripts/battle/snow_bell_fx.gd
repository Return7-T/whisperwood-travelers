extends Node3D
## Frost warnings track the actual chosen targets. Keep marks below character
## sprites; audible and geometric beats carry the readability instead of bloom.

const MARK := preload("res://shaders/snow_bell_mark.gdshader")
var _shard_mesh: BoxMesh
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 713893
	_shard_mesh = BoxMesh.new()
	_shard_mesh.size = Vector3(0.12,0.25,0.085)
	var chip := StandardMaterial3D.new()
	chip.albedo_color = Color("96c7db")
	chip.roughness = 0.69
	chip.emission_enabled = true
	chip.emission = Color("5d9fba")
	chip.emission_energy_multiplier = 0.33
	_shard_mesh.material = chip


func lane(from: Vector3, to: Vector3, ice: bool) -> void:
	var start := Vector3(from.x, 0.039, from.z)
	var finish := Vector3(to.x, 0.039, to.z)
	var line := finish - start
	var mark := _paint((start + finish) * 0.5, Vector2(0.63 if ice else 0.92, line.length()),
			0, Color("59c9ef") if ice else Color("e7b07e"))
	mark.name = "GlacierFissure" if ice else "RushFootline"
	mark.rotation.y = atan2(line.x, line.z)
	var m: ShaderMaterial = mark.mesh.material
	var pulse := mark.create_tween()
	var peak := 0.88 if ice else 0.57
	pulse.tween_method(_param.bind(m, &"opacity"), 0.0, peak, 0.14)
	pulse.parallel().tween_method(_param.bind(m, &"progress"), 0.0, 0.95, 0.38)
	pulse.tween_interval(0.23)
	pulse.tween_method(_param.bind(m, &"opacity"), peak, 0.0, 0.23)
	pulse.tween_callback(mark.queue_free)


func ring(at: Vector3, size: float, tint: Color, delay := 0.0) -> void:
	var mark := _paint(Vector3(at.x, 0.048, at.z), Vector2.ONE * size, 1, tint)
	mark.name = "BellEcho"
	var m: ShaderMaterial = mark.mesh.material
	var pulse := mark.create_tween()
	if delay > 0.0:
		pulse.tween_interval(delay)
	pulse.tween_method(_param.bind(m, &"opacity"), 0.0, 0.72, 0.10)
	pulse.parallel().tween_method(_param.bind(m, &"progress"), 0.0, 0.48, 0.16)
	pulse.tween_method(_param.bind(m, &"opacity"), 0.72, 0.0, 0.35)
	pulse.parallel().tween_method(_param.bind(m, &"progress"), 0.48, 1.0, 0.38)
	pulse.tween_callback(mark.queue_free)


func _param(value: float, material: ShaderMaterial, property: StringName) -> void:
	material.set_shader_parameter(property, value)


func splinters(foot: Vector3, num: int, v: float) -> void:
	for i in num:
		var chip := MeshInstance3D.new()
		chip.mesh = _shard_mesh
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / float(num)
		var dir := Vector3(cos(a), 0.0, sin(a))
		chip.position = foot + dir * 0.47 + Vector3.UP * v
		chip.rotation_degrees = Vector3(_rng.randf_range(-48.0,48.0),a*55.0,_rng.randf_range(-50.0,50.0))
		chip.scale = Vector3.ONE * _rng.randf_range(0.52,1.34)
		add_child(chip)
		var rest := foot + dir * _rng.randf_range(0.9,2.5) + Vector3.UP * 0.085
		var tw := chip.create_tween()
		tw.tween_property(chip,"position",chip.position.lerp(rest,0.34) + Vector3.UP * 0.63,0.18).set_ease(Tween.EASE_OUT)
		tw.tween_property(chip,"position",rest,0.39).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(chip,"scale",Vector3.ZERO,0.49)
		tw.tween_callback(chip.queue_free)


func _paint(at: Vector3, size: Vector2, shape: int, tint: Color) -> MeshInstance3D:
	var surface := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = MARK
	mat.set_shader_parameter("shape",shape)
	mat.set_shader_parameter("tint",tint)
	mesh.size = size
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.material = mat
	surface.mesh = mesh
	surface.position = at
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	return surface

