extends "res://scripts/battle/battle_rules.gd"
## Snow encounters share combat fundamentals without borrowing the stag's AI.

func demo_rewards() -> Vector2i:
	if enemies.any(func(unit: Unit): return unit.hp > 0):
		return Vector2i.ZERO
	var payout := Vector2i.ZERO
	for enemy in enemies:
		payout += Vector2i(int(enemy.data.get("gold", 0)), int(enemy.data.get("xp", 0)))
	return payout


func enemy_move() -> Dictionary:
	if active.data.get("pattern", "") == "frost_boar_charge":
		var boar_skills: Array = active.data.skills
		if active.charging:
			active.charging = false
			return boar_skills[2]
		var step := active.moves % 3
		active.moves += 1
		if step == 1:
			active.charging = true
			return boar_skills[2]
		return boar_skills[1 if step == 2 else 0]
	if not active.boss:
		return super.enemy_move()
	var skills: Array = active.data.skills
	if active.charging:
		active.charging = false
		return skills[2]
	if active_slot() == 1:
		# Charge can only begin as the final boss action of a round. Pass the
		# intent through the player turn before the leading slot releases it.
		if active.phase == 2 or (round_no % 2) == 1:
			active.charging = true
			return skills[2]
		return skills[3]
	var alternate := active.moves % 2 == 1
	active.moves += 1
	return skills[1 if alternate else 0]


func enemy_targets(skill: Dictionary) -> Array[Unit]:
	if not active.boss or skill.target != "fissure_pair":
		return super.enemy_targets(skill)
	var living: Array[Unit] = heroes.filter(func(u: Unit): return u.hp > 0)
	var result: Array[Unit] = []
	if living.is_empty():
		return result
	var next := (active.single_attacks + active.moves) % living.size()
	result.append(living[next])
	if living.size() > 1:
		result.append(living[(next + maxi(1, living.size() / 2)) % living.size()])
	active.single_attacks += 1
	return result

