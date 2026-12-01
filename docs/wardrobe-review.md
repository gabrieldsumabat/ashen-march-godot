# Wardrobe review

Every forged piece people wear, one row each, to be gone through one at a time. All of it is made
by `forge/wardrobe.py` into `assets/people/<piece>.glb`; which item shows as which piece is
`systems/items/worn_db.gd`. Pictures are in `shots/wardrobe/` (not in git; `sh tools/wardrobe_sheet.sh`
makes them again, or `sh tools/wardrobe_sheet.sh <piece>` for one).

**How to review a piece:** open its picture (the piece on a plainly dressed man: front, three-quarter
and back), say what is wrong, and set its status here: `to review`, `changes wanted` (with the note),
or `approved`. To change one piece: edit its function in `forge/wardrobe.py`, stop the game, then

```
blender --background --python forge/wardrobe.py -- assets/people <piece>
sh tools/wardrobe_sheet.sh <piece>
```

Line-ups of a whole slot: [heads](../shots/wardrobe/_heads.png),
[bodies 1](../shots/wardrobe/_bodies_1.png), [bodies 2](../shots/wardrobe/_bodies_2.png),
[legs](../shots/wardrobe/_legs.png).

## Head

| Piece | Worn as | What it is | Picture | Status | Notes |
|---|---|---|---|---|---|
| `coif_padded` | Padded Coif | a quilted linen hood, face and chin bare | [picture](../shots/wardrobe/coif_padded.png) | reviewed 2026-11-30 | |
| `kettle_coif` | Kettle Helm | a kettle hat at the brow over a mail hood (reviewed 2026-11-29 on the Duke's man) | [picture](../shots/wardrobe/kettle_coif.png) | reviewed 2026-11-30 | |
| `nasal_helm` | Nasal Helm | an iron cap to a blunt point with a dark brow band and a nose bar, on a padded hood | [picture](../shots/wardrobe/nasal_helm.png) | reviewed 2026-11-30 | |
| `bascinet` | Bascinet | a visored bascinet: a skull drawn back to a point, sides over the ears and nape, a rounded visor with a sight and breaths, a mail mantle | [picture](../shots/wardrobe/bascinet.png) | reviewed 2026-11-30 | |
| `great_helm` | Great Helm | a flat-topped great helm, ridged down the face, a brass cross carrying the sights, breaths in both cheeks, a mail mantle | [picture](../shots/wardrobe/great_helm.png) | reviewed 2026-11-30 | |
| `turban_helm` | Turban Helm | a spiked iron helm with a cloth wound round the brow, on a mail hood | [picture](../shots/wardrobe/turban_helm.png) | reviewed 2026-11-30 | |

## Body

| Piece | Worn as | What it is | Picture | Status | Notes |
|---|---|---|---|---|---|
| `tunic_plain` | no body armour (bandits, anyone without their own) | an undyed long-sleeved tunic to mid-thigh, belted | [picture](../shots/wardrobe/tunic_plain.png) | reviewed 2026-11-30 | |
| `tunic_host` | no body armour, the Duke's Host | the same tunic in the Host's red | [picture](../shots/wardrobe/tunic_host.png) | reviewed 2026-11-30 | |
| `tunic_order` | no body armour, the Order | the same tunic in off-white | [picture](../shots/wardrobe/tunic_order.png) | reviewed 2026-11-30 | |
| `tunic_mamluk` | no body armour, the Mamluks | the same tunic in yellow | [picture](../shots/wardrobe/tunic_mamluk.png) | reviewed 2026-11-30 | |
| `gambeson` | Gambeson | a quilted coat with long sleeves to mid-thigh, sword belt, pouch and scabbard | [picture](../shots/wardrobe/gambeson.png) | reviewed 2026-11-30 | |
| `leather_jack` | Leather Jack | a hide jerkin to the hip over a shirt's sleeves, belted | [picture](../shots/wardrobe/leather_jack.png) | reviewed 2026-11-30 | |
| `mail_plain` | Mail Hauberk (bandits, Mamluks) | the mail shirt alone: sleeves to the elbow, skirt to mid-thigh, sword belt | [picture](../shots/wardrobe/mail_plain.png) | reviewed 2026-11-30 | |
| `mail_tabard_duke` | Mail Hauberk, the Duke's Host | mail under the red and gold tabard with the lion, sword belt, gauntlets (reviewed 2026-11-29) | [picture](../shots/wardrobe/mail_tabard_duke.png) | reviewed 2026-11-30 | |
| `mail_surcoat_order` | Mail Hauberk, the Order | mail under a white surcoat with a red cross, sword belt | [picture](../shots/wardrobe/mail_surcoat_order.png) | reviewed 2026-11-30 | |
| `brigandine` | Brigandine | a riveted red coat to the hip over mail sleeves, sword belt | [picture](../shots/wardrobe/brigandine.png) | reviewed 2026-11-30 | |
| `lamellar_coat` | Lamellar Coat | a lamellar cuirass on chest and back with a short lip below a yellow sash, over a mail shirt and skirt | [picture](../shots/wardrobe/lamellar_coat.png) | reviewed 2026-11-30 | |
| `plate_harness` | Plate Harness | a rounded breast and back over mail, a fauld of three hoops, two-plate pauldrons, plate arms with elbow cops, steel gauntlets | [picture](../shots/wardrobe/plate_harness.png) | reviewed 2026-11-30 | |

## Legs

| Piece | Worn as | What it is | Picture | Status | Notes |
|---|---|---|---|---|---|
| `trousers_shoes` | no leg armour (anyone without their own) | loose brown wool trousers into low shoes | [picture](../shots/wardrobe/trousers_shoes.png) | reviewed 2026-11-30 | |
| `hose_boots` | no leg armour, the Duke's Host | striped trousers into leather boots (reviewed 2026-11-29) | [picture](../shots/wardrobe/hose_boots.png) | reviewed 2026-11-30 | |
| `padded_chausses` | Padded Chausses | quilted leggings into leather boots | [picture](../shots/wardrobe/padded_chausses.png) | reviewed 2026-11-30 | |
| `mail_chausses` | Mail Chausses | mail from hip to foot, close on the leg | [picture](../shots/wardrobe/mail_chausses.png) | reviewed 2026-11-30 | |
| `plate_greaves` | Plate Greaves | steel shins and feet, a rounded cop at each knee, mail on the thighs | [picture](../shots/wardrobe/plate_greaves.png) | reviewed 2026-11-30 | |

## Known across all of them

- Edges that follow the body's mesh (necklines, sleeve ends, hems of the close-fitting parts) are uneven.
- Steel is made in code; rust, a rolled kettle rim and rivets were added 2026-12-01.
- Hands are bare except with the Duke's mail (gloves) and the plate harness.
- The fighting men share one face; their hair has five shades and four in ten are bearded (2026-12-01).
- Seen so far only in the check scene's overcast light, not in a raid.

## Review log

**2026-11-30, first look at the line-ups (the user):** "The pants need some polishing between the
legs. Seem to have a problem at the neckline for the helmets. The chest should be flat, I think
you're sticking it against the skin too tightly." Done, all pieces re-forged:

- *Trousers:* each leg now follows its own leg only (the inner thigh was being pulled toward the
  other leg, which made the sag between them), and the knee is less full.
- *Necklines under helmets:* a hood no longer hides the neck, so skin shows between the hood and a
  coat's collar and not a hole; a coat's collar stays close on the neck.
- *Chests:* every coat, mail shirt, tabard and cuirass now hangs over the trunk's outline pulled
  taut (`cloth.drape`), across the chest and down over the hollow under it, and no longer clings
  to the skin. The gambeson still shows a little of the chest's shape in three-quarter view.

**2026-11-30, second look (the user):** "you can see the mail not blending well with the body
armour" at the neckline, and "Their chest still look weird. Use the reference photos". Done, all
pieces re-forged:

- *Chests:* the references (`Dukes Men/menatarms.jpg`, `bandits/bandit_leader.jpg`) show a broad,
  nearly straight barrel from chest to hips: no chest in it, little waist. Coats, their skirts and
  their belts now all hang in one such outline (`cloth.Outline`, `cloth.hang`), replacing the
  first attempt (`cloth.drape`), which only bridged the chest.
- *Necklines:* every coat, mail shirt and cuirass now has a collar, a low band round the root of
  the neck with the thickness of cloth, that hides the coat's own rough edge. A hood runs on down
  inside it, so mail meets body armour at a made edge. Under a tabard the collar is the mail's.

Not done: in the reference the coif's mail lies over the shoulders as a mantle. That was removed
on 2026-11-29 at the user's word ("run into the tabard, but not over it"), so it stays out.

**2026-11-30, third look (the user):** "The chest is better but now they look fat instead of slim",
and to go through the reference photos. Looked at the spearman, the Duke's mailed man, a bandit, a
raider, the Order's men and a Mamluk: shoulders broad, chest smooth with no chest in it, then
clearly drawn in to a belted waist before the skirt flares. The barrel had taken the waist away.
The outline now keeps the waist (straightened only a fifth of the way from chest to hips) and
still bridges the hollow just under the chest. Body pieces re-forged.

Also seen in most of those references and not in ours: the coif's mail lying over the shoulders
as a mantle (left out at the user's word), and trousers closer on the leg than ours.

**2026-11-30, fourth look (the user):** "When the arms are down it bulges". The pieces are forged
with the arms out, and nothing had been checked with them down. Two causes, both under the arm:
the coat's sides were hung outward with the chest, and the coat was as thick in the armpit as
anywhere, so a lowered arm squeezed it out. Now, above the belt, only the front and back hang in
the outline and the sides stay close on the ribs (`cloth.hang`), and every shell lies thin in the
armpit (`_thin_in_the_armpit`). Body pieces re-forged. Check with `shots/wardrobe/_arms_down.png`
(the `Idle_Lantern` clip has one arm down).

All rows were marked reviewed by the user on 2026-11-30.

**2026-11-30, fifth look (the user):** the band round the bottom of the neck "should probably only
exist with the helmets", in "the same texture as the helmet", going "360 around the neck a set
distance down the body". Done:

- *Body pieces* have no collar any more. Each coat, mail shirt and cuirass ends at the root of
  the neck in a level edge, evened out round the neck (`cloth.level_edge`).
- *Head pieces* each end in a mantle of the hood's own stuff (mail, or quilted linen under the
  nasal helm and for the padded coif): from a ring under the jaw it lies out over the shoulders
  and down the chest and back, its hem a set length (`MANTLE_REACH`) from the neck all round, on
  top of whatever body piece is worn. It is drawn taut over the shoulders, so it has no folds of
  the skin's in it. This brings back, in the user's own form, the mantle left out on 2026-11-29.

Check with `shots/wardrobe/_necks_helms.png`, `_necks_bare.png` and `_arms_down.png`. Known: the
mantle is stiff, so over an arm that hangs down its edge stands a little off the shoulder.

**2026-11-30, sixth look (the user):** "The neck is jagged instead of a circle", "The Great Helm
looks awful, we need to redo it from scratch", "Lamellar breaks at the legs", "Plate doesn't look
right at all". Done, everything re-forged:

- *Jagged neck:* the ragged line was the skin's own edge, where its hidden torso ends, showing
  inside the collar. The root of the neck now counts as neck (`NECK_ROOT` in `forge/body.py`), so
  that edge lies below every collar; collars also stand at least clear of the neck all round.
- *Great helm:* made again from `Dukes Men/knight_example.jpg` and `Order/order_knight_2.jpg`:
  flat-topped with a rounded edge, widest at the eyes, drawn forward to a ridge down the face,
  lower at the chin than the nape, a brass cross carrying the sights, breaths on the right cheek.
- *Lamellar:* its skirt no longer folds sharply down the middle when a leg goes forward (the legs'
  pull is handed over across the whole front), and it flares more.
- *Plate harness:* made again from `Dukes Men/knight.jpg`: a rounded breast and back in one hard
  shell over a mail shirt, a fauld of three hoops, pauldrons of three lames, plate arms with elbow
  cops, steel gauntlets.
- *Steel* everywhere: brighter, smooth, finely scratched (the old texture was blocky and dark).

Check with `shots/wardrobe/_plate.png`, `_great_helm.png`, `_lamellar.png`, `_necks_bare.png`.
Known: pauldron lames spread apart on an arm hanging straight down; knee cops are still blocks.

**2026-11-30, seventh look (the user):** great helm "should have breathing holes on both sides.
Looks great otherwise"; lamellar should "only cover the chest and put mail at the bottom instead
for the skirt piece"; "Steel texture is much better"; and of the plate harness, "The armor clips
into the body here" (pauldron into the chest, mail through the breastplate's waist). Done:

- *Great helm:* breaths on both cheeks.
- *Lamellar coat:* after `mamaluke/mamluke.jpg`: a lamellar cuirass on the chest and back with a
  short lip below the sash, over a mail shirt whose sleeves and skirt show.
- *Plate harness:* the breast and back now give with the body as the skin does (held hard to the
  chest, the waist cut into the belly when he bent); the pauldrons are two lapped plates lying on
  the shoulder, not free-standing lames; its belt is gone (it lay under the fauld).

**2026-11-30, weak points (the user: "Lets fix the weakpoints now"):**

- *Plate greaves:* the knee cops are rounded bands swelling to a dome over the kneecap, not blocks.
- *Bascinet:* made again as a visored bascinet (the item is a closed helm): a skull drawn up and
  back to a point, sides down over the ears and nape, a rounded visor with a sight, breaths in
  both cheeks and its two pivots.
- *Mantle:* its hem is nearer the neck over each shoulder (`MANTLE_SHORT`), so it ends on the
  shoulder and is not left standing when the arm comes down.
- *Closed helms* (bascinet, great helm) carry only the neck of the mail hood: the rest was hidden
  and showed through the steel at the cheek.

## Added 2026-12-01, to review

Made when the rest of the graphics were converted; none has been through review. Pictures:
`shots/converted/people/` (`marks.png`, `order_mamluk.png`, `faces.png`, `kit_details.png`).

| Piece | Worn as | What it is | Status |
|---|---|---|---|
| `sash` | his side's sash, over any coat that is not livery | pale cloth round the waist, knotted, dyed by the game | to review |
| `mark_hood`, `mark_band`, `mark_cap`, `mark_scarf` | a bandit gang's mark on a bare head | hood with mantle; headband knotted behind; soft cap; scarf over nose and mouth; dyed the gang's colour | to review |
| `turban` | a Mamluk's bare head | cloth wound round the brow and crown, an end hanging | to review |
| `gambeson_order`, `brigandine_order` | Gambeson, Brigandine, the Order | those coats under the Order's white surcoat with its red cross | to review |
| `wimple`, `gown_maud` | Maud | linen wimple; madder gown, linen apron | to review |
| `headscarf`, `gown_ysolde` | Ysolde | red headscarf with a saffron band; teal gown, red sash | to review |
| `habit` | Brother Anselm | dark wool to the ankle, cowl, rope belt, wooden cross | to review |
| `smith_apron` | Osric | shirt under a leather apron | to review |
| `rope_bonds` | a captive | rope round both wrists | to review |
| `beard_man`, `beard_osric`, `beard_brand` | four men in ten; Osric; Brand | hair grown from the jaw's skin | to review |

Changed on reviewed pieces the same day: rust on all steel, a rolled rim and rivets on the kettle
hat, rivets on the nasal helm's band, leg wrappings on `hose_boots`, hems with thickness.
