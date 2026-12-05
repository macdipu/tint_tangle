# Session Log

Append-only. Newest at the bottom. Written by `bash scripts/session.sh end "summary" "next"`.

---
### 2026-12-03 · machine: initial · branch: main
- **Summary:** Planning docs, project scaffold, engine package, harness (CLAUDE.md, progress tracking, scripts, CI).
- **Next:** M1 engine models and rules with tests.

### 2026-12-03 23:14 · machine: chowdhury · branch: main@0a92a3e
- **Summary:** Harness: CLAUDE.md, progress tracking, scripts, CI, engine package, architecture docs and ADRs. Decisions: Android first, agents commit+push without AI attribution, Play account from 2020.
- **Next:** M1 engine models and rules with tests.

### 2026-12-03 23:33 · machine: chowdhury · branch: main@fd35b3c
- **Summary:** M1 engine done: Bottle/LevelState/Move, PourRules, SeededRng (verified vs JS), LevelGenerator + LevelCurve, weighted A* Solver, LevelAnalyzer, Stars; 57 tests pass. Portrait-up lock added (manifest, plist, main). Found 1-empty levels need offline generation.
- **Next:** M2: tool/asset_gen painters (bottle glass, pedestal, background, buttons) with golden tests; then M3 prototype.

### 2026-12-03 23:45 · machine: chowdhury · branch: main@6f33d80
- **Summary:** M2 art + audio pipeline done: generated pseudo-3D bottles, pedestal, lab background, candy buttons, icons, coin/stars, app icon + store graphics; synthesized SFX + music loop; goldens + audio tests; determinism verified.
- **Next:** M3 prototype: bootstrap/app/router/theme, LevelBloc + tests, Flame game with bottle components, tap select, pour animation, win overlay + HUD.

### 2026-12-04 00:20 · machine: chowdhury · branch: main@9b78855
- **Summary:** M3 playable prototype: bloc, Flame board with pour animation, menu/game pages, HUD; verified on emulator
- **Next:** M4 level tool and progress; polish top bar/win overlay checks

### 2026-12-04 00:31 · machine: chowdhury · branch: main@7711875
- **Summary:** M4 part 1: level packs 1-300, progress persistence, level select, menu continue; verified on emulator
- **Next:** M4 level tool difficulty targets, then M5 economy

### 2026-12-04 00:44 · machine: chowdhury · branch: main@71ae339
- **Summary:** M4: level packs now pick candidates by sawtooth slot difficulty
- **Next:** M4 ratio/trap checks, then M5 economy

### 2026-12-04 00:55 · machine: chowdhury · branch: main@f5b8137
- **Summary:** M5 slice 1: coin economy, paid helpers, win rewards
- **Next:** M5: daily challenge, calendar, chest, shop; or M6 ads

### 2026-12-04 01:14 · machine: chowdhury · branch: main@ceb9cba
- **Summary:** M5: daily challenge + calendar, completed-bottle cork
- **Next:** Shop (skins, backgrounds), chest, win streak; M6 ads

### 2026-12-04 01:25 · machine: chowdhury · branch: main@9abfaf6
- **Summary:** M5: shop with purchasable backgrounds
- **Next:** More shop items, chest/streak, then M6 ads

### 2026-12-04 02:09 · machine: chowdhury · branch: main@8e1b2b7
- **Summary:** M6 part 1: AdMob rewarded ads + UMP consent, shop bonus coins, win x2
- **Next:** Rewarded helpers when short of coins, interstitial caps, then analytics

### 2026-12-04 05:05 · machine: chowdhury · branch: main@159b272
- **Summary:** M6: rewarded free helper when short of coins
- **Next:** Interstitial caps, analytics/crash

### 2026-12-04 05:10 · machine: chowdhury · branch: main@b10649d
- **Summary:** M6: interstitial policy with caps, Calm Hour
- **Next:** Analytics/crash (needs Firebase project), Ad break pass, polish

### 2026-12-04 05:14 · machine: chowdhury · branch: main@fa6a13d
- **Summary:** M6: analytics interface and events (no Firebase yet)
- **Next:** M7 release prep, polish, Zen mode

### 2026-12-04 05:26 · machine: chowdhury · branch: main@be6251b
- **Summary:** Release build fixed, settings committed, UI audit done, back-nav bug fixed
- **Next:** M8: pause sheet, menu counters, color-blind symbols, tutorial

### 2026-12-04 06:12 · machine: chowdhury · branch: main@69167bd
- **Summary:** M8 helpers, daily, ads retry, release guard, interstitial rules, icon/splash done and verified; hint glow now gold
- **Next:** M8 level tool: safe opening, exact par, regenerate pack

