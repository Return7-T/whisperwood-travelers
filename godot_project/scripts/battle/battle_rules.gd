extends RefCounted
## One encounter. The shared JSON definitions are read-only. Every hit is resolved
## separately so a multi-hit skill can break a shield and exploit it immediately.

enum Command { BASIC, SKILL_A, SKILL_B, GUARD, BURST, POTION }
const REVIVE_TARGET := "downed_ally"
# Gold and EXP shown in the demo results only. Nothing is added to persistent state.
const DEMO_REWARDS := {
	"spore_jelly": Vector2i(18, 24),
	"thorn_wolf": Vector2i(26, 32),
	"moss_golem": Vector2i(54, 68),
	"mimic_stump": Vector2i(38, 40),
	"amber_beetle": Vector2i(36, 46),
	"forest_wisp": Vector2i(22, 28),
	"vine_mantis": Vector2i(32, 44),
	"owl_bear": Vector2i(62, 76),
	"forest_stag_god": Vector2i(240, 320),
}
const GUARD := {"name": "防御", "element": "guard", "target": "self",
	"desc": "减伤 65% · 下回合优先行动"}
const POTION := {"name": "林露急救药", "element": "potion", "power": 350, "target": "single_ally",
	"desc": "为一名未倒地的受伤队友回复 350 HP"}
const HONEY_BREAD := {"name": "森林蜂蜜面包", "element": "heal", "power": 180, "sp_power": 15,
	"target": "all_allies", "vfx": "heal_ring", "desc": "为未倒地的队友回复 180 HP 与 15 SP"}
const PHASE_PRESSURE := {"name": "极光鹿鸣 · 圣域威压", "power": 0.68, "target": "all",
	"vfx": "sanctuary_wave", "melee": false, "inflict_vulnerable": 2}
const BREAK_RECOIL := {"name": "圣主威压 · 灵脉反冲", "power": 0.62, "target": "all",
	"vfx": "sanctuary_wave", "melee": false, "bp_drain": 1}
const COUNTER_STRIKE := {"name": "极光角刃 · 反击", "power": 0.92, "target": "single",
	"vfx": "aurora_counter", "melee": false}


class Unit:
	var data: Dictionary
	var hero: bool
	var boss: bool
	var hp: int
	var sp: int
	var bp := 1
	var burst := 40
	var spent := false
	var guarding := false
	var guarded_this_round := false
	var buff_turns := 0
	var buff_power := 1.0
	var atk_bonus := 1.0
	var vulnerable := 0
	var shield: int
	var max_shield: int
	var weaknesses: Array
	var revealed_weaknesses: Array[String] = []
	var phase := 0
	var charging := false
	var counter_stance := false
	var just_recovered_from_break := false
	var broken_until := 0
	var moves := 0
	var p2_lead_moves := 0
	var p2_tail_moves := 0
	var single_attacks := 0

	func _init(definition: Dictionary, is_hero: bool) -> void:
		data = definition
		hero = is_hero
		boss = data.has("phases")
		hp = int(data.max_hp)
		sp = int(data.get("max_sp", 0))
		if boss:
			change_phase(1, true)
		elif not hero:
			max_shield = int(data.shield)
			shield = max_shield
			weaknesses = data.weaknesses
			revealed_weaknesses.clear()

	func change_phase(index: int, reforge_shield := false) -> void:
		phase = index
		var stage: Dictionary = data.phases[index - 1]
		weaknesses = stage.weaknesses
		revealed_weaknesses.clear()
		max_shield = int(stage.shield)
		if reforge_shield:
			broken_until = 0
			charging = false
			counter_stance = false
			shield = max_shield
		elif not broken():
			shield = max_shield

	func is_weakness_revealed(element: String) -> bool:
		return revealed_weaknesses.has(element)

	func reveal_weakness(element: String) -> bool:
		if element in weaknesses and not revealed_weaknesses.has(element):
			revealed_weaknesses.append(element)
			return true
		return false

	func reveal_first_unknown_weakness() -> String:
		for raw_w in weaknesses:
			var w := String(raw_w)
			if not revealed_weaknesses.has(w):
				revealed_weaknesses.append(w)
				return w
		return ""

	func phase_gate_hp() -> int:
		if not boss or data.phases.size() < 2:
			return 0
		return roundi(float(data.max_hp) * float(data.phases[1].hp_threshold))

	func broken() -> bool:
		return broken_until > 0

	func commands() -> Array:
		return [data.basic_attack, data.skills[0], data.skills[1], GUARD, data.ultimate, POTION]

	func icon() -> String:
		if hero:
			return data.portrait_texture
		return data.texture_idle if boss else data.texture

	func priority() -> int:
		return int(data.spd) + (1000 if guarding else 0)


