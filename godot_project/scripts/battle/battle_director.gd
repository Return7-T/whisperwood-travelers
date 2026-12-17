extends Node
## One coroutine owns the action queue. All timing belongs to this scene, so
## leaving via a recording hotkey also releases any outstanding hit stop.

const Rules := preload("res://scripts/battle/battle_rules.gd")
const Unit := Rules.Unit
const Command := Rules.Command
const HIT_STOP := 0.05
const CUTIN_DURATION := 1.3
const VOICE_CHANCE := 0.45
const VOICE_COOLDOWN_MS := 2600

var battle: Rules
var frozen := false
var _last_boost_level := 0
var _last_voice_ms := -10000
var _voice_rng := RandomNumberGenerator.new()

@onready var stage := get_parent()
@onready var hud := $"../EncounterHUD"
@onready var cine := $"../Cinematics"
@onready var effects := $"../Effects"
@onready var rig: HD2DCameraRig = $"../CameraRig"


func start(rules: Rules) -> void:
	battle = rules
	_voice_rng.randomize()
	hud.boost_changed.connect(_boost)
	if GameManager.transitioning:
		await GameManager.travel_finished
	if battle.enemies[0].boss:
		stage.get_node("Shrine").intro()
		cine.intro(battle.enemies[0].data)
		AudioManager.play_sfx(&"sfx_boss_roar")
		rig.focus_zoom(32.0, 0)
		rig.focus_zoom(30.0, 2.2)
		await _wait(2.2)
	if not stage.opening_blessings.is_empty():
		hud.refresh()
		hud.announce("✦  " + "   ·   ".join(stage.opening_blessings) + "  ✦")
		var intel_active := GameManager.boss_intel_revealed and battle.enemies.any(func(e: Unit): return e.boss)
		AudioManager.play_sfx(&"sfx_weakness_reveal" if intel_active else &"sfx_heal_chime", -3.0, 1.05)
		if intel_active:
			for enemy in battle.enemies:
				if enemy.boss:
					for elem in enemy.revealed_weaknesses:
						hud.animate_weakness_reveal(enemy, elem)
		await _wait(1.05)
		hud.announce("")
	while not GameManager.transitioning:
		if await _check_outcome():
			return
		var unit := battle.next_turn()
		for enemy in battle.enemies:
			stage.stance(enemy)
			if enemy.boss and not enemy.counter_stance:
				effects.counter_stance_aura(Vector3.ZERO, false)
			if enemy.boss and enemy.hp > 0 and enemy.just_recovered_from_break:
				enemy.just_recovered_from_break = false
				await _boss_break_recovery(enemy)
				if GameManager.transitioning or await _check_outcome():
					return
		if unit.hp <= 0:
			continue
		if unit.hero:
			stage.stance(unit)
			stage.step_forward_active(unit)
			_last_boost_level = 0
			_maybe_play_hero_voice(unit, "turn")
			hud.begin()
			await hud.confirmed
			await _player_turn()
		else:
			hud.refresh()
			await _enemy_turn()
		if GameManager.transitioning:
			return
		battle.finish_turn()
		hud.announce("")


func _maybe_play_hero_voice(hero: Unit, cue: String, force := false) -> bool:
	if hero == null or not hero.hero:
		return false
	var vid := StringName("vo_%s_%s" % [hero.data.id, cue])
	if not AudioManager.VOICES.has(vid):
		return false
	var now := Time.get_ticks_msec()
	if force:
		_last_voice_ms = now
		AudioManager.play_voice(vid, 2.2)
		return true
	if now - _last_voice_ms < VOICE_COOLDOWN_MS or AudioManager.is_voice_playing():
		return false
	if _voice_rng.randf() < VOICE_CHANCE:
		_last_voice_ms = now
		AudioManager.play_voice(vid, 1.2)
		return true
	return false


func _check_outcome() -> bool:
	var won := battle.enemies.all(func(u: Unit): return u.hp <= 0)
	if won or battle.heroes.all(func(u: Unit): return u.hp <= 0):
		await _finish(won)
		return true
	return false


