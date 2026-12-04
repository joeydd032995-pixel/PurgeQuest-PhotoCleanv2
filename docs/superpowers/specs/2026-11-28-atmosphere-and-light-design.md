# Atmosphere and light (design)

**Status:** Part 1 (one torch) was approved on 28 November 2026 and merged in #50. Part 2a (depth, rooms 1 to 5, section 5.1) was approved on 30 November 2026 and merged in #51; it also corrected one element of Part 1 (section 5.2). Part 2b (environments, section 5.3) was approved on 1 December 2026 and merged in #52. Part 2c (motes, section 5.4) was not built: on 4 December 2026 the owner asked to keep the aesthetic minimal, as it is now (D11). That closes the workstream. Nothing merges without the owner's explicit ask.

**Source:** the owner's "Deep-dive UI/UX specification" of 27 November 2026, section 2 ("Atmosphere & Environmental Polish"), the second of its seven workstreams. The first, the combat card, is built and merged (#46 to #49). This document designs the second only; the other five each get their own design.

## 1. Decisions recorded

| # | Decision | Chosen | Date |
|---|---|---|---|
| D9 | May an environment tint the canvas? The spec asks for "cooler" deeper rooms, a "necrotic" clutter edge and "warmer, dustier" archive light | **No tint: light and weight only.** An environment changes the torch's strength (warm or cool), the vignette's size and edge, a neutral haze (Blur) and motes (Archive, and later rooms). Rule 9 and the family-hue rule stand. Rule 8 gets one narrow exception, for the motes (section 5). *D11 later declined the motes, so rule 8 is unchanged.* | 28 Nov 2026 |
| D10 | How strong is the torch at the canvas's top left in Dark | **Glow**: the brand's mid-plate gold at 8% at its centre. The brightest point lifts about 14 levels of 255 over the unlit canvas | 28 Nov 2026 |
| D11 | Motes (Part 2c): gold embers in later rooms, neutral dust for Archive | **None: keep the aesthetic minimal, as it is now.** No motes, so no PR 2c and no change to rule 8. Depth (Part 2a) and the four environments (Part 2b) stay as merged | 4 Dec 2026 |

D7 and D8 (`docs/design/UI_ASSESSMENT.md`) still govern: the owner's spec supersedes the older rules, amended narrowly and only where a sub-project uses it; effects are procedural SwiftUI, with no new art, no Metal and no new dependencies.

**Terms and additions to the owner's spec, stated plainly.** Low Power Mode is added to the Reduce Motion gate (`FXGate`), as in the first workstream. The spec says "cooler" and "warmer"; with D9 that means how strong the gold torch is, not a tint.

## 2. Goal

Inside a dive the world feels empty, and the screens do not read as one lit space. Make the torch a light you can see, give every lit surface the same direction, and (Part 2) let a dive darken with depth and take on the character of what is being cleared, without ever taking text contrast below 4.5:1, touching a photo, or changing gameplay.

**A finding that shaped Part 1.** `DungeonBackgroundView` draws its "torch" with `goldInk` (`#2D1702`), the ink printed on the gold plate: a dark brown, not a gold. Measured with the code's own formulas on a 402 x 874 pt screen:

- **Dark, top edge:** no pool (17, 17, 16); today's pool at its centre (19, 18, 15), a shift of about two levels. You cannot see it. That is why rooms 1 and 5 would look the same whatever a depth effect did to a pool nobody can see.
- **Light, top edge:** the canvas (249, 249, 242); today's pool (237, 235, 228), about 13 levels darker. It reads as a stain, not a lamp.
- **Glow, Dark:** gold `#DCBB6A` at 8% with its centre 30% across: (31, 29, 22) at its brightest, about 14 levels over the unlit (17, 17, 16).

Elsewhere the light does not agree with itself. The combat card's frame already follows `LightSource` (15 degrees off vertical, from the top left). Panels are lit straight from above (a vertical sheen and a straight-down shadow). The gold plate and the Undo pill cast straight-down shadows. The combat HUD and the Delete and Keep buttons are flat, with no light cue at all.

## 3. Architecture

Approach A, the shape the combat card used: a pure, Foundation-only model decides every number and thin views draw them. Part 1 grows `LightSource` (`Models/CardFX.swift`, already in the Linux harness). Part 2 grows it again: `CanvasLook` and `look(descent:isDark:environment:)` (depth, section 5.1) and `DiveEnvironment` (section 5.3). The alternatives were rejected: a dive-only overlay with the torch left in the canvas (the numbers would live in two places, and the overlay cannot dim a torch it does not own), and logic inside the views (nothing to unit-test, and every calibration is a view edit).

