# A map four times the size, on one PC

What a raid costs today, what a map four times the area would cost, whether a separate headless
server would help, and the order to make it affordable in. Measured 2026-12-05 on the user's PC
(24 threads), Godot 4.7.2, map `dunmere` (180 m × 180 m).

**Status: steps 1 and 2 built (2026-12-07, branch `world-redesign`); the rest Proposed.** The
measurements below this note are of the old 180 m map. What the wider map showed, and what was
done about it, is in "The wider map, 2026-12-07" at the end.

## How it was measured

`--perf` (new, `game/raid/scene/raid_perf.gd`) prints a `PERF` line every ten seconds of raid and a
`PERF SUM` when the raid ends: the time per physics frame and where it went, the men standing, how
many of them are near the player, the torches they carry. Run headless with `--fixed-fps 30`, the
frames follow each other as fast as the machine can work them, so the time between physics frames
is what the raid costs the CPU. A raid has 60 physics frames a second, so a frame has 16.7 ms to
run in real time.

```sh
Godot_console.exe --headless --path . --fixed-fps 30 --quit-after 12000 res://scenes/raid.tscn -- \
  --no-save --at=86,86 --still --seed=N --log-name=NAME --perf [--all-bodies] [--body-range=M]
```

`--all-bodies` keeps today's behaviour (every party has bodies wherever it is), for comparison.
`--body-range=M` changes the prototype's reach from a player (130 m by default).

Each seed's three modes ran side by side, so they shared the same load on the machine. Times from
one run to another differ by up to 30% with the same men standing, so read the times as rough and
the counts of men as exact.

## Where a frame goes today

Three 300 s raids, seeds 1–3, the player standing still at (86, 86), which is a corner of the map.
Times are the mean ms per physics frame; the real-time budget is 16.7 ms.

| Mode | Frame | Men's minds | Director | Bridge | Rest | Men on average (peak) | Body-seconds |
|---|---|---|---|---|---|---|---|
| Today: every party has bodies (`--all-bodies`) | 6.34 | 4.27 | 0.01 | 0.16 | 1.91 | 22.3 (32) | 6,802 |
| Bodies within 130 m (the prototype) | 4.62 | 2.88 | 0.01 | 0.13 | 1.60 | 14.7 (26) | 4,473 (−34%) |
| Bodies within 65 m (as the 4× map would be) | 2.88 | 1.50 | 0.01 | 0.11 | 1.26 | 6.7 (21) | 2,133 (−69%) |

The per-seed frame times run from 5.0 to 8.2 ms with every party bodied, from 4.5 to 4.9 ms at
130 m, and from 2.6 to 3.3 ms at 65 m.

- **Men's minds** is every man's own frame (`Raider._physics_process`): his senses, finding his way,
  fighting.
- **Rest** is everything else in the frame: the physics step, animation and skeletons, the scene's
  own work.
- **Body-seconds** adds up every man standing, each second of the raid.

What the numbers say:

- **Nearly all the cost is men with bodies.** Across the three modes, a frame costs about
  1.4 ms plus 0.22 ms for each man standing. About 0.18 ms of each man's share is his mind; the
  rest is his physics and his animated skeleton.
- **The director is next to free**, at 0.01 ms a frame. So is the bridge, at 0.1–0.2 ms. The
  working theory is right.
- **Today about a quarter of the men standing have no need to be there.** With every party
  bodied, 5–6 of the 21–25 men on average are farther than 160 m from the player and not near any
  party they could fight.
- **Building the raid takes 5.5–6 s.** The walk grid (518,400 cells) takes about 1 s of that.

### The 4× map: the 65 m row

A 130 m reach on a map four times the area covers about the same share of the map as 65 m does on
this one, so the 65 m row is the nearest stand-in for the big map. Suppose the parties grow with
the area, four times as many on four times the ground. Then:

- **With every party bodied**, about 4 × 22 ≈ 90 men would stand on average and 130 at the peak.
  That is about 1.4 + 0.22 × 90 ≈ 21 ms a frame, and about 30 ms at the peak. This is past the
  16.7 ms budget before anything is drawn.
- **With bodies only near players and fights**, the men near the player stay about the same as
  today, because the density of men is unchanged. Only the far fights grow, four times over.
  From the 130 m row (10 near the player, 3 for fights and foes) that gives about 10 + 4 × 3
  ≈ 22–30 men, so about 6–8 ms a frame. Four players spread over the map would add their own
  circles.

### Drawing (windowed, `--max-fps 30`, seed 2, 80 s)

| Mode | Men | Draw calls | Objects drawn | Render CPU ms | GPU ms a drawn frame |
|---|---|---|---|---|---|
| Every party has bodies | 34 | 2,026 | 3,350 | 2.87 | 14.2 |
| Bodies within 65 m | 7 | 1,528 | 2,758 | 1.72 | 14.1 |