var heroes: Array[Unit] = []
var enemies: Array[Unit] = []
var order: Array[Unit] = []
var order_slots: Array[int] = []
var round_no := 0
var cursor := -1
var active: Unit
var breaks := 0
var total_damage := 0


static func is_melee_skill(unit: Unit, skill: Dictionary) -> bool:
	if skill.has("melee"):
		return bool(skill.melee)
	if unit.hero:
		return skill.get("element", "") in ["slash", "spark"]
	return skill.get("vfx", "") in ["claw_slash", "rock_smash"]


func _init(party: Array, opponents: Array) -> void:
	for stats in party:
		heroes.append(Unit.new(stats, true))
	for stats in opponents:
		enemies.append(Unit.new(stats, false))


func demo_rewards() -> Vector2i:
	var rewards := Vector2i.ZERO
	if enemies.any(func(unit: Unit): return unit.hp > 0):
		return rewards
	for defeated in enemies:
		rewards += DEMO_REWARDS.get(defeated.data.id, Vector2i.ZERO)
	return rewards


func can_use_honey_bread() -> bool:
	return heroes.any(func(unit: Unit):
		return unit.hp > 0 and (unit.hp < unit.data.max_hp or unit.sp < unit.data.max_sp))


func apply_blessings(start_bp: bool, sharpened: bool, boss_intel: bool,
		pre_revealed: Array = []) -> PackedStringArray:
	var notes := PackedStringArray()
	if start_bp:
		for hero in heroes:
			hero.bp = mini(5, hero.bp + 1)
		notes.append("萤火花环 · 开场全队 BP +1")
	if sharpened:
		for hero in heroes:
			if hero.data.id == "return7":
				hero.atk_bonus = 1.15
				break
		notes.append("工坊锻磨 · 7号攻击 +15%")
	if boss_intel:
		for enemy in enemies:
			if not enemy.boss:
				continue
			var revealed_any := false
			for w in pre_revealed:
				if enemy.reveal_weakness(String(w)):
					revealed_any = true
			if not revealed_any:
				revealed_any = not enemy.reveal_first_unknown_weakness().is_empty()
			if revealed_any:
				if "flame" not in pre_revealed:
					notes.append("长老情报生效 · 鹿神首个弱点已揭晓")
				elif "slash" in pre_revealed:
					notes.append("长老情报生效 · 北脊祠灯 · 斩击与火焰")
				else:
					notes.append("北脊祠灯 · 鹿神火焰弱点已揭晓")
	return notes


