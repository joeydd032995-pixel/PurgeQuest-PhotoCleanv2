#!/usr/bin/env python3
"""Static guards for PurgeQuest's non-negotiable contracts. Runs anywhere (no Xcode needed).

  python3 -I tools/ci/repo_guard.py

Checks:
  1. Fully offline: no networking APIs in the app, widget, or test sources.
  2. No third-party dependencies: the Xcode project has no Swift package references.
  3. Recoverable deletion only: PHAssetChangeRequest.deleteAssets is called from PhotoLibraryService alone.
  4. Seasonal exclusiveCosmeticIDs all exist in the seeded cosmetic catalog.
  5. Every swift_harness source/test file named in run.sh exists.
  6. Appearance contract: nothing pins the app to Light or Dark (the user's setting decides).
  7. Design assets the code relies on exist: the emblem and one icon per Bestiary family.
  8. Widget palette: the home-screen widgets' colors match the app's Classic palette, stay readable
     on the widget backgrounds, and the widget views use no fixed colors.
  9. Sprite sheets: each SpriteArt sheet is an imageset exactly frames x cell wide, its pets are in the
     cosmetic catalog, and the Wraith monsters have a sheet.
 10. StoreKit: the local Configuration.storekit and StoreKitService.ProductID list the same products,
     each with the same kind (consumable or not).
     The gem packs also end in 9 cents and each bigger pack is dearer and better value (more gems a dollar).
 11. App Group: both entitlements name one identical group, both targets use that name and the same
     snapshot key, and the snapshot struct has the same fields on both sides.
 12. Privacy manifests: the app and the widget each ship a PrivacyInfo.xcprivacy that declares no
     tracking and no collected data, and a reason for every required-reason API its sources call.
 13. Versions: the app and the widget carry the same marketing and build version.
 14. No web-app leftovers: nothing from a React Native / Expo template is in the tree.
 15. Rork's build-time Config.swift is not used by the app, and a copy in the tree holds no values.
 16. Cinzel license: the Credits screen shows the SIL Open Font License from a data asset, and that
     asset is byte-identical to the copy kept in docs/licenses.
 17. Visible wording: nothing the player reads says "spare" (keeping a photo is free, D1, so there is
     nothing to be spared from). Names in code, such as SparedMediaRecord, are not visible and stay.
 18. "Purge" is a name, not an action: the player-facing word for removing a photo is "delete".
 19. One surface system (workstream 7a): three corner radii by name, and a per-file ratchet on hand-built panel fills.
 20. One type system (workstream 7b): no `.caption2` (11 pt), `Font.custom` only in DungeonFont.swift, and no literal
     `.system(size:)` under 12 pt.
"""
import json
import plistlib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
IOS = ROOT / "ios"
failures = []


def swift_files(*dirs):
    for d in dirs:
        yield from (IOS / d).rglob("*.swift")


def strip_comments(text):
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    return re.sub(r"//.*", "", text)


# 1. offline
NETWORK = re.compile(
    r"\b(URLSession|URLRequest|NWConnection|NWPathMonitor|CFNetwork|WKWebView|SFSafariViewController|"
    r"Network\.framework|MultipeerConnectivity)\b|^\s*import\s+(Network|WebKit|SafariServices|MultipeerConnectivity)\b",
    re.M,
)
for f in swift_files("PurgeQuest", "PurgeQuestWidget"):
    for m in NETWORK.finditer(strip_comments(f.read_text())):
        failures.append(f"offline contract: {f.relative_to(ROOT)} uses network API '{m.group(0).strip()}'")

# 2. no packages
pbx = (IOS / "PurgeQuest.xcodeproj/project.pbxproj").read_text()
if re.search(r"XCRemoteSwiftPackageReference|XCLocalSwiftPackageReference|XCSwiftPackageProductDependency", pbx):
    failures.append("dependency contract: project.pbxproj references a Swift package")
for name in ("Package.resolved", "Podfile", "Cartfile"):
    if any(IOS.rglob(name)):
        failures.append(f"dependency contract: found {name}")

