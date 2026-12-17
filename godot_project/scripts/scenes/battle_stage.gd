extends "res://scripts/scenes/stage.gd"
## Battle.tscn hosts both the Boss Shrine and the six Twilight Forest Glade formations.

const WolfPose := preload("res://scripts/battle/wolf_combat_pose.gd")
const Rules := preload("res://scripts/battle/battle_rules.gd")
const Unit := Rules.Unit
const Shrine := preload("res://scripts/battle/shrine.gd")

const GLB_CLIFF_PINES := preload("res://assets/models/field/tree_cliff_pines.glb")
const GLB_OAK := preload("res://assets/models/town/tree_oak_green.glb")
const GLB_PINE := preload("res://assets/models/town/tree_pine_forest.glb")
const GLB_DEAD_TREE := preload("res://assets/models/field/tree_dead_mossy.glb")
const GLB_BOULDER := preload("res://assets/models/town/cliff_boulder_moss.glb")
const GLB_ROCK_TALL := preload("res://assets/models/town/cliff_rock_tall.glb")
const GLB_FALLEN_LOG := preload("res://assets/models/field/prop3d_fallen_moss_log.glb")
const GLB_FERN := preload("res://assets/models/town/foliage_fern_tuft.glb")
const GLB_BUSH := preload("res://assets/models/town/foliage_bush_flower.glb")
const GLB_GRASS := preload("res://assets/models/town/foliage_grass_cluster.glb")
const GLB_RUIN_ARCH := preload("res://assets/models/field/prop3d_ruin_arch.glb")
const GLB_RUNE_OBELISK := preload("res://assets/models/field/prop3d_rune_obelisk.glb")
const GLB_CRYSTAL_FLORA := preload("res://assets/models/field/prop3d_glow_crystal_flora.glb")
const GLB_MUSHROOM_TALL := preload("res://assets/models/field/prop3d_glow_mushroom_tall.glb")
const GLB_MUSHROOM_DOME := preload("res://assets/models/field/prop3d_glow_mushroom_dome.glb")
const GLB_BRAZIER_PILLAR := preload("res://assets/models/town/prop3d_brazier_pillar.glb")
const GLB_GARLAND := preload("res://assets/models/town/prop3d_garland.glb")
const GLB_VINE_LANTERN := preload("res://assets/models/field/prop3d_vine_lantern.glb")
const MOSS_STONE_MAT := preload("res://resources/materials/hd2d_v4/v4_ashlar_wall.tres")
const AFTERIMAGE_SHADER := preload("res://shaders/afterimage.gdshader")
const ACTIVE_HALO_SHADER := preload("res://shaders/active_turn_halo.gdshader")

# The camera faces down -Z. Stage the near pair lower in frame, stagger
# the rear pair against them and leave open space between the two rows.
const HERO_FEET := [
	Vector3(1.43, 0, 2.10), Vector3(3.64, 0, 2.76),
	Vector3(2.15, 0, -2.22), Vector3(4.47, 0, -1.28),
]
# Inner slots move toward the fight. Outer slots advance toward the camera
# instead of crossing in front of their row partner.
const HERO_READY_STEP := [
	Vector3(-0.67, 0, 0.10), Vector3(-0.23, 0, 0.39),
	Vector3(-0.65, 0, 0.08), Vector3(-0.25, 0, 0.32),
]
const CAMERA_REST := Vector3(0.0, 1.8, 0.0)
const STEP_FORWARD_TIME := 0.20
const MELEE_DASH_TIME := 0.17
const RECOVER_TIME := 0.24
const RECOVER_ARC_Y := 0.35
const MELEE_GAP := 0.65

var battle: Rules
var opening_blessings: PackedStringArray = []
var actors: Dictionary[Unit, SpriteBase3D]
var feet: Dictionary[Unit, Vector3]
var _shadows: Dictionary[Unit, MeshInstance3D]
var _half_widths: Dictionary[Unit, float]
var _rest_y: Dictionary[Unit, float]
var _jump_y: Dictionary[Unit, float]
var _combat_anchor: Dictionary[Unit, Vector3]
var _stepped_foot: Dictionary[Unit, Vector3]
var _stepped_hero: Unit = null
var _active_halo: Node3D
var _halo_mat: ShaderMaterial
var _halo_light: OmniLight3D
var _halo_tween: Tween
var _move_tweens: Dictionary[Unit, Tween]
var _afterimages: Node3D
var _brazier_lights: Array[OmniLight3D] = []
var _elapsed := 0.0


