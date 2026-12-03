# Task Board

Status: `TODO` · `IN PROGRESS (machine, date)` · `BLOCKED (reason)` · `DONE (date)`.
One task in progress per machine. Update checkboxes as you go.

## M0: Planning and harness
**DONE (2026-12-03)**
- [x] BRD, SRS, level plan, balance/monetization, retention, Play policy + coin economy docs
- [x] Project created, Flame + Bloc deps, engine package, folder skeleton
- [x] Technical architecture, ADR-0001, ADR-0002, CLAUDE.md harness, progress tracking

## M1: Engine (packages/tint_engine)
**DONE (2026-12-03), follow-ups listed below**
- [x] Models: Bottle, LevelState, Move (immutable, Equatable; colors are int ids)
- [x] Rules: canPour, pour, undo, legalMoves, isWon, isStuck
- [x] Seeded RNG (mulberry32, verified vs JS) + seeded-fill generator with solver validation + LevelCurve (level number -> params)
- [x] Weighted A* solver (solved/unsolvable/unknown), hint, dead-end rate
- [x] Difficulty score (LevelAnalyzer) + Stars
- [x] Tests: 57 passing (rules, 1000 seeded levels, levels 1-300, two-path rule on average)
- [ ] Follow-up (M4 level tool): per-slot difficulty targets, extra-bottle 0.3-0.6x ratio check, no-forced-guess and first-3-moves trap checks, measure coverage

## M2: Asset generators
**DONE (2026-12-03), follow-ups listed below**
- [x] tool/asset_gen: glass bottle back/front, brass pedestal, lab background, 4 candy buttons + 5 round buttons, 9 icons (coin, stars, play, undo, restart, hint, add bottle, settings)
- [x] Golden tests (test/goldens, tag golden, run with scripts/golden.sh; excluded from check/CI because pixels differ by OS)
- [x] tool/sfx_gen: select, deselect, pour, bubble, invalid, button, coin, star, win + 24 s seamless music loop; structural audio tests
- [x] App icon (legacy mipmaps all densities), Play icon 512, feature graphic 1024x500
- [x] Verified: regeneration is byte-identical (deterministic); asset bundle + liquid shader build
- [ ] Follow-up: bundle an OFL font, then add title text to the feature graphic and in-game text
- [ ] Follow-up: adaptive icon (foreground/background layers) and monochrome icon
- [ ] Follow-up (M5): familiar sprites, color-blind symbol sprites, skins
- [ ] Follow-up: listen to the sounds on a device and tune; pour sound especially

## M3: Playable prototype
**DONE (chowdhury, 2026-12-04), verified on emulator**
- [x] bootstrap, app, router (theme minimal)
- [x] LevelBloc + tests (23)
- [x] TintTangleGame, BoardComponent, BottleComponent, pedestal, stream (painter-based liquid; shader unused)
- [x] Tap select, pour animation, win/stuck overlay, HUD (undo, restart, extra bottle, hint)
- [ ] Follow-up: verify top-bar layout after Column fix, win overlay and 4+ bottle rows on device
- [ ] Follow-up: pour visual polish (tilted liquid surface), bundled font, pause dialog

## M4: Level packs and progression
**IN PROGRESS (chowdhury, 2026-12-04)**
- [x] tool/level_gen: levels 1-300 JSON (assets/levels/levels.json, ~80s, deterministic; seed = level number)
- [x] PackLevelRepository (runtime fallback past 300), ProgressCubit + PrefsProgressRepository, level select grid, menu continue button, win saves stars; verified on emulator
- [x] Level tool: 6 candidates per level, picked by slot difficulty rank (sawtooth visible in scores; ~6 min to regenerate)
- [ ] Level tool: extra-bottle 0.3-0.6x ratio check, trap checks (see M1 follow-up)
- [ ] Level select: scroll to current level, pack chapters

## M5: Economy and hooks
**IN PROGRESS (chowdhury, 2026-12-04)**
- [x] EconomyCubit + CoinRules (level reward, stars, boss; replays pay only new stars), 150 starter coins, hint 60 / extra bottle 120 paid in-level, coin counter in HUD, +coins on win screen
- [ ] Helper inventory (undo pack 40), hint refund when solver has no move
- [x] Daily challenge (seeded by date, 100 coins, streak; unlocks after level 15) and daily calendar (7 stamps 20-150, unlocks after level 5); menu buttons. Not yet seen on device (needs levels cleared)
- [x] Corked + glowing bottle when a bottle is complete
- [ ] Chest (4 h), win streak
- [ ] Potion Shop, Familiar, Zen Mode

## M6: Ads, consent, analytics
**TODO**
- [ ] AdsService (AdMob + Fake), UMP consent, caps, Calm Hour, Ad break pass
- [ ] Firebase Analytics, Crashlytics, Remote Config

## M7: Release
**TODO**
- [ ] Signing, prod config, privacy policy, Data safety, store listing assets
- [ ] Short closed test for quality (12-tester rule not required: account from 2020), staged rollout
