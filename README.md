# Pixel Idle RPG

Small Godot 4 vertical slice for a portrait mobile idle RPG.

## Included

- Random enemy spawning, movement, attack range, and a boss every 10 stages.
- Auto mode for idle play and manual mode with tap-to-move controls.
- Gold rewards, weapon enhancement, Blade Wave skill upgrades, and stat upgrades.
- Local JSON save file in `user://save.json`.
- Offline gold estimation capped at 8 hours.
- Original pixel-art forest background and character sprites under `assets/`.
- Procedural idle, movement, attack, hit-flash, skill, and floating damage animations.
- Five-frame sprite strips for hero walking, hero sword attacks, and monster idle cycles.
- Hero HP, monster counterattacks, potion cooldown, and repeatable monster-defeat quests.
- Equipment loot with recursive three-of-a-kind auto-merging and automatic best-item bonuses.
- Hero EXP with one skill unlock per level and selectable active skills.
- Forest, crystal cave, and desert ruin biomes rotating every 10 stages.

## Run

1. Install Godot 4.x.
2. Import `project.godot` from this directory.
3. Press `F6` or `F5` in the Godot editor.

The project uses the compatibility renderer to keep the first Android build broadly compatible. Android export setup can be added after the vertical slice has been reviewed.

## Controls

- `AUTO: ON`: the hero finds monsters, moves into attack range, attacks, and casts Blade Wave automatically.
- `MANUAL`: tap or click the field to move the hero. Basic attacks still trigger when a monster enters attack range.
- `BLADE WAVE`: manually cast the area skill when it is ready.
- `POTION`: restore HP after taking damage. The potion has a cooldown.
- `QUEST`: claim a gold reward after defeating enough monsters.
- `Items`: inspect automatically merged and equipped loot.
- `Skills`: inspect unlocked skills and select the next active skill.
- Upgrade buttons enhance the weapon, Blade Wave, power, attack speed, and critical chance.

## Smoke test

With the Godot executable available in `PATH`, run:

```powershell
godot --headless --path . --script res://tests/GameStateSmokeTest.gd
```