The canvas is drawn in 16 places in 15 files, `BarScrims` included. `BarScrims` redraws `DungeonBackgroundView` masked to the screen's top and bottom, so anything the canvas draws, the scrims match for free. Part 2a makes it 15 places in 14 files: `RoomSummaryView` drew its own canvas over the dive's, which would have snapped back to full strength between rooms, so the dive now has one canvas.

## 4. Part 1: one torch (approved 28 November 2026)

### 4.1 The canvas torch

- **Position and reach.** `LightSource.torchX` = 0.30, a share of the screen's width, on the top edge; left of centre, so light travels right, as the card's does. `LightSource.torchReach` = 420 pt, fading linearly to nothing, as today's pool does.
- **Colour and strength.** Dark: `ThemePalette.Gold.plateStops[2]` (`#DCBB6A`, the brand's mid-plate gold, `Color.goldFill`) at 0.08. Light: `ThemePalette.Gold.bevel` (`#FFF3C9`) at 0.14, a warm wash that does not darken. Its luminance lands within 0.8% of the canvas's, where the pool it replaces was about 12% darker. Both are existing tokens (rule 9), and `LightSource.torchColor(isDark:)` and `torchAlpha(isDark:)` are the one source for the canvas and the tests. The Light numbers are first values, to be set from the tour.
- **Where.** `DungeonBackgroundView` replaces its dark-brown pool. Its `intensity` parameter stays unused until Part 2.
- **Light only: the far corner (removed in Part 2a).** PR 1 shaded the bottom trailing corner with the vignette's tint at 7%, radially, 0 to `farShadeReach` = 520 pt, so the side away from the torch shaded a little deeper. It took the dimmest text to 4.2:1 at the far corner of the largest iPhone, under the 4.5:1 floor. Section 5.2 has the measurement and the fix.

### 4.2 What responds

Only shared primitives, so about eight code files and no sweep.

| Surface | Change |
|---|---|
| `DungeonPanelBackground` (19 uses in 9 files) | The sheen runs `.topLeading` to `.center` (was `.top` to `.center`; alphas unchanged, 0.045 in Dark and 0.35 in Light). The shadow is offset by `LightSource.shadowOffset(depth: 3)` = (0.78, 2.90), was (0, 3) |
| `GoldPlate` | Shadow offset by depth 2 = (0.52, 1.93), was (0, 2). The plate's art is untouched |
| `UndoPill` | Shadow offset by depth 4 = (1.04, 3.86), was (0, 4) |
| New `.litEdge(cornerRadius:)` | A 1 pt inner stroke: white at `LightSource.rimHighlightAlpha` (0.16) on the lit side, clear in the middle, black at `rimShadeAlpha` (0.16) on the far side, along `LightSource.highlightPoints()`. It is the recipe `ExhibitFrame` already uses for the card, so every lit edge in the app uses one recipe. One alpha pair serves both appearances: the highlight shows on dark surfaces and the shade on light ones |
| Where `litEdge` goes | The `CombatHUD` bar (radius 12), its exit button (10) and combo badge (8), and the Delete and Keep buttons (12). All are flat today |

### 4.3 Invariants

1. **No motion in Part 1.** Rule 8 is untouched.
2. **Text stays readable on the lit canvas.** Measured at the torch's brightest point on `canvasTop`, the lowest contrast in all four looks is 5.3:1 (the dimmest text colour in Verdigris, both appearances, and in Classic Light). Classic Dark's is 5.9:1. The floor is 4.5:1, and a test pins it. That measurement covered the torch only. The far corner was not measured, and section 5.2 shows it fell below the floor; Part 2a's test covers the corner too.
3. **Nothing touches a photo.** The canvas is behind everything, and every layer keeps `allowsHitTesting(false)`.
4. **The combat card is unchanged.** It already follows the light.

### 4.4 Not in Part 1

The vignette in Dark, any screen's layout, elevation levels and materials (workstream 7), the card, and gameplay.

## 5. Part 2: depth and environments

### 5.1 Depth, rooms 1 to 5 (Part 2a, approved 30 November 2026)

`dungeonIntensity` already ran 0 to 1 across the five rooms in `CombatView`, and the canvas ignored it. Now the canvas goes down with the rooms. In the code the number is `descent` (0 in the first room, 1 in the last), so it is not mistaken for a shadow's `depth`, which is a distance in points. A deeper room has a denser vignette and a cooler light; with D9, cooler means a weaker gold torch.

| | Room 1 (descent 0) | Room 5 (descent 1) |
|---|---|---|
| Torch strength | Dark 8%, Light 14% | 40% of that: Dark 3.2%, Light 5.6% |
| Dark vignette (black) | 35%, fading in from 260 pt to 720 pt out from the centre | 50%, from 200 pt to 600 pt: heavier and closing in |
| Light vignette (the palette's tint) | 7% | 9.3% (a third stronger), same radii |

Rooms 2 to 4 are straight lines between them, at descent 0.25, 0.5 and 0.75. `LightSource.look(descent:isDark:)` returns the numbers as a `CanvasLook`; `DungeonBackgroundView` draws them and decides nothing.

- **Every other screen is room 1's canvas.** Descent defaults to 0, so the 14 other canvases do not change (apart from section 5.2).
- **The change is eased once, by a spring.** When the room changes, `CombatView` animates the descent with `.smooth(duration: 0.8)` (a spring with no bounce). That is rule 8 as written: a value changed. Under Reduce Motion it changes at once. Nothing loops or drifts.
- **One canvas for the whole dive.** `RoomSummaryView` no longer draws its own, so the summary between rooms shows the room's canvas and the next room eases from it.
- **After the last room.** A dive that has ended counts a sixth room; the canvas holds the last room's look.
- **What it looks like**, in 8-bit levels on a 402 x 874 pt screen. Classic Dark: the torch's centre goes from 31, 29, 22 to 18, 18, 15 (13 levels) and the corners get 5 to 10 levels darker. Verdigris Dark: 21, 25, 17 to 10, 14, 10. Light is faint by construction: its torch and corners change by 2 to 3 levels, because its dimmest text clears the 4.5:1 floor at the far corner by only 0.1 to 0.3 (section 5.2).
- **Tour hook.** `-UITestDepth <tenths>` (0 to 10) forces the canvas's descent, as `-UITestCombo` forces the combo.

### 5.2 A correction to Part 1: the Light far shade is removed

While setting Part 2a's numbers I measured text contrast at the far corner of the largest iPhone (440 x 956 pt), which Part 1's check had not covered: it measured the torch's peak only. With the formulas the code uses, the dimmest of the three text tiers there measures:

| Light, bottom trailing corner | Classic | Verdigris |
|---|---|---|
| The canvas before Part 1 (vignette only) | 4.77:1 | 4.73:1 |
| PR 1's canvas (vignette and the far shade at 7%) | 4.29:1 | 4.21:1 |
| Part 2a, room 1 and room 5 (vignette only) | 4.77 and 4.67 | 4.73 and 4.62 |

The floor is 4.5:1 (`ThemePalette` promises it for all three tiers on the canvas), so the far shade is removed. Any shade strong enough to see used up the margin: the corner can take about 2.5% at the last room, which is under 4 levels and invisible. The torch's wash and the panels' corner sheen carry Light's direction. A test now measures the corner at every descent in all four looks.

Real text rarely sits on that pixel, but the floor is a documented rule, and a corner is where a scrolling screen's last line can end up. Keeping a visible far shade would need darker dimmest text in Light: a palette change that touches every screen, and the owner's call. It is not made here.

### 5.3 Environments (Part 2b, approved 1 December 2026)

A dive can be dressed for what it is clearing. The four environments in the owner's spec match `RoomBucket` one to one (`blur`, `screenshots`, `largeVideo`, `old`). In the code they are `DiveEnvironment`: `blur`, `clutter`, `largeVideo`, `archive`, and `plain` for none.

- **Which one.** The player's focus decides (`AppState.diveFocus`). With no focus, the auto-chosen theme does: `clutterCatacombs` is Clutter, `vaultOfExcess` is Large Video, `archiveDepths` is Archive. The fallback `wildGallery`, and `dragonsHoard`, `phantomTheater` and `glitchAbyss`, have none and keep depth only. A focused dive has its environment from the first frame. An auto dive gets it when the scan has chosen the theme, which is when the first card appears; the canvas changes then without easing (a focused dive never does).
- **What each does**, in light and weight only (D9), on top of the depth look:

| Environment | Dark | Light |
|---|---|---|
| Blur | A pale haze of 5% white over the canvas, and the vignette at 60% of its strength | The same haze (nearly invisible on cream) and the softer vignette |
| Clutter | Twelve soft discs of shade along the screen's edges, so the vignette's edge is ragged and irregular, fixed in place | None |
| Large Video | The vignette 1.4 times as strong (at most 70%), starting and ending 15% closer in | None |
| Archive | The torch 1.5 times as strong | The same |

Light gets only what lightens or leaves its corner alone (section 5.2). A heavier or ragged edge would take its dimmest text under the 4.5:1 floor, so it is skipped there.
- **How it is drawn.** `LightSource.look(descent:isDark:environment:)` adds a haze strength and a ragged-edge flag to `CanvasLook`. `DungeonBackgroundView` draws the haze between the torch and the vignette, and the discs (`LightSource.raggedBlobs`, one `Canvas`) over the vignette. Nothing moves, so Reduce Motion changes nothing.
- **Tests and the tour.** The text-contrast test now covers every environment at five descents in all four looks, stacking the haze, the torch and the vignette at the torch's point and at the far corner. Its lowest is 4.62:1 (Verdigris Light, the far corner). Blur's haze keeps Verdigris Dark at 4.85:1 at the torch's peak; a haze of 8% would not. `-UITestEnv <blur|clutter|video|archive>` forces the environment, and four launches (one per environment, Dark, last room) join `testZComboRim`, which the gate job skips: estimated at about 3 minutes more on a tour that took 58 of its 70. Measured on #52, the tour job took 63 and 66 minutes of its 70 (the estimate was low), so a new shot needs the cap raised in `ui-snapshots.yml`, which is the owner's call.

### 5.4 Motes (Part 2c, not built: declined 4 December 2026)

The owner's spec asks for an optional, very faint layer of motes: gold embers in later rooms and neutral dust for Archive, a small fixed count. On 4 December 2026, with depth and the environments built and the tour's screenshots in hand, the owner asked to keep the aesthetic minimal, as it is now (D11). That is read as a decision against motes, with these consequences:

- **Not built.** No motes, no PR 2c, and no third exception to rule 8, which keeps the card's family edge layer and the video preview's breath. In a dive the canvas holds still: the torch, the depth look and an environment's light and weight, eased once when the room changes.
- **Kept as merged.** Depth (section 5.1) and the four environments (section 5.3) stay as they are, Clutter's ragged edge and Archive's stronger torch included. They are faint by construction (the 4.5:1 floor, section 5.2), and in Light they change almost nothing.
- **If it is ever reopened.** What had been settled: embers and dust only, a small fixed count, drawn in the canvas and never over text; stopped under Reduce Motion and Low Power Mode, where they become a still sprinkle (`FXGate`); `-UITestDepth` and `-UITestEnv` reused for the tour. It would need its own narrow amendment to rule 8 (D7) and, because the tour took 66 of its 70 minutes on #52, a higher cap.

## 6. Testing and verification

**Harness tests, in `CardFXTests`** (the Linux job; no new harness entries, since `Models/CardFX`, `Models/ThemePalette` and `CardFXTests` are already listed):

1. The torch sits left of centre, its light travels right, and its reach is positive.
2. Dark's torch strength is the 0.08 the owner chose (a deliberate pin: changing it should take a decision).
3. In both palettes, the torch lifts the Dark canvas's luminance and does not lower the Light canvas's by more than 2% (the pool it replaces lowered it about 12%).
4. Text contrast at the torch's brightest point is at least 4.5:1 for all three text colours in all four looks.
5. The rim stays faint: both rim alphas are above 0 and at most 0.3, so it can never become a frame.

Part 2a adds five to the same suite (473 to 478 in the harness):

6. Descent 0 is the canvas every other screen has: the look equals the torch and vignette numbers above, and the vignette's ink is black in Dark and the palette's tint in Light.
7. At every step from descent 0 to 1 the torch is weaker and the vignette darker; in Dark the vignette also closes in, and in Light its radii do not move.
8. The last room keeps 40% of the torch (a deliberate pin, as with Glow), and the vignette reaches 50% in Dark and 9.3% in Light.
9. Rooms 1 to 5 map to 0, 0.25, 0.5, 0.75 and 1. A room before the first, a room past the last and a dive of one room all clamp.
10. Text keeps 4.5:1 at the torch's peak and at the far corner of a 440 x 956 pt screen, at five descents, in all four looks. This is the test that would have caught the far shade.

Part 2b adds six more (478 to 484 in the harness):

11. A focus names its environment: the four buckets map to four different environments, and every bucket has one.
12. No environment (`plain`) is the depth look exactly, at every step, with no haze and no ragged edge.
13. In Dark each environment changes only what section 5.3 says: Blur's haze and softer vignette, Clutter's ragged flag, Large Video's heavier and closer vignette (capped at 70%), Archive's torch at 1.5 times.
14. In Light, Clutter and Large Video are the plain look; Blur has the haze and a vignette no stronger than plain; Archive has the torch at 1.5 times.
15. Text keeps 4.5:1 in every environment, at five descents, in all four looks, with the haze, the torch and the vignette stacked at the torch's point and at the far corner of a 440 x 956 pt screen.
16. The ragged edge's twelve discs sit on the screen's edges, so they never shade the middle of the screen.

Three more run in the app's unit tests, because `DungeonTheme` imports SwiftUI and the harness cannot compile it: with no focus the theme names the environment (three themes do, the other four do not), a focus beats the theme, and a focus alone decides when it is set.

**The tour.** Every screen in Light and Dark already shoots the canvas and the panels, so the existing tour shows Part 1 with no new test. The owner judges from it. Part 2a adds four launches to `testZComboRim`, a screenshot-only test the gate job already skips: room 1 and room 5 of a dive (`-UITestDepth 0` and `10`) in Light and Dark, shot as `*-18-depth-room1` and `*-18-depth-room5`. They run in the tour workflow only (it has no skip list), so the gate job's thin headroom is untouched. The test keeps its name, because renaming it would mean editing the skip list in `ios.yml`. Part 2b adds four more launches there (`-UITestEnv`), in Dark at the last room, shot as `dark-19-env-blur`, `dark-19-env-clutter`, `dark-19-env-video` and `dark-19-env-archive`. Light is not shot: its environments change by about 1 to 3 levels.

**Not verifiable in the authoring container, and not claimed.** There is no Swift toolchain here, so CI is the first compile. A device pass is the owner's: whether a faint radial gradient bands on an OLED screen, and Reduce Transparency, Increase Contrast and Dynamic Type.

## 7. Rollout and doc amendments

**Three PRs.** PR 1 (merged, #50): one torch, on every screen. PR 2a (merged, #51): depth, rooms 1 to 5 in the dive, and the far-shade correction. PR 2b (merged, #52): environments. A fourth, PR 2c (motes), was planned as its own PR so that the one amendment to rule 8 would be a separate, small decision. It was not built (D11), and a docs-only PR closed the workstream.

**Amendments, kept narrow (D7).** `DESIGN_SYSTEM.md` got a sentence in its Direction paragraph and a new rule 11, "One torch"; no existing rule is relaxed. `UI_ASSESSMENT.md` records D9, D10 and D11. PR 2a adds one sentence to rule 11 (the canvas goes down with the rooms) and leaves rule 8 alone: easing a changed value is what it says. PR 2b adds a sentence to rule 11 (environments) and leaves rule 8 alone. Rule 8 is not amended, because there are no motes (D11). The close-out adds a clause to rule 11 saying so and records D11 in `UI_ASSESSMENT.md`.

## 8. Not in this design

The hero companion and celebrations, the dashboard, sound and haptics, onboarding, the share card, the elevation, typography and material systems, any tint from a theme or family colour (D9), motes (D11), a flickering torch, and Metal.

## 9. Risks

| Risk | Mitigation |
|---|---|
| A faint gradient bands on an 8-bit or OLED display (14 levels over 420 pt is a band about 30 pt wide) | Judge the tour at 1:1; if bands show, widen the reach or lower the peak before adding any texture |
| The Light wash is too faint to read as a torch (a warm cast of about 6 blue levels at its centre) | The numbers are first values; set them from the tour |
| The sheen and shadow change is too small to see (an 0.8 pt shadow shift) | The corner sheen and `litEdge` carry the direction; the shadow offset is for consistency |
| Scope creep into workstream 7 (elevation and material) | Only light direction changes here; no level, radius, fill or border changes |
| Light's depth is too faint to see (2 to 3 levels) | By construction: the dimmest Light text has 0.1 to 0.3 of contrast to spare at the corner. Say so, and offer the palette change in section 5.2 rather than break the floor |
| The canvas does not ease between rooms (a view that conforms to `Animatable` should, but the tour shows end states only) | The end states are tested and shot; the easing is a device pass for the owner. If it snaps, the room still shows the right canvas |