### 2026-12-04 10:04 · machine: chowdhury · branch: main@bb5956f
- **Summary:** M8 level tool: opening check, exact par, tutorial L1-2, 2 empty bottles, daily cap 7; pack regenerated
- **Next:** M9 UX essentials: pause sheet, stuck sheet, tutorial pointer

### 2026-12-04 10:48 · machine: chowdhury · branch: main@1fa4df6
- **Summary:** Added store/economy/cloud-save/UI-kit design doc, ADR-0003, M9a and M12 on the board
- **Next:** M8 follow-up (72 late levels), then M9a G0

### 2026-12-04 11:33 · machine: chowdhury · branch: main@be88c5c
- **Summary:** M8 late-level openings repaired (72 levels, 0 fallbacks); M9a G0 done: font, tokens, theme, feedback helper, vibration setting, GameRoute, banned-widget test
- **Next:** M9a G1: UI kit widgets + asset_gen art + kit gallery

### 2026-12-04 11:51 · machine: chowdhury · branch: main@3f55640
- **Summary:** M9a G1 UI kit built (4 parallel agents) + gallery, export file, toast host at app root; GameTabs scroll fix
- **Next:** M9a G2: restyle menu, level select, HUD, win, settings, shop with the kit; banned-widget test to fail

### 2026-12-04 12:32 · machine: chowdhury · branch: main@27c2c9a
- **Summary:** M9a G2 done: all screens on the kit (menu, game, level select, settings, store), banned-widget test fails the build; Reduce motion setting; kit scopes at app root
- **Next:** M9: pause sheet, tutorial hand, colour-blind symbols, daily calendar, music

### 2026-12-04 14:10 · machine: chowdhury · branch: main@e1075ce
- **Summary:** M9 UX essentials done in code: pause sheet + back, circling stuck sheet, tutorial hand + one-time tips, colour-blind symbols + palette, daily popup + calendar strip, music loop, settings privacy link + version; music calls time out
- **Next:** On-device pass for M9 screens; regenerate goldens after the palette change; owner hosts privacy policy and sets PRIVACY_POLICY_URL

### 2026-12-04 14:59 · machine: chowdhury · branch: main@3ec8d10
- **Summary:** In-level save + resume (verified after process kill), board clears HUD on small phones, palette v2 (min gap 29 CIEDE2000, early levels most distinct), music call timeouts
- **Next:** See palette on device + update goldens; scale HUD on tablets; decide store content timing (M12)

### 2026-12-04 15:08 · machine: chowdhury · branch: main@10c9e69
- **Summary:** Tablets: GameUiScale scales the phone UI (max 1.6x); overlay edges measured in game coordinates; verified phone, small phone, tablet
- **Next:** Update goldens; remaining M9 on-device checks (circling sheet, tutorial hand, symbols, daily popup, music); store timing decision

### 2026-12-04 15:18 · machine: chowdhury · branch: main@20d60ef
- **Summary:** M9 device pass: symbols + tutorial hand verified; hand follows any good pick-up
- **Next:** daily popup + music on device; milestone bar on replay

### 2026-12-04 15:39 · machine: chowdhury · branch: main@c0008a4
- **Summary:** M9 device pass: daily popup, replay milestone bar, toast position
- **Next:** music by ear on a real phone; then M10

### 2026-12-04 16:27 · machine: chowdhury · branch: main@a245336
- **Summary:** M10: hint arrow, confetti, volume-true tilted pour, splash droplets
- **Next:** M10: background scenes or GamePage session cubit; store decision pending

### 2026-12-04 16:35 · machine: chowdhury · branch: main@2ac84cb
- **Summary:** M10: GameSessionCubit split out of GamePage (win pay-out, x2/free-helper ads, interstitial, analytics), 16 tests, verified on device
- **Next:** M10: background scenes, or strings to ARB; store timing decision (M12) pending

### 2026-12-04 16:51 · machine: chowdhury · branch: main@3e1bfe9
- **Summary:** M10: distinct background scenes (forest, ocean, sunset cellar) generated in asset_gen; verified in store + game
- **Next:** M10: strings to ARB + Semantics; owner: store timing decision (M12)

### 2026-12-04 17:29 · machine: chowdhury · branch: main@228c701
- **Summary:** M12 P0 foundations done: backup off, EconomyConfig, catalog + validator, BlobStore, economy blob + Ledger (atomic purchases, reasons, Calm Hour entitlement), progress/daily/settings blobs; old saves import verified on device
- **Next:** M12 P0b cloud save (needs owner: PGS + Saved Games + SHA-1s) or P1 Look pipeline (JarSpec, goldens identical)

