extends "res://scripts/scenes/battle_stage.gd"
## The snow chapter shares the battle input and presentation, not the stag's
## bestiary or shrine art. snow_wild is the same arena's south approach.

const RimeArt := preload("res://scripts/core/rime_wolf_texture.gd")
const SnowRules := preload("res://scripts/battle/snow_battle_rules.gd")
const BellFX := preload("res://scripts/battle/snow_bell_fx.gd")
const BELL_AUDIO := preload("res://assets/snow/bellboss/sfx_frozen_bell.wav")
const Arena := preload("res://scripts/scenes/snow_boss_arena.gd")
const FROSTMANE := preload("res://data/snow/frostmane_boss.json")
const TrailEncounters := preload("res://scripts/exploration/snow_trail_encounters.gd")
const SNOW_BOSS_FOOT := Vector3(-3.45, 0, 1.05)

var arena: Node3D
var bell_fx: Node3D
var _bell_art: Dictionary[StringName, Texture2D] = {}
var _bell_grounding: Dictionary[StringName, float] = {}
var _bell_pose: StringName
var _pose_hold := 0.0
var _pose_elapsed := 0.0
var _break_fx_started := false
var _bell_voice: AudioStreamPlayer


func _ready() -> void:
	vignette()
	_afterimages = Node3D.new()
	_afterimages.name = "Afterimages"
	add_child(_afterimages)
	_build_active_halo()
	var boss_run := GameManager.current_location == &"snow_boss"
	arena = Arena.new()
	# Scene hook expected by the common Director's brief boss entrance.
	arena.name = "Shrine"
	add_child(arena)
	arena.install(boss_run, SNOW_BOSS_FOOT)
	var opponents: Array = [FROSTMANE.data]
	if boss_run:
		%EncounterLabel.text = "风雪盆地 · 背钟雪兽"
		bell_fx = BellFX.new()
		bell_fx.name = "FrostmaneBattleFX"
		add_child(bell_fx)
		_bell_voice = AudioStreamPlayer.new()
		_bell_voice.name = "FrostedBronze"
		_bell_voice.stream = BELL_AUDIO
		_bell_voice.max_polyphony = 2
		add_child(_bell_voice)
	else:
		var file := TrailEncounters.file_for(GameManager.encounter_index)
		if file == null or not file.data is Dictionary or file.data.get("monsters", []).is_empty():
			push_error("Missing snow trail encounter")
			GameManager.return_to_exploration.call_deferred()
			return
		opponents = file.data.monsters
		%EncounterLabel.text = file.data.get("label", "遭遇 · 雪松林")
	battle = SnowRules.new(GameManager.party, opponents)
	# Carry existing NPC utility into the new chapter, but never apply the
	# forest stag's learned weaknesses to an unrelated creature.
	opening_blessings = battle.apply_blessings(GameManager.blessing_start_bp,
			GameManager.blessing_sharpened, false)
	GameManager.blessing_start_bp = false
	GameManager.blessing_sharpened = false
	for i in battle.heroes.size():
		var hero := battle.heroes[i]
		var actor := AnimatedSprite3D.new()
		actor.name = hero.data.id
		actor.sprite_frames = load(hero.data.battle_frames)
		actor.play(&"idle")
		_register(hero, actor, HERO_FEET[i], load(hero.data.battle_sheet), 96, 0.022, 1.25)
	for i in battle.enemies.size():
		var unit := battle.enemies[i]
		var actor := Sprite3D.new()
		actor.name = unit.data.id
		actor.texture = RimeArt.from_path(unit.icon())
		var offset := float(i) - (battle.enemies.size() - 1.0) * 0.5
		var foot := SNOW_BOSS_FOOT if boss_run else Vector3(-3.7 + offset * 3.15, 0, 0.48 + offset * 1.80)
		var ppu: float = unit.data.pixel_size
		_register(unit, actor, foot, actor.texture, actor.texture.get_height(), ppu,
				actor.texture.get_width() * ppu * (0.62 if boss_run else 0.72))
		if boss_run:
			for pose in unit.data.textures:
				var sprite := load(unit.data.textures[pose]) as Texture2D
				_bell_art[StringName(pose)] = sprite
				var bottom_pad := sprite.get_height() - sprite.get_image().get_used_rect().end.y
				_bell_grounding[StringName(pose)] = -float(bottom_pad - 2)
			show_bell_pose(unit, &"idle")
	$EncounterHUD.setup(battle, feet, actors)
	get_viewport().size_changed.connect(_frame_party)
	_frame_party()
	if process_mode != Node.PROCESS_MODE_DISABLED:
		$Director.start(battle)