# 3. recoverable deletion
allowed = "ios/PurgeQuest/Services/PhotoLibraryService.swift"
for f in swift_files("PurgeQuest", "PurgeQuestWidget"):
    rel = str(f.relative_to(ROOT))
    code = strip_comments(f.read_text())
    if "PHAssetChangeRequest.deleteAssets" in code and rel != allowed:
        failures.append(f"deletion contract: {rel} deletes assets outside PhotoLibraryService")
    if re.search(r"FileManager[^\n]*removeItem[^\n]*(asset|photo|PHAsset)", code, re.I):
        failures.append(f"deletion contract: {rel} removes photo files directly")
if "PHAssetChangeRequest.deleteAssets" not in (ROOT / allowed).read_text():
    failures.append("deletion contract: PhotoLibraryService no longer uses PHAssetChangeRequest.deleteAssets")

# 4. seasonal cosmetic IDs
seasonal = (IOS / "PurgeQuest/Services/SeasonalEventService.swift").read_text()
catalog = (IOS / "PurgeQuest/Services/GameDataService.swift").read_text()
catalog_ids = set(re.findall(r'CosmeticItem\(\s*id:\s*"([^"]+)"', catalog))
used = set()
for block in re.findall(r"exclusiveCosmeticIDs:\s*\[([^\]]*)\]", seasonal):
    used |= set(re.findall(r'"([^"]+)"', block))
if not used:
    failures.append("seasonal check: found no exclusiveCosmeticIDs (parser out of date?)")
for cid in sorted(used - catalog_ids):
    failures.append(f"seasonal check: exclusive cosmetic '{cid}' is not in the seeded catalog")

# 5. harness files exist
run_sh = (ROOT / "tools/swift_harness/run.sh").read_text()
harness_sources = [n for m in re.finditer(r"for [fs] in ([^;]+); do", run_sh) for n in m.group(1).split()]
if len(harness_sources) < 20:
    failures.append("harness: found too few sources in run.sh (parser out of date?)")
for n in harness_sources:
    if not (IOS / "PurgeQuest" / f"{n}.swift").exists():
        failures.append(f"harness: run.sh lists missing source {n}.swift")
for m in re.finditer(r"for t in ([^;]+); do", run_sh):
    for n in m.group(1).split():
        if not (IOS / "PurgeQuestTests" / f"{n}.swift").exists():
            failures.append(f"harness: run.sh lists missing test {n}.swift")

# 6. no pinned appearance
for f in swift_files("PurgeQuest"):
    if re.search(r"preferredColorScheme\(\s*\.(dark|light)\s*\)", strip_comments(f.read_text())):
        failures.append(f"appearance contract: {f.relative_to(ROOT)} pins the color scheme; use AppearanceMode")
if re.search(r"INFOPLIST_KEY_UIUserInterfaceStyle\s*=\s*(Dark|Light)", pbx):
    failures.append("appearance contract: project.pbxproj pins UIUserInterfaceStyle")

# 7. design assets exist
catalog_dir = IOS / "PurgeQuest/Assets.xcassets"
family_src = (IOS / "PurgeQuest/Models/MonsterFamily.swift").read_text()
family_cases = re.findall(r"^\s*case (\w+)\s*$", family_src.split("var displayName")[0], re.M)
if len(family_cases) != 6:
    failures.append(f"design assets: expected 6 MonsterFamily cases, parsed {len(family_cases)}")
for case in family_cases:
    folder = catalog_dir / f"Family-{case}.imageset"
    if not (folder / "Contents.json").exists() or not list(folder.glob("*.svg")):
        failures.append(f"design assets: missing icon imageset Family-{case}")
emblem = catalog_dir / "PurgeQuestEmblem.imageset"
if not (emblem / "Contents.json").exists() or len(list(emblem.glob("*.png"))) < 1:
    failures.append("design assets: missing PurgeQuestEmblem imageset")

# 8. widget palette
# The widget target is self-contained, so its colors are a copy of the app's Classic palette. Keep the
# copy honest: same values, readable on the widget backgrounds, and (below) no fixed colors in the views.
WIDGET_DIR = IOS / "PurgeQuestWidget"
WIDGET_TOKENS = (
    "canvasTop", "surface", "hairline", "textPrimary", "textSecondary",
    "amber", "sapphire", "crimson", "emerald",
)
WIDGET_FLOORS = {  # (Light, Dark) minimum contrast, as in ThemePaletteTests
    "textPrimary": (7, 7), "textSecondary": (4.5, 4.5),
    "amber": (4.5, 3), "sapphire": (4.5, 3), "crimson": (4.5, 3), "emerald": (4.5, 3),
}
APP_PAIR = (
    r"ThemePair\(light:\s*0x([0-9A-Fa-f]{6}),\s*dark:\s*ThemeRGB\("
    r"(?:hex:\s*0x([0-9A-Fa-f]{6})|red:\s*([0-9.]+),\s*green:\s*([0-9.]+),\s*blue:\s*([0-9.]+))\)\)"
)


