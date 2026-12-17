extends Node3D
## World-space effects. Each hit owns its lights, particles and tween, so
## simultaneous targets and successive hits never rewind each other's timing.

const STRIKE := preload("res://shaders/battle_fx_strike.gdshader")
const SEAL := preload("res://shaders/battle_fx_seal.gdshader")
const MOTE := preload("res://shaders/battle_fx_mote.gdshader")
const ASTROLABE := preload("res://shaders/battle_fx_astrolabe.gdshader")
const BOOST_COLORS := [Color("5ceeff"), Color("ffbf42"), Color("ff6337")]
const TIDE := Color("259aff")
const JADE := Color("36ffb1")
const GOLD := Color("ffd65a")
const VIOLET := Color("b46bff")

# Kept in step with the strike and mote shaders' spell uniform.
enum Spell { SLASH, SPARK, STAR, TIDE_WAVE, FIRE, HEAL, BUFF, CLAW, ROCK, SPORE, AURORA, THUNDER, COUNTER_BLADE }

var _aura: Node3D
var _counter_aura: Node3D
var _counter_rings: Array[ShaderMaterial] = []
var _elapsed := 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	for i in _counter_rings.size():
		if is_instance_valid(_counter_rings[i]):
			_counter_rings[i].set_shader_parameter(&"spin", _elapsed * (1.4 if i == 0 else -2.1))


func clear_persistent() -> void:
	boost(Vector3.ZERO, 0)
	counter_stance_aura(Vector3.ZERO, false)


func boost(foot: Vector3, level: int) -> void:
	if _aura:
		_aura.hide()
		_aura.name = "RetiringAura"
		_aura.queue_free()
		_aura = null
	if level <= 0:
		return
	level = mini(level, BOOST_COLORS.size())
	var tint: Color = BOOST_COLORS[level - 1]
	_aura = Node3D.new()
	_aura.name = "BoostAura"
	add_child(_aura)
	_aura.global_position = foot
	var size := 2.25 + 0.44 * (level - 1)
	var seal := _plane(_aura, SEAL, foot + Vector3.UP * 0.055, Vector2.ONE * size, tint)
	seal.set_shader_parameter(&"level", level)
	if level >= 2:
		var inner_tint := GOLD if level == 2 else Color("ffe87a")
		var inner := _plane(_aura, SEAL, foot + Vector3.UP * 0.075, Vector2.ONE * (size * 0.68), inner_tint)
		inner.set_shader_parameter(&"level", level + 1)
	var energy: float = [3.2, 5.2, 8.2][level - 1]
	var radius: float = [5.2, 7.4, 10.5][level - 1]
	_light(_aura, foot, tint, energy, radius)
	_spray(_aura, foot, tint, 12 + level * 13, 0.92, true)


