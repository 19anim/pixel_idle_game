extends Control

const FOREST_BACKGROUND := preload("res://assets/backgrounds/forest-clearing.png")
const CAVE_BACKGROUND := preload("res://assets/backgrounds/crystal-cave.png")
const DESERT_BACKGROUND := preload("res://assets/backgrounds/desert-ruins.png")
const HERO_TEXTURE := preload("res://assets/sprites/hero.png")
const SLIME_TEXTURE := preload("res://assets/sprites/slime.png")
const MUSHROOM_TEXTURE := preload("res://assets/sprites/mushroom.png")
const BOSS_TEXTURE := preload("res://assets/sprites/boss-slime.png")
const HERO_WALK_STRIP := preload("res://assets/animations/hero-walk-strip.png")
const HERO_ATTACK_STRIP := preload("res://assets/animations/hero-attack-strip.png")
const SLIME_IDLE_STRIP := preload("res://assets/animations/slime-idle-strip.png")
const MUSHROOM_IDLE_STRIP := preload("res://assets/animations/mushroom-idle-strip.png")
const BOSS_IDLE_STRIP := preload("res://assets/animations/boss-idle-strip.png")

const FRAME_COUNT := 5
const HERO_SCALE := 0.16
const SLIME_SCALE := 0.14
const MUSHROOM_SCALE := 0.14
const BOSS_SCALE := 0.18

var animation_time := 0.0
var previous_player_position := Vector2.ZERO
var player_velocity := Vector2.ZERO
var hero_attack_time := 0.0
var hero_skill_time := 0.0
var hit_flash_times: Dictionary = {}
var damage_numbers: Array[Dictionary] = []
var loot_popups: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)
	GameState.attack_landed.connect(_on_attack_landed)
	GameState.skill_landed.connect(_on_skill_landed)
	GameState.skill_used.connect(_on_skill_used)
	GameState.item_dropped.connect(_on_item_dropped)
	previous_player_position = GameState.player_position

func _process(delta: float) -> void:
	animation_time += delta
	hero_attack_time = maxf(0.0, hero_attack_time - delta)
	hero_skill_time = maxf(0.0, hero_skill_time - delta)
	player_velocity = (GameState.player_position - previous_player_position) / maxf(delta, 0.001)
	previous_player_position = GameState.player_position
	for enemy_id in hit_flash_times.keys():
		hit_flash_times[enemy_id] = maxf(0.0, float(hit_flash_times[enemy_id]) - delta)
		if hit_flash_times[enemy_id] <= 0.0:
			hit_flash_times.erase(enemy_id)
	for number in damage_numbers:
		number["age"] += delta
	for index in range(damage_numbers.size() - 1, -1, -1):
		if damage_numbers[index]["age"] >= 0.75:
			damage_numbers.remove_at(index)
	for loot in loot_popups:
		loot["age"] += delta
	for index in range(loot_popups.size() - 1, -1, -1):
		if loot_popups[index]["age"] >= 1.4:
			loot_popups.remove_at(index)
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(_biome_background(), Rect2(Vector2.ZERO, get_rect().size), false)
	draw_rect(Rect2(0, 0, get_rect().size.x, 62), Color(0.03, 0.08, 0.12, 0.38))
	var sorted_enemies := GameState.enemies.duplicate()
	sorted_enemies.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return left["position"].y < right["position"].y)
	var hero_drawn := false
	for enemy in sorted_enemies:
		if not hero_drawn and enemy["position"].y > GameState.player_position.y:
			_draw_hero(GameState.player_position)
			hero_drawn = true
		_draw_enemy(enemy)
	if not hero_drawn:
		_draw_hero(GameState.player_position)
	if GameState.skill_effect_time > 0.0:
		_draw_skill_effect()
	for number in damage_numbers:
		_draw_damage_number(number)
	for loot in loot_popups:
		_draw_loot_popup(loot)