def eight_bit(value):
    return int(float(value) * 255 + 0.5)


def app_pair(light, dark_hex, red, green, blue):
    dark = int(dark_hex, 16) if dark_hex else (eight_bit(red) << 16) | (eight_bit(green) << 8) | eight_bit(blue)
    return int(light, 16), dark


def luminance(rgb):
    def channel(value):
        value /= 255
        return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4
    return 0.2126 * channel((rgb >> 16) & 255) + 0.7152 * channel((rgb >> 8) & 255) + 0.0722 * channel(rgb & 255)


def contrast_ratio(a, b):
    la, lb = luminance(a), luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


theme_src = (IOS / "PurgeQuest/Models/ThemePalette.swift").read_text()
classic_src = theme_src.split("static let classic = ThemeNeutrals(", 1)[1].split("static let verdigris", 1)[0]
app_tokens = {m.group(1): app_pair(*m.groups()[1:]) for m in re.finditer(r"(\w+):\s*" + APP_PAIR, classic_src)}
for m in re.finditer(r"static let (\w+)\s*=\s*" + APP_PAIR, theme_src):
    app_tokens.setdefault(m.group(1), app_pair(*m.groups()[1:]))

palette_file = WIDGET_DIR / "WidgetPalette.swift"
if not palette_file.exists():
    failures.append("widget palette: ios/PurgeQuestWidget/WidgetPalette.swift is missing")
    widget_tokens = {}
else:
    widget_tokens = {
        m.group(1): (int(m.group(2), 16), int(m.group(3), 16))
        for m in re.finditer(
            r"static let (\w+)\s*=\s*WidgetPair\(light:\s*0x([0-9A-Fa-f]{6}),\s*dark:\s*0x([0-9A-Fa-f]{6})\)",
            strip_comments(palette_file.read_text()),
        )
    }
    for token in WIDGET_TOKENS:
        if token not in widget_tokens:
            failures.append(f"widget palette: WidgetPalette.{token} is missing")
        elif token not in app_tokens:
            failures.append(f"widget palette: no Classic '{token}' in ThemePalette.swift to compare with (parser out of date?)")
        elif widget_tokens[token] != app_tokens[token]:
            failures.append(
                "widget palette: %s is light %06X / dark %06X but the app's Classic palette has light %06X / dark %06X"
                % (token, *widget_tokens[token], *app_tokens[token])
            )
    for token in sorted(set(widget_tokens) - set(WIDGET_TOKENS)):
        failures.append(f"widget palette: WidgetPalette.{token} is not in WIDGET_TOKENS, so nothing guards it")
    for token, floors in WIDGET_FLOORS.items():
        for index, appearance in enumerate(("Light", "Dark")):
            for background in ("canvasTop", "surface"):
                if token in widget_tokens and background in widget_tokens:
                    got = contrast_ratio(widget_tokens[token][index], widget_tokens[background][index])
                    if got < floors[index]:
                        failures.append(
                            f"widget palette: {token} on {background} in {appearance} is {got:.2f}:1, below {floors[index]}:1"
                        )

widget_views = strip_comments((WIDGET_DIR / "PurgeQuestWidget.swift").read_text())
# The .black font weight is not a color, so take it out first; any other .black (Color.black,
# .foregroundColor(.black), .shadow(color: .black), ...) then fails. A weight written some other way
# trips the check, which is the safe direction.
widget_views = re.sub(r"(?:\bweight\s*:|\.weight\(|\bfontWeight\()\s*\.black\b|\bWeight\.black\b", "", widget_views)
for pattern, what in (
    (r"\bColor\(red:", "a raw Color(red:) literal"),
    (r"\.white\b", ".white"),
    (r"\.black\b", "a black color (.black other than a font weight)"),
):
    if re.search(pattern, widget_views):
        failures.append(f"widget palette: PurgeQuestWidget.swift uses {what}; use the Color.widget* tokens")