func _boost(level: int) -> void:
	var actor: AnimatedSprite3D = stage.actors[battle.active]
	actor.play(&"boost" if level > 0 else &"idle")
	effects.boost(stage.active_foot(battle.active), level)
	if level >= 2 and level > _last_boost_level:
		_maybe_play_hero_voice(battle.active, "boost")
	_last_boost_level = level


func _player_turn() -> void:
	var unit := battle.active
	var skill: Dictionary
	var command: int = hud.selection
	var burst := false
	var used_bread: bool = hud.used_honey_bread
	var chosen: Dictionary = Rules.HONEY_BREAD if used_bread else unit.commands()[command]
	var targets := battle.targets(chosen)
	if chosen.target in ["single_ally", "single_enemy", Rules.REVIVE_TARGET]:
		if not targets.has(hud.target):
			return
		targets.assign([hud.target])
	if used_bread:
		hud.used_honey_bread = false
		GameManager.honey_bread = maxi(0, GameManager.honey_bread - 1)
		skill = Rules.HONEY_BREAD.duplicate()
		unit.burst = mini(100, unit.burst + 20)
	else:
		skill = battle.commit(command, hud.boost)
		if command == Command.POTION:
			GameManager.healing_items -= 1
		burst = command == Command.BURST
	hud.refresh()
	if burst:
		AudioManager.play_sfx(&"sfx_cutin_flash")
		_maybe_play_hero_voice(unit, "ultimate", true)
		cine.cutin(unit.data)
		await _freeze(CUTIN_DURATION)
		if GameManager.transitioning:
			return
		stage.focus_battle_camera(stage.active_foot(unit) + Vector3(0.0, 1.35, 0.0),
				24.4, 0.24, -11.5, 4.0, 1.30, 0.148, 3.0, 3.2)
	elif not used_bread and command in [Command.SKILL_A, Command.SKILL_B]:
		_maybe_play_hero_voice(unit, "skill")
	effects.boost(Vector3.ZERO, 0)
	hud.announce(skill.name)
	if not used_bread and command == Command.GUARD:
		stage.stance(unit)
		AudioManager.play_sfx(&"sfx_shield_crack", -6, 0.8)
		await _wait(0.34)
		if GameManager.transitioning:
			return
		stage.recover(unit, false)
		await _wait(0.24)
		return
	var melee := Rules.is_melee_skill(unit, skill)
	var primary: Unit = targets[0] if targets.size() == 1 else null
	stage.windup(unit, melee, primary, targets)
	await _wait(0.18 if melee else 0.21)
	if GameManager.transitioning:
		return
	var recovered := false
	if skill.target in ["all_allies", "single_ally", Rules.REVIVE_TARGET]:
		await _support(skill, targets, burst)
	else:
		recovered = await _attack(skill, targets, burst, melee)
	if GameManager.transitioning:
		return
	if not recovered:
		stage.recover(unit)
		await _wait(0.26)


func _enemy_turn() -> void:
	var unit := battle.active
	if unit.broken():
		var slot_tag := (" Ⅰ" if battle.active_slot() == 0 else " Ⅱ") if unit.boss else ""
		hud.announce(unit.data.name + slot_tag + "   ·   破防，跳过行动")
		await _wait(0.38)
		return
	if unit.boss and not unit.counter_stance:
		effects.counter_stance_aura(Vector3.ZERO, false)
	var skill := battle.enemy_move()
	if unit.charging:
		stage.stance(unit)
		AudioManager.play_sfx(&"sfx_boss_roar")
		rig.camera_shake(0.15, 0.56)
		hud.refresh()
		hud.announce(unit.data.name + "   ·   蓄力「" + skill.name + "」")
		await _wait(1.02)
		return
	if skill.get("is_counter_stance", false):
		hud.refresh()
		hud.announce(unit.data.name + "   ·   " + skill.name)
		cine.dark_pulse(skill.name, Color("ffd86b"), "非弱点攻击将触发极光角刃反击")
		AudioManager.play_sfx(&"sfx_magic_cast", 1.0, 0.82)
		AudioManager.play_sfx(&"sfx_shield_crack", -2.0, 0.72)
		effects.counter_stance_aura(stage.feet[unit], true)
		rig.camera_shake(0.12, 0.30)
		await _wait(0.92)
		return
	if unit.boss and skill.get("is_charge", false):
		hud.refresh()
		hud.announce("")
		var ult_targets := battle.enemy_targets(skill)
		await _boss_ultimate_spectacle(unit, skill, ult_targets)
		return
	hud.refresh()
	hud.announce(unit.data.name + "   ·   " + skill.name)
	var targets := battle.enemy_targets(skill)
	var melee := Rules.is_melee_skill(unit, skill)
	var primary: Unit = targets[0] if targets.size() == 1 else null
	stage.windup(unit, melee, primary, targets)
	await _wait(0.22 if melee else 0.34)
	if GameManager.transitioning:
		return
	await _attack(skill, targets, false, melee)
	if GameManager.transitioning:
		return
	stage.recover(unit)
	await _wait(0.28)