func _draw_hero(origin: Vector2) -> void:
	var moving := player_velocity.length() > 4.0
	var bob_speed := 15.0 if moving else 6.0
	var bob_height := 3.5 if moving else 1.4
	var bob := absf(sin(animation_time * bob_speed)) * bob_height
	var rotation := sin(animation_time * bob_speed) * 0.025 if moving else 0.0
	var squash := Vector2(1.04, 0.96) if moving and sin(animation_time * bob_speed) > 0.0 else Vector2.ONE
	var lunge := Vector2.ZERO
	if hero_attack_time > 0.0:
		var attack_progress := 1.0 - hero_attack_time / 0.22
		lunge.x = sin(attack_progress * PI) * 15.0
		rotation -= sin(attack_progress * PI) * 0.13
	if hero_skill_time > 0.0:
		var skill_progress := 1.0 - hero_skill_time / 0.35
		rotation += sin(skill_progress * TAU) * 0.18
	var position := origin + Vector2(0, -bob) + lunge
	_draw_shadow(origin, Vector2(54, 12))
	if hero_attack_time > 0.0:
		var attack_frame := mini(FRAME_COUNT - 1, int((1.0 - hero_attack_time / 0.22) * FRAME_COUNT))
		_draw_strip_frame(HERO_ATTACK_STRIP, attack_frame, position + Vector2(0, 5), HERO_SCALE, rotation, squash)
	elif moving:
		var walk_frame := int(animation_time * 10.0) % FRAME_COUNT
		_draw_strip_frame(HERO_WALK_STRIP, walk_frame, position + Vector2(0, 5), HERO_SCALE, rotation, squash)
	else:
		_draw_centered_texture(HERO_TEXTURE, position + Vector2(0, 5), 0.22, rotation, squash)

