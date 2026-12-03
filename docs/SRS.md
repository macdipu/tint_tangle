# Tint Tangle: Software Requirements Specification (SRS)

| Field | Value |
|---|---|
| Product | Tint Tangle |
| Package ID | `com.chowdhuryelab.tint_tangle` |
| Version | 0.1 (Draft) |
| Date | 2026-12-03 |
| Related | [BRD.md](BRD.md) |

## 1. Introduction
### 1.1 Purpose
Specify functional and non-functional requirements for Tint Tangle, a Flutter and Flame color-sorting puzzle game.

### 1.2 Definitions
| Term | Meaning |
|---|---|
| Bottle | Container holding up to `capacity` color layers |
| Layer | One unit of a single color inside a bottle |
| Pour | Move top same-color layers from a source bottle into a target bottle |
| Capacity | Max layers per bottle (default 4) |
| Solved | Every bottle is empty or full with one color |

### 1.3 References
Flutter, Flame engine docs, Google Play policies, BRD.

## 2. Overall Description
### 2.1 Product perspective
Standalone offline mobile game, with optional network use only for ads, IAP, and analytics.

### 2.2 User classes
Casual players (primary). Color-blind players (accessibility mode).

### 2.3 Operating environment
- Android 7.0+ (API 24+), iOS 13+, modern web browsers
- Flutter stable, Dart 3.x, Flame 1.x

### 2.4 Constraints
- 60 fps target, **portrait-up orientation only** (locked in manifest, plist and code; no landscape layouts)
- APK/AAB size under 40 MB
- No mandatory network connection

## 3. System Architecture
```
lib/
  main.dart                    app entry, GameWidget, overlays
  core/
    constants.dart             capacity, colors, durations
    palette.dart               color id -> Color + symbol
  logic/                       pure Dart, no Flutter imports
    bottle_model.dart
    game_state.dart            canPour, pour, undo, isWin
    level_generator.dart       reverse-move solvable generator
    level_config.dart          level number -> difficulty params
    solver.dart                BFS/DFS validator (tests, hints)
  game/                        Flame layer
    tint_tangle_game.dart      FlameGame root
    bottle_component.dart      render + tap
    pour_animation.dart        tilt, stream, layer tween
    effects/                   splash, win particles
  services/
    storage_service.dart       shared_preferences wrapper
    audio_service.dart         flame_audio wrapper
    ads_service.dart           abstract + AdMob impl
    iap_service.dart
    analytics_service.dart
  ui/                          Flutter overlays
    main_menu.dart, hud.dart, win_overlay.dart,
    settings_overlay.dart, level_select.dart
test/
  logic/                       unit tests
```
**Principle:** game rules live in `logic/` (pure, testable); Flame components only render state and forward input.

## 4. Functional Requirements

### 4.1 Gameplay
| ID | Requirement | Priority |
|---|---|---|
| FR-1 | Display N bottles in a responsive grid sized to screen | Must |
| FR-2 | Tap a non-empty bottle to select it (visual lift/highlight); tap again to deselect | Must |
| FR-3 | With one selected, tapping another bottle attempts a pour | Must |
| FR-4 | Pour is valid if target is empty, or target top color equals source top color and target has free space | Must |
| FR-5 | A pour transfers all contiguous top layers of the source color, limited by target free space | Must |
| FR-6 | Invalid pour gives feedback (shake + sound) and keeps state unchanged | Must |
| FR-7 | Pour is animated: source tilts over target, stream draws, layer heights tween | Must |
| FR-8 | Input is blocked during an animation or queued safely | Must |
| FR-9 | Level is won when every bottle is empty or full single-color; show win overlay | Must |
| FR-10 | Move counter shown in HUD | Should |

### 4.2 Helpers
| ID | Requirement | Priority |
|---|---|---|
| FR-11 | **Undo**: revert last pour; unlimited stack within a level | Must |
| FR-12 | **Restart**: reset level to its initial state | Must |
| FR-13 | **Add bottle**: via rewarded ad or coins, max 1 per level (2 on boss); 1 free per level in levels 1-20 | Should |
| FR-14 | **Hint**: highlight a valid useful move using the solver (rewarded) | Could |

### 4.3 Levels and progression
| ID | Requirement | Priority |
|---|---|---|
| FR-15 | Levels generated deterministically from level number (seeded RNG) | Must |
| FR-16 | Generator shuffles layers into full bottles plus empty bottles from a seed, and keeps only layouts the solver proves solvable (see 5.4) | Must |
| FR-17 | Difficulty curve: colors 3 to 12, empty bottles 2 to 1, more hidden layers and mechanics with level | Must |
| FR-18 | Solver validates generated levels in tests; no level without a solution | Must |
| FR-19 | Reject already-solved or trivially solved starts (regenerate) | Must |
| FR-20 | Level select screen shows completed, current, locked levels | Should |

