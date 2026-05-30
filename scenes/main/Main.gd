extends Control

const CombatView = preload("res://scenes/main/CombatView.gd")

var stage_label: Label
var gold_label: Label
var power_label: Label
var hp_bar: ProgressBar
var progress_label: Label
var mode_button: Button
var potion_button: Button
var skill_button: Button
var quest_button: Button
var damage_button: Button
var speed_button: Button
var crit_button: Button
var weapon_button: Button
var skill_upgrade_button: Button
var toast_label: Label
var offline_panel: PanelContainer
var offline_label: Label
var upgrades: GridContainer
var info_panel: PanelContainer
var info_label: Label
var cycle_skill_button: Button
var active_tab := "Growth"

func _ready() -> void:
	_build_ui()
	GameState.changed.connect(_refresh)
	GameState.enemy_defeated.connect(_on_enemy_defeated)
	GameState.offline_reward_claimed.connect(_on_offline_claimed)
	GameState.skill_used.connect(_on_skill_used)
	GameState.hero_damaged.connect(_on_hero_damaged)
	GameState.potion_used.connect(_on_potion_used)
	GameState.quest_claimed.connect(_on_quest_claimed)
	GameState.item_dropped.connect(_on_item_dropped)
	GameState.item_merged.connect(_on_item_merged)
	GameState.hero_leveled_up.connect(_on_hero_leveled_up)
	_refresh()

func _process(delta: float) -> void:
	GameState.tick(delta)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameState.save_game()

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("#101827")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 5)
	root.offset_left = 12
	root.offset_top = 10
	root.offset_right = -12
	root.offset_bottom = -8
	add_child(root)

	var profile := HBoxContainer.new()
	root.add_child(profile)
	var title := _new_label("SWORDKEEPER", 19)
	title.add_theme_color_override("font_color", Color("#ffd166"))
	profile.add_child(title)
	profile.add_spacer(true)
	power_label = _new_label("", 15)
	power_label.add_theme_color_override("font_color", Color("#8ce99a"))
	profile.add_child(power_label)

	var top_bar := HBoxContainer.new()
	root.add_child(top_bar)
	stage_label = _new_label("", 16)
	gold_label = _new_label("", 16)
	top_bar.add_child(stage_label)
	top_bar.add_spacer(true)
	var crystal_label := _new_label("GEMS  5", 16)
	crystal_label.add_theme_color_override("font_color", Color("#74c0fc"))
	top_bar.add_child(crystal_label)
	top_bar.add_spacer(true)
	top_bar.add_child(gold_label)

	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(0, 15)
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", _bar_style(Color("#351515")))
	hp_bar.add_theme_stylebox_override("fill", _bar_style(Color("#e03131")))
	root.add_child(hp_bar)

	var arena := PanelContainer.new()
	arena.custom_minimum_size = Vector2(0, 360)
	_style_panel(arena, Color("#1c2c38"), Color("#4dabf7"))
	root.add_child(arena)
	arena.add_child(CombatView.new())

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 6)
	root.add_child(controls)
	mode_button = _new_action_button(Vector2(88, 44), Color("#2b8a3e"), _toggle_mode)
	potion_button = _new_action_button(Vector2(92, 44), Color("#1971c2"), GameState.use_potion)
	skill_button = _new_action_button(Vector2(0, 44), Color("#c92a2a"), GameState.use_skill)
	skill_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(mode_button)
	controls.add_child(potion_button)
	controls.add_child(skill_button)

	progress_label = _new_label("", 13)
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(progress_label)

	quest_button = Button.new()
	quest_button.custom_minimum_size = Vector2(0, 32)
	quest_button.add_theme_font_size_override("font_size", 12)
	_style_button(quest_button, Color("#a61e4d"))
	quest_button.pressed.connect(GameState.claim_quest)
	root.add_child(quest_button)

	upgrades = GridContainer.new()
	upgrades.columns = 3
	upgrades.add_theme_constant_override("h_separation", 5)
	upgrades.add_theme_constant_override("v_separation", 5)
	root.add_child(upgrades)
	weapon_button = _new_upgrade_button(GameState.buy_weapon)
	skill_upgrade_button = _new_upgrade_button(GameState.buy_skill)
	damage_button = _new_upgrade_button(GameState.buy_damage)
	speed_button = _new_upgrade_button(GameState.buy_speed)
	crit_button = _new_upgrade_button(GameState.buy_crit)
	upgrades.add_child(weapon_button)
	upgrades.add_child(skill_upgrade_button)
	upgrades.add_child(damage_button)
	upgrades.add_child(speed_button)
	upgrades.add_child(crit_button)

	info_panel = PanelContainer.new()
	info_panel.custom_minimum_size = Vector2(0, 89)
	_style_panel(info_panel, Color("#202b3c"), Color("#495057"))
	root.add_child(info_panel)
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 3)
	info_panel.add_child(info_box)
	info_label = _new_label("", 12)
	info_box.add_child(info_label)
	cycle_skill_button = _new_action_button(Vector2(0, 25), Color("#5f3dc4"), GameState.cycle_skill)
	cycle_skill_button.text = "NEXT ACTIVE SKILL"
	info_box.add_child(cycle_skill_button)

	toast_label = _new_label("", 13)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_color_override("font_color", Color("#8ce99a"))
	root.add_child(toast_label)

	var navigation := HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("separation", 4)
	root.add_child(navigation)
	for tab in ["Growth", "Items", "Skills", "Quest", "Shop"]:
		var tab_button := Button.new()
		tab_button.text = tab
		tab_button.custom_minimum_size = Vector2(69, 34)
		tab_button.add_theme_font_size_override("font_size", 10)
		_style_button(tab_button, Color("#364fc7") if tab == "Growth" else Color("#343a40"))
		tab_button.pressed.connect(_select_tab.bind(tab))
		navigation.add_child(tab_button)

	offline_panel = PanelContainer.new()
	offline_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offline_panel.custom_minimum_size = Vector2(320, 180)
	_style_panel(offline_panel, Color("#1c2c38"), Color("#ffd166"))
	add_child(offline_panel)
	var offline_box := VBoxContainer.new()
	offline_box.alignment = BoxContainer.ALIGNMENT_CENTER
	offline_box.add_theme_constant_override("separation", 14)
	offline_panel.add_child(offline_box)
	var offline_title := _new_label("WELCOME BACK", 22)
	offline_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offline_box.add_child(offline_title)
	offline_label = _new_label("", 16)
	offline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offline_box.add_child(offline_label)
	var claim_button := _new_action_button(Vector2(0, 48), Color("#e67700"), GameState.claim_offline_reward)
	claim_button.text = "CLAIM GOLD"
	offline_box.add_child(claim_button)