## Octopath-grade BREAK crystal shatter: 24-36 3D tumbling crystal shards + 14.0-energy transient flash light.
func break_shatter(target_pos: Vector3, is_boss := false) -> void:
	var shatter := Node3D.new()
	shatter.name = "BreakShatter"
	add_child(shatter)
	shatter.global_position = target_pos
	var foot := Vector3(target_pos.x, 0.08, target_pos.z)

	# Instantaneous high-energy 3D OmniLight (energy = 14.0, range = 16.0) illuminating PBR stone normals & silhouettes.
	var lamp := _light(shatter, target_pos + Vector3(0.45, 0.35, 0.85), Color("d8f6ff"), 14.0, 16.0)

	# Expanding bright ice-cyan shock ring on the altar stone floor.
	var ring_size := 9.2 if is_boss else 5.2
	var shock := _plane(shatter, SEAL, foot, Vector2.ONE * ring_size, Color("b4f5ff"))

	# 26~36 faceted 3D crystal shards bursting radially and tumbling in 3D space!
	var shard_mesh := PrismMesh.new()
	shard_mesh.size = Vector3(0.22, 0.44, 0.14) if is_boss else Vector3(0.17, 0.34, 0.11)
	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = Color("7ce8ff")
	shard_mat.metallic = 0.45
	shard_mat.roughness = 0.16
	shard_mat.emission_enabled = true
	shard_mat.emission = Color("44d4ff")
	shard_mat.emission_energy_multiplier = 1.45
	shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard_mat.vertex_color_use_as_albedo = true
	shard_mesh.material = shard_mat

	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([
		Color(0.88, 0.98, 1.0, 1.0),
		Color(0.32, 0.88, 1.0, 0.98),
		Color(1.0, 0.82, 0.32, 0.90),
		Color(0.45, 0.86, 1.0, 0.0),
	])
	ramp.offsets = PackedFloat32Array([0.0, 0.32, 0.72, 1.0])

	var shards := CPUParticles3D.new()
	shards.name = "CrystalShards"
	shards.amount = 36 if is_boss else 26
	shards.lifetime = 0.78
	shards.one_shot = true
	shards.explosiveness = 0.96
	shards.mesh = shard_mesh
	shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shards.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	shards.emission_sphere_radius = 1.45 if is_boss else 0.58
	shards.direction = Vector3(0.22, 0.84, 0.18).normalized()
	shards.spread = 155.0
	shards.gravity = Vector3(0.0, -17.0, 0.0)
	shards.initial_velocity_min = 6.4
	shards.initial_velocity_max = 15.8 if is_boss else 11.4
	shards.angular_velocity_min = -480.0
	shards.angular_velocity_max = 480.0
	shards.angle_min = -180.0
	shards.angle_max = 180.0
	shards.scale_amount_min = 0.65
	shards.scale_amount_max = 1.48
	shards.color_ramp = ramp
	shatter.add_child(shards)
	shards.global_position = target_pos + Vector3(0.0, 0.65 if is_boss else 0.20, 0.35)
	shards.emitting = true

	_spray(shatter, target_pos + Vector3(0.0, 0.3, 0.15), Color("88ecff"), 28 if is_boss else 20, 0.58, false, Spell.SPARK)

	var life := shatter.create_tween().set_parallel()
	life.tween_property(lamp, "light_energy", 0.0, 0.46).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	life.tween_method(_animate.bind(shock), 0.0, 1.0, 0.44)
	life.tween_interval(0.92)
	life.chain().tween_callback(shatter.queue_free)


## Persistent golden-emerald thorn shield aura around the Boss while Counter Stance is active.
func counter_stance_aura(foot: Vector3, enabled: bool) -> void:
	_counter_rings.clear()
	if _counter_aura:
		_counter_aura.hide()
		_counter_aura.name = "RetiringCounterAura"
		_counter_aura.queue_free()
		_counter_aura = null
	if not enabled:
		return
	_counter_aura = Node3D.new()
	_counter_aura.name = "CounterStanceAura"
	add_child(_counter_aura)
	_counter_aura.global_position = foot
	var ground_seal := _plane(_counter_aura, SEAL, foot + Vector3.UP * 0.07, Vector2.ONE * 6.2, GOLD)
	ground_seal.set_shader_parameter(&"level", 2)
	var cam := get_viewport().get_camera_3d()
	var facing := cam.global_basis if cam else Basis.IDENTITY
	var halo_mat := _astrolabe_plane(_counter_aura, foot + Vector3(0.35, 2.35, 0.35), Vector2.ONE * 4.9,
		1, JADE, GOLD, facing)
	halo_mat.set_shader_parameter(&"alpha_scale", 0.72)
	_counter_rings.append(halo_mat)
	_light(_counter_aura, foot + Vector3(0.4, 1.5, 0.3), GOLD, 3.4, 7.2)
	_spray(_counter_aura, foot, GOLD, 24, 1.05, true)


## Takeoff dust motes kicked up behind a melee dasher.
func dash_dust(start_foot: Vector3, dest_foot: Vector3, is_hero: bool) -> void:
	var burst := Node3D.new()
	burst.name = "DashDust"
	add_child(burst)
	burst.global_position = start_foot
	var back := (start_foot - dest_foot)
	back.y = 0.0
	back = back.normalized() if back.length() > 0.05 else Vector3(1.0 if is_hero else -1.0, 0.0, 0.0)
	var ramp := Gradient.new()
	var base_c := Color(0.76, 0.90, 0.92, 0.52) if is_hero else Color(0.68, 0.92, 0.80, 0.56)
	ramp.colors = PackedColorArray([base_c, Color(base_c.r, base_c.g, base_c.b, 0.0)])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	var motion := ParticleProcessMaterial.new()
	motion.direction = (back + Vector3.UP * 0.42).normalized()
	motion.spread = 32.0
	motion.gravity = Vector3.DOWN * 2.8
	motion.initial_velocity_min = 1.4
	motion.initial_velocity_max = 3.6
	motion.scale_min = 0.55
	motion.scale_max = 1.2
	motion.color_ramp = ramp_tex
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(0.35, 0.06, 0.28)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	var mesh := QuadMesh.new()
	mesh.material = mat
	mesh.size = Vector2.ONE * 0.14
	var motes := GPUParticles3D.new()
	motes.name = "DustMotes"
	motes.amount = 14 if is_hero else 22
	motes.process_material = motion
	motes.draw_pass_1 = mesh
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.lifetime = 0.36
	motes.one_shot = true
	motes.explosiveness = 0.92
	motes.visibility_aabb = AABB(Vector3.ONE * -5, Vector3.ONE * 10)
	burst.add_child(motes)
	motes.global_position = start_foot + Vector3.UP * 0.12
	motes.emitting = true
	var life := burst.create_tween()
	life.tween_interval(0.50)
	life.tween_callback(burst.queue_free)