Fewer men means a quarter fewer draw calls and less render CPU, but the GPU time does not move.
It goes on the world: the directional shadows (an 8192 map), the volumetric fog, MSAA, and the
village and forest. At 14 ms for one drawn frame, the GPU would be near its limit at 60 fps
already. A map four times the area, with more of it in view, makes the world in tiles with
visibility ranges (plan step 4) the drawing side's main lever. The men are not.

## Verdict on a separate headless server

**It does not pay.** The working theory holds.

- **The server would still carry nearly all the cost.** The director's own planning costs
  about 0.01 ms a frame. Nearly all the time goes on men with bodies: their minds, their movement
  and collisions, and their animated skeletons. A man's skeleton has to be animated wherever he
  fights, because blows land on hit zones attached to his bones. Every fight is fought in 3D, so
  a server would run the same physics and skeletons the game runs now. The only thing it would
  drop is drawing.
- **The player's game would still need its own copy of the nearby men.** It would draw them as
  puppets with animated skeletons of their own. The nearby men would then be animated twice on one
  PC, and their poses sent between the two processes many times a second.
- **Co-op already works this way.** The host runs the raid and the guests draw puppets. A server on
  the same PC would make the host a guest of a second copy of themselves, which costs more in total
  and adds a second save and run to keep in step.
- **What a second process would buy is a second core.** Godot can give that more cheaply inside one
  process:
  - draw on its own thread (`rendering/driver/threads/thread_model` set to Separate);
  - run physics on its own thread (`physics/3d/run_on_separate_thread`);
  - move the men's thinking onto `WorkerThreadPool` later, if it is still needed.

  Each of these is a setting or a contained change, not a second program.

A dedicated server is worth considering only when the host's own frame rate becomes the limit for
the other players, and that is a long way off.

## Ranked plan

In order of what each buys for what it costs.

1. **Bodies only near players, or near a party they could fight.** Prototyped; see above. It is
   the step that makes the bigger map possible at all, because without it the number of men with
   bodies grows with the map's area. Before merging:
   - play a raid with it on and watch parties come and go at the edge of the reach;
   - check co-op with a guest. Guests drop men the host stops posing after 2 s, so it should
     already work;
   - look at the raid logs of a few raids: a party's errands (looting, patrolling, stripping the
     dead) are the director's, so they go on with or without bodies. A man only dies with a body,
     in a 3D fight.
2. **Cheaper bodies between about 60 m and 160 m.** Men who are not fighting and are far from
   every player could:
   - look about them (RaiderSenses) a few times a second instead of every frame;
   - animate at a lower rate, with no skeleton modifiers (the grip and torch arm);
   - stand on a lighter collision setup.

   Torch lights already fade out past 60–70 m (`Torch.SHADOWS_WITHIN`, `Flame.burn`), so that part
   of the idea is already done.
3. **Try the engine's own threads.** Each is one setting, and each needs measuring in a windowed
   run:
   - draw on a separate thread (`rendering/driver/threads/thread_model` = Separate);
   - run physics on its own thread (`physics/3d/run_on_separate_thread`);
   - try Jolt as the physics engine. The project names none today.
4. **Build and show the world in tiles of about 100 m.** Today only the trees and bushes fade with
   distance (`ForgedPiece.scatter`, `Plants`). Houses, props and fences are drawn wherever you
   stand. On this map that is fine. On a map with four times the area it means four times the
   pieces drawn, and four times the build time. Give each piece a visibility range by its size, and
   build the far tiles over a few frames rather than all at once.
5. **The walk grid in tiles.** The walk grid has 0.25 m cells over the whole map: 518,400 cells
   today, about 2.1 million at four times the area. It is drawn by probing the physics world cell by
   cell. Build it per tile (in the background, nearest tiles first), and find long ways tile to tile
   before cell to cell. Bodiless parties now walk this grid too (`Warband.walk_alone`). They look
   for a way at most every 9.5 s, because they have far to go and nobody sees them.
6. **Occlusion culling.** Last, and only if a windowed run shows drawing is the limit. The world
   is built at run time, so the occluders would have to be boxes made per house, not a baked mesh.

## The wider map, 2026-12-07

The world redesign made the map 300 m × 262 m and put more men on it: a leader's guard and a
gate party at each of four holds, the Duke's garrison, and four to six of his parties out
from the start. The user asked for the cap raised to 144 frames a second and reported freezing.
Measured on the same PC, standing still at the cellar, seed 3.

### What was wrong