func _support(skill: Dictionary, targets: Array[Unit], burst: bool) -> void:
	if not targets.is_empty():
		var centroid := Vector3.ZERO
		for t in targets:
			centroid += stage.actors[t].global_position
		centroid /= float(targets.size())
		stage.focus_battle_camera(centroid, 25.2, 0.24, -10.5, 3.4, 1.45, 0.142, 3.0, 3.4)
	AudioManager.play_sfx(&"sfx_heal_chime" if skill.element != "buff" else &"sfx_magic_cast")
	for target in targets:
		var was_downed := target.hp <= 0
		var amount := battle.support(target, skill)
		if target != battle.active:
			stage.stance(target)
		var point: Vector3 = stage.actors[target].global_position
		effects.impact(stage.actors[battle.active].global_position, point, skill.get("vfx", "heal"), burst, 0)
		if skill.element != "buff":
			var screen := rig.camera.unproject_position(point)
			cine.number(screen, amount, false, true, 0)
			if was_downed and target.hp > 0:
				cine.status_tag(screen, "复苏", Color("8fdbff"))
	var insight := {}
	if skill.get("id") == "codex_insight":
		insight = battle.analyze_enemy_weakness()
	hud.refresh()
	if not insight.is_empty():
		AudioManager.play_sfx(&"sfx_weakness_reveal", -1.5)
		hud.animate_weakness_reveal(insight.unit, insight.element)
		var e_pos: Vector3 = stage.actors[insight.unit].global_position
		cine.status_tag(rig.camera.unproject_position(e_pos), "弱点洞察!", Color("ffe175"))
	await _wait(0.72)


## Returns true if the attacker already recovered during a Phase Gate transition.
func _attack(skill: Dictionary, targets: Array[Unit], heavy: bool, melee := false) -> bool:
	var effect: String = skill.get("vfx", skill.get("element", "slash"))
	var counter_boss: Unit = null
	var phase_boss: Unit = null
	var live_targets := targets.filter(func(u: Unit): return u.hp > 0)
	if not melee and not live_targets.is_empty():
		var aim_center := Vector3.ZERO
		for t in live_targets:
			aim_center += stage.actors[t].global_position
		aim_center /= float(live_targets.size())
		if battle.active.hero:
			stage.focus_battle_camera(aim_center, 24.4 if heavy else 25.0, 0.22,
					12.8 if heavy else 11.5, 3.8, 1.32, 0.148, 2.3, 4.2)
		else:
			stage.focus_battle_camera(aim_center, 25.2, 0.22, -11.2, 3.4, 1.42, 0.142, 3.0, 3.4)
	for index in int(skill.get("hits", 1)):
		if GameManager.transitioning or targets.all(func(u: Unit): return u.hp <= 0):
			break
		stage.step_strike(battle.active, index, melee)
		var source: Vector3 = stage.actors[battle.active].global_position
		var broke := false
		var cracked := false
		var break_point := Vector3.ZERO
		var break_enemy := true
		var revealed_events: Array[Dictionary] = []
		for target in targets:
			if target.hp <= 0:
				continue
			var hit := battle.hit(target, skill, index)
			var point: Vector3 = stage.actors[target].global_position
			var screen := rig.camera.unproject_position(point)
			if hit.weakness_revealed:
				revealed_events.append({"unit": target, "element": hit.revealed_element})
			if hit.broken:
				broke = true
				break_point = point
				break_enemy = not target.hero
				stage.stance(target)
				cine.show_break(screen)
				effects.break_shatter(point, target.boss)
				cine.screen_flash(0.32, Color("d2f4ff"), 0.22)
				if target.boss:
					effects.counter_stance_aura(Vector3.ZERO, false)
			cracked = cracked or hit.cracked > 0
			if hit.phase_changed and target.boss:
				phase_boss = target
			if hit.counter and target.boss:
				counter_boss = target
			stage.flash_hit(target)
			cine.number(screen, hit.amount, hit.weak, false, index)
			effects.impact(source, point, effect, heavy, index)
		if broke:
			stage.focus_battle_camera(break_point, 23.2, 0.20,
					14.5 if break_enemy else -13.5, 4.6, 1.20, 0.155, 2.2, 3.6)
		hud.refresh()
		if not revealed_events.is_empty():
			AudioManager.play_sfx(&"sfx_weakness_reveal", -1.5)
			for rev in revealed_events:
				hud.animate_weakness_reveal(rev.unit, rev.element)
		_impact_sound(effect, index, broke, cracked)
		rig.camera_shake(0.19 if broke or heavy else 0.084, 0.28 if broke else 0.19)
		await _freeze(HIT_STOP)
		if GameManager.transitioning:
			return false
		if phase_boss != null:
			# Halt remaining hits immediately at the 55% Phase Gate and play awakening.
			stage.recover(battle.active, false)
			await _wait(0.24)
			if GameManager.transitioning:
				return true
			await _boss_phase_two_awakening(phase_boss)
			return true
		await _wait(0.43 if broke else 0.17)
	for target in targets:
		if target.hero:
			stage.stance(target)
	if counter_boss != null and counter_boss.hp > 0 and not counter_boss.broken() \
			and battle.active.hero and battle.active.hp > 0 and not GameManager.transitioning:
		await _boss_counterattack(counter_boss, battle.active)
	await _wait(0.22)
	return false