func _refresh() -> void:
	stage_label.text = "STAGE %d" % GameState.stage
	gold_label.text = "%d GOLD" % GameState.gold
	power_label.text = "POWER  %d" % GameState.damage()
	hp_bar.max_value = GameState.hero_max_hp()
	hp_bar.value = GameState.hero_hp
	progress_label.text = "%s  |  %s  |  Lv.%d EXP %d/%d" % [GameState.biome_name(), "BOSS" if GameState.is_boss() else "FIELD", GameState.hero_level, GameState.hero_exp, GameState.exp_required()]
	mode_button.text = "AUTO ON" if GameState.auto_enabled else "MANUAL"
	potion_button.text = "POTION" if GameState.potion_cooldown <= 0.0 else "POTION %.0fs" % GameState.potion_cooldown
	potion_button.disabled = GameState.potion_cooldown > 0.0 or GameState.hero_hp >= GameState.hero_max_hp()
	skill_button.text = String(GameState.active_skill()["name"]) if GameState.skill_cooldown <= 0.0 else "SKILL %.1fs" % GameState.skill_cooldown
	skill_button.disabled = GameState.skill_cooldown > 0.0
	quest_button.text = "CLAIM QUEST  +%d GOLD" % GameState.quest_reward() if GameState.quest_kills >= GameState.QUEST_TARGET else "QUEST  Defeat monsters  %d / %d" % [GameState.quest_kills, GameState.QUEST_TARGET]
	quest_button.disabled = GameState.quest_kills < GameState.QUEST_TARGET
	weapon_button.text = "Weapon %d\n%d G" % [GameState.weapon_level, GameState.weapon_upgrade_cost()]
	skill_upgrade_button.text = "Skill %d\n%d G" % [GameState.skill_level, GameState.skill_upgrade_cost()]
	damage_button.text = "Power %d\n%d G" % [GameState.damage_level, GameState.damage_upgrade_cost()]
	speed_button.text = "Speed %d\n%d G" % [GameState.speed_level, GameState.speed_upgrade_cost()]
	crit_button.text = "Crit %d\n%d G" % [GameState.crit_level, GameState.crit_upgrade_cost()]
	weapon_button.disabled = GameState.gold < GameState.weapon_upgrade_cost()
	skill_upgrade_button.disabled = GameState.gold < GameState.skill_upgrade_cost()
	damage_button.disabled = GameState.gold < GameState.damage_upgrade_cost()
	speed_button.disabled = GameState.gold < GameState.speed_upgrade_cost()
	crit_button.disabled = GameState.gold < GameState.crit_upgrade_cost()
	offline_panel.visible = GameState.pending_offline_gold > 0
	offline_label.text = "While away for %s,\nyour hero earned %d gold." % [_format_time(GameState.pending_offline_seconds), GameState.pending_offline_gold]
	_refresh_tab()

