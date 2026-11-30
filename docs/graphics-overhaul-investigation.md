# Character graphics overhaul

## Purpose and status

Replace the block characters with distinctive, equipment-bearing fighters that fit the game’s
existing animation and combat systems. The character work is still a lab prototype; it has not
replaced the in-game models.

The first visual exploration chose a faceted, dark-fantasy look (D10). Later discussion questioned
whether the style should stay low-poly and introduced a more sculpted, hand-painted raider as a
reference. Treat D10 as a useful lighting and color study, not a final art-style lock. The next
visual decision should compare what the current procedural system can achieve with a detailed
asset-based baseline.

## Art direction to preserve

- Characters should look clearly defined, with layered equipment and readable silhouettes; avoid
  large empty surfaces and the current block-person appearance.
- The reference images guide overall style and proportions. Equipment must match what the fighter
  actually carries and wears.
- Aim for consistent, repeatable results that can be iterated on with Fable. A hand-painted or
  sculpted look is under consideration; do not assume that smooth shading on primitive geometry
  will achieve it.
- Lighting should respond to environment and time of day. Keep fighters readable in dark scenes.
- Armour and weapons should use historically informed designs and expand gradually.

![Earlier faceted dark-fantasy study (D10); lighting and palette reference, not a final style lock](graphics-overhaul/13-d10-firelit.jpg)

## Character and animation requirements

- Preserve the current shared Quaternius UAL skeleton and existing animation clips where feasible.
- Build and validate one character first. Establish the body, rig compatibility, equipment fit,
  and attachment rules before expanding the cast.
- Keep equipment modular: pieces need consistent anchors and layering for head, neck, torso,
  shoulders, arms, hands, waist, legs, feet, and back.
- Keep weapon grips and blade orientation aligned with the existing strike animations. Check poses
  for plausible human movement.
- Show or cover the face according to the equipped helmet or hood.
- Mail should read as mail: use a visible ring pattern or suitable normal/texture detail, and expose
  it at useful boundaries such as the collar, sleeves, and gaps between armour pieces. Reserve
  individual modeled rings for close-up areas if needed.

![Layered clothing and equipment study](graphics-overhaul/08-ref-cloth.jpg)
![Fighter lineup from the earlier procedural study](graphics-overhaul/17-fighters.jpg)

## Technical findings

- Models built for the target skeleton deform more reliably than unrelated downloaded statues.
  Auto-rigging the test statue damaged skirts and open hands. Treat third-party rigs as unproven
  until tested against the game’s clips.
- The lab mesh builder combines tubes, lathed shells, fluted forms, and bevelled solids into a
  skinned mesh. This is useful for faceted designs, but increasing polygon counts or smoothing
  normals does not create sculpted anatomy, cloth folds, or painted surface detail.
- Separate equipment shells and clear value differences help pieces remain legible. Clothing
  weights need care: long skirts can clip in wide stances if they follow the thighs too closely.
- The lab’s initial crowd benchmark was faster than the block model on an RTX 4080 SUPER, but
  second-pass armour was not measured. Recheck performance before production use; do not treat
  those measurements as a target-platform guarantee.
- Any imported baseline must be checked for skeleton compatibility, deformation, materials, and
  how equipment can be swapped. Importing a model alone does not solve modular equipment fitting.

## Character roster and equipment targets

| Group | Role | Visual equipment target |
|---|---|---|
| Bandit | Poorly trained, tries to surround the player | Light weapon; little armour; varied, sometimes missing pieces |
| Bandit leader | Protects the band until most guards are defeated | Mail or metal armour; mid-tier axe or arming sword |
| Raider | Mercenary or deserter; pressures in a small group, with a light fighter flanking | Mail or leather overcoat; equipment comparable to a man-at-arms, without faction insignia |
| Levy | Bulk of the Duke’s Host; line fighter | Sword or spear; gambeson or padded armour; usually no shield |
| Spearman | Flank support; uses reach and may flee when the line breaks | Spear or halberd, sometimes shield; mail or padding |
| Man-at-arms | Holds a shield wall | Mail; quality sword, axe, or hammer; shield where appropriate |
| Knight | Charges from the centre and applies pressure | Heavy mail or plate; high-tier blunt or two-handed weapon |

The Host’s first patrols should contain levies and spearmen. Hunting parties may include men-at-arms.
Knights appear after the first hunting party is defeated and should be accompanied by men-at-arms.

## Implementation sequence

1. Compare a more detailed character asset with the current procedural approach using one raider.
2. Validate the chosen base against the shared skeleton, representative idle/walk/attack clips, and
   weapon grips.
3. Establish body proportions, material style, equipment anchors, and clipping rules on that
   character.
4. Add a small set of swappable, historically informed equipment pieces, including visible mail.
5. Capture front, side, and animated views; adjust the model with the user before expanding the
   roster.
6. Integrate behind one character-building entry point, then extend to the other fighters, co-op
   avatars, traders, captives, first-person arms, and portraits as required.
7. Rebuild the raid world for the selected style and free movement; develop lighting for the
   environment and time of day.

## Asset constraints

- Assets must be free to use and share in a game; commercial resale is not planned. Check each
  asset’s actual licence and required credit.
- Keep `assets/CREDITS.md` current.
- Do not download executable files. Ask before downloading assets, including the file, source, and
  size.
- Mixamo animation files must not be redistributed in raw form; the project uses baked clips.

## Project locations

The prototype is in `lab/raider_look/`; it is not loaded by the game. Key files:

| File | Purpose |
|---|---|
| `poly_body.gd` | Shared procedural mesher |
| `lowpoly_body.gd` | Base body, head, and equipment forms |
| `refstyle_body.gd` | Layered-cloth and plate studies |
| `armour2.gd` | Additional armour, quilting, cloaks, wraps, and belt kit |
| `cast_body.gd` | Fighter and trader outfits |
| `place_sheet.tscn` | Fighter and environment previews |
| `crowd_test.tscn` | Prototype performance measurement |

The game’s current character construction points include `Raider._build_body`, `Muster.look`,
`Muster.sash`, captive props, trader portraits, and first-person arms. Ragdolls and hit zones are
bone-based. See [art-and-tech.md](art-and-tech.md) for the broader project art and asset constraints.

## Reference sources

- [Synty POLYGON Dark Fantasy](https://assetstore.unity.com/packages/3d/environments/fantasy/polygon-dark-fantasy-low-poly-3d-art-by-synty-264560) — lighting and palette reference; paid pack not selected.
- [Gaël Gilly, Low Poly Knight](https://elga.artstation.com/projects/18AyN8) — earlier faceted-style reference.
- [Sable art direction](https://www.gamedeveloper.com/marketing/how-shedworks-refined-the-art-of-sable-in-pursuit-of-readability) — stylized readability reference.

Earlier experiments and rejected variants are retained as images in `docs/graphics-overhaul/` for
comparison; they are not separate requirements or approved designs.
