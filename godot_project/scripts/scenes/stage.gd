extends Node3D
## Common geometry, lighting and pixel art helpers for exploration and battle.

const WATER := preload("res://shaders/water_ripple.gdshader")
const FALLS := preload("res://shaders/waterfall_scroll.gdshader")


func lighting(ambient: Color, sun_color: Color, strength: float) -> void:
	var world := WorldEnvironment.new()
	world.name = "World"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = ambient.darkened(0.87)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.glow_enabled = true
	env.glow_intensity = 0.58
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 1.05
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -34, 0)
	sun.light_color = sun_color
	sun.light_energy = strength
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 52.0
	add_child(sun)


func light(at: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
	var source := OmniLight3D.new()
	source.position = at
	source.light_color = color
	source.light_energy = energy
	source.omni_range = radius
	add_child(source)
	return source


func surface(at: Vector3, size: Vector2, material: Material, upright := false) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = material
	if not upright:
		mesh.orientation = PlaneMesh.FACE_Y
	var plane := MeshInstance3D.new()
	plane.mesh = mesh
	plane.position = at
	add_child(plane)
	return plane


func panorama(texture: Texture2D) -> void:
	var sky := StandardMaterial3D.new()
	sky.albedo_texture = texture
	sky.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface(Vector3(0, -1.2, -14), Vector2(48, 18), sky, true)


func forest_floor(path: StandardMaterial3D) -> void:
	var grass := preload("res://resources/materials/tex_grass_forest.tres")
	var terrain := ShaderMaterial.new()
	terrain.shader = preload("res://shaders/forest_floor.gdshader")
	terrain.set_shader_parameter(&"grass", grass.albedo_texture)
	terrain.set_shader_parameter(&"trail", path.albedo_texture)
	surface(Vector3(0, -0.02, 3), Vector2(42, 20), terrain)


func tiles(material: StandardMaterial3D, size: Vector2, at: Vector3, scale_uv := 3.2,
		upright := false) -> MeshInstance3D:
	# Duplicate preserves V3 PBR normal_enabled and normal_texture intact.
	var tiled := material.duplicate() as StandardMaterial3D
	tiled.uv1_scale = Vector3(size.x, size.y, 1.0) / scale_uv
	return surface(at, size, tiled, upright)


func water(at: Vector3, size: Vector2, waterfall := false) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = FALLS if waterfall else WATER
	if waterfall:
		material.set_shader_parameter(&"base_texture", preload("res://assets/textures/tex_waterfall_foam.png"))
		material.set_shader_parameter(&"uv_scale", Vector2.ONE)
	else:
		material.set_shader_parameter(&"base_texture", preload("res://assets/textures/tex_water_clear_deep.png"))
		material.set_shader_parameter(&"normal_texture", preload("res://assets/textures/normals/tex_water_clear_deep_normal.png"))
		material.set_shader_parameter(&"pond_bank", true)
		material.set_shader_parameter(&"uv_scale", size / 3.8)
	var mesh := surface(at, size, material, waterfall)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


func paper(sprite: SpriteBase3D, foot: Vector3, pixels: int, pixel_size: float) -> void:
	sprite.pixel_size = pixel_size
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.position = foot + Vector3.UP * (pixels * 0.5 - 2.0) * pixel_size
	add_child(sprite)


func prop(texture: Texture2D, x: float, z: float, height := 0.0) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.shaded = true
	paper(sprite, Vector3(x, height, z), texture.get_height(), 0.025)
	return sprite


func block(at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var piece := MeshInstance3D.new()
	piece.mesh = box
	piece.position = at
	add_child(piece)
	return piece


## Static footprints for scenery. The walking surface controls height separately.
func obstacle(center: Vector2, size: Vector2) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = Vector3(center.x, 2, center.y)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 8, size.y)
	collision.shape = box
	body.add_child(collision)
	add_child(body)
	return body


## Instance a Blender-exported .glb model cleanly with crisp nearest-neighbor pixel filtering,
## Octopath II dead-matte specular control, alpha-scissor pixel leaf cards, and 3D shadows.
func glb(scene: PackedScene, at: Vector3, rot_y_deg := 0.0, scl := Vector3.ONE,
		parent: Node3D = null) -> Node3D:
	var inst := scene.instantiate() as Node3D
	inst.position = at
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = scl
	var host := parent if parent != null else self
	host.add_child(inst)
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(s)
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					var mname := bm.resource_name
					if mname.begins_with("M_LeafCard"):
						bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						bm.alpha_scissor_threshold = 0.45
						bm.cull_mode = BaseMaterial3D.CULL_DISABLED
						bm.roughness = 0.98
						bm.metallic_specular = 0.03
					elif bm.metallic < 0.25 and not bm.emission_enabled and not mname.contains("Water") and not mname.contains("Bottle"):
						bm.metallic_specular = minf(bm.metallic_specular, 0.07)
						bm.roughness = maxf(bm.roughness, 0.92)
	return inst


func vignette() -> void:
	var shade := ColorRect.new()
	shade.name = "Vignette"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/vignette.gdshader")
	shade.material = mat
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