func _boss_phase_two_awakening(boss: Unit) -> void:
	effects.counter_stance_aura(Vector3.ZERO, false)
	hud.refresh()
	var actor: Sprite3D = stage.actors[boss]
	actor.texture = load(boss.data.texture_charge)
	actor.material_override.set_shader_parameter(&"base_texture", actor.texture)
	AudioManager.play_sfx(&"sfx_boss_roar", 2.0, 0.88)
	rig.camera_shake(0.26, 0.72)
	if stage.has_node("Shrine"):
		stage.get_node("Shrine").enter_phase_two()
	cine.phase_two(boss.data.phases[1].name)
	stage.focus_battle_camera(stage.feet[boss] + Vector3(0.4, 2.1, -0.3),
			25.0, 0.35, 13.5, 4.2, 1.45, 0.148, 2.3, 4.4)
	await _wait(0.82)
	if GameManager.transitioning:
		return

	# Free Phase Gate bonus strike: 「极光鹿鸣 · 圣域威压」 (AoE shockwave + 2-turn Vulnerable).
	hud.announce(boss.data.name + "   ·   " + Rules.PHASE_PRESSURE.name)
	cine.dark_pulse(Rules.PHASE_PRESSURE.name, Color("72ffea"), "护盾重铸 12  ·  全体易伤 2 回合")
	effects.sanctuary_shockwave(stage.feet[boss], Color("42ffd0"), Color("b46bff"))
	AudioManager.play_sfx(&"sfx_dragon_breath", 1.0, 1.05)
	cine.screen_flash(0.32, Color("c8fff6"), 0.28)
	rig.camera_shake(0.24, 0.42)
	var source: Vector3 = actor.global_position
	for hero in battle.heroes:
		if hero.hp <= 0:
			continue
		var res := battle.boss_reaction_hit(boss, hero, Rules.PHASE_PRESSURE)
		var point: Vector3 = stage.actors[hero].global_position
		var screen := rig.camera.unproject_position(point)
		stage.flash_hit(hero)
		cine.number(screen, res.amount, false, false, 0)
		cine.status_tag(screen, "易伤 +2", Color("ff8c66"))
		effects.impact(source, point, "sanctuary_wave", true, 0)
	hud.refresh()
	await _freeze(HIT_STOP)
	if GameManager.transitioning:
		return
	await _wait(0.58)
	stage.stance(boss)
	for hero in battle.heroes:
		stage.stance(hero)
	stage.reset_battle_camera(0.32)


