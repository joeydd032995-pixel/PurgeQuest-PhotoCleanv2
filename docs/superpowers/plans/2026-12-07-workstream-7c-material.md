# Workstream 7c: Material Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status:** plan, written 7 December 2026 at `79b63b6` (7a merged as #58, 7b as #59). The owner said "Plan and build 7c" on 7 December 2026 after reading the summary of the spec's section 7, so this plan and its implementation ship in one PR. Spec: `docs/superpowers/specs/2026-12-05-elevation-typography-material-design.md`, sections 3.4 and 7 (decision D18).

**Goal:** One glass over photographs. A single view, `GlassBackground(in:)`, is the blur and the tint together; the four places that draw glass use it; the strip that had a blur and no tint gets its tint; and a lint keeps it so.

**Architecture:** `GlassBackground` is a SwiftUI view that stacks the existing `BlurEffectView(style: .systemUltraThinMaterialDark)` under the existing `Color.glassFill` (`ThemePalette.Glass.fill` at 0.82), clipped to a shape the caller names. No number changes: the tint, its opacity and every on-glass text color are already in `ThemePalette.Glass` and already proved by `ThemePaletteTests`. Check 21 in `tools/ci/repo_guard.py` makes the token the only way to draw the glass.

**Tech stack:** SwiftUI (iOS 18), UIKit's `UIVisualEffectView` through `BlurEffectView`, Python 3 for `tools/ci/repo_guard.py`, XCUITest for one added tour shot, GitHub Actions.

## Global constraints

Every task includes these.