Reference difficulty table:
| Levels | Colors | Bottles | Empty |
|---|---|---|---|
| 1-5 | 3 | 5 | 2 |
| 6-20 | 4-6 | 6-8 | 2 |
| 21-60 | 7-9 | 9-11 | 2 |
| 61+ | 10-12 | 12-14 | 1-2 |

### 4.4 Persistence and settings
| ID | Requirement | Priority |
|---|---|---|
| FR-21 | Save highest unlocked level, current level, stars/stats locally | Must |
| FR-22 | Save settings: sound, music, haptics, color-blind mode | Must |
| FR-23 | Optionally resume in-progress level after app restart | Should |

### 4.5 Audio and feedback
| ID | Requirement | Priority |
|---|---|---|
| FR-24 | SFX: select, pour, invalid, win, button | Must |
| FR-25 | Background music with toggle | Should |
| FR-26 | Haptic feedback on select/pour/win where supported | Should |

### 4.6 Accessibility
| ID | Requirement | Priority |
|---|---|---|
| FR-27 | Color-blind mode overlays a unique symbol/pattern on each color layer | Should |
| FR-28 | Minimum tap target 48 dp; readable HUD contrast | Should |

### 4.7 Monetization and services
| ID | Requirement | Priority |
|---|---|---|
| FR-29 | Interstitial ad every N completed levels (default 3), never during play | Should |
| FR-30 | Rewarded ad for extra bottle, undo refill, hint | Should |
| FR-31 | ~~Remove Ads IAP~~ (parked). Replaced by Calm Hour (300 coins, 60 min no interstitials) and Ad break pass (rewarded, 30 min) | Should |
| FR-32 | Consent dialog (GDPR/UMP) before ad requests where required | Must |
| FR-33 | Analytics events: level_start, level_complete, level_fail/restart, undo_used, ad_shown | Should |

### 4.8 Engagement, balance and economy
Details in [GAME_DESIGN_BALANCE_MONETIZATION.md](GAME_DESIGN_BALANCE_MONETIZATION.md).

| ID | Requirement | Priority |
|---|---|---|
| FR-34 | Stars (1-3) per level from moves vs. solver optimal; best result saved | Must |
| FR-35 | Coin economy and helper costs, values remote-configurable | Should |
| FR-36 | Daily challenge (one curated hard puzzle per day, bonus reward) in MVP | Must |
| FR-37 | Login streak, chapters every 20 levels, cosmetic skins | Should |
| FR-38 | Mechanics: hidden layers (L25), tall bottles (L50), locked bottles (L80), frozen layers (L120), move-limit boss (L150) | Could (post-MVP except hidden layers) |
| FR-39 | Offline level-pack tool: generate, solver-score, curate levels 1-300 as JSON following the sawtooth curve | Must |
| FR-40 | Anti-frustration: free hint after 3 restarts, free extra bottle after 6 | Should |
| FR-44 | Potion Shop: completed bottles become potions; customer orders pay coins + tips; restock every 4 h | Must |
| FR-45 | Familiar pet: reacts to play, grows by days played, daily gift, cosmetic outfits | Should |
| FR-46 | Color Mixing cauldron bottles from level 40 | Should |
| FR-47 | Zen Mode (L30): endless, no stars, no interstitials | Should |
| FR-48 | Coin economy per PLAY_POLICY_HOOKS_COIN_ECONOMY.md Part D; no real-money value; no gambling-like features | Must |
| FR-49 | Target API 36, UMP consent, Data safety, POST_NOTIFICATIONS asked after L10 | Must |
| FR-43 | Two-path validation: every level solvable free (tough), and with +1 bottle its solver score drops to 0.3-0.6x (easy); no forced guessing, no trap in first 3 moves | Must |
| FR-41 | Stuck detection: show Undo / Restart / Extra bottle when no useful move remains | Must |
| FR-42 | Ad rules: no interstitials levels 1-20; max 1 per 3 levels, 90 s apart, skipped after rewarded ad or frustrated level; all values remote-config | Must |

### 4.9 UI screens
Main menu, Level select, Game HUD (level, moves, undo, restart, add bottle, settings), Win overlay (next level), Settings, Remove-ads/Shop.

## 5. Game Rules Specification

### 5.1 Data model
```dart
class Bottle {
  final int capacity;          // default 4
  final List<int> layers;      // bottom -> top, color ids
  bool get isEmpty;
  bool get isFull;
  int? get topColor;
  int get topRunLength;        // contiguous top layers of same color
  bool get isSolvedBottle;     // empty, or full and single color
}
```

### 5.2 Pour algorithm
```
canPour(src, dst):
  if src.isEmpty: false
  if dst.isFull: false
  if src == dst: false
  if dst.isEmpty: true   (reject if src already a single-color full bottle: pointless, optional)
  return dst.topColor == src.topColor

pour(src, dst):
  n = min(src.topRunLength, dst.capacity - dst.layers.length)
  move n layers src -> dst
  push Move(src, dst, n) to undo stack
```