| What | How it showed | What it was | What was done |
|---|---|---|---|
| A freeze of half a second when a party came into reach | `PERF LONG`: a frame of 519 ms, all of it in the men's own frames, the frame after bodies were given | For one physics frame after a man is added to the scene, every move and every ray any man asks of the physics world costs 20 to 50 ms instead of 0.03 ms. Why the engine does this is not known: a plain body with twelve areas added the same way does not cause it | `Raider.hold_a_frame`: every man holds still for the one physics frame after anyone is given a body (`WarbandBridge.spawn`) or the world is settled (`RaidBuilder.true_the_grid`). The freeze is gone |
| A hitch every 30 s, longer each time | `PERF LONG` on the half minute, 38 to 57 ms in the first two minutes | The raid's log page was put together and written where the game runs, and it grows with the raid | `RaidLogFile` writes it on another thread (`WorkerThreadPool`); `RaidLog.to_data` hands over a copy |
| 23 ms a physics frame with 51 men (the budget is 16.7 ms) | `minds 17.8` | 97% of what a man cost each frame was one call, `move_and_slide` (0.33 ms of 0.35): moving a man moves every hit zone, bone and piece of kit hung on him, and it was done every frame for men standing still. His senses, his way and his gait together are 0.02 ms | `Raider._at_rest`: a man standing on the ground and going nowhere is not moved at all. A body that has lain a second is moved no more (each corpse cost as much as a living man, for the rest of the raid) |
| 52 frames a second drawn with the cap at 144, the graphics card idle (GPU 5 ms a frame) | With every man's processing stopped the same view drew 144 | The men again: moved 60 times a second and posed every drawn frame, wherever they were | `FarMen`, `RaiderFar`: a man further than 42 m from every player and not fighting is posed and moved 20 times a second (a stride of three frames), his hands' grips are not worked out, and his hit zones are taken out of the physics world. Within 35 m, or the moment he fights, he is whole again |
| Half of everyone had bodies | `men 52 near 52` at a 130 m reach | The reach was set for the 180 m map | `BodyRange.GAIN` 100 m, kept to 120 |
| Two men thrown thousands of metres off the map | A way found from (-7591, -1367), 70 ms each time | A party setting out was set down on the very spot the gate's keepers stood on; the physics prised the two apart | `StandingRoom.near`: no man is set down within 0.75 m of another |
| A guard pressed against his house's back door for the whole raid | 501 `STUCK` lines at one place | A man's slot was worked out about his leader as he turned, and could be the far side of a wall | `BridgeOrders._slot`: a slot is somewhere that can be walked straight to; a party standing at its post takes its places about the post |

Found later the same day, in full raids with the Duke's patrols on the roads (three times the
fighting), by timing each step of the frame (`RaidPerf.lap`; `PERF LONG` now names the steps):

| What | How it showed | What it was | What was done |
|---|---|---|---|
| About 130 ms every time a party set out or a wave left the castle | "parties arriving, heralded 131.8 ms" | The herald's horn or shout carries 220 m, and `Hearing` found the way it came round the walls: a search across the whole tile grid | `Hearing.ROUND_WITHIN`: a sound from further than 45 m is not followed round the walls. It comes "over" the roofs from where it is, dulled as one come round a corner |
| 100 to 165 ms the first time a man in a kit nobody had worn came into reach, and at the first horn | "bodies given, the longest 165 ms" | Every worn piece, weapon shape and sound was read from the disk on first use | `WarmUp.everything()` reads them all while the raid is built, once (1.5 s more loading the first time) |
| 40 ms now and then | "the director 38.7 ms" | Several parties with no bodies each finding a long way in the same step | `RaidDirector.WAYS_A_STEP`: one way a step for all of them together |

After these, fifteen minutes of a raid headless had three frames over 33 ms, the longest 39 ms
(before: 28 in a raid, the longest 272 ms). What is left of them is a party being given its
bodies, 10 to 15 ms for three or four men.

### What it costs now

Headless, `--fixed-fps 30`, the cellar, seed 3. Times are ms per physics frame.

| | Before | After |
|---|---|---|
| Men with bodies | 51 (130 m) | 39 (100 m) |
| Frame, mean | 22.9 | 6.3 |
| Of it, the men's own frames | 17.8 | 3.3 |
| Frames over 33 ms in 5 minutes | 58 in the first 2 minutes; one of 519 ms | 1 (38 ms: a long way found for a party with no bodies) |

In a window at the game's own cap of 144 (`Options.MOST_FPS`), same place: 52 frames a second
before, 119 to 133 after, with no frame over 33 ms in 49 s. The graphics card takes about 5 ms a
frame there, so what still holds it under 144 is the processor.

### What is left

- A walking man near you still costs 0.33 ms a physics frame, nearly all of it the scene tree
  passing his move down to everything hung on him. Fewer nodes to a man (one area for his hit
  zones, tested by bone only when a blow comes near) would cut it for the men that matter most.
- The frame after bodies are added is avoided, not understood. If Jolt is tried (plan step 3),
  check whether it has the same fault.
- One levy of a patrol holding the smithy stands stuck at its corner (14.7, 10.7) for a whole
  raid: the walk grid says he fits and the wall says he does not.
- Steps 3 to 6 of the plan above are untouched. `--perf` now also tells the longest frame, what a
  long frame was made of (`PERF LONG`), the ways found and their cost, the bodies given, the men
  spared and the frames drawn a second.
