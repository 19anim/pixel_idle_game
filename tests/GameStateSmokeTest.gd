extends SceneTree

func _initialize() -> void:
	var game_state = preload("res://autoload/GameState.gd").new()

	game_state.stage = 1
	assert(not game_state.is_boss())
	assert(game_state.enemies_required() == 5)
	assert(game_state.enemy_max_hp() == 29)
	assert(game_state.enemy_reward() == 7)

	game_state.stage = 10
	assert(game_state.is_boss())
	assert(game_state.enemies_required() == 1)
	assert(game_state.enemy_max_hp() == 1024)
	assert(game_state.enemy_reward() == 204)
	assert(game_state.biome_name() == "Windswept Forest")
	game_state.stage = 11
	assert(game_state.biome_name() == "Crystal Cavern")
	game_state.stage = 21
	assert(game_state.biome_name() == "Sunken Ruins")

	game_state.damage_level = 3
	game_state.weapon_level = 2
	assert(game_state.damage() == 31)
	game_state.speed_level = 30
	assert(is_equal_approx(game_state.attack_interval(), 0.22))
	game_state.crit_level = 100
	assert(is_equal_approx(game_state.crit_chance(), 0.5))
	game_state.skill_level = 2
	assert(game_state.skill_damage() == 155)
	assert(is_equal_approx(game_state.skill_interval(), 7.4))

	game_state.set_auto_enabled(false)
	game_state.set_manual_destination(Vector2(-20, 500))
	assert(game_state.manual_destination == Vector2(24, 264))

	var attack_events := []
	var skill_events := []
	game_state.attack_landed.connect(func(enemy_id: int, _position: Vector2, dealt_damage: int, _critical: bool) -> void:
		attack_events.append([enemy_id, dealt_damage])
	)
	game_state.skill_landed.connect(func(enemy_id: int, _position: Vector2, dealt_damage: int) -> void:
		skill_events.append([enemy_id, dealt_damage])
	)
	game_state.enemies = [{
		"id": 99,
		"position": Vector2(48, 48),
		"hp": 1000.0,
		"max_hp": 1000,
		"reward": 1,
		"boss": false,
		"kind": 0,
	}]
	game_state.attack_cooldown = 0.0
	game_state._attack(0)
	assert(attack_events.size() == 1)
	game_state.player_position = Vector2(48, 48)
	game_state.skill_cooldown = 0.0
	game_state.use_skill()
	assert(skill_events.size() == 1)

	var hero_damage_events := []
	var potion_events := []
	game_state.hero_damaged.connect(func(dealt_damage: int) -> void:
		hero_damage_events.append(dealt_damage)
	)
	game_state.potion_used.connect(func(healed: int) -> void:
		potion_events.append(healed)
	)
	game_state.hero_hp = 50.0
	game_state.potion_cooldown = 0.0
	game_state.use_potion()
	assert(game_state.hero_hp > 50.0)
	assert(game_state.potion_cooldown == game_state.POTION_COOLDOWN)
	assert(potion_events.size() == 1)
	game_state.enemy_attack_cooldown = 0.0
	game_state._enemy_attack()
	assert(hero_damage_events.size() == 1)
	game_state.stage = 10
	assert(game_state.quest_reward() == 270)

	game_state.inventory.clear()
	game_state.add_item("Sword", 1, false)
	game_state.add_item("Sword", 1, false)
	game_state.add_item("Sword", 1, false)
	assert(game_state.equipped_item_level("Sword") == 2)
	game_state.add_item("Sword", 2, false)
	game_state.add_item("Sword", 2, false)
	assert(game_state.equipped_item_level("Sword") == 3)
	game_state.hero_level = 2
	game_state.active_skill_index = 0
	game_state.cycle_skill()
	assert(game_state.active_skill()["name"] == "Flame Arc")
	game_state.hero_level = 11
	assert(game_state.skill_at(10)["name"] == "Void Tempest +2")

	game_state.free()
	print("GameState smoke test passed")
	quit()
