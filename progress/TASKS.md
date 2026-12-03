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
**TODO**
- [ ] tool/asset_gen: glass bottle front/back, rim, pedestal, background, UI buttons
- [ ] Golden tests for generated assets
- [ ] tool/sfx_gen: select, pour, bubble, invalid, win, coin, button
- [ ] App icon + adaptive icon + feature graphic

## M3: Playable prototype
**TODO**
- [ ] bootstrap, app, router, theme
- [ ] LevelBloc + tests
- [ ] TintTangleGame, BottleComponent, LiquidComponent (shader + fallback)
- [ ] Tap select, pour animation, win overlay, HUD (undo, restart)

## M4: Level packs and progression
**TODO**
- [ ] tool/level_gen: levels 1-300 JSON with sawtooth targets
- [ ] ProgressCubit, level select, stars, persistence

## M5: Economy and hooks
**TODO**
- [ ] EconomyCubit, coins, helper inventory
- [ ] Daily challenge, daily calendar, chest, win streak
- [ ] Potion Shop, Familiar, Zen Mode

## M6: Ads, consent, analytics
**TODO**
- [ ] AdsService (AdMob + Fake), UMP consent, caps, Calm Hour, Ad break pass
- [ ] Firebase Analytics, Crashlytics, Remote Config

## M7: Release
**TODO**
- [ ] Signing, prod config, privacy policy, Data safety, store listing assets
- [ ] Short closed test for quality (12-tester rule not required: account from 2020), staged rollout