func _build_round_entries(target_round: int, pending_guard_unit: Unit = null,
		for_preview := false) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var tie := 0
	for unit in heroes + enemies:
		if unit.hp <= 0:
			continue
		if unit.hero:
			var will_guard: bool
			if for_preview:
				will_guard = unit.guarded_this_round or (pending_guard_unit != null and unit == pending_guard_unit)
			else:
				will_guard = unit.guarding
			var prio := int(unit.data.spd) + (1000 if will_guard else 0)
			entries.append({
				"unit": unit,
				"priority": prio,
				"slot": 0,
				"broken": false,
				"guard_boosted": will_guard,
				"tie": tie,
			})
			tie += 1
		else:
			var will_be_broken := unit.broken() and unit.broken_until >= target_round
			if unit.boss:
				# Boss acts twice every round from Phase 1 onwards: lead slot Ⅰ and tail slot Ⅱ.
				var lead_prio := int(unit.data.spd) + (20 if unit.phase >= 2 else 0)
				var tail_prio := int(unit.data.spd) - 18
				entries.append({
					"unit": unit,
					"priority": lead_prio,
					"slot": 0,
					"broken": will_be_broken,
					"guard_boosted": false,
					"tie": tie,
				})
				tie += 1
				entries.append({
					"unit": unit,
					"priority": tail_prio,
					"slot": 1,
					"broken": will_be_broken,
					"guard_boosted": false,
					"tie": tie,
				})
				tie += 1
			else:
				entries.append({
					"unit": unit,
					"priority": int(unit.data.spd),
					"slot": 0,
					"broken": will_be_broken,
					"guard_boosted": false,
					"tie": tie,
				})
				tie += 1
	entries.sort_custom(func(a: Dictionary, b: Dictionary):
		if a.priority != b.priority:
			return a.priority > b.priority
		return a.tie < b.tie)
	return entries


func preview_next_round_order(pending_guard_unit: Unit = null) -> Array[Dictionary]:
	return _build_round_entries(round_no + 1, pending_guard_unit, true)


func _start_round() -> void:
	round_no += 1
	cursor = -1
	order.clear()
	order_slots.clear()
	for unit in heroes + enemies:
		if unit.hp <= 0:
			continue
		if unit.hero:
			if round_no > 1 and not unit.spent:
				unit.bp = mini(5, unit.bp + 1)
			unit.spent = false
		else:
			if unit.broken() and unit.broken_until < round_no:
				unit.broken_until = 0
				unit.shield = unit.max_shield
				unit.counter_stance = false
				if unit.boss:
					unit.just_recovered_from_break = true
	var entries := _build_round_entries(round_no, null, false)
	for unit in heroes:
		unit.guarded_this_round = false
	for entry in entries:
		order.append(entry.unit)
		order_slots.append(entry.slot)


func _ensure_phase_two_slot(boss: Unit) -> void:
	if boss.hp <= 0 or order.is_empty():
		return
	if order.count(boss) < 2:
		order.append(boss)
		order_slots.append(1)


func active_slot() -> int:
	if cursor >= 0 and cursor < order_slots.size():
		return order_slots[cursor]
	return 0


## The caller checks victory / defeat before asking for another turn.
func next_turn() -> Unit:
	while true:
		if cursor + 1 >= order.size():
			_start_round()
		cursor += 1
		active = order[cursor]
		if active.hp > 0:
			active.guarding = false
			if active.boss and not active.broken():
				active.counter_stance = false
			break
	return active


func can_use(command: int, stock: int) -> bool:
	if active == null or active.hp <= 0:
		return false
	if command == Command.BURST:
		var burst: Dictionary = active.data.ultimate
		return active.burst >= 100 and (burst.target != REVIVE_TARGET or not targets(burst).is_empty())
	if command == Command.POTION:
		return stock > 0 and not targets(POTION).is_empty()
	return active.sp >= int(active.commands()[command].get("sp_cost", 0))


func targets(skill: Dictionary) -> Array[Unit]:
	match skill.target:
		"all_allies", "single", "all":
			return heroes.filter(func(u: Unit): return u.hp > 0)
		"single_ally":
			return heroes.filter(func(u: Unit): return u.hp > 0 and u.hp < u.data.max_hp)
		REVIVE_TARGET:
			return heroes.filter(func(u: Unit): return u.hp <= 0)
		"self":
			return [active]
		_:
			return enemies.filter(func(u: Unit): return u.hp > 0)


