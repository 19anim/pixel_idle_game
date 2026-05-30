extends Node

signal changed
signal enemy_defeated(reward: int)
signal offline_reward_claimed(reward: int, elapsed_seconds: int)
signal skill_used
signal attack_landed(enemy_id: int, position: Vector2, damage: int, critical: bool)
signal skill_landed(enemy_id: int, position: Vector2, damage: int)
signal hero_damaged(damage: int)
signal potion_used(healed: int)
signal quest_claimed(reward: int)
signal item_dropped(item_type: String, level: int)
signal item_merged(item_type: String, level: int)
signal hero_leveled_up(level: int, skill_name: String)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2
const MAX_OFFLINE_SECONDS := 8 * 60 * 60
const ARENA_SIZE := Vector2(354, 330)
const ATTACK_RANGE := 58.0
const SKILL_RANGE := 112.0
const MOVE_SPEED := 108.0
const POTION_COOLDOWN := 12.0
const QUEST_TARGET := 10
const ITEM_TYPES := ["Sword", "Armor", "Ring"]
const SKILLS := [
	{"name": "Blade Wave", "multiplier": 3.0, "range": 112.0, "cooldown": 7.5},
	{"name": "Flame Arc", "multiplier": 4.2, "range": 132.0, "cooldown": 9.0},
	{"name": "Frost Nova", "multiplier": 5.0, "range": 156.0, "cooldown": 11.0},
	{"name": "Thunder Call", "multiplier": 6.4, "range": 190.0, "cooldown": 13.0},
	{"name": "Shadow Spin", "multiplier": 7.2, "range": 146.0, "cooldown": 10.5},
	{"name": "Meteor Edge", "multiplier": 8.4, "range": 176.0, "cooldown": 14.0},
	{"name": "Ice Storm", "multiplier": 9.2, "range": 198.0, "cooldown": 15.0},
	{"name": "Dragon Slash", "multiplier": 10.6, "range": 164.0, "cooldown": 12.5},
	{"name": "Starfall", "multiplier": 12.0, "range": 212.0, "cooldown": 16.0},
	{"name": "Void Tempest", "multiplier": 14.0, "range": 224.0, "cooldown": 18.0},
]
const BIOMES := [
	{"name": "Windswept Forest", "monsters": ["Green Slime", "Sporeling", "Forest Blob"]},
	{"name": "Crystal Cavern", "monsters": ["Cave Slime", "Crystal Cap", "Violet Ooze"]},
	{"name": "Sunken Ruins", "monsters": ["Sand Slime", "Dune Shroom", "Amber Ooze"]},
]

var gold := 0
var stage := 1
var defeated_in_stage := 0
var damage_level := 1
var speed_level := 1
var crit_level := 0
var weapon_level := 1
var skill_level := 1
var pending_offline_gold := 0
var pending_offline_seconds := 0
var hero_hp := 100.0
var potion_cooldown := 0.0
var quest_kills := 0
var hero_level := 1
var hero_exp := 0
var inventory: Dictionary = {}
var active_skill_index := 0

var auto_enabled := true
var player_position := Vector2(62, 214)
var manual_destination := player_position
var enemies: Array[Dictionary] = []
var attack_cooldown := 0.0
var skill_cooldown := 0.0
var skill_effect_time := 0.0
var spawn_cooldown := 0.0
var next_enemy_id := 1
var refresh_cooldown := 0.0
var enemy_attack_cooldown := 1.4

func _ready() -> void:
	load_game()
	hero_hp = hero_max_hp()
	_calculate_offline_reward()
	_spawn_enemy()
	changed.emit()