func _draw_enemy(enemy: Dictionary) -> void:
	var origin: Vector2 = enemy["position"]
	var boss: bool = enemy["boss"]
	var texture: Texture2D
	var scale: float
	if boss:
		texture = BOSS_IDLE_STRIP
		scale = BOSS_SCALE
	elif int(enemy["kind"]) == 1:
		texture = MUSHROOM_IDLE_STRIP
		scale = MUSHROOM_SCALE
	else:
		texture = SLIME_IDLE_STRIP
		scale = SLIME_SCALE
	var bounce := absf(sin(animation_time * (4.0 if boss else 6.5) + int(enemy["id"]))) * (3.0 if boss else 2.0)
	var squash := Vector2(1.04, 0.96) if bounce > 1.0 else Vector2.ONE
	var flash := float(hit_flash_times.get(enemy["id"], 0.0)) > 0.0
	_draw_shadow(origin, Vector2(46, 11) if not boss else Vector2(82, 16))
	var idle_frame := int(animation_time * (5.0 if boss else 7.0) + int(enemy["id"])) % FRAME_COUNT
	var tint := _enemy_tint(int(enemy["biome"]))
	if flash:
		tint = Color("#ff8787")
	_draw_strip_frame(texture, idle_frame, origin + Vector2(0, -bounce), scale, 0.0, squash, tint)
	var hp_ratio := clampf(float(enemy["hp"]) / float(enemy["max_hp"]), 0.0, 1.0)
	var bar_width := 50.0 if not boss else 82.0
	var bar_y := origin.y - texture.get_height() * scale - 10.0 - bounce
	draw_rect(Rect2(origin.x - bar_width / 2.0, bar_y, bar_width, 5), Color("#351515"))
	draw_rect(Rect2(origin.x - bar_width / 2.0 + 1, bar_y + 1, (bar_width - 2) * hp_ratio, 3), Color("#ff5252"))
	draw_string(ThemeDB.fallback_font, Vector2(origin.x - bar_width / 2.0, bar_y - 3.0), GameState.monster_name(int(enemy["kind"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f8f9fa"))

func _draw_centered_texture(texture: Texture2D, ground_position: Vector2, scale: float, rotation := 0.0, squash := Vector2.ONE, tint := Color.WHITE) -> void:
	var size := texture.get_size() * scale
	var transform := Transform2D(rotation, ground_position)
	transform = transform.scaled(squash)
	draw_set_transform_matrix(transform)
	draw_texture_rect(texture, Rect2(-size.x / 2.0, -size.y, size.x, size.y), false, tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_strip_frame(texture: Texture2D, frame: int, ground_position: Vector2, scale: float, rotation := 0.0, squash := Vector2.ONE, tint := Color.WHITE) -> void:
	var frame_width := texture.get_width() / float(FRAME_COUNT)
	var frame_size := Vector2(frame_width, texture.get_height())
	var size := frame_size * scale
	var transform := Transform2D(rotation, ground_position)
	transform = transform.scaled(squash)
	draw_set_transform_matrix(transform)
	draw_texture_rect_region(texture, Rect2(-size.x / 2.0, -size.y, size.x, size.y), Rect2(frame * frame_width, 0, frame_width, texture.get_height()), tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_shadow(origin: Vector2, size: Vector2) -> void:
	draw_set_transform(origin, 0.0, Vector2(size.x / size.y, 1.0))
	draw_circle(Vector2.ZERO, size.y / 2.0, Color(0.0, 0.0, 0.0, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_skill_effect() -> void:
	var pulse := 1.0 + sin(animation_time * 24.0) * 0.05
	var radius := float(GameState.active_skill()["range"])
	draw_arc(GameState.player_position, radius * pulse, 0.0, TAU, 32, Color("#ffe066"), 4.0)
	draw_arc(GameState.player_position, (radius - 9.0) * pulse, 0.0, TAU, 32, Color(1.0, 0.84, 0.25, 0.62), 2.0)
	for index in 6:
		var angle := animation_time * 8.0 + float(index) / 6.0 * TAU
		var position := GameState.player_position + Vector2.from_angle(angle) * 76.0
		draw_circle(position, 4.0, Color("#fff3bf"))

func _biome_background() -> Texture2D:
	match GameState.biome_index():
		1:
			return CAVE_BACKGROUND
		2:
			return DESERT_BACKGROUND
		_:
			return FOREST_BACKGROUND

func _enemy_tint(biome: int) -> Color:
	match biome:
		1:
			return Color("#b197fc")
		2:
			return Color("#ffd43b")
		_:
			return Color.WHITE

func _draw_damage_number(number: Dictionary) -> void:
	var age: float = number["age"]
	var position: Vector2 = number["position"] + Vector2(0, -32.0 - age * 38.0)
	var color := Color("#ffe066") if number["critical"] else Color.WHITE
	var label := "CRIT %d" % number["damage"] if number["critical"] else str(number["damage"])
	draw_string(ThemeDB.fallback_font, position, label, HORIZONTAL_ALIGNMENT_CENTER, -1, 17 if number["critical"] else 14, color)

func _draw_loot_popup(loot: Dictionary) -> void:
	var age: float = loot["age"]
	var position := Vector2(176, 230 - age * 24.0)
	var color := Color("#ffd43b") if loot["type"] == "Sword" else Color("#74c0fc") if loot["type"] == "Armor" else Color("#da77f2")
	draw_circle(position, 9.0, color)
	draw_string(ThemeDB.fallback_font, position + Vector2(14, 5), "%s Lv.%d" % [loot["type"], loot["level"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

func _on_attack_landed(enemy_id: int, position: Vector2, damage: int, critical: bool) -> void:
	hero_attack_time = 0.22
	hit_flash_times[enemy_id] = 0.16
	damage_numbers.append({"position": position, "damage": damage, "critical": critical, "age": 0.0})

func _on_skill_landed(enemy_id: int, position: Vector2, damage: int) -> void:
	hit_flash_times[enemy_id] = 0.22
	damage_numbers.append({"position": position, "damage": damage, "critical": false, "age": 0.0})

func _on_skill_used() -> void:
	hero_skill_time = 0.35

func _on_item_dropped(item_type: String, level: int) -> void:
	loot_popups.append({"type": item_type, "level": level, "age": 0.0})

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		GameState.set_manual_destination(event.position)
	if event is InputEventScreenTouch and event.pressed:
		GameState.set_manual_destination(event.position)