# 9. sprite sheets: every SpriteArt sheet is an imageset whose PNG is exactly frames x cell wide, every
# pet sprite names a catalog pet, and every Wraith monster has a sheet.
import struct

sprite_src = (IOS / "PurgeQuest/Views/Components/SpriteSheetView.swift").read_text()
sheets = re.findall(
    r'SpriteSheet\(asset:\s*"([^"]+)",\s*frames:\s*(\d+),\s*cellWidth:\s*(\d+),\s*cellHeight:\s*(\d+)', sprite_src
)
if not sheets:
    failures.append("sprite sheets: found no SpriteSheet declarations (parser out of date?)")
for asset, frames, cw, ch in sheets:
    pngs = list(catalog_dir.rglob(f"{asset}.imageset/*.png"))
    if len(pngs) != 1:
        failures.append(f"sprite sheets: expected one PNG in imageset {asset}, found {len(pngs)}")
        continue
    header = pngs[0].read_bytes()[:24]
    if header[:8] != b"\x89PNG\r\n\x1a\n":
        failures.append(f"sprite sheets: {asset} is not a PNG")
        continue
    width, height = struct.unpack(">II", header[16:24])
    if (width, height) != (int(frames) * int(cw), int(ch)):
        failures.append(f"sprite sheets: {asset} is {width}x{height}, expected {int(frames) * int(cw)}x{ch} ({frames} frames of {cw}x{ch})")
for pet_id in re.findall(r'case "(pet\.[A-Za-z]+)":\s*return \(', sprite_src):
    if pet_id not in catalog_ids:
        failures.append(f"sprite sheets: pet sprite '{pet_id}' is not in the seeded cosmetic catalog")
monster_src = (IOS / "PurgeQuest/Models/MonsterType.swift").read_text()
for wraith in ("mistWraith", "tatterWraith", "voidWraith"):
    if f"case .{wraith}:" not in sprite_src:
        failures.append(f"sprite sheets: monster {wraith} has no sheet in SpriteArt.monsterSheet")
    if not re.search(rf"^\s*case {wraith}\s*$", monster_src, re.M):
        failures.append(f"sprite sheets: MonsterType has no case {wraith}")

# 10. StoreKit products
storekit = json.loads((IOS / "PurgeQuest/Configuration.storekit").read_text())
store_src = (IOS / "PurgeQuest/Services/StoreKitService.swift").read_text()
config_products = {p["productID"]: p["type"] for p in storekit.get("products", [])}
code_products = dict(re.findall(r'case (\w+)\s*=\s*"(com\.purgequest\.[^"]+)"', store_src))
consumable_block = re.search(r"var isConsumable: Bool \{.*?case ([^:]+): return true", store_src, re.S)
consumable_cases = set(re.findall(r"\.(\w+)", consumable_block.group(1))) if consumable_block else set()
if not code_products or not consumable_cases:
    failures.append("storekit: could not read ProductID from StoreKitService.swift (parser out of date?)")
for pid in sorted(set(config_products) ^ set(code_products.values())):
    where = "Configuration.storekit" if pid in config_products else "StoreKitService.ProductID"
    failures.append(f"storekit: product '{pid}' is only in {where}")
for case, pid in code_products.items():
    kind = config_products.get(pid)
    if kind and (kind == "Consumable") != (case in consumable_cases):
        failures.append(f"storekit: '{pid}' is {kind} in Configuration.storekit but StoreKitService treats it otherwise")
if storekit.get("subscriptionGroups"):
    failures.append("storekit: Configuration.storekit has subscriptions; the app sells none")

# 10b. Gem packs (owner, 20 November 2026): every price ends in 9 cents, and a bigger pack is always the better
# value, so the price rises with the size and the gems a dollar rise with it.
from decimal import Decimal
_packs = []
for _p in storekit.get("products", []):
    _m = re.fullmatch(r"com\.purgequest\.gems\.(\d+)", _p["productID"])
    if _m and _p["type"] == "Consumable":
        _packs.append((int(_m.group(1)), _p["displayPrice"]))
_packs.sort()
for _gems, _price in _packs:
    if not _price.endswith("9"):
        failures.append(f"storekit: the {_gems}-gem pack costs {_price}, which does not end in 9 cents")