func _process(delta: float) -> void:
	if battle == null:
		return
	super._process(delta)
	if not battle.enemies.is_empty() and battle.enemies[0].boss:
		var beast := battle.enemies[0]
		arena.set_charging(beast.hp > 0 and beast.charging and not beast.broken())
		if not beast.broken():
			_break_fx_started = false
		_pose_elapsed += delta
		var actor: Sprite3D = actors[beast]
		if _bell_pose == &"release":
			var snap := 1.0 - smoothstep(0.13, 0.73, _pose_elapsed)
			actor.position.y += sin(_pose_elapsed * 18.0) * 0.14 * snap
			actor.rotation_degrees.z = sin(_pose_elapsed * 16.0) * 3.0 * snap
		elif _bell_pose == &"reform":
			var settle := 1.0 - smoothstep(0.12, 0.65, _pose_elapsed)
			actor.position.y += absf(sin(_pose_elapsed * 19.0)) * 0.075 * settle
			actor.rotation_degrees.z = -3.2 * settle
		else:
			actor.rotation_degrees.z = 0.0
		if _pose_hold > 0.0:
			_pose_hold = maxf(0.0, _pose_hold - delta)
			if _pose_hold <= 0.0:
				stance(beast)



func stance(unit: Unit) -> void:
	if not unit.boss:
		super.stance(unit)
		return
	if unit.hp <= 0:
		show_bell_pose(unit, &"defeat")
	elif unit.broken():
		show_bell_pose(unit, &"broken")
	elif unit.charging:
		show_bell_pose(unit, &"charge")
	elif _pose_hold <= 0.0:
		show_bell_pose(unit, &"idle")


func show_bell_pose(unit: Unit, pose: StringName, hold := 0.0) -> void:
	if pose == _bell_pose:
		_pose_hold = maxf(_pose_hold, hold)
		return
	var sprite: Sprite3D = actors[unit]
	_bell_pose = pose
	_pose_hold = hold
	_pose_elapsed = 0.0
	var tex: Texture2D = _bell_art.get(pose, _bell_art.get(&"idle"))
	if tex == null:
		return
	sprite.texture = tex
	sprite.offset.y = _bell_grounding.get(pose, 0.0)
	sprite.material_override.set_shader_parameter(&"base_texture", tex)


func flash_hit(unit: Unit) -> void:
	if not unit.boss:
		super.flash_hit(unit)
		return
	var sprite: Sprite3D = actors[unit]
	if unit.hp <= 0:
		_pose_hold = 0.0
		stance(unit)
		sound_bell(-13.0, 0.59)
		bell_fx.splinters(feet[unit], 8, 0.48)
		var fall := sprite.create_tween().set_parallel()
		fall.tween_property(sprite, "modulate:a", 0.0, 0.44).set_delay(0.42)
		fall.tween_property(_shadows[unit], "scale", Vector3.ZERO, 0.44).set_delay(0.42)
		return
	if unit.broken():
		if not _break_fx_started:
			_break_fx_started = true
			sound_bell(-12.0, 1.58)
			bell_fx.splinters(feet[unit], 10, 1.4)
	elif not unit.charging:
		show_bell_pose(unit, &"hit", 0.22)
	super.flash_hit(unit)


func sound_bell(volume_db: float, pitch: float) -> void:
	_bell_voice.volume_db = volume_db
	_bell_voice.pitch_scale = pitch
	_bell_voice.play()