func _ready() -> void:
	vignette()
	_afterimages = Node3D.new()
	_afterimages.name = "Afterimages"
	add_child(_afterimages)
	_build_active_halo()
	var forest := GameManager.current_location in GameManager.FORMATION_STAGES
	var opponents: Array = []
	if forest:
		if GameManager.current_location == &"wild":
			preload("res://scripts/scenes/greenwood_patrol_glade.gd").install(self)
		else:
			_forest()
		var encounter: Dictionary = GameManager.bestiary.encounters[GameManager.encounter_index]
		var names := PackedStringArray()
		for id in encounter.enemies:
			for stats in GameManager.bestiary.monsters:
				if stats.id == id:
					opponents.append(stats)
					names.append(stats.name)
					break
		%EncounterLabel.text = "遭遇 · " + "、".join(names) if GameManager.current_location == &"wild" else encounter.label
	else:
		var shrine := Shrine.new()
		shrine.name = "Shrine"
		add_child(shrine)
		opponents.append(GameManager.bestiary.boss)
		%EncounterLabel.text = GameManager.bestiary.boss.name

	battle = Rules.new(GameManager.party, opponents)
	_apply_town_blessings()
	for i in battle.heroes.size():
		var hero := battle.heroes[i]
		var actor := AnimatedSprite3D.new()
		actor.name = hero.data.id
		actor.sprite_frames = load(hero.data.battle_frames)
		actor.play(&"idle")
		_register(hero, actor, HERO_FEET[i], load(hero.data.battle_sheet), 96, 0.022, 1.25)

	var count := battle.enemies.size()
	for i in count:
		var unit := battle.enemies[i]
		var actor := Sprite3D.new()
		actor.name = unit.data.id
		actor.texture = load(unit.icon())
		var foot := Vector3(-3.5, 0, 1.3)
		if forest:
			var offset := i - (count - 1) * 0.5
			var base_x := -4.25 if count >= 3 else -3.65
			var step_x := 2.45 if count >= 3 else 4.1
			foot = Vector3(base_x + offset * step_x, 0, 0.72 + offset * 1.75)
		var ppu: float = unit.data.pixel_size
		_register(unit, actor, foot, actor.texture, actor.texture.get_height(), ppu, actor.texture.get_width() * ppu * 0.72)

	$EncounterHUD.setup(battle, feet, actors)
	get_viewport().size_changed.connect(_frame_party)
	_frame_party()
	if process_mode != Node.PROCESS_MODE_DISABLED:
		$Director.start(battle)


func _apply_town_blessings() -> void:
	opening_blessings = battle.apply_blessings(
			GameManager.blessing_start_bp,
			GameManager.blessing_sharpened,
			GameManager.boss_intel_revealed,
			GameManager.boss_revealed_weaknesses)
	if GameManager.blessing_start_bp:
		GameManager.blessing_start_bp = false
	if GameManager.blessing_sharpened:
		GameManager.blessing_sharpened = false