## Expanding cyan-gold circular altar shockwave for Phase Gate & Break Recovery Recoil.
func sanctuary_shockwave(origin_foot: Vector3, primary := JADE, secondary := GOLD) -> void:
	var wave := Node3D.new()
	wave.name = "SanctuaryShockwave"
	add_child(wave)
	wave.global_position = origin_foot
	var foot := Vector3(origin_foot.x, 0.09, origin_foot.z)
	var outer := _plane(wave, SEAL, foot, Vector2.ONE * 16.5, primary)
	var inner := _plane(wave, SEAL, foot + Vector3.UP * 0.04, Vector2.ONE * 12.2, secondary)
	var lamp := _light(wave, foot, primary, 11.5, 16.0)
	var life := wave.create_tween().set_parallel()
	life.tween_method(_animate.bind(outer), 0.0, 1.0, 0.62)
	life.tween_method(_animate.bind(inner), 0.0, 1.0, 0.52).set_delay(0.06)
	life.tween_property(lamp, "light_energy", 0.0, 0.62)
	_spray(wave, foot + Vector3.UP * 0.4, primary, 36, 0.62, false, Spell.STAR)
	_spray(wave, foot + Vector3.UP * 0.5, secondary, 24, 0.55, false, Spell.BUFF)
	life.tween_interval(0.75)
	life.chain().tween_callback(wave.queue_free)


