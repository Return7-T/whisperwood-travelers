extends Node3D
## A votive lantern under the existing northern eave. The town's candles, rail and
## collision stay put. The flame already recorded in boss intel is our session flag.

const POINT := &"ridge_shrine"
const ICON := preload("res://assets/ui/icon_elem_flame.png")
const INSCRIPTION := "鹿角映出火纹。苍林鹿神初醒时，火焰能削弱它的护盾。"
var _actions: Node
var _mark := StandardMaterial3D.new()
var _glass := StandardMaterial3D.new()
var _glow := OmniLight3D.new()


static func install(shrine: Node3D, actions: Node) -> void:
	var lamp := new()
	lamp.name = "VotiveLantern"
	shrine.add_child(lamp)
	lamp._setup(actions)


func _setup(actions: Node) -> void:
	_actions = actions
	# Anchor the prompt above the ridge tile instead of across the carved front.
	var anchor := global_position + Vector3(0, 0.92, 0.36)
	_actions.point(POINT, anchor, "点亮祠灯", 2.55, _light_lamp)
	position = Vector3(0.0, 1.38, 0.89)
	_inlay()
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("85502b")
	bronze.roughness = 0.72
	_glass.albedo_color = Color("ffbb60")
	_glass.emission_enabled = true
	_glass.emission = Color("ff9334")
	_glass.emission_energy_multiplier = 0.52
	_ring(0.29, 0.20, 0.024, 0.024, bronze)
	_ring(0.18, 0.10, 0.085, 0.24, bronze)
	_ring(0.00, 0.28, 0.16, 0.16, _glass)
	_ring(-0.16, 0.06, 0.19, 0.17, bronze)
	_ring(-0.23, 0.10, 0.052, 0.022, bronze)
	_glow.name = "AmberPool"
	_glow.position = Vector3(0, 0, 0.18)
	_glow.omni_range = 2.65
	_glow.light_color = Color("ffb154")
	_glow.light_energy = 0.0
	add_child(_glow)
	if GameManager.boss_revealed_weaknesses.has("flame"):
		_ignite(false)


# Bronze antlers on the south roof pitch. Mirror one contour; both sides share
# one surface. The inscription catches the same warm colour as the votive.
func _inlay() -> void:
	var horn := PackedVector2Array([
		Vector2(0, -0.42), Vector2(0.16, -0.19), Vector2(0.51, -0.10),
		Vector2(0.69, 0.14), Vector2(0.49, -0.015), Vector2(0.51, 0.29),
		Vector2(0.40, -0.025), Vector2(0.23, -0.07), Vector2(0.30, 0.18),
		Vector2(0.36, 0.37), Vector2(0.19, 0.18), Vector2(0.11, -0.07),
		Vector2(0, -0.19),
	])
	var indices := Geometry2D.triangulate_polygon(horn)
	_mark.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mark.albedo_color = Color("e8b563")
	_mark.emission_enabled = true
	_mark.emission = Color("ffac47")
	_mark.emission_energy_multiplier = 0.25
	var relief := ImmediateMesh.new()
	relief.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mark)
	relief.surface_set_normal(Vector3.BACK)
	for side in [-1, 1]:
		for i in indices:
			relief.surface_add_vertex(Vector3(horn[i].x * side, horn[i].y, 0))
	relief.surface_end()
	var crest := MeshInstance3D.new()
	crest.name = "StagCrest"
	crest.mesh = relief
	crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crest.rotation_degrees.x = -48.5
	crest.position = Vector3(0, 2.34, 0.46) - position
	add_child(crest)


func _ring(y: float, height: float, top: float, base: float, material: Material) -> void:
	var band := CylinderMesh.new()
	band.radial_segments = 8
	band.rings = 0
	band.height = height
	band.top_radius = top
	band.bottom_radius = base
	band.material = material
	var piece := MeshInstance3D.new()
	piece.mesh = band
	piece.position.y = y
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)


func _light_lamp() -> void:
	if GameManager.boss_revealed_weaknesses.has("flame"):
		_actions.show_notice("北脊祠铭", [INSCRIPTION], ICON)
		return
	GameManager.boss_intel_revealed = true
	GameManager.boss_revealed_weaknesses.append("flame")
	_ignite(true)
	_actions.show_reward_card({
		"title": "北脊祠灯",
		"item": "苍林鹿神的弱点 · 火焰",
		"detail": "灯火照亮了鹿角上的刻纹。开战时将显示火焰弱点。\n用「秋菊烈焰」击中两次，就能削去两层护盾。",
		"icon": ICON.resource_path,
	})


func _ignite(animate: bool) -> void:
	_actions.points[POINT].hint = "查看祠铭"
	_mark.emission_energy_multiplier = 1.06
	_glass.emission_energy_multiplier = 2.75
	_glow.light_energy = 1.7
	if animate:
		var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(_glow, "light_energy", 1.7, 0.62).from(3.4)