for (_g1, _p1), (_g2, _p2) in zip(_packs, _packs[1:]):
    if Decimal(_p2) <= Decimal(_p1):
        failures.append(f"storekit: the {_g2}-gem pack ({_p2}) is not dearer than the {_g1}-gem pack ({_p1})")
    elif Decimal(_g2) / Decimal(_p2) <= Decimal(_g1) / Decimal(_p1):
        failures.append(f"storekit: the {_g2}-gem pack ({_p2}) is not better value than the {_g1}-gem pack ({_p1}): "
                        f"{Decimal(_g2) / Decimal(_p2):.0f} against {Decimal(_g1) / Decimal(_p1):.0f} gems a dollar")

# 11. App Group and the widget snapshot
def entitled_groups(rel):
    return plistlib.loads((IOS / rel).read_bytes()).get("com.apple.security.application-groups", [])


app_groups = entitled_groups("PurgeQuest/PurgeQuest.entitlements")
widget_groups = entitled_groups("PurgeQuestWidget/PurgeQuestWidget.entitlements")
if len(app_groups) != 1 or app_groups != widget_groups:
    failures.append(f"app group: entitlements differ or are not exactly one group (app {app_groups}, widget {widget_groups})")
app_snapshot = (IOS / "PurgeQuest/Services/WidgetSnapshotService.swift").read_text()
widget_snapshot = (IOS / "PurgeQuestWidget/SharedSnapshot.swift").read_text()
for constant in ("appGroupID", "snapshotKey"):
    values = [re.findall(rf'static let {constant} = "([^"]+)"', src) for src in (app_snapshot, widget_snapshot)]
    if len(values[0]) != 1 or values[0] != values[1]:
        failures.append(f"app group: {constant} differs between the app and the widget ({values[0]} vs {values[1]})")
    elif constant == "appGroupID" and values[0] != app_groups:
        failures.append(f"app group: code uses {values[0]} but the entitlements grant {app_groups}")


def snapshot_fields(src):
    body = re.search(r"struct PurgeQuestWidgetSnapshot[^{]*\{(.*?)\n\s*nonisolated static let placeholder", src, re.S)
    return re.findall(r"^\s*var (\w+): (\w+)", body.group(1), re.M) if body else []


if not snapshot_fields(app_snapshot) or snapshot_fields(app_snapshot) != snapshot_fields(widget_snapshot):
    failures.append("app group: PurgeQuestWidgetSnapshot has different fields in the app and the widget; "
                    "the widget would fail to decode and fall back to its placeholder")

# 12. privacy manifests
# Required-reason APIs (Apple: "Describing use of required reason API") and how the sources reach them.
REQUIRED_REASON = {
    "NSPrivacyAccessedAPICategoryUserDefaults": r"\bUserDefaults\b",
    "NSPrivacyAccessedAPICategoryDiskSpace": r"volumeAvailableCapacity\w*|volumeTotalCapacity\w*|\bsystemFreeSize\b|\bsystemSize\b|\bstatv?fs\(",
    "NSPrivacyAccessedAPICategoryFileTimestamp": r"\.creationDateKey\b|\.contentModificationDateKey\b|fileModificationDate|\.modificationDate\b|attributesOfItem|\bf?stat\(",
    "NSPrivacyAccessedAPICategorySystemBootTime": r"\bsystemUptime\b|mach_absolute_time",
    "NSPrivacyAccessedAPICategoryActiveKeyboards": r"activeInputModes",
}
for target in ("PurgeQuest", "PurgeQuestWidget"):
    manifest_path = IOS / target / "PrivacyInfo.xcprivacy"
    if not manifest_path.exists():
        failures.append(f"privacy manifest: {target} has no PrivacyInfo.xcprivacy")
        continue
    manifest = plistlib.loads(manifest_path.read_bytes())
    if manifest.get("NSPrivacyTracking") is not False or manifest.get("NSPrivacyTrackingDomains"):
        failures.append(f"privacy manifest: {target} declares tracking; the app does none")
    if manifest.get("NSPrivacyCollectedDataTypes"):
        failures.append(f"privacy manifest: {target} declares collected data; the app collects none")
    declared = {t["NSPrivacyAccessedAPIType"]: set(t.get("NSPrivacyAccessedAPITypeReasons", []))
                for t in manifest.get("NSPrivacyAccessedAPITypes", [])}
    code = "\n".join(strip_comments(f.read_text()) for f in swift_files(target))
    for category, pattern in REQUIRED_REASON.items():
        used_here = re.search(pattern, code) is not None
        if used_here and not declared.get(category):
            failures.append(f"privacy manifest: {target} calls a {category} API but declares no reason for it")
        if not used_here and category in declared:
            failures.append(f"privacy manifest: {target} declares {category} but no source uses it")
    defaults = declared.get("NSPrivacyAccessedAPICategoryUserDefaults", set())
    if re.search(r"UserDefaults\(suiteName:", code) and "1C8F.1" not in defaults:
        failures.append(f"privacy manifest: {target} uses App Group defaults without reason 1C8F.1")
    if re.search(r"UserDefaults\.standard|@AppStorage", code) and "CA92.1" not in defaults:
        failures.append(f"privacy manifest: {target} uses its own defaults without reason CA92.1")