func _select_tab(tab: String) -> void:
	active_tab = tab
	_refresh_tab()

func _refresh_tab() -> void:
	upgrades.visible = active_tab == "Growth"
	info_panel.visible = active_tab != "Growth"
	cycle_skill_button.visible = active_tab == "Skills"
	match active_tab:
		"Items":
			info_label.text = "AUTO-EQUIPPED BEST ITEMS\n" + GameState.inventory_summary()
		"Skills":
			info_label.text = "UNLOCK ONE SKILL EACH HERO LEVEL\n" + GameState.skills_summary()
		"Quest":
			info_label.text = "REPEATABLE HUNT\nDefeat %d monsters and claim gold.\nCurrent progress: %d / %d" % [GameState.QUEST_TARGET, GameState.quest_kills, GameState.QUEST_TARGET]
		"Shop":
			info_label.text = "SHOP\nComing next: summon chests and gold bundles."
		_:
			info_label.text = ""

func _toggle_mode() -> void:
	GameState.set_auto_enabled(not GameState.auto_enabled)
	toast_label.text = "Tap the field to move." if not GameState.auto_enabled else "Auto battle enabled."

func _on_enemy_defeated(reward: int) -> void:
	toast_label.text = "Enemy defeated  +%d gold" % reward

func _on_offline_claimed(reward: int, _elapsed_seconds: int) -> void:
	toast_label.text = "Offline reward claimed  +%d gold" % reward

func _on_skill_used() -> void:
	toast_label.text = "Blade Wave!"

func _on_hero_damaged(damage: int) -> void:
	toast_label.text = "Hero hit  -%d HP" % damage

func _on_potion_used(healed: int) -> void:
	toast_label.text = "Potion restored  +%d HP" % healed

func _on_quest_claimed(reward: int) -> void:
	toast_label.text = "Quest completed  +%d gold" % reward

func _on_item_dropped(item_type: String, level: int) -> void:
	toast_label.text = "Loot: %s Lv.%d" % [item_type, level]

func _on_item_merged(item_type: String, level: int) -> void:
	toast_label.text = "Merged: %s Lv.%d" % [item_type, level]

func _on_hero_leveled_up(level: int, skill_name: String) -> void:
	toast_label.text = "Hero Lv.%d  New skill: %s" % [level, skill_name] if not skill_name.is_empty() else "Hero reached Lv.%d" % level

func _new_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("#f1f3f5"))
	return label

func _new_action_button(size: Vector2, color: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = size
	button.add_theme_font_size_override("font_size", 12)
	_style_button(button, color)
	button.pressed.connect(callback)
	return button

func _new_upgrade_button(callback: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(116, 42)
	button.add_theme_font_size_override("font_size", 11)
	_style_button(button, Color("#495057"))
	button.pressed.connect(callback)
	return button

func _style_button(button: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.border_color = color.lightened(0.24)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(7)
	var hover := normal.duplicate()
	hover.bg_color = color.lightened(0.12)
	var pressed := normal.duplicate()
	pressed.bg_color = color.darkened(0.16)
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#2b3038")
	disabled.border_color = Color("#495057")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)

func _style_panel(panel: PanelContainer, color: Color, border: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)

func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	return style

func _format_time(seconds: int) -> String:
	var hours := seconds / 3600
	var minutes := (seconds % 3600) / 60
	return "%dh %02dm" % [hours, minutes]