func _boss_break_recovery(boss: Unit) -> void:
	hud.refresh()
	hud.announce(boss.data.name + "   ·   " + Rules.BREAK_RECOIL.name)
	cine.dark_pulse(Rules.BREAK_RECOIL.name, Color("66ffe3"), "破盾起身反击  ·  全队 -1 BP")
	AudioManager.play_sfx(&"sfx_boss_roar", 1.0, 0.98)
	AudioManager.play_sfx(&"sfx_dragon_breath", -3.0, 1.25)
	effects.sanctuary_shockwave(stage.feet[boss], Color("5cffcf"), Color("ffd65a"))
	cine.screen_flash(0.28, Color("d8fff0"), 0.25)
	rig.camera_shake(0.22, 0.38)
	var source: Vector3 = stage.actors[boss].global_position
	for hero in battle.heroes:
		if hero.hp <= 0:
			continue
		var res := battle.boss_reaction_hit(boss, hero, Rules.BREAK_RECOIL)
		var point: Vector3 = stage.actors[hero].global_position
		var screen := rig.camera.unproject_position(point)
		stage.flash_hit(hero)
		cine.number(screen, res.amount, false, false, 0)
		if res.bp_lost > 0:
			cine.status_tag(screen, "-1 BP", Color("ffbf42"))
		effects.impact(source, point, "sanctuary_wave", false, 0)
	hud.refresh()
	await _freeze(HIT_STOP)
	if GameManager.transitioning:
		return
	await _wait(0.52)
	for hero in battle.heroes:
		stage.stance(hero)


func _boss_counterattack(boss: Unit, target: Unit) -> void:
	hud.announce(boss.data.name + "   ·   " + Rules.COUNTER_STRIKE.name)
	var boss_pos: Vector3 = stage.actors[boss].global_position
	cine.counter_callout(rig.camera.unproject_position(boss_pos))
	stage.boss_counter_lunge(boss)
	AudioManager.play_sfx(&"sfx_attack_slash", 1.5, 0.78)
	AudioManager.play_sfx(&"sfx_dragon_breath", -4.0, 1.38)
	var res := battle.boss_reaction_hit(boss, target, Rules.COUNTER_STRIKE)
	var point: Vector3 = stage.actors[target].global_position
	var screen := rig.camera.unproject_position(point)
	stage.flash_hit(target)
	cine.number(screen, res.amount, false, false, 0)
	effects.impact(boss_pos, point, "aurora_counter", true, 0)
	hud.refresh()
	rig.camera_shake(0.18, 0.26)
	await _freeze(HIT_STOP)
	if GameManager.transitioning:
		return
	await _wait(0.32)
	stage.stance(target)