# 13. versions
for setting in ("MARKETING_VERSION", "CURRENT_PROJECT_VERSION"):
    found = set(re.findall(rf"{setting} = ([^;]+);", pbx))
    if len(found) != 1:
        failures.append(f"versions: {setting} differs between targets or configurations: {sorted(found)}")

# 14. no web-app leftovers
LEFTOVERS = ("package.json", "package-lock.json", "babel.config.js", "metro.config.js", "app.json", "tsconfig.json")
for path in ROOT.rglob("*"):
    if ".git" in path.parts:
        continue
    if path.name in LEFTOVERS or path.name in ("node_modules", ".expo"):
        failures.append(f"leftovers: {path.relative_to(ROOT)} belongs to a React Native / Expo project, not this one")

# 15. Rork's Config.swift
# Rork generates PurgeQuest/Config.swift at build time from its environment (API base URLs, a toolkit
# key). The app is offline and must not depend on it, and a filled-in copy must never reach the repo.
config = IOS / "PurgeQuest/Config.swift"
for f in swift_files("PurgeQuest", "PurgeQuestWidget", "PurgeQuestTests", "PurgeQuestUITests"):
    if f != config and re.search(r"\bConfig\.(EXPO_|allValues)", strip_comments(f.read_text())):
        failures.append(f"config: {f.relative_to(ROOT)} reads Rork's build-time Config; the app must not depend on it")
if config.exists():
    for name, value in re.findall(r'static let (\w+)\s*=\s*"([^"]*)"', config.read_text()):
        if value:
            failures.append(f"config: Config.swift in the tree has a value for {name}; it must stay out of the repository")

# 16. Cinzel license
# Cinzel's license (the SIL Open Font License) asks that its notice and text travel with the font. The
# Credits screen shows the text from the data asset ThirdPartyCredits.fontLicenseAssetName names, so
# that asset must exist and must stay identical to the file kept in docs/licenses.
ofl_docs = ROOT / "docs/licenses/cinzel-OFL.txt"
credits_swift = IOS / "PurgeQuest/Models/ThirdPartyCredits.swift"
asset_name = re.search(r'fontLicenseAssetName\s*=\s*"([^"]+)"', credits_swift.read_text()) if credits_swift.exists() else None
ofl_asset = IOS / f"PurgeQuest/Assets.xcassets/{asset_name.group(1)}.dataset/{asset_name.group(1)}.txt" if asset_name else None
if not ofl_docs.exists():
    failures.append("cinzel license: docs/licenses/cinzel-OFL.txt is missing")
elif ofl_asset is None or not ofl_asset.exists():
    failures.append("cinzel license: ThirdPartyCredits.fontLicenseAssetName does not name a .txt data asset in Assets.xcassets")
elif ofl_docs.read_bytes() != ofl_asset.read_bytes():
    failures.append(f"cinzel license: {ofl_asset.relative_to(ROOT)} differs from docs/licenses/cinzel-OFL.txt")