## Giant 3D suspended rotating aurora astrolabe looming over the shrine during Boss Ultimate.
func boss_ultimate_astrolabe(duration := 2.15) -> Node3D:
	var rig := Node3D.new()
	rig.name = "AuroraAstrolabe"
	add_child(rig)
	var center := Vector3(-0.35, 4.95, -1.05)
	rig.global_position = center
	# Tilt majestically toward the elevated HD-2D camera so all 3 concentric rings read crisply in 3D.
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-48.0)) * Basis(Vector3.UP, deg_to_rad(-6.0))
	var ring_outer := _astrolabe_plane(rig, center, Vector2.ONE * 11.4, 0, JADE, GOLD, tilt)
	var ring_mid := _astrolabe_plane(rig, center + tilt.z * 0.42, Vector2.ONE * 8.4, 1, Color("48e4ff"), VIOLET, tilt)
	var ring_core := _astrolabe_plane(rig, center + tilt.z * 0.80, Vector2.ONE * 4.8, 2, JADE, GOLD, tilt)
	var lamp := _light(rig, center - Vector3.UP * 1.1, Color("56f4dc"), 4.6, 16.0)
	_spray(rig, center, JADE, 32, 1.05, true, Spell.STAR)

	rig.scale = Vector3.ONE * 0.14
	var life := rig.create_tween().set_parallel()
	life.tween_property(rig, "scale", Vector3.ONE, 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	life.tween_method(func(a: float):
		ring_outer.set_shader_parameter(&"alpha_scale", a)
		ring_mid.set_shader_parameter(&"alpha_scale", a)
		ring_core.set_shader_parameter(&"alpha_scale", a), 0.0, 0.92, 0.32)
	life.tween_method(func(t: float):
		ring_outer.set_shader_parameter(&"spin", t * 1.35)
		ring_mid.set_shader_parameter(&"spin", -t * 2.15)
		ring_core.set_shader_parameter(&"spin", t * 3.4), 0.0, duration, duration)
	var fade_start := maxf(0.45, duration - 0.42)
	life.tween_method(func(a: float):
		ring_outer.set_shader_parameter(&"alpha_scale", a)
		ring_mid.set_shader_parameter(&"alpha_scale", a)
		ring_core.set_shader_parameter(&"alpha_scale", a), 0.92, 0.0, 0.40).set_delay(fade_start)
	life.tween_property(lamp, "light_energy", 0.0, 0.42).set_delay(fade_start)
	life.tween_property(rig, "scale", Vector3.ONE * 1.14, 0.40).set_delay(fade_start)
	life.chain().tween_callback(rig.queue_free)
	return rig


## Sweeping multi-layered wide aurora torrent pouring from the Stag God's antlers across all 4 heroes.
func boss_aurora_torrent(boss_pos: Vector3, hero_positions: Array[Vector3], duration := 1.08) -> void:
	var torrent := Node3D.new()
	torrent.name = "AuroraBeam"
	add_child(torrent)
	var origin := boss_pos + Vector3(1.55, 1.78, 0.0)
	torrent.global_position = origin
	var cam := get_viewport().get_camera_3d()
	var facing := cam.global_basis if cam else Basis.IDENTITY
	var targets := hero_positions if not hero_positions.is_empty() else [Vector3(2.9, 1.0, 0.0)]
	var mid := Vector3.ZERO
	for pos in targets:
		mid += pos
	mid /= float(targets.size())
	var endpoints := [
		targets[0],
		mid + Vector3(0.45, 0.15, 0.0),
		targets[targets.size() - 1],
	]
	var tints := [Color("28e8a4"), Color("3cd8ff"), Color("9d56ff")]
	var widths := [1.65, 1.32, 1.20]
	var life := torrent.create_tween().set_parallel()
	for i in 3:
		var end_pt: Vector3 = endpoints[i]
		var axis := facing.inverse() * (end_pt - origin)
		var angle := atan2(axis.y, axis.x)
		var at := (origin + end_pt) * 0.5
		var size := Vector2(Vector2(axis.x, axis.y).length() + 1.1, widths[i])
		var beam := _plane(torrent, STRIKE, at, size, tints[i], facing.rotated(facing.z, angle))
		beam.set_shader_parameter(&"spell", Spell.AURORA)
		beam.set_shader_parameter(&"grid", (size * 42.0).round())
		beam.set_shader_parameter(&"phase", float(i) * 1.4)
		life.tween_method(_animate.bind(beam), 0.0, 1.0, duration)
	var antler_lamp := _light(torrent, origin - Vector3.UP * 0.4, JADE, 4.8, 10.0)
	life.tween_property(antler_lamp, "light_energy", 0.0, duration)
	_spray(torrent, origin, JADE, 26, 0.72, false, Spell.STAR)
	_spray(torrent, mid, Color("48e2ff"), 22, 0.78, false, Spell.SPARK)
	life.tween_interval(duration + 0.15)
	life.chain().tween_callback(torrent.queue_free)


## Sky-to-ground vertical aurora thunderbolt striking an individual hero during Boss Ultimate.
func aurora_thunderbolt(target_pos: Vector3, hit_index: int) -> void:
	var bolt := Node3D.new()
	bolt.name = "AuroraThunder_%d" % hit_index
	add_child(bolt)
	bolt.global_position = target_pos
	var cam := get_viewport().get_camera_3d()
	var facing := cam.global_basis if cam else Basis.IDENTITY
	var foot := Vector3(target_pos.x, 0.06, target_pos.z)
	var tint := Color("2ef2b8") if hit_index % 2 == 0 else Color("54d8ff")
	var size := Vector2(1.95, 10.8)
	var at := foot + facing.y * 4.25
	var strike := _plane(bolt, STRIKE, at, size, tint, facing)
	strike.set_shader_parameter(&"spell", Spell.THUNDER)
	strike.set_shader_parameter(&"grid", (size * 40.0).round())
	strike.set_shader_parameter(&"phase", float(hit_index) + target_pos.x * 0.7)
	var seal := _plane(bolt, SEAL, foot, Vector2.ONE * (3.1 if hit_index == 2 else 2.55), GOLD if hit_index == 2 else tint)
	var lamp := _light(bolt, foot, tint, 10.5 if hit_index == 2 else 7.2, 13.5)
	var dur := 0.34 if hit_index < 2 else 0.44
	var life := bolt.create_tween().set_parallel()
	life.tween_method(_animate.bind(strike), 0.0, 1.0, dur)
	life.tween_method(_animate.bind(seal), 0.0, 1.0, dur + 0.1)
	life.tween_property(lamp, "light_energy", 0.0, dur)
	_spray(bolt, target_pos, tint, 18 if hit_index == 2 else 12, 0.52, false, Spell.SPARK)
	life.tween_interval(0.62)
	life.chain().tween_callback(bolt.queue_free)


func impact(source: Vector3, target: Vector3, effect: String, heavy: bool, hit_index: int) -> void:
	var burst := Node3D.new()
	burst.name = effect.to_pascal_case()
	add_child(burst)
	burst.global_position = target
	var cam := get_viewport().get_camera_3d()
	var facing := cam.global_basis if cam else Basis.IDENTITY
	var foot := Vector3(target.x, 0.055, target.z)
	var tint := Color("79efff")
	var spell := Spell.SLASH
	var at := target
	var size := Vector2(4.4, 2.65)
	var angle := 0.74 if hit_index % 2 == 0 else -0.74
	var ring := false
	var support := false
	var duration := 0.29
	match effect:
		"slash_multi", "slash_wide", "slash":
			tint = Color("b9e6ff") if effect == "slash_wide" else (Color("ffba56") if hit_index % 2 == 0 else Color("5ceeff"))
			if target.y > 2.2:
				at = Vector3(lerpf(target.x, source.x, 0.38), 1.85, target.z + 0.12)
		"lightning_bolt", "ultimate_spark_slash", "spark":
			spell = Spell.SPARK
			angle = (0.78 if hit_index % 2 == 0 else -0.78) + 0.14 * hit_index
			size = Vector2(5.2, 3.7)
			if target.y > 2.2:
				at = Vector3(lerpf(target.x, source.x, 0.34), 1.95, target.z + 0.12)
		"star_beam", "ultimate_star_nova", "star":
			tint = Color("c79aff")
			spell = Spell.STAR
			angle = 0.0
			size = Vector2(4.25, 10.0)
			at += facing.y * 2.6
			ring = true
		"tide_wave", "tide", "ultimate_tide_revive":
			tint = TIDE
			spell = Spell.TIDE_WAVE
			angle = 0.0
			size = Vector2(4.8, 3.3)
			duration = 0.45
			support = effect == "ultimate_tide_revive"
			if support:
				at = target.lerp(foot, 0.43)
				size = Vector2(2.45, 1.55)
				ring = true
		"flame", "flame_burst", "ultimate_flame_seal":
			tint = Color("ff6630")
			spell = Spell.FIRE
			angle = 0.0
			ring = true
			size = Vector2(4.0, 4.3)
			at = foot.lerp(target, 0.6) + Vector3.UP * 0.55
			duration = 0.39
		"heal_ring", "heal", "potion", "buff", "buff_aura":
			support = true
			ring = true
			var heal := not effect.begins_with("buff")
			tint = JADE if heal else Color("ffbb47")
			spell = Spell.HEAL if heal else Spell.BUFF
			angle = 0.0
			at += facing.x * 0.61 - facing.y * 0.17
			size = Vector2.ONE * 1.56
			duration = 0.49
		"claw_slash":
			tint = Color("ff4539")
			spell = Spell.CLAW
			size = Vector2(3.15, 2.35)
			angle = -0.82 if hit_index % 2 == 0 else 0.72
		"rock_smash", "rock_quake":
			tint = Color("ff9038")
			spell = Spell.ROCK
			ring = true
			size = Vector2.ONE * 2.48
		"spore_hit", "spore_wave", "sanctuary_wave":
			tint = JADE if effect == "sanctuary_wave" else Color("8df953")
			spell = Spell.SPORE
			size = Vector2.ONE * (2.65 if effect == "sanctuary_wave" else 2.15)
			ring = effect == "sanctuary_wave"
		"aurora_counter":
			tint = Color("2ef2b8")
			spell = Spell.COUNTER_BLADE
			size = Vector2(3.45, 2.55)
			angle = -0.68
			ring = true
			duration = 0.34
		"aurora_beam":
			var origin := source + Vector3(1.52, 1.6, 0.0)
			var axis := facing.inverse() * (target - origin)
			tint = JADE
			spell = Spell.AURORA
			angle = atan2(axis.y, axis.x)
			at = (origin + target) * 0.5
			size = Vector2(Vector2(axis.x, axis.y).length(), 1.85)
			duration = 0.54

	if heavy and spell != Spell.AURORA:
		size *= 1.23
		duration += 0.055
	var strike := _plane(burst, STRIKE, at, size, tint, facing.rotated(facing.z, angle))
	strike.set_shader_parameter(&"spell", spell)
	strike.set_shader_parameter(&"grid", (size * 40.0).round())
	strike.set_shader_parameter(&"phase", float(hit_index))
	if spell in [Spell.HEAL, Spell.BUFF]:
		strike.render_priority = 1
	var life := burst.create_tween().set_parallel()
	life.tween_method(_animate.bind(strike), 0.0, 1.0, duration)
	if ring:
		var width := 2.45 if support or spell in [Spell.ROCK, Spell.COUNTER_BLADE] else 4.8
		if heavy:
			width *= 1.3
		var seal := _plane(burst, SEAL, foot, Vector2.ONE * width, GOLD if spell == Spell.COUNTER_BLADE else tint)
		life.tween_method(_animate.bind(seal), 0.0, 1.0, duration + 0.1)

	var on_party := support or spell >= Spell.CLAW
	var is_skill_heavy := heavy or effect in ["slash_multi", "slash_wide", "lightning_bolt",
			"star_beam", "tide_wave", "flame_burst", "aurora_beam", "aurora_counter"]
	var flash_energy := 12.5 if heavy else (7.8 if is_skill_heavy and not on_party else (3.6 if on_party else 5.8))
	var flash_radius := 15.0 if heavy else (10.5 if is_skill_heavy and not on_party else (5.4 if on_party else 7.5))
	var lamp := _light(burst, foot, tint, flash_energy, flash_radius)
	life.tween_property(lamp, "light_energy", 0.0, duration + 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var count := 13 if on_party else 22
	_spray(burst, foot if support else target, tint, count * 2 if heavy else count, 0.52, false, spell)
	life.tween_interval(0.68)
	life.chain().tween_callback(burst.queue_free)


func _astrolabe_plane(parent: Node3D, at: Vector3, size: Vector2, layer_type: int,
		tint_a: Color, tint_b: Color, facing: Basis) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ASTROLABE
	material.set_shader_parameter(&"layer_type", layer_type)
	material.set_shader_parameter(&"tint_a", tint_a)
	material.set_shader_parameter(&"tint_b", tint_b)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var plane := MeshInstance3D.new()
	plane.mesh = quad
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plane)
	plane.global_transform = Transform3D(facing, at)
	return material


func _animate(progress: float, material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"progress", progress)


func _light(parent: Node3D, foot: Vector3, tint: Color, energy: float, radius := 3.6) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.omni_range = radius
	parent.add_child(lamp)
	lamp.global_position = foot + Vector3.UP * 0.95
	return lamp


func _plane(parent: Node3D, shader: Shader, at: Vector3, size: Vector2, tint: Color,
		facing := Basis.IDENTITY) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"tint", tint)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	if shader == SEAL:
		quad.orientation = PlaneMesh.FACE_Y
	var plane := MeshInstance3D.new()
	plane.mesh = quad
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plane)
	plane.global_transform = Transform3D(facing, at)
	return material


