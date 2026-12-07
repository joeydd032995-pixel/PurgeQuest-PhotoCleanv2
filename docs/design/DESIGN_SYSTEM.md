# PurgeQuest design system

How the app is meant to look, and the shared pieces that make it so. Colors and their contrast are
defined and tested in `ios/PurgeQuest/Models/ThemePalette.swift`; this file is about composition.

A first-time-user review on 14 November 2026 measured where the code departs from these rules and
proposes the next version of the system (roles, scales, components, a roadmap):
[`UI_ASSESSMENT.md`](UI_ASSESSMENT.md).

## Direction

A torchlit vault. A charcoal (or parchment) canvas, engraved Cinzel capitals for titles, and the
brand gold used sparingly as the one thing that glows. Depth comes from light, not color: one torch
at the top left (`LightSource`), a faint sheen from the lit corner of a panel and a low shadow that
falls along the light.

## Rules

1. **The hero is the subject.** Size the figure, not its canvas: `HeroSpriteView(framing: .body)`
   or `HeroStageView`. A hero should never be a small sprite in a large empty frame.
2. **One primary action per screen, above the fold, on the gold plate** (`.buttonStyle(.gold(…))`).
   Everything else is a quiet panel button.
3. **One panel surface, on four steps.** `.background(DungeonPanelBackground())` is a card. Pass `accent:` when the
   panel belongs to something (a race, a finished quest, an unlocked trophy); it tints the border only. Pass
   `elevated: false` for a control or anything under about 48 pt tall. `elevation: .overlay` is for what floats above a
   screen (the glossary tip), and a bottom bar uses `DungeonBarBackground`. A sheet's ground stays the canvas. Light
   lifts with a warm shadow along the torch's light; Dark lifts with a lit edge and a lighter step, and never casts a
   shadow. Do not hand-roll `RoundedRectangle().fill(Color.dungeonStone)`: `repo_guard` counts them per file and only
   lets the count fall. *(Amended 5 December 2026.)*
4. **Three corner radii**: `DungeonRadius.chip` (8), `.card` (12), `.hero` (16, at most one per
   screen), written by name: `repo_guard` fails a literal of 5 or more. Continuous corners.
   *(Amended 5 December 2026; 10, 9 and 14 are gone.)*
5. **One progress bar**: `DungeonProgressBar`. Not `ProgressView`.
6. **Numbers are the reward.** Bold, tabular digits (`.pqText(.figureL)`, `.figureM`, `.figureS`), larger than
   their label. Labels are small capitals in the system face, `.pqText(.eyebrow)` (12 pt, +1.0, set in capitals by the
   modifier, so the source string stays in sentence case); explanations are `.pqMeta` (Dynamic Type `.caption`,
   12 pt) in the secondary text color. Nothing is set below 12 pt: `.caption2` (11 pt) is gone and `repo_guard`
   (check 20) fails it, a `Font.custom` outside `DungeonFont.swift`, and a literal `.system(size:)` under 12 pt.
   A text that does not fit is fixed in its layout, never by `minimumScaleFactor` below 12 pt.
   *(Amended 3 December 2026; it said `.caption2`. Amended 6 December 2026, workstream 7b: the roles exist.)*
7. **Wording that says what is measured stays.** The storage ledger's titles and captions separate
   an estimate from a measurement; restyle them, never shorten them.
8. **Motion is a spring when a value changes.** Nothing loops, drifts or pulses on its own, with two
   exceptions the owner decided on 27 November 2026 (D7 in `UI_ASSESSMENT.md`): the front combat card's
   family edge layer (slow motes, dust, wisps, a glitch flicker, drawn only in the 10 pt bands at the card's
   sides) and the video preview's slow breath. Both stop under Reduce Motion and Low Power Mode. Drag
   feedback on the card (tilt, lift, a detent, a pull) follows the finger and is not ambient. A family's hue
   may appear on the combat card's frame and edge layer, never on a chip, a control or the photo.
9. **No new hues.** Use the tokens in `Color+Theme.swift`. No neon, pastel or purple. White and
   black appear only at low opacity, as sheen and shadow. The one exception is solid white ink on the deep
   fills `combatCrimsonDeep` and `gemEmeraldDeep` (7.2:1 or better), as on the combat Delete and Keep buttons
   and the Room Summary commit button. The four role colors are `brass` (reward, focus, selected outline),
   `ember` (destruction, loss), `patina` (keep, success, measured results) and `ice` (information, pending;
   gems once D4 lands). They are the amber, crimson, emerald and sapphire families retuned to clear 4.5:1 in
   all four looks, not new hues, and each carries one meaning. *(Amended 3 December 2026.)*
10. **Check all four looks**: Light and Dark, Classic and Verdigris.
11. **One torch.** Every lit surface takes its light from `LightSource`: the canvas's gold torch (top edge,
    30% across), a panel's sheen from the lit corner, shadows offset along the light
    (`LightSource.shadowOffset`), and `.litEdge(cornerRadius:)` on flat tiles. Do not hand-roll a sheen or a
    shadow offset. In a dive the canvas goes down with the rooms (`LightSource.look`): the torch burns lower
    and the vignette darkens, eased once when the room changes. Text on the canvas keeps 4.5:1 at every depth,
    the far corner included.
    A dive can be dressed for what it clears (`DiveEnvironment`): Blur's haze, Clutter's ragged edge, Large Video's
    heavier vignette, Archive's stronger torch. No tint (D9) and no motes (D11): between rooms the canvas holds
    still. In the Light appearance only what lightens, or leaves its corner alone, applies.
12. **One glass over photographs.** Text that sits on a photo or a video frame sits on
    `.background { GlassBackground(in: shape) }`: the system's dark ultra-thin blur under a fixed dark tint (82% of
    `#080C0A`), the same in both palettes and both appearances, because a photo can be white. Its text colors
    (`onGlass`, `onGlassMuted`, `brassOnGlass`, `patinaOnGlass`) clear 4.5:1 over a white photo. The blur has no radius
    to set, so what is fixed is the tint, which is what keeps the text readable. `BlurEffectView` is drawn by
    `GlassBackground` alone, and `repo_guard` (check 21) fails a file that draws on-glass text without the glass and any
    other use of the blur. `UndoPill` is the one material that stays on the system's `.ultraThinMaterial`: it floats
    over the canvas, not a photo, and follows the appearance. *(Added 7 December 2026, workstream 7c.)*

## Seeing a change

Open a pull request that touches `ios/PurgeQuest/`. The "UI snapshots" workflow builds the app,
fills the simulator's library with synthetic pictures (`tools/ci/make_library_fixtures.py`) and
uploads every screen of the Light/Dark tour as the artifact `ui-snapshots-tour`, in about an hour. The job
took 53 to 66 minutes on the atmosphere PRs (#50 to #52) against its 70-minute cap, so a new shot needs the
cap raised in `ui-snapshots.yml`.

## Not yet brought into line

- The combat card and the Room Summary: now visible in the tour's `11-combat` screenshot, not yet
  redesigned (their glass is on the one token, rule 12).
- Armory tiles and the Forge's small previews still size the canvas, so the hero is small there.
- Trophies and Settings use the system navigation title; Library, Bestiary and Armory use Cinzel.
- Shop, Forge, Onboarding, Settings and Combat still hand-roll some panel backgrounds.