### 2026-12-04 18:13 · machine: chowdhury · branch: main@17cda79
- **Summary:** M12 P1 Look pipeline: JarSpec, Look + LookResolver, styles wired through renderers/bottle/stream/board/game; pixel-identical, emulator-checked
- **Next:** M12 P2 Store UI (catalog tabs, preview, buy+equip, remove old shop); P0b cloud save waits on owner PGS setup

### 2026-12-04 18:26 · machine: chowdhury · branch: main@27f39cc
- **Summary:** M12 P2 Store UI: catalog tabs, itemState, live look preview, atomic buy+equip, reset look, LookCubit; old shop removed; verified on device
- **Next:** M12 P3 vertical slice (one new item per slot via asset_gen + JarSpec json); P0b cloud save waits on owner PGS setup

### 2026-12-04 18:46 · machine: chowdhury · branch: main@013eb2d
- **Summary:** M12 P3 vertical slice: apothecary jar, stone shelf, velvet liquid, wax seal, silk pour, library background; painters take specs (old art byte-identical); store cards drawn; preview mid-pour; verified on device
- **Next:** M12 P4 content fill (remaining items + bundles + asset size budget), or M10 strings to ARB; P0b cloud save waits on owner PGS setup

### 2026-12-04 19:00 · machine: chowdhury · branch: main@bee6c8b
- **Summary:** M12 P4 content fill: 2 jars, 2 shelves, luminous liquid, glass/gold corks, sparkle pour, Crystal Cave, Alchemist's Kit bundle with fair partial price, stricter validator, asset budget test; verified bundle buy and tube pour on device
- **Next:** M12 P5 sources (chests, daily missions, win streak, achievement coins, return gift, economy simulation); P0b cloud save still needs the owner

### 2026-12-04 19:36 · machine: chowdhury · branch: main@22e7ab7
- **Summary:** Fizz Bottle jar and Crown Cap stopper (original soda-style, no brand); JarSpec glassTint and ribs
- **Next:** M12 P5 sources; P0b cloud save needs the owner

### 2026-12-04 19:43 · machine: chowdhury · branch: main@8528602
- **Summary:** Fizz Bottle made more soda-like (green glass, bead, fluted shoulder, heavy base) plus Red Crown Cap
- **Next:** M12 P5 sources; P0b cloud save needs the owner

### 2026-12-04 19:53 · machine: chowdhury · branch: main@f5bcc3f
- **Summary:** Fizz Bottle: rounder heavier base, heel highlight, grooves run lower
- **Next:** M12 P5 sources; P0b cloud save needs the owner

### 2026-12-04 20:19 · machine: chowdhury · branch: main@6f1e4cd
- **Summary:** M7b: opt-in daily reminders (planner, host, ask after L10, Settings switch), Play review after good wins, in-app updates; compileSdk 37; notification verified on emulator
- **Next:** Owner: test review + flexible update on an internal track; then M7 release tasks or P0b cloud save

### 2026-12-04 21:50 · machine: chowdhury · branch: main@f986634
- **Summary:** Play Console setup: declarations, Data safety, listing draft; release crash fix; titled feature graphic; screenshots
- **Next:** Owner accepts IARC terms and enables GitHub Pages; then content rating, store settings, internal testing upload

### 2026-12-05 15:19 · machine: chowdhury · branch: main@6dce7f4
- **Summary:** Fixed lag after 5-6 levels: sound effects leaked one native AudioPlayer per play; now a fixed shared SfxVoiceBank
- **Next:** Owner: play 10+ levels on a device to confirm smooth play and sounds

### 2026-12-05 16:47 · machine: chowdhury · branch: main@74d9753
- **Summary:** Stronger 3D art: glass walls, lip, contact shadows, metal pedestals, rounder liquid; assets and goldens regenerated
- **Next:** Owner: check a level on a phone and re-upload the feature graphic

### 2026-12-05 16:54 · machine: chowdhury · branch: main@f03d037
- **Summary:** 3D lab room background and domed candy buttons; assets and goldens regenerated
- **Next:** Owner: check menu and a level on a phone

### 2026-12-05 17:26 · machine: chowdhury · branch: main@33e648d
- **Summary:** Lag: turned off per-frame audio position polling; added a soak test that plays 10 levels and logs frames and memory
- **Next:** Familiar + potion orders, undo pack/inventory, missions/streak/chests, Zen, economy tuning