- **No Swift toolchain exists in the authoring session.** CI is the only compile and test. Push early; read `build-and-analyze` (about 3 minutes) first, then `swift-pure-logic`, then the rest. `unit-tests` takes about 53 of its 60 minutes.
- Never skip, disable or quarantine a test to get green. One re-run of a CI job at most.
- **D8: no Metal, no Core Image.** The spec's "20 pt blur" cannot be set on a `UIVisualEffectView` or a SwiftUI `Material`, and drawing one is a custom pass, so it is out. What is pinned is the tint and the contrast it guarantees (spec 7.1).
- **No new number and no new hue** (rule 9, invariant 2): the glass stays `#080C0A` at 0.82, in every palette and appearance.
- **Nothing animates** (rule 8): `GlassBackground` has no state and no transition.
- No visible player-facing word "spare" in Swift string literals (repo guard 17); "delete", not "purge", as an action (18). This plan adds no player-facing text.
- Typed locals in every SwiftUI `body` that does arithmetic or builds a gradient. This plan adds none.
- Commit trailers: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Rd6J3rjxmErTPV4mgMhzj8`. PR descriptions end with `🤖 Generated with [Claude Code](https://claude.com/claude-code)` and the session URL on its own line.
- The untracked `ios/PurgeQuest/.plugin-config/ai-pair-programming.json` stays excluded; do not commit it.
- One PR for 7c, ready for review; nothing is merged without the owner's explicit ask.

---

## 1. Decisions this plan carries out

| # | Decision | Where it lands |
|---|---|---|
| D18 | One theme-invariant glass token (82% dark tint over a blur); move the photo overlays onto it | Tasks 1 and 2 |
| 7.1 | `GlassBackground(in: shape)` in `Views/Components`; the blur radius cannot be set | Task 1 |
| 7.2 | Four sites move; `UndoPill` is unchanged | Tasks 1 and 2 |
| 7.3 | One lint in `repo_guard.py`; no new contrast test | Task 3 |
| 9 | 7c may add one tour shot | Task 2 |

## 2. What the code does today (read at `79b63b6`)

| Fact | Where |
|---|---|
| `BlurEffectView` is named in exactly three view files, and each draws it a different way. | `ExhibitFrame.swift:123`, `CoachMarkOverlay.swift:36`, `DuplicateGroupCard.swift:177` |
| `ExhibitFrame.chipText` and `CoachMarkOverlay.chip` are the same `ZStack { blur; Color.glassFill }` clipped to a `Capsule`. | the two files above |
| `DuplicateGroupCard`'s result strip is the blur and **no tint**, behind `patinaOnGlass`, `onGlassMuted` and `onGlass` text. Over a white photo only a translucent dark material sits under that text, so the 4.5:1 that `ThemePaletteTests` proves for the glass is not guaranteed there. | `DuplicateGroupCard.swift:151-181` |
| `RoomSummaryView`'s `DecisionTile` draws the tint and **no blur** in three places: the video play badge (`Circle`), the duration badge (`Capsule`) and the keep shield (`Circle`). | `RoomSummaryView.swift:303, 313, 327` |
| A room is 20 items; the summary grid is a lazy 3-column grid, so only the tiles on screen exist. A tile has a glass badge only when it is a video (two) or is kept (one). In the tour every card is marked for deletion, so no kept shield shows in the existing shot. | `CombatViewModel.swift:53`, `RoomSummaryView.swift:136` |
| `UndoPill` is `.ultraThinMaterial` in a capsule over the canvas, not over a photo. | `UndoPill.swift:37` |
| The on-glass colors (`onGlass`, `onGlassMuted`, `brassOnGlass`, `patinaOnGlass`) are named in `Color+Theme.swift` and in exactly the four view files above. | `grep` |
| `ThemePaletteTests` already proves the strip stays dark over white (`lightestGround` luminance below 0.05, `fillOpacity` at least 0.8) and that every glass text color clears 4.5:1 on it. | `ThemePaletteTests.swift:153-206` |
| `testZRoomSummaryAndDuplicateCard` already shoots the coach mark (`11a`), the duplicate card (`13`) and the Room Summary (`14`), Dark and Light, and the `unit-tests` job runs it. | `AppearanceTourUITests.swift:313-405` |
| `PBXFileSystemSynchronizedRootGroup`: a new file in `ios/PurgeQuest` joins the target with no project edit. | `project.pbxproj` |

**A count the spec gets wrong.** Spec section 4 says "the three photo-overlay sites"; section 7.2 lists four (the chip, the coach mark, the duplicate strip, the room-summary badges). The code agrees with 7.2, so this plan moves four sites, and Task 4 fixes the wording in section 4.

## 3. The token (what Task 1 builds)

```swift
struct GlassBackground<S: Shape>: View {
    init(in shape: S)
    // body: ZStack { BlurEffectView(style: .systemUltraThinMaterialDark); Color.glassFill }
    //       .clipShape(shape).allowsHitTesting(false)
}
```

It is used as `.background { GlassBackground(in: Capsule()) }`. It is never a hit target: the one new place it sits is inside the Room Summary tile's `Button`, and a UIKit view inside a button label must not take the tap (the existing sites are not tappable, so they never needed to say so).

---

## 4. Task list and order

| Task | What | Commit |
|---|---|---|
| 1 | `GlassBackground`; the chip and the coach mark onto it | `feat(material): GlassBackground, one glass over photographs` |
| 2 | The duplicate strip gets its tint; the Room Summary badges onto it; one tour shot | `fix(material): the duplicate strip and the room-summary badges on the glass` |
| 3 | Check 21 in `repo_guard.py` | `feat(guard): one glass (check 21)` |
| 4 | Docs, the plan's "As built", the PR | `docs(material): ...` |

---

## Task 1: `GlassBackground`, and the two sites that already match it

**Files:**
- Create: `ios/PurgeQuest/Views/Components/GlassBackground.swift`
- Modify: `ios/PurgeQuest/Views/Components/BlurEffectView.swift` (header comment only)
- Modify: `ios/PurgeQuest/Views/Components/ExhibitFrame.swift` (`chipText`)
- Modify: `ios/PurgeQuest/Views/Components/CoachMarkOverlay.swift` (`chip`)

**Interfaces:**
- Produces: `GlassBackground<S: Shape>` with `init(in shape: S)`, used by Task 2.

These two sites draw exactly what `GlassBackground` draws, so this task must change no pixel.

- [ ] **Step 1: Create the view.**

```swift
//
//  GlassBackground.swift
//  PurgeQuest
//
//  The one glass that carries text over a photograph or a video frame: the system's dark ultra-thin blur
//  under the fixed dark tint (`ThemePalette.Glass`, 82% of #080C0A). It follows neither the palette nor the
//  appearance, because a photo can be anything from black to white.
//
//  The blur is for looks and the tint is for legibility. The blur has no radius to set (UIVisualEffectView
//  and SwiftUI Material expose none), so what is pinned is the tint: over a pure white photo it still leaves
//  a dark ground (`ThemePalette.Glass.lightestGround`), and every on-glass text color clears 4.5:1 on it
//  (ThemePaletteTests). Draw glass with this view and nothing else: `repo_guard` (check 21) fails text in an
//  on-glass color in a file that does not use it, and a `BlurEffectView` anywhere but here.
//

import SwiftUI

struct GlassBackground<S: Shape>: View {
    private let shape: S

    init(in shape: S) {
        self.shape = shape
    }

    var body: some View {
        ZStack {
            BlurEffectView(style: .systemUltraThinMaterialDark)
            Color.glassFill
        }
        .clipShape(shape)
        // A background is never what a finger lands on. This matters where the glass sits inside a button's
        // label (the Room Summary's badges): a UIKit view there must not take the tap from the button.
        .allowsHitTesting(false)
    }
}
```

- [ ] **Step 2: Point `BlurEffectView`'s header at it.** Replace its comment's last sentence so it reads: "...so text stays readable over any photo or video frame. Draw it through `GlassBackground`, which adds the tint; `repo_guard` fails any other use."

- [ ] **Step 3: `ExhibitFrame.chipText`.** Replace

```swift
            .background {
                ZStack {
                    BlurEffectView(style: .systemUltraThinMaterialDark)
                    Color.glassFill
                }
                .clipShape(Capsule())
            }
```

with

```swift
            .background { GlassBackground(in: Capsule()) }
```

- [ ] **Step 4: `CoachMarkOverlay.chip`.** The same replacement; the `.overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))` after it stays.

- [ ] **Step 5: Commit** (`feat(material): GlassBackground, one glass over photographs`). Nothing else changes here; the compile is `build-and-analyze`.

## Task 2: The strip and the badges

**Files:**
- Modify: `ios/PurgeQuest/Views/Combat/DuplicateGroupCard.swift` (`memberView`, the strip's `.background`)
- Modify: `ios/PurgeQuest/Views/Combat/RoomSummaryView.swift` (`DecisionTile`, three badges)
- Modify: `ios/PurgeQuestUITests/AppearanceTourUITests.swift` (`captureRoomSummary`, one shot)

**Interfaces:**
- Consumes: `GlassBackground(in:)` from Task 1.

- [ ] **Step 1: The duplicate strip.** Replace

```swift
                .background {
                    BlurEffectView(style: .systemUltraThinMaterialDark)
                        .clipShape(RoundedRectangle(cornerRadius: DungeonRadius.card))
                }
```

with

```swift
                .background { GlassBackground(in: RoundedRectangle(cornerRadius: DungeonRadius.card)) }
```

This is the one visible change in the PR: the strip under `patinaOnGlass`, `onGlassMuted` and `onGlass` text now has the tint, so it is dark over a white photo, as the glass tests assume. The `.black.opacity(0.6)` chip behind a video's duration and the `DELETE`/`KEEP` badge's own fill sit on the strip and are left as they are.

- [ ] **Step 2: The three badges in `DecisionTile`.** Each `.background(Circle().fill(Color.glassFill))` becomes `.background { GlassBackground(in: Circle()) }` (the play badge, the keep shield), and `.background(Capsule().fill(Color.glassFill))` becomes `.background { GlassBackground(in: Capsule()) }` (the duration badge). The text colors, paddings and the comment about the shield's contrast stay.

- [ ] **Step 3: One tour shot.** After `shot("\(mode)-14-room-summary")`, flip the first tile to Keep and shoot again, so the shield on the glass is in a picture (the existing shot has every card marked for deletion). Best-effort, like the rest of this test: a missing tile is a note. Nothing is confirmed; `app.terminate()` follows.

```swift
        if summaryTitle.waitForExistence(timeout: 10) {
            settle(1.0)
            shot("\(mode)-14-room-summary")
            // One tile flipped to Keep, so the shield badge on the glass is in a shot. Nothing is confirmed.
            let tile = app.buttons.matching(NSPredicate(format: "label == 'Photo' OR label == 'Video'")).firstMatch
            if tile.exists {
                tile.tap()
                settle(0.8)
                shot("\(mode)-14b-room-summary-kept")
                // A second tap lands where the shield badge now sits: the glass must not take it.
                let first = tile.value as? String ?? "?"
                tile.tap()
                settle(0.6)
                let second = tile.value as? String ?? "?"
                note("room summary (\(mode)): tile value '\(first)' after the first tap, '\(second)' after a second tap over the glass badge")
            } else {
                note("room summary (\(mode)): no tile to flip, so no kept-badge shot")
            }
        } else {
```

- [ ] **Step 4: Check the file is whole.** `grep -rn "BlurEffectView\|glassFill" ios/PurgeQuest` must now name `BlurEffectView` only in `BlurEffectView.swift` and `GlassBackground.swift`, and `glassFill` only in `Color+Theme.swift` and `GlassBackground.swift`.

- [ ] **Step 5: Commit** (`fix(material): the duplicate strip and the room-summary badges on the glass`).

## Task 3: Check 21

**Files:**
- Modify: `tools/ci/repo_guard.py` (after check 20, before the `if failures:` block)

Two rules, one family. Rule (a) is the spec's: a file that draws on-glass text draws the glass. Rule (b) is one line beyond the spec's wording and is what makes "one glass" a fact: the blur is drawn by `GlassBackground` alone, so a blur without the tint (the duplicate strip's bug) cannot be written again, and the `glassFill` alternative in (a) can only ever mean a deliberate tint-only chip.

- [ ] **Step 1: Write the check.**

```python
# 21. one glass (workstream 7c)
# (a) A view that draws text in a color made for the glass strip over a photograph (onGlass, onGlassMuted,
#     brassOnGlass, patinaOnGlass) draws the glass in the same file: `GlassBackground`, or at least the tint
#     (`glassFill`). The duplicate card's strip once had the blur and no tint under that text, so the 4.5:1 that
#     ThemePaletteTests proves for the glass was not true there.
# (b) The blur is drawn by `GlassBackground` alone: `BlurEffectView` is named in no other view, so a blur without
#     the tint cannot be written again.
GLASS_TEXT = re.compile(r"\b(onGlass|onGlassMuted|brassOnGlass|patinaOnGlass)\b")
GLASS_DRAWN = re.compile(r"\b(GlassBackground|glassFill)\b")
BLUR_VIEW = re.compile(r"\bBlurEffectView\b")
GLASS_OWNERS = {"Color+Theme.swift", "GlassBackground.swift", "BlurEffectView.swift"}
for f in sorted((IOS / "PurgeQuest").rglob("*.swift")):
    if f.name in GLASS_OWNERS:
        continue
    where = f.relative_to(ROOT)
    code = strip_comments(f.read_text())
    if GLASS_TEXT.search(code) and not GLASS_DRAWN.search(code):
        failures.append(f"glass: {where} draws on-glass text but not the glass; put it on GlassBackground(in:)")
    if BLUR_VIEW.search(code):
        failures.append(f"glass: {where} draws BlurEffectView directly; use GlassBackground(in:), which adds the tint")
```

- [ ] **Step 2: It passes on the new tree.** `python3 -I tools/ci/repo_guard.py` prints `repo_guard ok`.

- [ ] **Step 3: It fails on the old one.** Check out `origin/main`'s Swift files into a scratch worktree, copy the new `repo_guard.py` in, run it. Expected, and no other `glass:` line: `DuplicateGroupCard.swift` for (a) and (b), `CoachMarkOverlay.swift` and `ExhibitFrame.swift` for (b). `RoomSummaryView.swift` passes (a) through `glassFill`, which is the tint-only half that 7c fixes by moving it to the token, not by the lint.

- [ ] **Step 4: Commit** (`feat(guard): one glass (check 21)`).

## Task 4: Docs, the PR

- [ ] `docs/design/DESIGN_SYSTEM.md`: rule 12, "One glass over photographs": `GlassBackground(in:)`, what it is, that nothing else draws it, `repo_guard` check 21, the blur radius that cannot be set. `UndoPill` is the one material that stays on the system's `.ultraThinMaterial`, because it floats over the canvas, not a photo.
- [ ] `docs/design/UI_ASSESSMENT.md`: an *Amended 7 December 2026 (workstream 7c)* line under "Glass over photographs": built as `GlassBackground`; the 20 pt blur is the system's dark ultra-thin material, since no radius can be set; the tint is what is pinned.
- [ ] The spec's section 4: "three photo-overlay sites" becomes "four".
- [ ] `README.md`: the harness count does not change (this plan adds no pure test); nothing to edit unless a count moved.
- [ ] This plan's section 9, "As built".
- [ ] Push; open the PR (title `feat: workstream 7c, material (one glass over photographs)`); subscribe; read CI in the order in the constraints; take before and after contact sheets of the four sites from the `ui-snapshots` artifact, Light and Dark, and put the CI results in the PR description.

---

## 5. Verification

| What | Where | Proves |
|---|---|---|
| Compile | `build-and-analyze` | `GlassBackground` and its four call sites build; a missed `BlurEffectView` use still builds, so the lint covers it |
| Check 21 | `repo-guard` | on the new tree it passes; on `79b63b6`'s tree it names the four files above (Task 3, step 3) |
| `ThemePaletteTests` | `swift-pure-logic`, `unit-tests` | the tint stays dark over white and every glass text color clears 4.5:1; unchanged by 7c |
| The tour | `unit-tests`, `UI snapshots` | the duplicate strip is darker, the chip and the coach mark are unchanged, the kept shield (`14b`) sits on the glass |
| A tap over the glass badge still toggles the tile | `unit-tests`, `UI snapshots` (the tour's `14b` step taps a tile, then taps it again over the shield badge it now shows, and notes the tile's value after each tap: `Kept`, then `Marked to move to Recently Deleted`) | the glass inside the button's label does not take the tap |

**Not verifiable here, and said so in the PR:** how the glass looks over a real photo on a device; whether the added blur on the Room Summary's badges costs anything while the grid scrolls (a room is 20 tiles and the grid is lazy, so at most the tiles on screen carry one to two small blurs each; nothing here can measure it); how the system treats the blur under Reduce Transparency.

## 6. Risks

| Risk | Why | What limits it |
|---|---|---|
| A UIKit blur inside a `Button` label takes the tap | the Room Summary badges are the first glass inside a button | `allowsHitTesting(false)` in the token; the tour's second tap over the badge (Task 2, step 3), read from the log, not a gate (the tour is best-effort) |
| Blur views in a scrolling grid cost frame time | up to 60 badges in a 20-tile room, in a lazy grid | the blur is small (a 24 to 40 pt badge) and only on-screen tiles exist; the fallback if a device shows a problem is a tint-only badge, one line in `DecisionTile`, recorded here and not taken without a measurement |
| `clipShape` on a `UIVisualEffectView` renders differently on a small circle | a mask over a blur | the same clip is what the chip and coach mark use today, in capsules; the tour shows the circles |
| The strip is darker than it was | the tint is the fix | it is what the glass tests assume; the tour shows it |
| The lint is too blunt | (a) matches a color name anywhere in a file | the four view files that use those colors are the ones it checks (`Color+Theme.swift` defines them and is exempt); `glassFill` alone still passes (a) |

## 7. Out of scope

A blur radius, a Core Image or Metal pass; `UndoPill`; any new hue, any new tint value; any motion; the tab bar and navigation chrome (system material, not over a photo); the share card; any screen or flow change; the widget.

## 8. Self-review

- **Spec coverage:** 7.1 (Task 1; the radius point is in the constraints and the view's header), 7.2's four rows (Tasks 1 and 2) and the unchanged `UndoPill` (section 7), 7.3's lint (Task 3), 9's one tour shot (Task 2, step 3). The spec's one count error is recorded in section 2.
- **Placeholders:** none. Every edit shows its replacement; the lint shows its code.
- **Type consistency:** `GlassBackground`, `init(in:)`, `BlurEffectView`, `Color.glassFill` are named the same in every task.

## 9. As built

**Counts.** One new view (`GlassBackground`), six call sites on it: the exhibit chip, the coach mark's two chips, the duplicate strip, and the Room Summary's three badges (play, duration, keep shield). `BlurEffectView` is now named in two files (its own and `GlassBackground`'s) where it was named in four; `glassFill` is read by `GlassBackground` alone. One lint (check 21, two rules). One added tour shot per appearance (`14b-room-summary-kept`). No pure-logic test was added, so the harness count in the README is unchanged (553 tests in 42 suites).

**What changed on the way.**

1. **The token is not a hit target.** `GlassBackground` ends in `.allowsHitTesting(false)`. The two sites that already drew this are not tappable; the Room Summary's badges sit inside a `Button` label, and a UIKit view there should not take the tap. It is in the token, not at the call site, because a background is never a tap target.
2. **The lint has a second rule.** The spec asks for one lint (on-glass text needs the glass in the file). Rule (b), `BlurEffectView` only inside `GlassBackground`, is added to it, because without it "one glass" is a convention: the duplicate strip's bug was a raw blur written beside on-glass text. Proved on the `79b63b6` tree: it names the duplicate card (both rules), the coach mark and the exhibit frame (rule b), and passes on this one.
3. **Four sites, not three.** Spec section 4 said three; section 7.2 and the code say four. The spec's section 4 and status line are corrected.

**What did not change.** The tint (`#080C0A` at 0.82), every on-glass text color, and `ThemePaletteTests`. `UndoPill` is on `.ultraThinMaterial`, as the spec says. The chip and the coach mark draw exactly what they drew.

**Left alone, on purpose.**

- A blur radius (see the constraints), and how the system draws the blur under Reduce Transparency.
- The `.black.opacity(0.6)` duration chip and the `DELETE`/`KEEP` badge fill on the duplicate strip: they sit on the glass and are not the glass.
- The tab bar and navigation chrome (system material, not over a photo).

**Verification.** Recorded in the PR description from the CI runs on the pushed head, and the before and after pictures from the `ui-snapshots-tour` artifact. Not verified: the glass over a real photo on a device, and the cost of the Room Summary badges' blur while the grid scrolls.
