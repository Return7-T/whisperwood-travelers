extends "res://scripts/battle/battle_director.gd"
## Dedicated boss moves. Non-boss snow encounters still use the normal loop.

func _enemy_turn() -> void:
	var boss := battle.active
	if not boss.boss or boss.broken():
		await super._enemy_turn()
		return
	var skill := battle.enemy_move()
	var point: Vector3 = stage.feet[boss]
	if boss.charging:
		stage.stance(boss)
		stage.arena.set_charging(true)
		stage.sound_bell(-8.0, 0.89)
		stage.bell_fx.ring(point, 5.0, Color("95dcf3"))
		stage.bell_fx.ring(point, 6.0, Color("5db0c5"), 0.24)
		hud.refresh()
		hud.announce("霜鬃聚霜 · 下次行动释放全队暴雪")
		await _wait(0.82)
		return
	var targets := battle.enemy_targets(skill)
	if targets.is_empty():
		return
	hud.refresh()
	hud.announce(skill.name)
	if skill.get("is_charge", false):
		await _boss_ultimate_spectacle(boss, skill, targets)
		return
	var lanes: bool = skill.id == "cross_fissure"
	var rush: bool = skill.id == "shoulder_rush"
	if lanes or rush:
		for target in targets:
			stage.bell_fx.lane(point, stage.feet[target], lanes)
	if lanes:
		stage.show_bell_pose(boss, &"reform", 0.46)
		stage.sound_bell(-10.0, 1.19)
		stage.bell_fx.ring(point, 3.2, Color("84c9e3"))
		var labels := PackedStringArray()
		for target in targets:
			labels.append(target.data.name)
		hud.announce("踏霜裂冰 · " + "、".join(labels))
		await _wait(0.39)
		if GameManager.transitioning:
			return
		stage.show_bell_pose(boss, &"release", 0.36)
	else:
		stage.show_bell_pose(boss, &"charge", 0.23)
		await _wait(0.21 if rush else 0.12)
		if GameManager.transitioning:
			return
		stage.show_bell_pose(boss, &"lunge", 0.46)
	var melee := not lanes
	var primary: Unit = targets[0] if targets.size() == 1 else null
	stage.windup(boss, melee, primary, targets)
	await _wait(0.17 if melee else 0.20)
	if GameManager.transitioning:
		return
	if lanes:
		for target in targets:
			stage.bell_fx.splinters(stage.feet[target], 4, 0.18)
	await _attack(skill, targets, false, melee)
	if GameManager.transitioning:
		return
	stage.recover(boss)
	await _wait(0.22)


func _boss_ultimate_spectacle(boss: Unit, skill: Dictionary, targets: Array[Unit]) -> void:
	var source: Vector3 = stage.feet[boss]
	cine.dark_pulse(skill.name, Color("c3eeff"), "背钟雪兽 · 寒潮扫过全队")
	stage.focus_battle_camera(source + Vector3.UP * 1.75, 27.2, 0.24, 7.5, 2.0, 2.65, 0.075)
	stage.show_bell_pose(boss, &"charge", 0.46)
	stage.sound_bell(-4.0, 0.84)
	stage.bell_fx.ring(source, 5.6, Color("a6dded"))
	stage.bell_fx.ring(source, 8.0, Color("b6e5f4"), 0.27)
	await _wait(0.39)
	if GameManager.transitioning:
		return
	stage.show_bell_pose(boss, &"release", 0.72)
	stage.sound_bell(-5.0, 0.74)
	stage.arena.burst_wind(true)
	stage.bell_fx.splinters(source, 11, 0.55)
	await _attack(skill, targets, true, false)
	if GameManager.transitioning:
		return
	stage.arena.burst_wind(false)
	stage.stance(boss)
	stage.reset_battle_camera(0.26)


func _boss_phase_two_awakening(boss: Unit) -> void:
	stage.arena.set_charging(false)
	hud.refresh()
	var point: Vector3 = stage.feet[boss]
	stage.show_bell_pose(boss, &"hit", 0.35)
	cine.dark_pulse(boss.data.phases[1].name, Color("c9e9f2"), "背钟雪兽 · 二阶段")
	hud.announce("冰钟开裂 · 护盾重铸、进攻加重，暴雪仍可打断")
	stage.bell_fx.splinters(point, 12, 1.38)
	stage.sound_bell(-7.0, 0.66)
	await _wait(0.34)
	if GameManager.transitioning:
		return
	stage.show_bell_pose(boss, &"reform", 0.57)
	stage.bell_fx.ring(point, 6.7, Color("9ed7e4"))
	await _wait(0.47)
	if not GameManager.transitioning:
		stage.stance(boss)
		stage.reset_battle_camera(0.26)


func _boss_break_recovery(boss: Unit) -> void:
	hud.refresh()
	stage.show_bell_pose(boss, &"reform", 0.44)
	hud.announce("霜鬃撑起冻钟 · 护盾恢复至 %d" % boss.shield)
	stage.bell_fx.ring(stage.feet[boss], 3.6, Color("81bed4"))
	stage.sound_bell(-12.0, 1.07)
	await _wait(0.43)

