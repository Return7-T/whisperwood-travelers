extends "res://scripts/scenes/stage.gd"
## In-world oak waymarkers at the three north-route turns. They don't change
## entrances, collision footprints, platform heights, or the destination text.

const WAYMARK := preload("res://assets/models/town/prop3d_ridge_waymark_wood.glb")
const LAMP := preload("res://assets/models/town/prop3d_stair_lantern.glb")


static func install(town: Node3D, garden: Vector2, ridge_y: float) -> void:
	var markers := new()
	markers.name = "RidgeWaymarks"
	town.add_child(markers)
	markers._board(Vector3(garden.x + 1.95, 1.5, -4.73), "北脊", Vector2(-0.80, 0.60))
	markers._board(Vector3(-6.85, 3.0, -15.35), "北脊", Vector2.LEFT)
	markers._board(Vector3(-8.48, ridge_y, -24.63), "山祠", Vector2.RIGHT)


func _board(at: Vector3, inscription: String, arrow: Vector2) -> void:
	obstacle(Vector2(at.x, at.z), Vector2(0.35, 0.32))
	var mirror := -1.0 if arrow.x > 0.0 else 1.0
	glb(WAYMARK, at, 0.0, Vector3(mirror, 1.0, 1.0))
	_painted_arrow(at + Vector3(-0.465 * mirror, 1.466, 0.267), arrow)

	var paint := Label3D.new()
	paint.name = "PaintedDirection"
	paint.text = inscription
	paint.font_size = 44
	paint.pixel_size = 0.0067
	paint.outline_size = 1
	paint.modulate = Color("f0d69f")
	paint.outline_modulate = Color("634329")
	paint.shaded = true
	paint.position = at + Vector3(0.093 * mirror, 1.465, 0.272)
	add_child(paint)

	var hook := Vector3(0.402 * mirror, 1.750, 0.271)
	glb(LAMP, at + hook, 0.0, Vector3.ONE * 0.32)
	var glow := light(at + Vector3(hook.x, 1.985, 0.51), Color("ffd38d"), 0.88, 3.35)
	glow.add_to_group(&"town_night_light")


func _painted_arrow(at: Vector3, arrow: Vector2) -> void:
	# A flat ochre inlay follows the board, not the camera. Its shape stays
	# readable under oblique daylight without a white outline or an icon.
	var sideways := Vector2(-arrow.y, arrow.x)
	var tip := arrow * 0.174
	var neck := arrow * -0.013
	var tail := arrow * -0.159
	var top := neck + sideways * 0.084
	var bottom := neck - sideways * 0.084
	var inner_top := neck + sideways * 0.022
	var inner_bottom := neck - sideways * 0.022
	var tail_top := tail + sideways * 0.022
	var tail_bottom := tail - sideways * 0.022
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color("d9b587")
	finish.roughness = 0.99
	finish.metallic_specular = 0.05
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	var maker := SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	maker.set_material(finish)
	for uv: Vector2 in [tip, top, bottom, tail_top, inner_top, inner_bottom, tail_top, inner_bottom, tail_bottom]:
		maker.set_normal(Vector3.BACK)
		maker.add_vertex(Vector3(uv.x, uv.y, 0.0))
	var mark := MeshInstance3D.new()
	mark.name = "PaintedArrow"
	mark.position = at
	mark.mesh = maker.commit()
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)