func tick(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	skill_cooldown = maxf(0.0, skill_cooldown - delta)
	skill_effect_time = maxf(0.0, skill_effect_time - delta)
	potion_cooldown = maxf(0.0, potion_cooldown - delta)
	enemy_attack_cooldown = maxf(0.0, enemy_attack_cooldown - delta)
	spawn_cooldown -= delta
	refresh_cooldown -= delta
	_spawn_when_needed()

	var target_index := _nearest_enemy_index()
	if target_index >= 0:
		var target_position: Vector2 = enemies[target_index]["position"]
		if auto_enabled:
			_move_towards(target_position, delta, ATTACK_RANGE - 8.0)
		else:
			_move_towards(manual_destination, delta, 2.0)
		if player_position.distance_to(target_position) <= ATTACK_RANGE:
			_attack(target_index)
			_enemy_attack()
		if auto_enabled and skill_cooldown <= 0.0 and _has_enemy_in_range(SKILL_RANGE):
			use_skill()
	elif not auto_enabled:
		_move_towards(manual_destination, delta, 2.0)

	if refresh_cooldown <= 0.0:
		refresh_cooldown = 0.1
		changed.emit()

func damage() -> int:
	return 5 + damage_level * 4 + weapon_level * 7 + equipped_item_level("Sword") * 6

func skill_damage() -> int:
	return int(damage() * float(active_skill()["multiplier"]) + skill_level * damage())

func attack_interval() -> float:
	return maxf(0.22, 1.15 - speed_level * 0.045)

func crit_chance() -> float:
	return minf(0.5, crit_level * 0.025 + equipped_item_level("Ring") * 0.012)

func hero_max_hp() -> int:
	return 100 + damage_level * 8 + equipped_item_level("Armor") * 18

func quest_reward() -> int:
	return 120 + stage * 15

func skill_interval() -> float:
	return maxf(3.0, float(active_skill()["cooldown"]) - skill_level * 0.3)

func active_skill() -> Dictionary:
	return skill_at(active_skill_index)

func unlocked_skill_count() -> int:
	return hero_level

func skill_at(index: int) -> Dictionary:
	if index < SKILLS.size():
		return SKILLS[index]
	var tier := index - SKILLS.size() + 2
	return {
		"name": "Void Tempest +%d" % tier,
		"multiplier": 14.0 + tier * 1.6,
		"range": 224.0,
		"cooldown": maxf(10.0, 18.0 - tier * 0.35),
	}

func cycle_skill() -> void:
	active_skill_index = (active_skill_index + 1) % unlocked_skill_count()
	changed.emit()

func exp_required() -> int:
	return 5 + hero_level * 4

func biome_index() -> int:
	return int((stage - 1) / 10) % BIOMES.size()

func biome_name() -> String:
	return BIOMES[biome_index()]["name"]

func monster_name(kind: int) -> String:
	return BIOMES[biome_index()]["monsters"][kind]

func skills_summary() -> String:
	var lines: Array[String] = []
	var first_visible := maxi(0, unlocked_skill_count() - 5)
	for index in range(first_visible, unlocked_skill_count()):
		var marker := "ACTIVE" if index == active_skill_index else "Unlocked"
		lines.append("%s  [%s]" % [skill_at(index)["name"], marker])
	return "\n".join(lines)

func equipped_item_level(item_type: String) -> int:
	var best_level := 0
	for key in inventory:
		if String(key).begins_with(item_type + ":") and int(inventory[key]) > 0:
			best_level = maxi(best_level, int(String(key).get_slice(":", 1)))
	return best_level

func inventory_summary() -> String:
	var lines: Array[String] = []
	for item_type in ITEM_TYPES:
		var best := equipped_item_level(item_type)
		var total := 0
		for key in inventory:
			if String(key).begins_with(item_type + ":"):
				total += int(inventory[key])
		lines.append("%s Lv.%d  (%d owned)" % [item_type, best, total])
	return "\n".join(lines)

func enemy_max_hp() -> int:
	var base_hp := 18 + stage * 11
	if is_boss():
		base_hp *= 8
	return base_hp

func enemy_reward() -> int:
	var reward := 4 + stage * 3
	if is_boss():
		reward *= 6
	return reward

func is_boss() -> bool:
	return stage % 10 == 0

func enemies_required() -> int:
	return 1 if is_boss() else 5

func damage_upgrade_cost() -> int:
	return 18 + damage_level * damage_level * 6

func speed_upgrade_cost() -> int:
	return 28 + speed_level * speed_level * 9

func crit_upgrade_cost() -> int:
	return 42 + crit_level * crit_level * 14

func weapon_upgrade_cost() -> int:
	return 35 + weapon_level * weapon_level * 16

func skill_upgrade_cost() -> int:
	return 70 + skill_level * skill_level * 28

func buy_damage() -> void:
	_buy_upgrade(damage_upgrade_cost(), "damage")

func buy_speed() -> void:
	_buy_upgrade(speed_upgrade_cost(), "speed")

func buy_crit() -> void:
	_buy_upgrade(crit_upgrade_cost(), "crit")

func buy_weapon() -> void:
	_buy_upgrade(weapon_upgrade_cost(), "weapon")

func buy_skill() -> void:
	_buy_upgrade(skill_upgrade_cost(), "skill")

func use_potion() -> void:
	if potion_cooldown > 0.0 or hero_hp >= hero_max_hp():
		return
	var before := hero_hp
	hero_hp = minf(hero_max_hp(), hero_hp + hero_max_hp() * 0.48)
	potion_cooldown = POTION_COOLDOWN
	potion_used.emit(int(hero_hp - before))
	changed.emit()

func claim_quest() -> void:
	if quest_kills < QUEST_TARGET:
		return
	var reward := quest_reward()
	gold += reward
	quest_kills -= QUEST_TARGET
	save_game()
	quest_claimed.emit(reward)
	changed.emit()

func set_auto_enabled(enabled: bool) -> void:
	auto_enabled = enabled
	manual_destination = player_position
	changed.emit()

func set_manual_destination(destination: Vector2) -> void:
	if auto_enabled:
		return
	manual_destination = Vector2(
		clampf(destination.x, 24.0, ARENA_SIZE.x - 24.0),
		clampf(destination.y, 108.0, ARENA_SIZE.y - 18.0)
	)

func use_skill() -> void:
	if skill_cooldown > 0.0:
		return
	var did_hit := false
	for enemy in enemies:
		if player_position.distance_to(enemy["position"]) <= float(active_skill()["range"]):
			var dealt_damage := skill_damage()
			enemy["hp"] -= dealt_damage
			skill_landed.emit(int(enemy["id"]), enemy["position"], dealt_damage)
			did_hit = true
	if not did_hit:
		return
	skill_cooldown = skill_interval()
	skill_effect_time = 0.35
	_remove_defeated_enemies()
	skill_used.emit()
	changed.emit()

func claim_offline_reward() -> void:
	if pending_offline_gold <= 0:
		return
	var reward := pending_offline_gold
	var elapsed := pending_offline_seconds
	gold += reward
	pending_offline_gold = 0
	pending_offline_seconds = 0
	save_game()
	offline_reward_claimed.emit(reward, elapsed)
	changed.emit()

func save_game() -> void:
	var save_data := {
		"version": SAVE_VERSION,
		"gold": gold,
		"stage": stage,
		"defeated_in_stage": defeated_in_stage,
		"damage_level": damage_level,
		"speed_level": speed_level,
		"crit_level": crit_level,
		"weapon_level": weapon_level,
		"skill_level": skill_level,
		"quest_kills": quest_kills,
		"hero_level": hero_level,
		"hero_exp": hero_exp,
		"inventory": inventory,
		"active_skill_index": active_skill_index,
		"saved_at": int(Time.get_unix_time_from_system()),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return
	gold = maxi(0, int(parsed.get("gold", gold)))
	stage = maxi(1, int(parsed.get("stage", stage)))
	defeated_in_stage = maxi(0, int(parsed.get("defeated_in_stage", defeated_in_stage)))
	damage_level = maxi(1, int(parsed.get("damage_level", damage_level)))
	speed_level = maxi(1, int(parsed.get("speed_level", speed_level)))
	crit_level = maxi(0, int(parsed.get("crit_level", crit_level)))
	weapon_level = maxi(1, int(parsed.get("weapon_level", weapon_level)))
	skill_level = maxi(1, int(parsed.get("skill_level", skill_level)))
	quest_kills = maxi(0, int(parsed.get("quest_kills", quest_kills)))
	hero_level = maxi(1, int(parsed.get("hero_level", hero_level)))
	hero_exp = maxi(0, int(parsed.get("hero_exp", hero_exp)))
	inventory = parsed.get("inventory", inventory)
	if not inventory is Dictionary:
		inventory = {}
	active_skill_index = clampi(int(parsed.get("active_skill_index", active_skill_index)), 0, unlocked_skill_count() - 1)
	hero_hp = hero_max_hp()

func _buy_upgrade(cost: int, upgrade: String) -> void:
	if gold < cost:
		return
	gold -= cost
	match upgrade:
		"damage":
			damage_level += 1
		"speed":
			speed_level += 1
		"crit":
			crit_level += 1
		"weapon":
			weapon_level += 1
		"skill":
			skill_level += 1
	save_game()
	changed.emit()

func _spawn_when_needed() -> void:
	if spawn_cooldown > 0.0 or enemies.size() >= _max_enemies_on_screen():
		return
	if defeated_in_stage + enemies.size() >= enemies_required():
		return
	_spawn_enemy()

func _spawn_enemy() -> void:
	var hp := enemy_max_hp()
	var spawn_position := Vector2(
		randf_range(172.0, ARENA_SIZE.x - 28.0),
		randf_range(172.0, ARENA_SIZE.y - 22.0)
	)
	enemies.append({
		"id": next_enemy_id,
		"position": spawn_position,
		"hp": float(hp),
		"max_hp": hp,
		"reward": enemy_reward(),
		"boss": is_boss(),
		"kind": randi_range(0, 2),
		"biome": biome_index(),
	})
	next_enemy_id += 1
	spawn_cooldown = 0.75
	changed.emit()

func _attack(target_index: int) -> void:
	if attack_cooldown > 0.0 or target_index < 0 or target_index >= enemies.size():
		return
	attack_cooldown = attack_interval()
	var dealt_damage := damage()
	var critical := randf() < crit_chance()
	if critical:
		dealt_damage *= 2
	enemies[target_index]["hp"] -= dealt_damage
	attack_landed.emit(int(enemies[target_index]["id"]), enemies[target_index]["position"], dealt_damage, critical)
	_remove_defeated_enemies()
	changed.emit()

func _remove_defeated_enemies() -> void:
	for index in range(enemies.size() - 1, -1, -1):
		if float(enemies[index]["hp"]) <= 0.0:
			_defeat_enemy(index)

func _defeat_enemy(index: int) -> void:
	var reward := int(enemies[index]["reward"])
	var was_boss := bool(enemies[index]["boss"])
	enemies.remove_at(index)
	gold += reward
	defeated_in_stage += 1
	quest_kills += 1
	_gain_exp(1 if not was_boss else 4)
	_try_drop_item(was_boss)
	if defeated_in_stage >= enemies_required():
		stage += 1
		defeated_in_stage = 0
		enemies.clear()
		spawn_cooldown = 0.35
	save_game()
	enemy_defeated.emit(reward)

func _gain_exp(amount: int) -> void:
	hero_exp += amount
	while hero_exp >= exp_required():
		hero_exp -= exp_required()
		hero_level += 1
		var skill_name := ""
		skill_name = skill_at(hero_level - 1)["name"]
		hero_leveled_up.emit(hero_level, skill_name)

func _try_drop_item(guaranteed: bool) -> void:
	if not guaranteed and randf() > 0.48:
		return
	var item_type: String = ITEM_TYPES.pick_random()
	add_item(item_type, 1)

func add_item(item_type: String, level: int, persist := true) -> void:
	var key := "%s:%d" % [item_type, level]
	inventory[key] = int(inventory.get(key, 0)) + 1
	item_dropped.emit(item_type, level)
	while int(inventory.get(key, 0)) >= 3:
		inventory[key] = int(inventory[key]) - 3
		level += 1
		key = "%s:%d" % [item_type, level]
		inventory[key] = int(inventory.get(key, 0)) + 1
		item_merged.emit(item_type, level)
	if persist:
		save_game()
	changed.emit()

func _enemy_attack() -> void:
	if enemy_attack_cooldown > 0.0:
		return
	enemy_attack_cooldown = 1.55
	var dealt_damage := maxi(1, 3 + stage)
	hero_hp -= dealt_damage
	hero_damaged.emit(dealt_damage)
	if hero_hp <= 0.0:
		hero_hp = hero_max_hp()
		player_position = Vector2(62, 250)
		manual_destination = player_position
		gold = maxi(0, gold - maxi(5, int(gold * 0.04)))
		save_game()
	changed.emit()

func _nearest_enemy_index() -> int:
	var nearest_index := -1
	var nearest_distance := INF
	for index in enemies.size():
		var distance := player_position.distance_to(enemies[index]["position"])
		if distance < nearest_distance:
			nearest_index = index
			nearest_distance = distance
	return nearest_index

func _move_towards(destination: Vector2, delta: float, stop_distance: float) -> void:
	var distance := player_position.distance_to(destination)
	if distance <= stop_distance:
		return
	player_position = player_position.move_toward(destination, minf(MOVE_SPEED * delta, distance - stop_distance))

func _has_enemy_in_range(distance: float) -> bool:
	for enemy in enemies:
		if player_position.distance_to(enemy["position"]) <= distance:
			return true
	return false

func _max_enemies_on_screen() -> int:
	return 1 if is_boss() else 3

func _calculate_offline_reward() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return
	var now := int(Time.get_unix_time_from_system())
	var saved_at := int(parsed.get("saved_at", now))
	pending_offline_seconds = clampi(now - saved_at, 0, MAX_OFFLINE_SECONDS)
	if pending_offline_seconds < 60:
		pending_offline_seconds = 0
		return
	var estimated_kills := float(pending_offline_seconds) / maxf(2.0, enemy_max_hp() / float(damage()) * attack_interval())
	pending_offline_gold = int(estimated_kills * enemy_reward() * 0.65)