# 17. visible wording
# D1 made keeping a photo free, so the player-facing word is "keep". Only text inside string literals is
# checked, with comments and the code inside \( ) interpolations removed: `stats.spared` is a property name
# the player never reads, "Forget spared monsters" is something they do.
STRING_LITERAL = re.compile(r'"(?:[^"\\\n]|\\.)*"')
INTERPOLATION = re.compile(r"\\\((?:[^()]|\([^()]*\))*\)")
SPARE_WORD = re.compile(r"\bspar(?:e|ed|es|ing)\b", re.I)
# 18. "Purge" is the app's name and the name of a few things (PurgeQuest, Phantom Purge, Purge Plate, The Great
# Purge, Resolution Purge, the Video Vampire Purge quest), and it stays there. Where the player reads it as an action, a count or
# an instruction, the plain word is "delete" (owner, 15 November 2026): "Photos deleted", never "Photos purged".
# "PurgeQuest" never matches (the word runs on into "Quest"); a name excuses only itself, in any case.
PURGE_WORD = re.compile(r"\bpurg(?:e|ed|es|ing)\b", re.I)
PURGE_NAMES = ("Phantom Purge", "Resolution Purge", "Great Purge", "great.purge", "Purge Plate", "Video Vampire Purge")
for f in swift_files("PurgeQuest", "PurgeQuestWidget"):
    source = f.read_text()
    for literal in STRING_LITERAL.findall(strip_comments(source)):
        visible = INTERPOLATION.sub("", literal)
        m = SPARE_WORD.search(visible)
        if m:
            at = source.find(literal)
            line = source.count("\n", 0, at) + 1 if at >= 0 else "?"
            window = visible[max(0, m.start() - 30):m.end() + 30]
            failures.append(f"visible wording: {f.relative_to(ROOT)}:{line} says \"{m.group(0)}\" to the player in ...{window}...")
        # A name excuses only itself: "Phantom Purge: 12 photos purged" still fails on "purged".
        scrubbed = visible
        for name in PURGE_NAMES:
            scrubbed = re.sub(re.escape(name), " ", scrubbed, flags=re.I)
        pm = PURGE_WORD.search(scrubbed)
        if pm:
            at = source.find(literal)
            line = source.count("\n", 0, at) + 1 if at >= 0 else "?"
            window = scrubbed[max(0, pm.start() - 30):pm.end() + 30]
            failures.append(f"visible wording: {f.relative_to(ROOT)}:{line} says \"{pm.group(0)}\" to the player (say \"delete\"; \"Purge\" is only a name) in ...{window}...")

# 19. one surface system (workstream 7a)
# (a) Three corner radii (design rule 4): a view names `DungeonRadius.chip`, `.card` or `.hero`, never a number of 5 or
# more. The two marks under 5 pt (a 3 pt progress segment, a 4 pt tag) and expressions such as `14 * u` (sprite
# geometry that scales with the avatar) are not matched. A declared default (`var cornerRadius: CGFloat = 12`) is.
RADIUS_LITERAL = re.compile(r"\bcornerRadius:\s*(?:CGFloat\s*=\s*)?(\d+(?:\.\d+)?)(?=\s*[,)]|\s*$)")
for f in sorted((IOS / "PurgeQuest" / "Views").rglob("*.swift")):
    for number, line in enumerate(f.read_text().splitlines(), 1):
        for m in RADIUS_LITERAL.finditer(re.sub(r"//.*", "", line)):
            if float(m.group(1)) >= 5:
                failures.append(
                    f"corner radius: {f.relative_to(ROOT)}:{number} uses the literal {m.group(1)}; "
                    "use DungeonRadius.chip (8), .card (12) or .hero (16)"
                )

# (b) A new `Color.dungeonStone` or `dungeonStoneLight` in a view is usually a new hand-built copy of the panel. The count per
# file may only go down. The baseline lists every file that still has one, with the reason (a selection chip, an accent
# ring, a well, a fill behind a sprite): a file with no reason cannot be added. Lower a count in the same commit that lowers it
# in the code. `python3 -I tools/ci/repo_guard.py --write-ui-baseline` rewrites the counts and keeps the reasons.
STONE = re.compile(r"\bdungeonStone(?:Light)?\b")
UI_BASELINE = ROOT / "tools" / "ci" / "ui_lint_baseline.json"
stone_counts = {}
for f in sorted((IOS / "PurgeQuest" / "Views").rglob("*.swift")):
    if f.name == "DungeonSurface.swift":
        continue
    found = len(STONE.findall(strip_comments(f.read_text())))
    if found:
        stone_counts[str(f.relative_to(IOS / "PurgeQuest" / "Views"))] = found