## Only basic attacks gain hits. Magic and skills gain potency. Item and guard
## commands never spend a projected boost. Inventory belongs to GameManager.
func commit(command: int, boost: int) -> Dictionary:
	var skill: Dictionary = active.commands()[command].duplicate()
	if command in [Command.GUARD, Command.POTION]:
		boost = 0
	active.bp -= boost
	active.spent = boost > 0
	active.sp = mini(int(active.data.max_sp), active.sp - int(skill.get("sp_cost", 0)) + int(skill.get("sp_recover", 0)))
	active.burst = 0 if command == Command.BURST else mini(100, active.burst + 30)
	active.guarding = command == Command.GUARD
	if command == Command.GUARD:
		active.guarded_this_round = true
	if command == Command.BASIC:
		skill.hits += boost
	elif skill.element == "buff":
		skill.duration = 3 + boost
	elif skill.has("power"):
		skill.power *= 1.0 + 0.5 * boost
	return skill


## Boss never wastes Move 0 charging: opens with melee pressure, then starts the
## telegraph cycle on Move 1. In Phase 2 (Double Action), lead slots set Counter
## Stance or Charge so all four heroes can react before the tail slot resolves.
func enemy_move() -> Dictionary:
	var skills: Array = active.data.skills
	if active.charging:
		active.charging = false
		return skills[2]
	if active.boss:
		active.counter_stance = false
		if active.phase >= 2:
			var slot := active_slot()
			if slot == 0:
				var lead := active.p2_lead_moves
				active.p2_lead_moves += 1
				match lead % 3:
					0:
						if skills.size() > 3:
							active.counter_stance = true
							return skills[3]
						return skills[0]
					1:
						active.charging = true
						return skills[2]
					_:
						return skills[0]
			else:
				var tail := active.p2_tail_moves
				active.p2_tail_moves += 1
				return skills[0 if tail % 2 == 0 else 1]
		var step := active.moves
		active.moves += 1
		match step % 3:
			0:
				return skills[0]
			1:
				active.charging = true
				return skills[2]
			_:
				return skills[1]
	var step := active.moves
	active.moves += 1
	return skills[step % 2]


func enemy_targets(skill: Dictionary) -> Array[Unit]:
	if skill.target == "self":
		return [active]
	var living := targets(skill)
	if skill.target == "all":
		return living
	# Count only targeted attacks. Counting charges and group attacks here
	# would lock a four-step rotation onto the very same party member.
	var index := (active.single_attacks + enemies.find(active)) % living.size()
	active.single_attacks += 1
	return [living[index]]


func finish_turn() -> void:
	if not active.hero:
		return
	if active.buff_turns > 0:
		active.buff_turns -= 1
	if active.vulnerable > 0:
		active.vulnerable -= 1


func support(target: Unit, skill: Dictionary) -> int:
	# A valid revive requires a downed unit. No other support can change its
	# HP, SP or status, even if a caller supplied its own target list.
	var downed := target.hp <= 0
	if downed != (skill.target == REVIVE_TARGET):
		return 0
	if skill.element == "buff":
		target.buff_power = skill.power
		# Casting does not consume the caster's first buffed action.
		target.buff_turns = skill.duration + (1 if target == active else 0)
		return 0
	if downed:
		target.guarding = false
		target.guarded_this_round = false
		target.vulnerable = 0
	if skill.has("sp_power"):
		target.sp = mini(int(target.data.max_sp), target.sp + int(skill.sp_power))
	var before := target.hp
	target.hp = mini(int(target.data.max_hp), before + int(skill.power))
	return target.hp - before


## Scholar passive (Claude's Codex Insight): reveals one unknown weakness on a living enemy/Boss.
func analyze_enemy_weakness() -> Dictionary:
	var ordered: Array[Unit] = []
	for e in enemies:
		if e.hp > 0 and e.boss:
			ordered.append(e)
	for e in enemies:
		if e.hp > 0 and not e.boss:
			ordered.append(e)
	for e in ordered:
		var elem := e.reveal_first_unknown_weakness()
		if not elem.is_empty():
			return {"unit": e, "element": elem}
	return {}


