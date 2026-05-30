# Pixel Idle RPG Handoff

## Project Status

Godot 4 portrait mobile idle RPG prototype. The project runs from `project.godot` and uses the compatibility renderer.

Current gameplay loop:

1. Hero automatically finds randomly spawned monsters, moves into attack range, and attacks.
2. Manual mode allows tap-to-move while basic attacks still trigger in range.
3. Monsters counterattack. The hero has HP and can use a cooldown potion.
4. Defeated monsters grant gold, EXP, quest progress, and a chance to drop equipment.
5. Three identical items at the same level automatically merge into one higher-level item.
6. Hero level-ups unlock one selectable skill per level.
7. Biome background, monster names, and monster palette change every 10 stages.

## Implemented Features

- Portrait UI at `390x844`.
- Local JSON save at `user://save.json`.
- Offline gold rewards capped at 8 hours.
- Auto and manual combat modes.
- Random monster spawn, hit range, boss stage every 10 stages.
- Five-frame hero walk and sword-attack strips.
- Five-frame slime, mushroom, and boss idle strips.
- Damage numbers, crit labels, hit flashes, skill effects, loot popups.
- Gold upgrades: weapon, skill, power, speed, crit.
- Hero HP, monster counterattacks, death penalty, potion cooldown.
- Repeatable hunt quest.
- Equipment: `Sword`, `Armor`, `Ring`.
- Recursive auto-merge: `3x item Lv.N -> 1x item Lv.N+1`.
- Automatic best-item bonuses: sword damage, armor HP, ring crit.
- Hero EXP, level-up, skill unlock, selectable active skill.
- Skill mastery variants after the authored skill list is exhausted.
- Biomes:
  - Stages `1-10`: `Windswept Forest`
  - Stages `11-20`: `Crystal Cavern`
  - Stages `21-30`: `Sunken Ruins`
  - Cycle repeats afterward.
- Functional tabs: `Growth`, `Items`, `Skills`, `Quest`, `Shop`.

## Important Files

- `autoload/GameState.gd`: gameplay state, combat, economy, save, items, skills, biome progression.
- `scenes/main/Main.gd`: runtime-built HUD, tabs, buttons, panels, notifications.
- `scenes/main/CombatView.gd`: arena rendering, sprite animation, biome background, combat effects.
- `tests/GameStateSmokeTest.gd`: headless gameplay smoke test.
- `assets/backgrounds/`: generated original forest, cave, and desert backgrounds.
- `assets/animations/`: generated original five-frame sprite strips.
- `README.md`: run instructions and feature summary.

## Known Limitations

- Cave and desert monsters currently reuse base animated monster strips with biome-specific names and tint. Create dedicated sprite sheets for each biome during the next polish pass.
- Inventory auto-equips the highest item level. There is no manual equip screen or item detail popup yet.
- The shop tab is placeholder text only.
- Offline rewards currently grant gold only, not item drops or EXP.
- Save migration is permissive but not versioned beyond defaults for missing fields.
- No Android export preset, signing setup, cloud save, IAP, ads, or analytics yet.
- Assets are prototype-quality generated originals. Final production art direction still needs review.

## Verification

Godot executable used on the original machine:

```powershell
D:\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe
```

Run smoke test:

```powershell
godot --headless --path . --script res://tests/GameStateSmokeTest.gd
```

Run the main scene headless for a longer runtime check:

```powershell
godot --headless --path . --quit-after 2400
```

Run visually:

```powershell
godot --editor --path .
```

Then press `F6` or `F5`.

## Verification Result Before Handoff

- Godot texture import passed.
- `GameStateSmokeTest.gd` passed.
- Main scene ran headless for `2400` frames without script errors.
- New cave and desert backgrounds were visually inspected.

## GitHub Transfer

This project was initialized as a local Git repository during handoff. The original machine did not have GitHub CLI installed and did not have a GitHub remote configured.

To push after creating an empty GitHub repository:

```powershell
git remote add origin <github-repository-url>
git push -u origin main
```

On the new machine:

```powershell
git clone <github-repository-url>
cd pixel_idle_rpg
godot --editor --path .
```

Open a new Codex thread and ask:

```text
Read HANDOFF.md and continue development from the current state.
```

## Recommended Next Work

1. Add dedicated cave and desert monster sprite strips.
2. Build a real inventory panel with item cards, rarity, manual equip, and merge feedback.
3. Add dedicated visual effects per active skill.
4. Add an Android export preset and test on a physical device.