if UI_BASELINE.exists():
    baseline = json.loads(UI_BASELINE.read_text())
else:
    baseline = {"dungeonStone": {}, "why": {}}
if "--write-ui-baseline" in sys.argv:
    baseline["dungeonStone"] = stone_counts
    baseline["why"] = {name: baseline["why"].get(name, "UNSET: say why this file keeps a hand-built fill") for name in stone_counts}
    UI_BASELINE.write_text(json.dumps(baseline, indent=2, sort_keys=True) + "\n")
    print(f"wrote {UI_BASELINE.relative_to(ROOT)}: {sum(stone_counts.values())} fills in {len(stone_counts)} files")
    sys.exit(0)
allowed = baseline.get("dungeonStone", {})
for name, found in stone_counts.items():
    if found > allowed.get(name, 0):
        failures.append(
            f"hand-built panel: {name} has {found} stone fill(s), the baseline allows {allowed.get(name, 0)}; "
            "use DungeonPanelBackground (a selection chip or an accent ring is a reason to raise the baseline, in review)"
        )
for name, count in allowed.items():
    if stone_counts.get(name, 0) < count:
        failures.append(f"hand-built panel: {name} is down to {stone_counts.get(name, 0)}; lower its baseline from {count} (ratchet)")
    reason = baseline.get("why", {}).get(name, "").strip()
    if not reason or reason.startswith("UNSET"):
        failures.append(f"hand-built panel: {name} has no reason in {UI_BASELINE.relative_to(ROOT)}")

# 20. one type system (workstream 7b)
# (a) Nothing in the app is set in .caption2 (11 pt): the smallest text is `pqMeta` (12 pt, design rule 6). The widget is its
#     own target with its own layout and is not checked here.
# (b) `Font.custom` is called in DungeonFont.swift only: a view names a type role (`.pqText(.title)`), never a face.
# (c) A literal `.system(size:)` is 12 pt or more (an icon glyph). A size written as an expression (`5.5 * u`, `size * 0.14`)
#     is avatar, sprite or particle art and lives in the files below.
CAPTION2 = re.compile(r"\.caption2\b")
FONT_CUSTOM = re.compile(r"\bFont\.custom\(|\.custom\(\s*\"")
SYSTEM_SIZE_CALL = re.compile(r"\.system\(size:")
SYSTEM_SIZE_LITERAL = re.compile(r"\.system\(size:\s*([0-9]+(?:\.[0-9]+)?)\s*[,)]")
ART_SIZE_FILES = {"MiniAvatar+Heads.swift", "MiniAvatar+Pets.swift", "ParticleEffectView.swift",
                  "CharacterAvatarView.swift", "HeroSpriteView.swift"}
for f in sorted((IOS / "PurgeQuest").rglob("*.swift")):
    where = f.relative_to(ROOT)
    for number, line in enumerate(f.read_text().splitlines(), 1):
        code = re.sub(r"//.*", "", line)
        if CAPTION2.search(code):
            failures.append(f"type: {where}:{number} uses .caption2 (11 pt); use .pqMeta (12 pt)")
        if f.name != "DungeonFont.swift" and FONT_CUSTOM.search(code):
            failures.append(f"type: {where}:{number} calls Font.custom; name a type role (.pqText) in DungeonFont.swift instead")
        for call in SYSTEM_SIZE_CALL.finditer(code):
            literal = SYSTEM_SIZE_LITERAL.match(code, call.start())
            if literal:
                if float(literal.group(1)) < 12:
                    failures.append(f"type: {where}:{number} sets a {literal.group(1)} pt system font; nothing is set under 12 pt")
            elif f.name not in ART_SIZE_FILES:
                failures.append(f"type: {where}:{number} sizes a system font by an expression; only {sorted(ART_SIZE_FILES)} may")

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

if failures:
    print("repo_guard FAILED:")
    for f in failures:
        print("  -", f)
    sys.exit(1)
print(f"repo_guard ok ({len(used)} seasonal IDs, {len(catalog_ids)} catalog items, {len(family_cases)} family icons, "
      f"{len(widget_tokens)} widget tokens, {len(sheets)} sprite sheets, {len(code_products)} store products, "
      f"app group {app_groups[0] if app_groups else '-'})")