### 5.3 Win condition
`isWin = bottles.every((b) => b.isEmpty || b.isSolvedBottle)`

### 5.4 Generator
1. Seeded RNG (mulberry32, identical on every platform) shuffles `colors x capacity` layers into `colors` full bottles, then adds `empty` empty bottles.
2. Reject layouts where any bottle already starts solved.
3. Keep the layout only if the solver finds a solution; otherwise draw the next layout from the same RNG.
4. Seed = level number, so levels are reproducible.

Measured (2026-12-03): with 2+ empty bottles ~100% of layouts are solvable. With **1 empty bottle** only 26% (5 colors), 5.8% (7), 0.8% (9), 0.3% (10), ~0.1% (12) are solvable, so those levels need many attempts (up to ~3 s each) and are produced by the **offline level tool**, never at runtime. Reverse-move scrambling was tried and rejected: it yields solutions of only 11-17 moves (vs 22-35), i.e. too easy.

## 6. Non-Functional Requirements
| ID | Category | Requirement |
|---|---|---|
| NFR-1 | Performance | 60 fps on mid-range devices; frame build under 16 ms; no per-frame allocation in render loops |
| NFR-2 | Startup | Cold start to menu under 3 s on mid-range Android |
| NFR-3 | Reliability | Crash-free sessions >= 99.5%; state never corrupts on app kill |
| NFR-4 | Size | AAB under 40 MB |
| NFR-5 | Offline | All core gameplay works without network |
| NFR-6 | Maintainability | Logic layer 100% free of Flutter imports; unit test coverage >= 90% on `logic/` |
| NFR-7 | Compatibility | Android API 24+, iOS 13+, latest Chrome/Safari/Edge |
| NFR-8 | Privacy | No PII collected beyond ad/analytics IDs under user consent; privacy policy published |
| NFR-9 | Security | No secrets in repo; ad/IAP keys via build config |
| NFR-10 | Usability | One-handed portrait play; first level playable with no instructions beyond a hand hint |
| NFR-11 | Battery | Pause game loop when app backgrounded |

## 7. Technical Requirements
- **Engine:** `flame` (game loop, components, effects, `TapCallbacks`)
- **Audio:** `flame_audio`
- **Storage:** `shared_preferences`
- **Ads/IAP (post-prototype):** `google_mobile_ads`, `in_app_purchase`
- **Analytics (post-prototype):** `firebase_analytics`, `firebase_crashlytics`
- **Testing:** `flutter_test` unit tests for logic; Flame `flame_test` for components; golden tests optional
- **Lints:** `flutter_lints`, CI runs `flutter analyze` and `flutter test`
- **Repo skill:** `.agents/skills/flutter-flame-games` for Flame guidance

## 8. Rendering and Animation Specification
- Bottle drawn via `render(Canvas)`: rounded-rect glass body, neck, rim highlight, translucent fill, layers as stacked rounded rects with gloss strip.
- Selected bottle raises by ~12% of its height.
- Pour animation sequence (target about 600 ms): lift, move above target, rotate 35 to 70 degrees, stream line, source layers shrink while target layers grow, rotate back, settle.
- Win: confetti/sparkle particle burst, bottles pulse, overlay after 800 ms.
- Palette: 12 distinct, color-blind-tested colors, each paired with a symbol.

## 9. Testing Requirements
| Area | Tests |
|---|---|
| Logic | canPour edge cases, partial pours, undo, win detection |
| Generator | 1000 seeded levels all solvable, none pre-solved |
| Solver | Known small puzzles solved, unsolvable detected |
| Components | Tap selects, pour updates state |
| Persistence | Save/load round trip, corrupt data fallback |
| Manual | Device matrix (low, mid, high Android; iPhone; browser), interruption (call, background), ad flows |

## 10. Release Requirements
- Signed AAB, versioning `x.y.z+build`
- Store assets: icon, feature graphic, 5+ screenshots, short and long description
- Privacy policy URL, Data Safety form, content rating
- Soft launch in a limited region, review KPIs, then global rollout

## 11. Traceability (BRD to SRS)
| BRD | SRS |
|---|---|
| BR-1 | FR-1..10, NFR-10 |
| BR-2 | FR-16, FR-18, FR-19 |
| BR-3 | FR-15, FR-17 |
| BR-4 | NFR-1, NFR-2 |
| BR-5 | NFR-5 |
| BR-6 | FR-29..31 |
| BR-7 | FR-21..23 |
| BR-9 | FR-27 |
| BR-10 | FR-32, NFR-8 |
| BR-11 | FR-33 |

## 12. Decisions and Open Questions
Decided (2026-12-03):
- Star rating per level: **yes** (FR-34)
- Daily challenge: **yes, in MVP** (FR-36)

Open:
- Bottle capacity: fixed at 4 layers, or mix in 5-layer bottles from level 50?
- ~~iOS in first release?~~ Decided 2026-12-03: **Android first**, iOS later (folder kept).