func _boss_ultimate_spectacle(boss: Unit, skill: Dictionary, targets: Array[Unit]) -> void:
	var actor: Sprite3D = stage.actors[boss]
	actor.texture = load(boss.data.texture_charge)
	actor.material_override.set_shader_parameter(&"base_texture", actor.texture)

	# 1. Pre-cast 0.42s full-screen darken + grand banner + Boss antler charge roar.
	cine.boss_ultimate_banner(boss.data.name, skill.name, 1.95)
	AudioManager.play_sfx(&"sfx_boss_roar", 2.0, 0.90)
	rig.orbit_focus(Vector3(-0.65, 2.35, 0.0), stage.feet[boss] + Vector3(0.0, 2.2, -0.4),
			28.8, 12.5, 3.4, 1.8, 0.128, 2.5, 4.8, 0.38)
	rig.camera_shake(0.14, 0.42)
	await _wait(0.42)
	if GameManager.transitioning:
		return

	# 2. Unfold giant 3D rotating aurora astrolabe over the shrine.
	effects.boss_ultimate_astrolabe(2.15)
	AudioManager.play_sfx(&"sfx_cutin_flash", -1.0, 0.74)
	await _wait(0.44)
	if GameManager.transitioning:
		return

	# 3. Wide multi-layered aurora torrent + 3 consecutive sky-to-ground thunderbolts.
	var hero_pts: Array[Vector3] = []
	var hero_center := Vector3.ZERO
	for t in targets:
		if t.hp > 0:
			var pt: Vector3 = stage.actors[t].global_position
			hero_pts.append(pt)
			hero_center += pt
	if not hero_pts.is_empty():
		hero_center /= float(hero_pts.size())
		stage.focus_battle_camera(hero_center, 26.2, 0.34, -11.0, 3.2, 1.75, 0.136, 3.0, 3.8)
	effects.boss_aurora_torrent(actor.global_position, hero_pts, 1.22)
	AudioManager.play_sfx(&"sfx_dragon_breath", 2.0, 0.88)
	var total_hits := maxi(1, int(skill.get("hits", 3)))
	for hit_index in total_hits:
		if GameManager.transitioning or targets.all(func(u: Unit): return u.hp <= 0):
			break
		for target in targets:
			if target.hp <= 0:
				continue
			var hit := battle.hit(target, skill, hit_index)
			var point: Vector3 = stage.actors[target].global_position
			var screen := rig.camera.unproject_position(point)
			stage.flash_hit(target)
			cine.number(screen, hit.amount, false, false, hit_index)
			effects.aurora_thunderbolt(point, hit_index)
		hud.refresh()
		AudioManager.play_sfx(&"sfx_attack_slash", 1.0, 0.68 + 0.11 * hit_index)
		if hit_index == total_hits - 1:
			AudioManager.play_sfx(&"sfx_shield_break", -1.0, 0.85)
		cine.screen_flash(0.24 if hit_index == total_hits - 1 else 0.15, Color("dcfff8"), 0.16)
		rig.camera_shake(0.32 if hit_index == total_hits - 1 else 0.22, 0.32)
		await _freeze(HIT_STOP)
		if GameManager.transitioning:
			return
		await _wait(0.24 if hit_index < total_hits - 1 else 0.42)

	stage.stance(boss)
	for target in targets:
		stage.stance(target)
	stage.reset_battle_camera(0.36)
	await _wait(0.30)


func _impact_sound(effect: String, index: int, broke: bool, cracked: bool) -> void:
	if effect == "aurora_beam":
		AudioManager.play_sfx(&"sfx_dragon_breath")
	elif "slash" in effect or effect.begins_with("rock") or effect == "lightning_bolt":
		AudioManager.play_sfx(&"sfx_attack_slash", -3, 0.94 + 0.09 * index)
	else:
		AudioManager.play_sfx(&"sfx_magic_cast", -5, 1.0 + 0.08 * index)
	if broke:
		AudioManager.play_sfx(&"sfx_break_shatter", 1.5)
	elif cracked:
		AudioManager.play_sfx(&"sfx_shield_crack", -4.5)


func _finish(won: bool) -> void:
	effects.clear_persistent()
	stage.clear_active_halo(true)
	stage.reset_battle_camera(0.32)
	hud.ui.hide()
	if won:
		GameManager.record_field_patrol_win()
		AudioManager.play_sfx(&"sfx_victory_fanfare")
		var beat := 0.0
		for hero in battle.heroes:
			if hero.hp <= 0:
				stage.stance(hero)
				continue
			var actor: AnimatedSprite3D = stage.actors[hero]
			actor.play(&"victory")
			_victory_steps(actor, beat)
			beat += 0.065
	await _wait(0.75)
	hud.finish(won)
	hud.ui.show()


# The existing victory frame is a single pose. Two restrained hops give that
# pose a celebratory beat without moving shadows or adding a sprite sheet.
func _victory_steps(actor: AnimatedSprite3D, entrance: float) -> void:
	var home := actor.position.y
	var dance := actor.create_tween()
	dance.tween_interval(entrance)
	for height in [0.22, 0.12]:
		dance.tween_property(actor, "position:y", home + height, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		dance.tween_property(actor, "position:y", home, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		dance.tween_interval(0.04)


func _freeze(seconds: float) -> void:
	# Bound scene tweens, actors and the camera stop together. Autoloads and
	# the cinematic overlay keep running, including the global travel controls.
	frozen = true
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(seconds)
	stage.process_mode = Node.PROCESS_MODE_INHERIT
	frozen = false


func _wait(seconds: float) -> void:
	var delay := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	delay.tween_interval(seconds)
	await delay.finished