func _build_active_halo() -> void:
	_active_halo = Node3D.new()
	_active_halo.name = "ActiveTurnHalo"
	add_child(_active_halo)
	_halo_mat = ShaderMaterial.new()
	_halo_mat.shader = ACTIVE_HALO_SHADER
	_halo_mat.set_shader_parameter(&"opacity", 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.95
	quad.orientation = PlaneMesh.FACE_Y
	quad.material = _halo_mat
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = quad
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_active_halo.add_child(ring)
	_halo_light = OmniLight3D.new()
	_halo_light.name = "HaloLight"
	_halo_light.light_color = Color("ffd97a")
	_halo_light.light_energy = 0.0
	_halo_light.omni_range = 3.0
	_halo_light.position = Vector3.UP * 0.72
	_active_halo.add_child(_halo_light)
	_active_halo.hide()


func active_foot(unit: Unit) -> Vector3:
	return _stepped_foot.get(unit, feet[unit])


## The turn animation, guard stance, halo and boost use the same ready mark.
func ready_foot(hero: Unit) -> Vector3:
	return feet[hero] + HERO_READY_STEP[battle.heroes.find(hero)]


func step_forward_active(hero: Unit) -> Vector3:
	if not hero or not hero.hero or hero.hp <= 0 or not actors.has(hero):
		return Vector3.ZERO
	if _stepped_hero != null and _stepped_hero != hero:
		recover(_stepped_hero, false)
	var actor := actors[hero]
	var shadow := _shadows[hero]
	var dest := ready_foot(hero)
	_kill_move(hero)
	_stepped_hero = hero
	_stepped_foot[hero] = dest
	_combat_anchor[hero] = dest
	var move := actor.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move.tween_property(actor, "position:x", dest.x, STEP_FORWARD_TIME)
	move.tween_property(actor, "position:z", dest.z, STEP_FORWARD_TIME)
	move.tween_property(shadow, "position:x", dest.x, STEP_FORWARD_TIME)
	move.tween_property(shadow, "position:z", dest.z, STEP_FORWARD_TIME)
	move.tween_method(_apply_step_hop.bind(hero), 0.0, 1.0, STEP_FORWARD_TIME)
	_move_tweens[hero] = move
	if _halo_tween and is_instance_valid(_halo_tween):
		_halo_tween.kill()
	_active_halo.position = shadow.position + Vector3.UP * 0.02
	_active_halo.show()
	_halo_tween = _active_halo.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_halo_tween.tween_property(_halo_mat, "shader_parameter/opacity", 0.92, 0.22)
	_halo_tween.tween_property(_halo_light, "light_energy", 1.75, 0.22)
	return dest


func clear_active_halo(instant := false) -> void:
	if _halo_tween and is_instance_valid(_halo_tween):
		_halo_tween.kill()
		_halo_tween = null
	if _active_halo == null:
		return
	if instant:
		_halo_mat.set_shader_parameter(&"opacity", 0.0)
		_halo_light.light_energy = 0.0
		_active_halo.hide()
		return
	_halo_tween = _active_halo.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_halo_tween.tween_property(_halo_mat, "shader_parameter/opacity", 0.0, 0.16)
	_halo_tween.tween_property(_halo_light, "light_energy", 0.0, 0.16)
	_halo_tween.chain().tween_callback(_active_halo.hide)


func _apply_step_hop(progress: float, unit: Unit) -> void:
	var hop := sin(progress * PI) * 0.09
	_jump_y[unit] = hop
	if unit.hero and actors.has(unit):
		actors[unit].position.y = _rest_y[unit] + hop


func _frame_party() -> void:
	# The canvas expands vertically on 16:10 and 4:3 displays. Pull the lens
	# back to keep the rightmost actor clear of the fixed-width command panel,
	# and frame the expanded Boss Shrine arena with grander breathing room.
	var rig: HD2DCameraRig = $CameraRig
	var canvas := get_viewport().get_visible_rect().size
	var is_boss := not (GameManager.current_location in GameManager.FORMATION_STAGES)
	var base_dist := 21.2 if is_boss else 19.2
	rig.distance = base_dist * maxf(1.0, canvas.y / 1080.0)
	rig.camera.position = rig.camera.basis.z * rig.distance
	rig.snap_to_target()


## 100% True-3D Blender HD-2D Twilight Forest Glade Diorama for Wild & Training Battles.
func _forest() -> void:
	lighting(Color("4e738c"), Color("b2d9f5"), 0.84)
	$Sun.rotation_degrees = Vector3(-42.0, -132.0, 0.0)
	var env: Environment = $World.environment
	env.background_color = Color("0b1724")
	env.ambient_light_energy = 0.66
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.92
	env.adjustment_contrast = 1.08
	env.adjustment_brightness = 1.00
	env.ssao_enabled = true
	env.ssao_radius = 1.25
	env.ssao_intensity = 2.0
	env.glow_enabled = true
	env.glow_intensity = 0.68
	env.glow_bloom = 0.15
	env.fog_enabled = true
	env.fog_light_color = Color("2c5368")
	env.fog_density = 0.0040
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0075
	env.volumetric_fog_albedo = Color("3c6e8e")
	env.volumetric_fog_emission = Color("0d2236")
	env.volumetric_fog_emission_energy = 0.24
	env.volumetric_fog_length = 54.0
	env.volumetric_fog_anisotropy = 0.48

	# 1. Twilight Misty Pines & Warm Distant Village Backdrop (bg_wild_battle_village.png).
	var sky := StandardMaterial3D.new()
	sky.albedo_texture = preload("res://assets/backdrops/bg_wild_battle_village.png")
	sky.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color("e8f2f8")
	var bg := surface(Vector3(0.0, 5.15, -15.6), Vector2(56.0, 20.5), sky, true)
	bg.name = "WildVillageBackdrop"
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Dead-Matte PBR Forest Clearing Floor + Sculpted 3D Mossy Ruin Clearing Ring!
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = preload("res://shaders/wild_battle_floor.gdshader")
	floor_mat.set_shader_parameter(&"leaf_floor", preload("res://assets/textures/tex_forest_leaf_floor.png"))
	floor_mat.set_shader_parameter(&"leaf_normal", preload("res://assets/textures/normals/tex_forest_leaf_floor_normal.png"))
	floor_mat.set_shader_parameter(&"dirt", preload("res://assets/textures/tex_dirt_trail.png"))
	floor_mat.set_shader_parameter(&"dirt_normal", preload("res://assets/textures/normals/tex_dirt_trail_normal.png"))
	floor_mat.set_shader_parameter(&"ruin_floor", preload("res://assets/textures/tex_ruin_carved_floor.png"))
	floor_mat.set_shader_parameter(&"ruin_normal", preload("res://assets/textures/normals/tex_ruin_carved_floor_normal.png"))
	var ground := surface(Vector3(0.0, 0.0, 1.5), Vector2(40.0, 28.0), floor_mat, false)
	ground.name = "WildClearingFloor"

	# Broken 3D weathered stone clearing border slabs framing the combat glade (shines during ±12° orbit!)
	var curb_mat := MOSS_STONE_MAT.duplicate() as StandardMaterial3D
	curb_mat.albedo_color = Color("8fa29c")
	curb_mat.roughness = 0.96
	curb_mat.metallic_specular = 0.04
	curb_mat.uv1_triplanar = true
	curb_mat.uv1_world_triplanar = true
	curb_mat.uv1_scale = Vector3.ONE / 2.6
	for idx in 20:
		var ang := TAU * float(idx) / 20.0
		# Leave natural trail gaps at south entrance and north center vista
		if absf(sin(ang) + 1.0) < 0.16 or absf(sin(ang) - 1.0) < 0.22:
			continue
		var rx := 8.6 * cos(ang)
		var rz := 6.1 * sin(ang) + 0.1
		var h := 0.22 + 0.12 * absf(sin(float(idx) * 2.3))
		var slab := block(Vector3(rx, h * 0.5 - 0.03, rz), Vector3(1.65, h, 0.72), curb_mat)
		slab.rotation.y = -ang + PI * 0.5 + 0.08 * sin(float(idx) * 3.1)
		slab.rotation.z = 0.04 * cos(float(idx) * 1.9)

	# 3. Rear True-3D Ancient Ruin Arches & Glowing Rune Obelisks (open center framing distant village!)
	glb(GLB_RUIN_ARCH, Vector3(-6.7, 0.0, -5.9), 18.0, Vector3.ONE * 1.12)
	glb(GLB_RUIN_ARCH, Vector3(6.9, 0.0, -5.8), -20.0, Vector3.ONE * 1.08)

	glb(GLB_RUNE_OBELISK, Vector3(-3.75, 0.0, -6.55), 14.0, Vector3.ONE * 0.96)
	light(Vector3(-3.6, 1.85, -5.9), Color("52ffe0"), 2.5, 5.4)
	glb(GLB_RUNE_OBELISK, Vector3(4.15, 0.0, -6.45), -16.0, Vector3.ONE * 1.02)
	light(Vector3(4.0, 1.9, -5.8), Color("52ffe0"), 2.5, 5.4)

	# 4. Left & Right 3D Forest Wings: Cupped-Leaf Pine Copses, Oaks, Gnarled Dead Mossy Trees & Cliff Rocks!
	for p_spec in [
		{"s": GLB_CLIFF_PINES, "pos": Vector3(-10.4, -0.1, -7.2), "rot": 14.0, "sc": 1.18},
		{"s": GLB_CLIFF_PINES, "pos": Vector3(10.6, -0.1, -7.0), "rot": -18.0, "sc": 1.15},
		{"s": GLB_OAK, "pos": Vector3(-12.4, -0.1, -2.0), "rot": 22.0, "sc": 1.12},
		{"s": GLB_OAK, "pos": Vector3(12.2, -0.1, -1.8), "rot": -24.0, "sc": 1.10},
		{"s": GLB_CLIFF_PINES, "pos": Vector3(-10.8, -0.1, 3.2), "rot": -12.0, "sc": 1.02},
		{"s": GLB_CLIFF_PINES, "pos": Vector3(11.0, -0.1, 3.0), "rot": 16.0, "sc": 1.00},
		{"s": GLB_PINE, "pos": Vector3(-6.2, -0.1, -9.2), "rot": 8.0, "sc": 1.16},
		{"s": GLB_PINE, "pos": Vector3(6.6, -0.1, -9.0), "rot": -10.0, "sc": 1.14},
	]:
		glb(p_spec.s, p_spec.pos, p_spec.rot, Vector3.ONE * p_spec.sc)

	glb(GLB_DEAD_TREE, Vector3(-8.9, 0.0, -4.4), 16.0, Vector3.ONE * 1.02)
	glb(GLB_DEAD_TREE, Vector3(9.1, 0.0, -4.3), -18.0, Vector3.ONE * 1.04)

	# Sculpted 3D mossy granite outcrops, fallen mossy logs, ferns & forest bushes!
	for b_spec in [
		{"pos": Vector3(-2.1, -0.06, -6.45), "s": 0.92, "r": 12.0},
		{"pos": Vector3(2.2, -0.06, -6.35), "s": 0.96, "r": -24.0},
		{"pos": Vector3(-8.6, -0.08, -3.45), "s": 1.12, "r": 32.0},
		{"pos": Vector3(8.7, -0.08, -3.35), "s": 1.08, "r": -28.0},
		{"pos": Vector3(-8.9, -0.06, 1.95), "s": 0.98, "r": 45.0},
		{"pos": Vector3(8.8, -0.06, 1.85), "s": 1.04, "r": -40.0},
	]:
		glb(GLB_BOULDER, b_spec.pos, b_spec.r, Vector3.ONE * b_spec.s)
	glb(GLB_ROCK_TALL, Vector3(-11.2, -0.35, -5.2), 20.0, Vector3.ONE * 0.92)
	glb(GLB_ROCK_TALL, Vector3(11.4, -0.35, -5.0), -25.0, Vector3.ONE * 0.90)

	glb(GLB_FALLEN_LOG, Vector3(-0.15, 0.0, -6.65), 4.0, Vector3.ONE * 1.06)
	glb(GLB_FALLEN_LOG, Vector3(-8.55, 0.0, 0.35), 76.0, Vector3.ONE * 0.98)
	glb(GLB_FALLEN_LOG, Vector3(8.25, 0.0, -0.65), -72.0, Vector3.ONE * 0.96)

	for f_pos in [
		Vector2(-4.8, -6.0), Vector2(-1.4, -6.2), Vector2(1.6, -6.1), Vector2(5.1, -5.8),
		Vector2(-8.0, -1.5), Vector2(7.9, -1.6), Vector2(-7.8, 3.6), Vector2(7.9, 3.5),
	]:
		glb(GLB_FERN, Vector3(f_pos.x, 0.0, f_pos.y), f_pos.x * 29.0, Vector3.ONE * 1.02)
	for g_pos in [Vector2(-6.4, -4.6), Vector2(6.5, -4.5), Vector2(-7.2, 1.2), Vector2(7.4, 1.1)]:
		glb(GLB_BUSH, Vector3(g_pos.x, 0.0, g_pos.y), g_pos.x * 17.0, Vector3.ONE * 0.72)
	# Soft low forest rim ridge (z = -8.6..-10.4) dissolving the floor-to-backdrop seam while framing the distant village!
	for rim_b in [
		{"pos": Vector3(-2.6, -0.15, -8.8), "s": 1.18, "r": 22.0},
		{"pos": Vector3(-0.7, -0.22, -9.5), "s": 1.05, "r": -18.0},
		{"pos": Vector3(1.1, -0.18, -9.2), "s": 1.12, "r": 35.0},
		{"pos": Vector3(2.8, -0.14, -8.7), "s": 1.20, "r": -28.0},
	]:
		glb(GLB_BOULDER, rim_b.pos, rim_b.r, Vector3.ONE * rim_b.s)
	for rx in [-3.1, -1.5, 0.2, 1.8, 3.3]:
		glb(GLB_BUSH, Vector3(rx, -0.12, -8.4 - 0.35 * absf(sin(rx))), rx * 23.0, Vector3.ONE * 0.92)
		glb(GLB_FERN, Vector3(rx + 0.4, 0.0, -7.8), rx * -19.0, Vector3.ONE * 1.12)
	glb(GLB_PINE, Vector3(-3.6, -0.6, -11.6), 14.0, Vector3.ONE * 1.08)
	glb(GLB_PINE, Vector3(3.9, -0.6, -11.4), -16.0, Vector3.ONE * 1.05)

	# 5. True-3D Bioluminescent Crystals, Glowing Mushrooms, Vine Lanterns & Burning Stone Braziers!
	for c_spec in [
		{"pos": Vector3(-7.7, 0.0, -2.5), "s": 0.96, "r": 18.0},
		{"pos": Vector3(7.8, 0.0, -2.4), "s": 0.90, "r": -22.0},
		{"pos": Vector3(-5.3, 0.0, -5.5), "s": 0.80, "r": 35.0},
		{"pos": Vector3(5.4, 0.0, -5.4), "s": 0.82, "r": -30.0},
	]:
		glb(GLB_CRYSTAL_FLORA, c_spec.pos, c_spec.r, Vector3.ONE * c_spec.s)
		light(c_spec.pos + Vector3(0.0, 1.1, 0.4), Color("56f2ff"), 2.4, 5.2)

	glb(GLB_MUSHROOM_TALL, Vector3(-9.0, 0.0, -1.1), 22.0, Vector3.ONE * 0.88)
	glb(GLB_MUSHROOM_TALL, Vector3(8.9, 0.0, -1.3), -26.0, Vector3.ONE * 0.90)
	glb(GLB_MUSHROOM_DOME, Vector3(-8.4, 0.0, 1.4), 14.0, Vector3.ONE * 0.64)
	glb(GLB_MUSHROOM_DOME, Vector3(8.5, 0.0, 1.3), -18.0, Vector3.ONE * 0.62)

	_brazier_lights.clear()
	for bp in [
		Vector3(-5.6, 0.0, -4.95), Vector3(5.6, 0.0, -4.85),
		Vector3(-7.5, 0.0, 2.55), Vector3(7.5, 0.0, 2.45),
	]:
		glb(GLB_BRAZIER_PILLAR, bp, 0.0, Vector3.ONE * 0.96)
		var bl := light(bp + Vector3(0.0, 2.25, 0.35), Color("ff9a3c"), 3.6, 6.8)
		_brazier_lights.append(bl)

	# 6. Draped True-3D Warm Amber Lantern Garlands spanning between rear arches & vine posts!
	for side: int in [-1, 1]:
		glb(GLB_VINE_LANTERN, Vector3(side * 6.5, 0.0, -5.3), 180.0 if side > 0 else 0.0, Vector3.ONE * 1.05)
		var garland := glb(GLB_GARLAND, Vector3(side * 5.05, 3.05, -5.65), -side * 12.0, Vector3.ONE * 1.04)
		garland.name = "BattleGarland_%s" % ("L" if side < 0 else "R")
		garland.rotation.z = side * 0.05
		light(Vector3(side * 4.5, 3.05, -4.8), Color("ffb44a"), 3.2, 6.4)

	# Stage key rim lights (cool moonlight on monster side, warm golden bounce on hero side)
	light(Vector3(-4.2, 3.8, -1.8), Color("70d6ff"), 4.2, 8.8)
	light(Vector3(3.1, 4.0, -0.6), Color("ffe0a2"), 4.4, 8.8)

	# 7. Lush 3D Foreground Near-DOF Silhouettes framing bottom corners (creamy bokeh during orbit!)
	for side: int in [-1, 1]:
		glb(GLB_CLIFF_PINES, Vector3(side * 9.6, -1.35, 7.6), side * 18.0, Vector3.ONE * 0.96)
		glb(GLB_BOULDER, Vector3(side * 6.8, -0.25, 7.2), side * 34.0, Vector3.ONE * 1.15)
		glb(GLB_FERN, Vector3(side * 6.4, 0.0, 6.6), side * -22.0, Vector3.ONE * 1.25)
		glb(GLB_GRASS, Vector3(side * 4.6, 0.0, 6.9), side * 14.0, Vector3.ONE * 1.18)

	# 8. Soft Moonlight Shafts & Floating Fireflies (GPUParticles3D)
	var shafts := ShaderMaterial.new()
	shafts.shader = preload("res://shaders/sunbeams.gdshader")
	for x in [-4.5, 1.6]:
		var rays := surface(Vector3(x, 4.4, -2.8), Vector2(5.4, 13.5), shafts, true)
		rays.rotation.z = 0.48
		rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(2.2, 2.6, 1.05)
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mote := QuadMesh.new()
	mote.size = Vector2(0.044, 0.052)
	mote.material = glow
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(10.5, 1.8, 6.5)
	drift.direction = Vector3(-0.35, 1.0, 0.0)
	drift.gravity = Vector3.ZERO
	drift.initial_velocity_min = 0.20
	drift.initial_velocity_max = 0.52
	drift.spread = 52.0
	drift.turbulence_enabled = true
	drift.turbulence_noise_strength = 0.7
	drift.turbulence_noise_scale = 2.0
	drift.scale_min = 0.38
	drift.scale_max = 1.32
	var flies := GPUParticles3D.new()
	flies.name = "WildFireflies"
	flies.amount = 115
	flies.lifetime = 7.8
	flies.preprocess = 7.8
	flies.position = Vector3(0.0, 1.5, -1.8)
	flies.draw_pass_1 = mote
	flies.process_material = drift
	flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flies.visibility_aabb = AABB(Vector3(-14, -2, -10), Vector3(28, 9, 20))
	add_child(flies)


func _register(unit: Unit, actor: SpriteBase3D, foot: Vector3, sheet: Texture2D,
		pixels: int, ppu: float, width: float) -> void:
	paper(actor, foot, pixels, ppu)
	if not WolfPose.install(actor, unit.data.id, sheet):
		var flash := ShaderMaterial.new()
		flash.shader = preload("res://shaders/hit_flash.gdshader")
		flash.set_shader_parameter(&"base_texture", sheet)
		actor.material_override = flash
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/foot_shadow.gdshader")
	var shadow := surface(foot + Vector3.UP * 0.018, Vector2(width, width * 0.44), shade)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actors[unit] = actor
	feet[unit] = foot
	_shadows[unit] = shadow
	_rest_y[unit] = actor.position.y
	_jump_y[unit] = 0.0
	_combat_anchor[unit] = foot
	if unit.hero:
		_half_widths[unit] = 0.50
	elif unit.boss:
		_half_widths[unit] = 2.15
	else:
		_half_widths[unit] = clampf(sheet.get_width() * ppu * 0.34, 0.85, 1.65)


func _process(delta: float) -> void:
	if _stepped_hero != null and _active_halo.visible:
		_active_halo.position = _shadows[_stepped_hero].position + Vector3.UP * 0.02
	_elapsed += delta
	for i in _brazier_lights.size():
		_brazier_lights[i].light_energy = 3.6 + 0.42 * sin(_elapsed * 7.2 + i * 1.7) + 0.18 * sin(_elapsed * 15.1 + i)
	for unit in battle.enemies:
		var actor: Sprite3D = actors[unit]
		var phase := _elapsed * (3.8 if unit.charging else 2.4) + feet[unit].x
		var hover: float = unit.data.get("hover_amp", 0.0)
		var height := (actor.texture.get_height() * 0.5 - 2.0) * actor.pixel_size
		actor.scale.y = 1.0
		if not actor.has_node("WolfCombatPose"):
			actor.scale.y += (0.006 if unit.broken() else 0.015) * sin(phase)
		actor.position.y = height * actor.scale.y + hover * (1.0 + sin(phase)) + _jump_y.get(unit, 0.0)


func contact_half_width(unit: Unit) -> float:
	return _half_widths.get(unit, 0.50)


func dash_destination(unit: Unit, target_unit: Unit = null, targets: Array = []) -> Vector3:
	var focus := target_unit
	if focus == null and targets.size() == 1:
		focus = targets[0]
	if focus != null and targets.size() <= 1:
		var t_foot: Vector3 = feet[focus]
		if unit.hero:
			return Vector3(t_foot.x + _half_widths[focus] + MELEE_GAP, 0.0, t_foot.z + 0.06)
		var reach := maxf(0.0, _half_widths[unit] - 0.55)
		return Vector3(t_foot.x - _half_widths[focus] - MELEE_GAP - reach, 0.0, t_foot.z + 0.06)
	if not targets.is_empty():
		var centroid := Vector3.ZERO
		for t in targets:
			centroid += feet[t]
		centroid /= float(targets.size())
		if unit.hero:
			return Vector3(centroid.x + 1.35 + MELEE_GAP, 0.0, centroid.z + 0.06)
		var reach := maxf(0.0, _half_widths[unit] - 0.55)
		return Vector3(centroid.x - 1.15 - MELEE_GAP - reach, 0.0, centroid.z + 0.06)
	return feet[unit] + Vector3(-1.12 if unit.hero else 0.85, 0.0, 0.0)


func focus_battle_camera(world_target: Vector3, fov := 25.5, duration := 0.24,
		yaw_deg := 11.0, pitch_delta := 3.5, dof_margin := 1.42, dof_blur := 0.142,
		near_trans := 2.5, far_trans := 3.8) -> void:
	var offset := Vector3(
		clampf(world_target.x * 0.42, -2.15, 2.15),
		clampf((world_target.y - 1.3) * 0.22, -0.22, 0.45),
		clampf(world_target.z * 0.34, -1.05, 1.05)
	)
	var focal := Vector3(world_target.x, maxf(1.05, world_target.y), world_target.z)
	$CameraRig.orbit_focus(CAMERA_REST + offset, focal, fov, yaw_deg, pitch_delta,
			dof_margin, dof_blur, near_trans, far_trans, duration)


func reset_battle_camera(duration := 0.30) -> void:
	$CameraRig.reset_orbit(CAMERA_REST, 30.0, duration)


func stance(unit: Unit) -> void:
	if unit.hero:
		var actor: AnimatedSprite3D = actors[unit]
		actor.play(&"downed" if unit.hp <= 0 else (&"guard" if unit.guarding else &"idle"))
	elif unit.boss:
		var actor: Sprite3D = actors[unit]
		var state := "broken" if unit.broken() else ("charge" if unit.charging else "idle")
		actor.texture = load(unit.data["texture_" + state])
		actor.material_override.set_shader_parameter(&"base_texture", actor.texture)
	else:
		var pose := actors[unit].get_node_or_null("WolfCombatPose")
		if pose != null:
			pose.stance(unit.broken())
		actors[unit].modulate = Color("b19eac") if unit.broken() else Color.WHITE


func windup(unit: Unit, melee: bool, target_unit: Unit = null, targets: Array = []) -> Vector3:
	var actor := actors[unit]
	var pose := actor.get_node_or_null("WolfCombatPose")
	if pose != null:
		pose.play(WolfPose.Beat.WINDUP if melee else WolfPose.Beat.BREATH)
	var shadow := _shadows[unit]
	var start_foot := active_foot(unit)
	_kill_move(unit)
	if unit.hero:
		actor.play(&"attack" if melee else &"cast")
	if not melee:
		var step := Vector3(-0.18 if unit.hero else 0.28, 0.0, 0.0)
		var dest := start_foot + step
		_combat_anchor[unit] = dest
		var move := actor.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		move.tween_property(actor, "position:x", dest.x, MELEE_DASH_TIME)
		move.tween_property(shadow, "position:x", dest.x, MELEE_DASH_TIME)
		_move_tweens[unit] = move
		if unit.hero:
			focus_battle_camera(dest + Vector3(0.0, 1.25, 0.0), 25.4, 0.22, -9.8, 3.2, 1.40, 0.140, 3.0, 3.4)
		else:
			focus_battle_camera(dest + Vector3(0.0, 1.95, 0.0), 25.8, 0.24, 10.8, 3.2, 1.48, 0.140, 2.4, 4.2)
		return dest

	if unit == _stepped_hero:
		clear_active_halo()
	var dest := dash_destination(unit, target_unit, targets)
	_combat_anchor[unit] = dest
	var move := actor.create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	move.tween_property(actor, "position:x", dest.x, MELEE_DASH_TIME)
	move.tween_property(actor, "position:z", dest.z, MELEE_DASH_TIME)
	move.tween_property(shadow, "position:x", dest.x, MELEE_DASH_TIME)
	move.tween_property(shadow, "position:z", dest.z, MELEE_DASH_TIME)
	_move_tweens[unit] = move

	# Three luminous cyan/gold afterimages along the XZ dash line + takeoff dust.
	var tints := [
		Color("2ceeff"),
		Color("5effcc"),
		Color("ffd24c"),
	]
	var alphas := [0.68, 0.58, 0.48]
	var fracs := [0.16, 0.46, 0.76]
	for i in 3:
		var pos_xz := start_foot.lerp(dest, fracs[i])
		var ghost_pos := Vector3(pos_xz.x, actor.position.y, pos_xz.z - 0.03 * (3 - i))
		_spawn_afterimage(unit, ghost_pos, tints[i], alphas[i], 0.015 + 0.025 * i, 0.36)
	$Effects.dash_dust(start_foot, dest, unit.hero)
	var clash := dest
	if target_unit != null:
		clash = dest.lerp(feet[target_unit], 0.42)
	if unit.hero:
		focus_battle_camera(clash + Vector3(0.0, 1.45, 0.0), 25.2, 0.20, 11.5, 3.6, 1.38, 0.142, 2.4, 4.2)
	else:
		focus_battle_camera(clash + Vector3(0.0, 1.25, 0.0), 25.4, 0.20, -11.0, 3.4, 1.42, 0.140, 3.0, 3.6)
	return dest


func step_strike(unit: Unit, hit_index: int, melee: bool) -> void:
	var actor := actors[unit]
	var pose := actor.get_node_or_null("WolfCombatPose")
	if pose != null:
		pose.play(WolfPose.Beat.STRIKE if melee else WolfPose.Beat.RELEASE)
	if not melee:
		return
	var anchor: Vector3 = _combat_anchor.get(unit, feet[unit])
	var lunge_x := (-0.28 if unit.hero else 0.28)
	var zig_z := 0.11 if hit_index % 2 == 0 else -0.11
	if hit_index > 0:
		var tint := Color("36f0ff") if hit_index % 2 == 1 else Color("ffd24c")
		_spawn_afterimage(unit, actor.position, tint, 0.54, 0.0, 0.22)
	var shadow := _shadows[unit]
	var jab := actor.create_tween()
	jab.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jab.tween_property(actor, "position:x", anchor.x + lunge_x, 0.055)
	jab.parallel().tween_property(actor, "position:z", anchor.z + zig_z, 0.055)
	jab.parallel().tween_property(shadow, "position:x", anchor.x + lunge_x, 0.055)
	jab.parallel().tween_property(shadow, "position:z", anchor.z + zig_z, 0.055)
	jab.tween_property(actor, "position:x", anchor.x, 0.09).set_ease(Tween.EASE_IN_OUT)
	jab.parallel().tween_property(actor, "position:z", anchor.z, 0.09).set_ease(Tween.EASE_IN_OUT)
	jab.parallel().tween_property(shadow, "position:x", anchor.x, 0.09).set_ease(Tween.EASE_IN_OUT)
	jab.parallel().tween_property(shadow, "position:z", anchor.z, 0.09).set_ease(Tween.EASE_IN_OUT)


func boss_counter_lunge(boss: Unit) -> void:
	var actor := actors[boss]
	var anchor: Vector3 = _combat_anchor.get(boss, feet[boss])
	_spawn_afterimage(boss, actor.position, Color("38ffc4"), 0.60, 0.0, 0.26)
	_spawn_afterimage(boss, actor.position + Vector3(0.42, 0.06, 0.02), Color("ffd452"), 0.50, 0.03, 0.26)
	var shadow := _shadows[boss]
	var lunge := actor.create_tween()
	lunge.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	lunge.tween_property(actor, "position:x", anchor.x + 0.62, 0.09)
	lunge.parallel().tween_property(shadow, "position:x", anchor.x + 0.62, 0.09)
	lunge.tween_property(actor, "position:x", anchor.x, 0.16).set_trans(Tween.TRANS_SINE)
	lunge.parallel().tween_property(shadow, "position:x", anchor.x, 0.16).set_trans(Tween.TRANS_SINE)


func recover(unit: Unit, restore_camera := true) -> void:
	var actor := actors[unit]
	var pose := actor.get_node_or_null("WolfCombatPose")
	if pose != null:
		pose.play(WolfPose.Beat.RECOVER)
	var shadow := _shadows[unit]
	var home := feet[unit]
	if unit == _stepped_hero:
		_stepped_hero = null
		clear_active_halo()
	_stepped_foot.erase(unit)
	_kill_move(unit)
	var dist := Vector2(actor.position.x - home.x, actor.position.z - home.z).length()
	_combat_anchor[unit] = home
	var back := actor.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if dist > 0.55:
		back.tween_property(actor, "position:x", home.x, RECOVER_TIME)
		back.tween_property(actor, "position:z", home.z, RECOVER_TIME)
		back.tween_property(shadow, "position:x", home.x, RECOVER_TIME)
		back.tween_property(shadow, "position:z", home.z, RECOVER_TIME)
		back.tween_method(_apply_jump_arc.bind(unit), 0.0, 1.0, RECOVER_TIME)
	else:
		back.tween_property(actor, "position:x", home.x, 0.20)
		back.tween_property(actor, "position:z", home.z, 0.20)
		back.tween_property(shadow, "position:x", home.x, 0.20)
		back.tween_property(shadow, "position:z", home.z, 0.20)
	_move_tweens[unit] = back
	if restore_camera:
		reset_battle_camera(0.28)
	stance(unit)


func _apply_jump_arc(progress: float, unit: Unit) -> void:
	var arc := sin(progress * PI) * RECOVER_ARC_Y
	_jump_y[unit] = arc
	if unit.hero:
		actors[unit].position.y = _rest_y[unit] + arc
	var s := 1.0 - 0.24 * sin(progress * PI)
	_shadows[unit].scale = Vector3(s, 1.0, s)


func _kill_move(unit: Unit) -> void:
	if _move_tweens.has(unit) and is_instance_valid(_move_tweens[unit]):
		_move_tweens[unit].kill()
	_jump_y[unit] = 0.0
	if unit.hero and actors.has(unit):
		actors[unit].position.y = _rest_y[unit]
	if _shadows.has(unit):
		_shadows[unit].scale = Vector3.ONE


func _spawn_afterimage(unit: Unit, at: Vector3, tint: Color, peak_alpha: float,
		delay: float, lifetime: float) -> void:
	var actor := actors[unit]
	var tex: Texture2D
	var sheet: Texture2D
	if actor is AnimatedSprite3D:
		var anim_actor := actor as AnimatedSprite3D
		tex = anim_actor.sprite_frames.get_frame_texture(anim_actor.animation, anim_actor.frame)
		sheet = load(unit.data.battle_sheet)
	elif actor is Sprite3D:
		tex = (actor as Sprite3D).texture
		sheet = tex
	if tex == null or sheet == null:
		return
	var ghost := Sprite3D.new()
	ghost.name = "Afterimage"
	ghost.texture = tex
	ghost.pixel_size = actor.pixel_size
	ghost.scale = actor.scale
	ghost.flip_h = actor.flip_h
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.shaded = false
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.position = at
	var mat := ShaderMaterial.new()
	mat.shader = AFTERIMAGE_SHADER
	mat.set_shader_parameter(&"base_texture", sheet)
	mat.set_shader_parameter(&"tint", tint)
	mat.set_shader_parameter(&"opacity", 0.0)
	ghost.material_override = mat
	_afterimages.add_child(ghost)
	var fade := ghost.create_tween()
	if delay > 0.0:
		fade.tween_interval(delay)
	fade.tween_property(mat, "shader_parameter/opacity", peak_alpha, 0.02)
	fade.tween_property(mat, "shader_parameter/opacity", 0.0, lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_callback(ghost.queue_free)


func flash_hit(unit: Unit) -> void:
	var actor := actors[unit]
	if unit.hero:
		actor.play(&"hurt")
	else:
		var pose := actor.get_node_or_null("WolfCombatPose")
		if pose != null:
			pose.play(WolfPose.Beat.DEFEAT if unit.hp <= 0 else WolfPose.Beat.HURT)
	var material := actor.material_override as ShaderMaterial
	material.set_shader_parameter(&"flash_amount", 0.92)
	var anchor: Vector3 = _combat_anchor.get(unit, feet[unit])
	var tween := actor.create_tween().set_parallel()
	tween.tween_property(material, "shader_parameter/flash_amount", 0.0, 0.145)
	var shift := 0.17 if unit.hero else -0.12
	tween.tween_property(actor, "position:x", anchor.x, 0.17).from(anchor.x + shift)
	if unit.hp <= 0 and not unit.hero:
		tween.tween_property(actor, "modulate:a", 0.0, 0.3).set_delay(0.1)
		tween.tween_callback(actor.hide).set_delay(0.4)
		tween.tween_callback(_shadows[unit].hide).set_delay(0.4)
