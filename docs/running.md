# Running, testing and looking at things

The one doc that is about the code. Everything else in `docs/` is design; how a thing is built is
said in its own file's header.

## Rules for the code (decided 2026-11-26, extended 2026-12-02)

- **Tests before game logic.** Every rule is tested headless before a scene uses it. Pure logic
  lives under `systems/`, its tests under `tests/`.
- **Test names say the rule:** `when_<situation>_then_<outcome>`. A failed check says what it found.
- **One responsibility a file**, in the folder you would look for it first.
- **Numbers at the top** of a file or in a data table, never inline in a function.
- **Nothing unused.** No function, constant, asset or doc that nothing reaches; git keeps the history.
- **Read like English.** Comments only for what the code cannot say: a class gets a short header,
  a line a note only for a reason or a unit.
- **A map fault becomes a rule** every map is held to, not a one-off fix.

## Commands

Godot is `C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe` (`godot` below); Blender 5.3 runs
the forge.

| To | Run |
|---|---|
| Play | `godot --path .` |
| Run the tests (all, or those matching) | `sh tools/test.sh [filter]` |
| Hold the map to its rules | `sh tools/check_map.sh` |
| Prove a change left the fighters as they were | `sh tools/replay.sh [seed] [seconds]` before and after, and diff: a raid from one seed prints the same lines on the same code |
| Prove a change left the director as it was | `godot --headless --path . -s tools/director_digest.gd` before and after, and diff |
| Lay the map again after changing it | `python tools/lay_out_world.py` |
| Forge worn pieces, world pieces, goods | `blender --background --python forge/wardrobe.py -- assets/people a,b` (`forge/works.py`, `forge/goods.py`, `forge/house.py` with `assets/world`), then `godot --headless --path . --import` |
| Bake item pictures | `godot --path . -s tools/bake_item_pictures.gd -- --only=a,b` |
| Co-op on one machine | `godot --path . -- --host --name=Hal` and `godot --path . -- --save=guest --join=127.0.0.1 --name=Wat` |

## Looking at things

Add `--no-save` always, and `--shot=out.png --wait=40` for a picture (`--every=30` for several).

| Scene | Useful options |
|---|---|
| `scenes/raid.tscn` | `--at=x,z --face=deg`, `--still`, `--above=metres [--look=x,z]`, `--no-hud`, `--open=<container>\|kit\|body`, `--seed=N`, `--trace`, `--hurt`, `--map`, `--pause`, `--rules` |
| the holy war, in a raid | `--war=open\|order:3\|mamluks:5\|over` (also `order:3:offered`, `order:6:assault`, `order:6:owed`, `order:6:castle`), `--speak=order\|mamluks`, `--press=take,hand,gear,castle,close,burn`, `--carry=bread:6` |
| `scenes/arena.tscn` | `--time=day`, `--weapon=`, `--duel`, `--faction=<side> --versus=<side> --rounds=N`, `--style=<gang> --muster=N [--boss] [--backs]`; headless with `--fixed-fps 60` before `--path` it runs about twelve times faster |
| `scenes/body_check.tscn` | `--clips=`, `--outfits=a+b+c`, `--turn=`, `--looks=`, `--busts`, `--captive=<id>` |
| `scenes/world_check.tscn` | `--piece=barn --turns=35,215`, `--row=a,b,c --gap=`, `--far=`, `--height=`, `--look=` |
| `scenes/village_check.tscn` | `--walk`, `--from=x,z --height=` |
| `scenes/face_check.tscn`, `gear_check.tscn`, `view_check.tscn` | `--only=<id> --mood=<m>`; `--shields` |
| `scenes/camp.tscn` | `--tab=kit\|traders\|quests\|journey\|works\|you\|raid`, `--trader=<id>`, `--talk=<trader>`, `--intro-page=N`, `--new-game` |

Sheets: `sh tools/wardrobe_sheet.sh [piece]`, `sh tools/faces_sheet.sh`,
`godot --path . -s tools/war_windows_sheet.gd`.