### 2026-12-05 17:50 · machine: chowdhury · branch: main@5dc1a49
- **Summary:** Potion Shop + Familiar: potions from finished bottles, 3 orders restocking every 4 h, familiar with daily gift and treat; menu Potions button
- **Next:** Daily missions, win streak, chests; then Zen Mode and after-L300 screen

### 2026-12-05 19:00 · machine: chowdhury · branch: main@532db11
- **Summary:** Daily missions, win streak, free and level chests with fixed rewards; menu Missions card
- **Next:** Zen Mode and after-L300 screen

### 2026-12-05 19:06 · machine: chowdhury · branch: main@637fa07
- **Summary:** Zen Mode (L30+, endless calm levels, no interstitials) and after-L300 more-soon screen
- **Next:** Haptics review (owner asked); phone check of shop, missions, zen

### 2026-12-05 19:08 · machine: chowdhury · branch: main@1c26150
- **Summary:** Board haptics (pick, pour, bottle done, refused move, win) behind the Vibration (haptics) setting
- **Next:** Owner phone check: haptics, Potion Shop, Missions, Zen

### 2026-12-05 19:21 · machine: chowdhury · branch: main@77bc38b
- **Summary:** P6 sinks done: Calm Day, skip level (2/day), streak freeze
- **Next:** M12 P5 rest: achievements, return gift, economy simulation test; P7 nudges

### 2026-12-05 19:25 · machine: chowdhury · branch: main@864fe20
- **Summary:** P6 sinks (Calm Day, skip level, streak freeze) and P5 economy simulation; new coin sources trimmed
- **Next:** P5: achievements and return gift; P7 nudges; owner phone check

### 2026-12-05 19:34 · machine: chowdhury · branch: main@06356e7
- **Summary:** Achievements and welcome-back gift on the Missions page; simulation updated
- **Next:** P7 nudges (affordable nudge on win, Store badge); owner phone check

### 2026-12-05 19:44 · machine: chowdhury · branch: main@878ef70
- **Summary:** Store nudges (badge, win toast); update alert popup, Settings row and badge
- **Next:** P7 ledger analytics; owner checks on phone and internal track

### 2026-12-05 19:48 · machine: chowdhury · branch: main@c590e56
- **Summary:** Ledger-driven analytics events (P7 done)
- **Next:** M11 special mechanics or x2 order ad; owner phone/internal-track checks

### 2026-12-05 19:52 · machine: chowdhury · branch: main@29e0359
- **Summary:** x2 order coins rewarded ad in the Potion Shop
- **Next:** M11: familiar outfits / shop upgrades, or special mechanics from L40+

### 2026-12-05 20:06 · machine: chowdhury · branch: main@78c0732
- **Summary:** Hidden layers mechanic from L41 (engine, render, tip, golden)
- **Next:** M11: locked bottle and small bottles; forced-guess check

### 2026-12-05 20:15 · machine: chowdhury · branch: main@f043140
- **Summary:** Locked bottles from L101 (engine rule, pack locks via level_gen --locks, padlock render, tip)
- **Next:** M11: small bottles; forced-guess check for hidden layers

### 2026-12-05 20:24 · machine: chowdhury · branch: main@2466218
- **Summary:** Small bottles from L151 (engine, pack via level_gen --small, cork plug, tip)
- **Next:** Forced-guess check for hidden layers; profile/stats

### 2026-12-05 20:40 · machine: chowdhury · branch: main@7eee35c
- **Summary:** Forced-guess check for hidden layers (ForcedGuessCheck, pack covers via level_gen --covers)
- **Next:** M11: bottle skins / profile and stats; or M10 analytics coverage

### 2026-12-05 20:58 · machine: chowdhury · branch: main@660258c
- **Summary:** Profile page with stats and chapter mastery (/profile, from menu stars and Missions)
- **Next:** M10 analytics coverage, or M11 familiar outfits / shop upgrades

### 2026-12-05 21:40 · machine: chowdhury · branch: main@22d7e18
- **Summary:** Analytics funnel/ads wrapper, game strings to ARB + spoken labels, extra-bottle ratio report (cloud save deferred by owner)
- **Next:** Owner: decide 1-empty hard/boss levels; release prep

### 2026-12-05 22:40 · machine: chowdhury · branch: main@cafb8fb
- **Summary:** Released 1.1.0 to Play review; fixed CI debug build; encrypted secrets bundle + release workflow
- **Next:** Owner: store passphrase, push, run release workflow once; then next TODO