func hit(target: Unit, skill: Dictionary, hit_index: int) -> Dictionary:
	var weak: bool = active.hero and skill.element in target.weaknesses
	var revealed_element := ""
	if weak and target.reveal_weakness(String(skill.element)):
		revealed_element = String(skill.element)
	var damage: float
	var cracked := 0
	var was_broken := target.broken()
	var phase_before := target.phase
	var gate_locked := false
	if active.hero:
		var stat: float = (float(active.data.atk) * active.atk_bonus) if skill.element in ["slash", "spark"] else float(active.data.mag)
		var armor := 0.85 if skill.get("vfx") == "ultimate_spark_slash" else 0.75
		damage = stat * skill.power * armor * (1.2 if weak else 1.0)
		if active.buff_turns > 0:
			damage *= active.buff_power
		if was_broken:
			damage *= 2.0
		else:
			var drain := 1 if weak else 0
			if skill.get("vfx") == "ultimate_flame_seal" and hit_index == 0:
				drain += 2
			cracked = mini(target.shield, drain)
			target.shield -= cracked
			if target.shield == 0:
				target.broken_until = round_no + 1
				target.charging = false
				target.counter_stance = false
				breaks += 1
	else:
		damage = _enemy_damage(active, target, skill, hit_index)
	var amount := maxi(1, roundi(damage))
	var before_hp := target.hp
	var next_hp := maxi(0, before_hp - amount)
	if target.boss and target.phase == 1:
		var gate_hp := target.phase_gate_hp()
		if next_hp <= gate_hp:
			# Phase Gate lock: cap at 55% HP so P1 overkill cannot skip Phase 2.
			next_hp = gate_hp
			gate_locked = true
	target.hp = next_hp
	if active.hero:
		total_damage += before_hp - target.hp
	if gate_locked:
		if not was_broken and target.broken():
			breaks = maxi(0, breaks - 1)
		target.change_phase(2, true)
		_ensure_phase_two_slot(target)
	var counter: bool = active.hero and target.boss and target.counter_stance \
		and target.hp > 0 and not target.broken() and not weak and not gate_locked
	return {"amount": amount, "weak": weak, "cracked": cracked,
		"broken": not was_broken and target.broken(),
		"weakness_revealed": not revealed_element.is_empty(),
		"revealed_element": revealed_element,
		"phase_changed": target.phase != phase_before,
		"gate_locked": gate_locked,
		"counter": counter}


## Resolves out-of-turn Boss reactions (Phase Gate shockwave, Break Recovery recoil,
## and Thorn Counter slash) without mutating the current turn cursor or active unit.
func boss_reaction_hit(boss: Unit, target: Unit, skill: Dictionary) -> Dictionary:
	var damage := _enemy_damage(boss, target, skill, 0)
	var amount := maxi(1, roundi(damage))
	target.hp = maxi(0, target.hp - amount)
	var bp_lost := 0
	var drain := int(skill.get("bp_drain", 0))
	if drain > 0 and target.hero:
		var before_bp := target.bp
		target.bp = maxi(0, before_bp - drain)
		bp_lost = before_bp - target.bp
	return {"amount": amount, "bp_lost": bp_lost, "vulnerable": target.vulnerable}


func _enemy_damage(attacker: Unit, target: Unit, skill: Dictionary, hit_index: int) -> float:
	var damage: float = float(attacker.data.atk) * float(skill.power) - float(target.data.def) * 0.36
	if attacker.phase >= 2:
		damage *= 1.08 if skill.get("is_charge", false) else 1.18
	if target.vulnerable > 0:
		damage *= 1.2
	var total_hits := maxi(1, int(skill.get("hits", 1)))
	if target.guarding:
		damage *= 0.35
	elif skill.get("is_charge", false) and hit_index == total_hits - 1:
		target.vulnerable = 2
	var vuln := int(skill.get("inflict_vulnerable", 0))
	if vuln > 0:
		target.vulnerable = maxi(target.vulnerable, vuln)
	target.burst = mini(100, target.burst + (10 if hit_index == 0 else 5))
	return damage