func _spray(parent: Node3D, at: Vector3, tint: Color, count: int, seconds: float,
		loop: bool, spell := -1) -> void:
	var rising := loop or spell in [Spell.TIDE_WAVE, Spell.FIRE, Spell.HEAL, Spell.BUFF]
	var stones := spell == Spell.ROCK
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3.UP
	motion.spread = 14.0 if loop else (40.0 if rising else 180.0)
	motion.gravity = Vector3.DOWN * (0.0 if rising else 12.0)
	motion.initial_velocity_min = 1.2 if rising else 2.8
	motion.initial_velocity_max = 2.8 if loop else (5.7 if rising else 7.9)
	motion.scale_min = 0.45
	motion.scale_max = 1.0
	if rising:
		motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		motion.emission_ring_axis = Vector3.UP
		motion.emission_ring_radius = 0.85
		motion.emission_ring_inner_radius = 0.54
		motion.emission_ring_height = 0.05
	var spark := ShaderMaterial.new()
	spark.shader = MOTE
	spark.set_shader_parameter(&"tint", tint)
	spark.set_shader_parameter(&"spell", spell)
	var mesh := QuadMesh.new()
	mesh.material = spark
	mesh.size = Vector2(0.09, 0.39) if loop else Vector2.ONE * (0.31 if stones else 0.23)
	var motes := GPUParticles3D.new()
	motes.name = "Motes"
	motes.amount = count
	motes.process_material = motion
	motes.draw_pass_1 = mesh
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.lifetime = seconds
	motes.one_shot = not loop
	motes.explosiveness = 0.0 if loop else 1.0
	motes.preprocess = seconds if loop else 0.0
	motes.visibility_aabb = AABB(Vector3.ONE * -5, Vector3.ONE * 10)
	parent.add_child(motes)
	motes.global_position = at
	motes.emitting = true
