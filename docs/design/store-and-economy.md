# Store, cosmetics and coin economy: design plan

Status: **final v1, 2026-12-04**. Changes to this plan go through §11 (store content rules) and §12 (review checklist) first. Decisions in §1 are recorded in `docs/adr/0003-store-economy-and-cloud-save.md`.
Scope: M12 (coin economy v2) and the Store customization work, plus M9a (game look and feel, §14). No IAP for now: coins are the only currency.

The goal of this plan is to make the decisions that are expensive to change **once, before writing UI or assets**, so adding the 50th item, cloud save, Remote Config or IAP later is additive, not a rewrite.

---

## 1. Decisions to freeze now (ADR-0003)

| # | Decision | Why it prevents rework |
|---|----------|------------------------|
| D1 | **One data-driven catalog** (`assets/catalog/catalog.json`) lists every buyable/unlockable thing: cosmetics, helpers, passes, bundles. Store, chests, achievements, streak rewards and asset_gen all read it. No item is hardcoded in a widget. | New items = new JSON rows + generated art. No UI changes. |
| D2 | **Stable string ids**: `jar.mason`, `bg.lab_night`, `pass.calm_day`. Never rename, never reuse, never use list index. Removing an item = `"retired": true` (still owned, hidden from sale). | Saved inventories never break. |
| D3 | **Fixed slot list** decided now, even if some are empty at launch: `jar`, `background`, `shelf`, `liquid`, `cork`, `pour`, reserved `sound`, `menuTheme`. | Adding sound packs later needs no schema change. |
| D4 | **Price is an object**, not an int: `{"currency": "coins", "amount": 1500}`. | IAP or a second currency later is a new currency value, not a migration. |
| D5 | **Unlock rules are data**: `{"type": "coins" \| "level" \| "chest" \| "achievement" \| "streak" \| "bundle" \| "default", ...}`. An item can have several (e.g. level 30 **and** 2000 coins). | Chests/achievements reuse the same grant path. |
| D6 | **One Ledger** for every coin change (earn and spend) with a reason code: `level_win`, `star_bonus`, `rewarded_ad`, `chest`, `mission`, `buy_item`, `hint`, `extra_bottle`, `skip`, ... Existing EconomyCubit / HelperWallet route through it. | Analytics, simulation tests, anti-double-charge and debugging all come from one place. |
| D7 | **Purchases are atomic**: check unlock + balance → debit + grant + (optional) equip → **one** persisted write. Busy guard like HelperWallet. | Avoids the "stars saved before coins" class of bug (M8). |
| D8 | **One versioned save blob for player economy**: `{schemaVersion, coins, owned[], equipped{slot:id}, entitlements[{id, expiresAt}], ledgerStats}`. Migrations are pure functions `vN -> vN+1`, unit-tested. | Cloud save later = upload/download this blob. Merge rules can be written now (see §6). |
| D9 | **Ad-free passes are timed entitlements** in the same inventory (`expiresAt`, clamped against clock rollback like Calm Hour). InterstitialPolicy asks `Entitlements.isActive('no_interstitials')`. **Coins only ever buy time-limited ad breaks (max 24 h per pass, no stacking past 24 h). No permanent ad removal for coins** (see §12, R1). | Calm Hour and Calm Day share one code path; a future paid Remove Ads (IAP) would be a new entitlement, no rework. |
| D10 | **All numbers in EconomyConfig** (JSON defaults in assets): rewards, prices, caps, chest timers. CoinRules reads config, never constants. Later Remote Config overrides the same keys. | Balancing never needs a code change. |
| D11 | **Cosmetics never change gameplay.** Same capacity, same fill levels, same colour palette; colour-blind symbols drawn on top for every style. | No difficulty/level regeneration because of a skin. |
| D12 | **Rendering goes through a resolved `Look`** object (built from equipped ids) passed to menu, game, level select, win screen. Components never read prefs/catalog directly. | One place to change; preview uses the same renderer. |
| D13 | **Play Games Services Saved Games is the only backup.** Android Auto Backup and device-to-device transfer are **disabled**, so there is exactly one restore path. Local + cloud carry the same **PlayerSnapshot** (§6). | One restore path, one conflict flow; no stale OS restore fighting the cloud save. |
| D14 | **Every persisted domain is versioned and mergeable**: economy, progress (levels/stars), daily (streak/calendar/challenge), settings. Each has `schemaVersion`, a migration chain and a pure `merge(local, cloud)` function. | Cloud save conflicts are handled by tested pure functions, not ad-hoc UI code. |
| D15 | **Store content follows §11**: cosmetic only, no random paid rewards, no real brands, nothing that changes the game's content rating or audience. | Avoids Play policy rejections and rating/audience changes after launch. |
| D16 | **Every screen looks and feels like a game, not an app** (§14). All UI is built from one in-house **Game UI kit**; stock Material widgets (AppBar, SnackBar, AlertDialog, ListTile, Switch, Card, ElevatedButton, default page transitions, ink ripples) are banned in screens and checked by a test. The kit is built **before** M9 so new screens are made once. | Building M9/Store screens in Material first and reskinning later would mean doing every screen twice. |

---

## 2. Catalog schema (example)

```json
{
  "catalogVersion": 1,
  "items": [
    {
      "id": "jar.flask",
      "slot": "jar",
      "name": "store.jar.flask",
      "price": null,
      "unlock": [{"type": "default"}],
      "assets": {"spec": "jars/flask.json", "thumb": "store/thumbs/jar.flask.png"},
      "sort": 0
    },
    {
      "id": "jar.mason",
      "slot": "jar",
      "name": "store.jar.mason",
      "price": {"currency": "coins", "amount": 1500},
      "unlock": [{"type": "level", "min": 20}, {"type": "coins"}],
      "assets": {"spec": "jars/mason.json", "thumb": "store/thumbs/jar.mason.png"},
      "sort": 10
    },
    {
      "id": "pass.calm_day",
      "slot": "pass",
      "price": {"currency": "coins", "amount": 1500},
      "grants": {"entitlement": "no_interstitials", "durationMinutes": 1440},
      "unlock": [{"type": "coins"}]
    },
    {
      "id": "bundle.alchemist",
      "slot": "bundle",
      "price": {"currency": "coins", "amount": 4000},
      "contains": ["jar.round", "bg.lab_night", "shelf.wood", "cork.wax"]
    }
  ]
}
```

- `name` is an ARB key (fits M10 "strings to ARB"); no display text in the catalog.
- A catalog test validates: unique ids, every slot has exactly one default, every asset file exists, every bundle item exists, prices > 0.

---

## 3. Rendering architecture

### JarSpec (the riskiest part: do it first)
Each jar shape is data, not a new component:

```
JarSpec {
  outline: Path        // glass silhouette (normalized 0..1 box)
  interior: Path       // clip for liquid
  unitBands: [0..1]    // y of each fill level, same count for every jar (capacity)
  mouth: Offset        // where the stream starts/ends
  tiltPivot: Offset    // pour rotation pivot
  hitRect: Rect        // touch target, never smaller than the default flask's
  backLayer, frontLayer: image keys (glass back/front from asset_gen)
}
```

`BottleComponent` draws from a `JarSpec`. **Step one is a pure refactor**: convert today's flask into `jars/flask.json` and keep the existing golden tests **pixel-identical**. Only then add a second shape.

### Other slots
- `LiquidStyle` strategy (flat, glossy, glowing, bubbly): takes colour + band rect, draws effect. Palette is separate and never changes.
- `CorkStyle`, `PourStyle`, `ShelfStyle`, background image: same pattern, small interfaces.
- Colour-blind symbol layer is drawn last, independent of all styles.

### Loading
Only load assets for the **equipped** look plus thumbnails. Preview loads the full item on tap and releases it on leave. Keeps memory and startup flat as the catalog grows.

---

## 4. Asset pipeline

- `tool/asset_gen` reads `catalog.json` and generates, per item: full asset(s) + store thumbnail (from the same renderer as the live preview, not screenshots).
- Naming: `assets/cosmetics/<slot>/<id>.png`, `assets/store/thumbs/<id>.png`.
- Golden test per item (existing `tag golden`, excluded from CI as today).
- Asset size budget in a test (e.g. total cosmetics < N MB) so growth is visible.
- Deterministic output stays a requirement (byte-identical regeneration).

---

## 5. Store UI

- Tabs: **Jars, Backgrounds, Shelves, Liquids, Corks, Pour, Bundles, Helpers** (hint, undo pack, skip, ad-free passes). Tabs come from slots in the catalog, not hardcoded.
- Top bar: coin counter + "Watch ad for coins" (existing rewarded placement, cap from config).
- Item card states: `equipped`, `owned`, `buyable`, `can't afford`, `locked (reason)`. Computed by one pure function `itemState(item, inventory, progress, coins)` → unit-tested.
- Tap = live preview: mini board (3–4 bottles, one mid-pour) rendered with a `Look` where only the previewed slot is swapped.
- Buy → confirm dialog → atomic purchase (D7) → auto-equip. Equip is free and instant for owned items.
- "Reset to default look" in the Store.
- Entry points: menu Store button, win screen nudge when a new item becomes affordable, badge on Store when something unlocks.
- Settings keeps only settings (sound, music, vibration, colour-blind, privacy, version).

---

## 6. Persistence and cloud save (PGS only)

### 6.1 Local storage
- Each domain is one versioned JSON blob in its own prefs key, written once per transaction: `economy` (D8), `progress` (levels, stars, current level), `daily` (streak, calendar, challenge keys), `settings`.
- `schemaVersion` + migrations per blob. **v1 migration** imports today's state: coins, the 4 owned backgrounds, equipped background, Calm Hour expiry, PrefsProgressRepository stars, daily state.
- Corrupt or unreadable blob → fall back to last good copy (`<key>_prev`) → never to zero silently; log to analytics.
- Each blob carries `seq` (incremented on every write) and `deviceId` (random UUID, generated on first launch) for merging.

### 6.2 PlayerSnapshot (one format everywhere)
```json
{
  "snapshotVersion": 1,
  "savedAt": "2026-12-04T10:30:00Z",
  "deviceId": "…",
  "economy": { "schemaVersion": 1, "seq": 812, "coins": 2340, "owned": [], "equipped": {}, "entitlements": [] },
  "progress": { "schemaVersion": 1, "seq": 455, "levels": { "1": 3, "2": 3 }, "current": 57 },
  "daily":    { "schemaVersion": 1, "seq": 40, "streak": 6, "lastClaimDay": "2026-12-04", "calendar": [] },
  "settings": { "schemaVersion": 1, "seq": 3, "sound": true, "music": true, "vibration": true, "colourBlind": false }
}
```
- Serialized as JSON, gzip optional (well under the 3 MB Saved Games limit).
- `SnapshotService.capture()` / `apply(snapshot)`; apply runs migrations first, so an old cloud save from an older app version still loads.

### 6.3 Android backup: disabled
- Manifest: `android:allowBackup="false"` and `android:dataExtractionRules` excluding all domains for both `cloud-backup` and `device-transfer` (on Android 12+ `allowBackup="false"` alone does not stop device-to-device transfer).
- Consequence (accepted, see §12 R7): a player who is **not signed in to Play Games** loses progress and coins on uninstall or phone change. Mitigations in 6.4.
- Test: after install, `adb shell bmgr backupnow <pkg>` reports the app as not eligible; uninstall + reinstall without PGS starts fresh.

### 6.4 Play Games Services Saved Games (the only backup)
- Free; saves live in the player's own Google Drive app-data folder; max 3 MB per save. One save slot named `main`.
- Setup (owner): enable Play Games Services in Play Console, create/link the Google Cloud project (no billing needed), add OAuth credentials for debug and release/upload signing keys **and** the Play App Signing key, enable Saved Games.
- Sign-in: PGS v2 automatic sign-in on launch; no login wall. Not signed in = local only, game fully playable. A "Cloud save: Signed in as … / Sign in" row in Settings.
- Protecting players who are not signed in (because nothing else backs them up):
  - Settings row shows **"Progress not backed up"** with a Sign in button.
  - One-time gentle prompt after level 10 and after the first Store purchase: "Sign in to Play Games to keep your coins and items if you change phones." Dismissible, never repeated more than once per 7 days, never blocks play, **no coin reward for signing in** (keeps it non-coercive).
  - Upload immediately (not debounced) right after sign-in so existing local progress is safe at once.
- **When to upload** (debounced, max once per 30 s, never mid-pour): level win, Store purchase/equip, daily claim, app pause/background. Never every frame.
- **When to download**: first launch after install, app resume after > 10 min, sign-in.
- **Conflict flow**:
  1. Fresh install, local empty, cloud has data → apply cloud silently.
  2. Both have data → `merge(local, cloud)` per domain (rules below) → apply → upload merged.
  3. Different Play Games account than last time → **ask the player** ("Load progress from this account? / Keep this device's progress"), never merge two people.
- **Merge rules (pure, unit-tested)**:
  - `economy.coins`: take the side with the higher `economy.seq` (not max, prevents coin duplication across devices).
  - `economy.owned`: union. `equipped`: from the higher `seq`. `entitlements`: per id, max `expiresAt` (clock-clamped).
  - `progress.levels`: per level, max stars. `current`: max.
  - `daily`: higher `seq`; never move `lastClaimDay` backwards (keeps the M8 clock-exploit fix).
  - `settings`: device-local by default (not merged).
- Errors/offline: keep a dirty flag, retry on next trigger; the game never blocks on the network.
- Optional extras on the same setup, free: PGS achievements and leaderboards (fits M11 achievements).

### 6.5 What is stored where
| Data | Local | PGS Saved Games |
|---|---|---|
| Coins, owned items, equipped look, passes | ✅ | ✅ |
| Level progress and stars | ✅ | ✅ |
| Daily streak, calendar, challenge | ✅ | ✅ |
| Settings | ✅ | ❌ (device-local) |
| Ad consent (UMP) | ✅ | ❌ (asked again on a new install) |
| deviceId | ✅ | (inside snapshot as metadata only) |
| Mid-level board | ✅ (M10) | ❌ |

---

## 7. Economy (sources and sinks)

All values below are **starting points in EconomyConfig**, tuned by the simulation test.

**Sources:** starter 300; level reward by band; first-time 3-star bonus; milestone chest every 10 levels (bigger every 50); free chest every 4 h (ad = open now / double); 3 daily missions + all-done bonus; win streak 3/5/10; rewarded coins (cap 8/day, amount by level band); achievements; daily challenge + calendar (existing); return-player gift.

**Sinks:** hint 80, extra bottle 160, undo pack 50 (tuned 2026-12-05), skip level; ad-free passes (Calm Hour 400 existing, Calm Day 24 h; one pass active at a time, total capped at 24 h ahead); skip level (no stars, capped per day); streak freeze; cosmetics roughly 500 → 3000+, bundles discounted.

**Simulation test** (pure Dart, uses LevelCurve + CoinRules + config): simulate a no-ad player and an ad-watcher with fixed star/helper habits; assert coin balance at L20/L50/L100/L300 stays in target ranges, an ad-watcher cannot keep Calm Day active every day from rewarded coins alone, and hints/extra bottles stay a real decision in late levels. Fails the build when someone changes a number carelessly.

---

## 8. Build order (each phase ends shippable)

| Phase | Work | Exit criteria |
|-------|------|---------------|
| **P0 Foundations** | Catalog schema + validator test, Inventory, Ledger (route existing EconomyCubit/HelperWallet through it), EconomyConfig, versioned blobs for economy/progress/daily/settings + migration from current prefs, `seq` + deviceId, entitlements (move Calm Hour onto it), Android backup disabled in manifest | All existing tests pass; existing players keep coins, stars, backgrounds, Calm Hour |
| **P0b Cloud save** | PlayerSnapshot capture/apply, merge functions + tests, PGS v2 sign-in, Saved Games upload/download triggers, account-switch prompt, Settings cloud row | Signed in: uninstall + reinstall, and two devices, end with the same coins, items and stars. Not signed in: 'not backed up' row and prompt shown. Offline play unaffected |
| **P1 Look pipeline** | `Look` resolver, JarSpec refactor of the flask, LiquidStyle/Cork/Shelf/Pour interfaces with today's visuals as defaults | **Goldens identical**; game looks exactly as before |
| **P2 Store UI** | Tabs from catalog, item states, preview, buy/equip, reset, existing 4 backgrounds + helpers + Calm Hour moved in | Old shop removed; buy/equip verified on device |
| **P3 Vertical slice** | **One** new item per slot (one jar, one shelf, one liquid, one cork, one pour, one background) | Verified on device: 4+ bottle rows, colour-blind symbols, pour tilt on new jar, low-end device frame time |
| **P4 Content fill** | Remaining items + bundles, generated by asset_gen | Catalog validator + asset size budget pass |
| **P5 Sources** | Chests, missions, win streak, milestone chests, achievements payouts, return gift | Simulation test passes with targets |
| **P6 Sinks** | Calm Day (24 h cap, no stacking), skip level (no stars, daily cap), streak freeze, undo pack | InterstitialPolicy uses entitlements; clock-rollback tests |
| **P7 Nudges + analytics** | Win-screen affordable nudge, Store badge, ledger-driven analytics events | Events visible in debug logger (Firebase when unblocked) |

Why cloud save is P0b and not last: every later phase adds saved state (items, chests, missions, streaks). Building it right after the blobs means each new field is born versioned, mergeable and synced, instead of retrofitting all of them.

Owner tasks for P0b (can run in parallel with P0): enable Play Games Services + Saved Games in Play Console, link the Cloud project, register SHA-1 of debug, upload and Play App Signing keys.

Dependencies: P0 before M9 "menu header (coins, stars, streak)" so the header reads from the Ledger. P1 before M10 "pour polish" so polish is built on JarSpec/PourStyle, not redone.

---

## 9. Things not to do

- Per-item boolean prefs keys (`owned_bg_2 = true`). Use the blob.
- Prices, rewards or caps as constants in widgets or cubits.
- Store items as an enum in Dart.
- A new Flame component per jar shape.
- Charging coins outside the Ledger.
- Adding new jar shapes before the flask refactor keeps goldens identical.
- Changing colour palette per skin (breaks colour-blind support and level readability).
- Storing anything new outside the versioned blobs (it would be lost on uninstall and never synced).
- Using `max(coins)` when merging saves, or merging two different Play Games accounts.
- Blocking the game on sign-in or network.

---

## 10. Task board

The M12 and M9a blocks live in `progress/TASKS.md`. Order there = implementation order.

---

## 11. Store content rules (what may and may not be sold)

### Allowed
- Cosmetics in the fixed slots: jar shape, background, shelf, liquid style, cork, pour effect (later: sound pack, menu theme).
- Helpers with a per-use price: hint, extra bottle, undo pack, skip level (no stars, daily cap).
- Time-limited ad breaks: Calm Hour, Calm Day (24 h max ahead, no stacking).
- Bundles whose full contents are shown before buying.
- Streak freeze.

### Not allowed (and why)
| Never sell or give | Reason |
|---|---|
| Permanent ad removal for coins | Ads are the only revenue; the most engaged players (most ad value) would remove them first. Reserved for a future real-money Remove Ads. |
| Random rewards bought with coins or ads (mystery box, spin wheel, gacha) | Gambling-like; Play requires odds disclosure for paid loot boxes and some countries restrict them; hurts trust. Chests from play show fixed contents. |
| Anything that changes gameplay: bigger jars, extra capacity, unlimited hints, permanent extra bottle, auto-solve | Breaks level difficulty and the generator's guarantees; makes coins pay-to-win. |
| Alcohol-like containers (wine/beer/whiskey bottles, cocktail or shot glasses), smoking items, pills/syringes, weapons | Raises the IARC content rating and can make the game unsuitable for a general/family audience and certain ad categories. Potions, lab flasks, jars and test tubes are fine. |
| Blood/gore liquids, horror items | Same rating reason. |
| Real brands, logos, trademarked bottle shapes, characters, sports teams, celebrities | Trademark/copyright takedowns and Play IP policy. All art stays generated by asset_gen. |
| Music or sounds not generated by sfx_gen or under a clear free licence (CC0/OFL-style) | Copyright claims. |
| National flags, religious or political symbols | Avoid offence and regional issues; adds no value to a calm puzzle. |
| Fake urgency: fake discounts, countdowns that reset, "only 1 left" | Deceptive behaviour under Play policy; breaks trust. Real time-limited events only if the date is real (M11, Remote Config). |
| Coins or items for rating the app, leaving a review, or for clicking ads | Incentivised reviews are against Play policy; rewarding ad clicks is against AdMob policy (account ban risk). Rewarded ads only through the rewarded format. |
| Coins for personal data (email, contacts, phone number) | Privacy and Data safety declaration impact. |
| Real-money purchases | Not in this plan (no IAP decision). Kept possible by D4, nothing built. |

The catalog validator should fail on: `price.currency` not `coins`, unknown slot, an item with gameplay fields, a bundle without listed contents.

---

## 12. Review checklist for new store or economy ideas

Every new item or rule (from anyone, including the owner) is checked against these before going on the board. If any answer is "yes", it is rejected or reshaped and the reason is logged below.

1. Does it change gameplay, difficulty or level solvability?
2. Is the outcome random when paying coins or watching ads?
3. Does it permanently reduce ads (the only revenue)?
4. Could it raise the content rating or change the target audience?
5. Does it use any real brand, character, person, symbol or unlicensed sound/art?
6. Does it reward reviews, ad clicks or personal data?
7. Does it pressure with fake scarcity or fake timers?
8. Does it add saved state outside the versioned blobs (would be lost on uninstall)?
9. Can a player break it with a clock change, double tap or reinstall?
10. Does it make coins pointless (too easy) or the game a grind (too hard)? (Check with the simulation test.)
11. Does it add a screen, popup or message that uses stock app widgets instead of the Game UI kit (§14)?

### Decisions log (ideas changed during planning)
| # | Requested / earlier idea | Decision | Why |
|---|---|---|---|
| R1 | Buy ad removal with coins, permanent unlock (earlier suggestion) | **Rejected.** Time-limited only: Calm Hour, Calm Day | Q3. Would remove most ad revenue from the best players; keep permanent removal for a future IAP. |
| R2 | Calm Week pass | **Rejected** | Q3. A week of no interstitials for coins is close to permanent removal for active players. |
| R3 | Many jar shapes at once | **Reshaped**: flask refactor, then one new shape verified on device, then the rest | Q1/Q9. Shapes touch rendering, hit targets and readability. |
| R4 | Skip level | **Kept with limits**: no stars, daily cap, not on daily challenge or boss levels | Q10. Unlimited skips make progression meaningless. |
| R5 | Coins via ads for items directly | **Reshaped**: ads give coins, coins buy items | One economy, easier to balance; avoids "watch 20 ads for a skin". |
| R6 | Customize in Settings | **Moved to the Store** | Owner request; one place to buy and equip. Settings stays settings-only. |
| R7 | Remove Android Auto Backup, keep only PGS Saved Games | **Accepted with mitigations**: backup disabled explicitly (one restore path), 'not backed up' state + one-time sign-in prompt, no reward for signing in | Q8 risk: players not signed in lose everything on uninstall. Owner choice; mitigations reduce it. Revisit if reviews mention lost progress. |

---

## 13. Overall order with the rest of the board

**Before the first public release (closed test is fine earlier):**
1. Finish M8 leftovers that block quality (72 late levels).
2. **M9a Game UI kit + font (§14 G0–G1)**, then restyle existing screens (G2).
3. M9 UX essentials (pause, stuck sheet, tutorial, colour-blind, settings, daily popup, music), **built with the kit**.
4. M12 **P0 Foundations** and **P0b Cloud save (PGS only)** (owner sets up Play Games Services in parallel). Doing this before launch means the first real players are already on the final save format and nobody loses progress.
5. Play Console decisions: target audience and content rating (keep the Store within §11 so the rating stays general), AdMob max ad content rating, Data safety updated for Play Games Services.
6. Reminders and engagement basics: local notifications (daily ready, streak at risk; Android 13 permission), in-app review prompt after a good win (**no reward attached**), in-app update prompt. **Done 2026-12-04 (M7b).**
7. M7 release tasks (owner: AdMob ids, keystore, privacy policy, screenshots).

**After launch, as updates (each a store-visible "new items" moment):**
8. M12 P1 Look pipeline → P2 Store UI → P3 vertical slice → P4 content.
9. M12 P5 sources and P6 sinks, tuned with real analytics once Firebase is unblocked.
10. M12 P7 nudges; M10 polish built on JarSpec/PourStyle.
11. M11 engagement (missions, achievements via Play Games, special mechanics, events).

---

## 14. Game feel: every screen must look like a game, not an app

### 14.1 Why
The game board already looks like a game (glass bottles, pedestal, lab background, candy buttons). The screens around it (menu, level select, settings, shop, popups, snackbars) use stock Flutter/Material parts, so stepping out of a level feels like opening a settings app. Players judge "is this a real game?" in the first 10 seconds and from the Play screenshots.

### 14.2 Rules
1. **No stock app widgets in screens**: `AppBar`, `SnackBar`/`ScaffoldMessenger`, `AlertDialog`/`SimpleDialog`, `BottomSheet` default style, `ListTile`, `Switch`/`Checkbox`/`Radio`, `Card`, `ElevatedButton`/`TextButton`/`OutlinedButton`, `TabBar` default, `CircularProgressIndicator`, Material ink ripples, `MaterialPageRoute` slide transitions. A test scans `lib/` (excluding `lib/ui_kit/`) and fails on these names.
2. **Everything is physical**: buttons are chunky and press down (scale 0.92 + shadow shrink), panels look like wood/brass/glass lab objects from the same art style as the pedestal, nothing is a flat grey rectangle.
3. **Every touch answers** with sound (button sfx) + haptic (light) + motion. No silent taps.
4. **Nothing just appears**: panels pop in (scale 0.8 → 1.05 → 1.0, ~250 ms), screens use a game transition (liquid wipe or fade-through-colour), numbers count up, coins fly to the counter.
5. **The world stays alive**: idle bubbles in bottles, soft floating particles on backgrounds, gently bobbing Play button, shimmer on affordable Store items.
6. **Game words, not app words**: "Level complete!", "Out of moves?", "Treasure", "Collect", not "Success", "Error", "OK", "Submit". All in ARB.
7. **One font family** (OFL, rounded display + readable body), outlined/shadowed titles; no default Roboto anywhere.
8. **Respect players**: Settings has **Reduce motion** (cuts particles, shortens pops, keeps feedback); minimum text size and contrast kept; Semantics labels on every kit widget; frame budget 60 fps on a low-end test device.

### 14.3 Game UI kit (`lib/ui_kit/`), art from `tool/asset_gen`
| Widget | Replaces | Look and behaviour |
|---|---|---|
| `GameButton` (primary/secondary/danger, with icon, price tag, ad badge) | Elevated/TextButton | Candy button art (exists), press-down, sfx + haptic, disabled = desaturated, busy guard built in |
| `RoundIconButton` | IconButton | Round button art (exists): back, pause, settings, close |
| `GamePanel` | Card/Container | 9-slice lab panel (wood frame + parchment or brass + glass), title ribbon |
| `GamePopup` | AlertDialog | Panel with ribbon title, pop-in, dim + blur behind, close X; back button closes it |
| `GameSheet` | BottomSheet | Panel that slides up with bounce (pause, stuck) |
| `GameToast` | SnackBar | Small banner that drops from the top under the HUD with icon (coin, ad, info), auto-hides, never covers the board; can hold one action button ("Watch ad") |
| `CoinCounter`, `StarCounter`, `StreakFlame` | Text | Icon + outlined number, count-up animation, pulse on change, target for flying coins |
| `GameToggle` | Switch | Big on/off lever or potion switch with click sound |
| `GameTabs` | TabBar | Labelled tabs as hanging signs / shelf tabs (Store, Level select chapters) |
| `ProgressTube` | LinearProgressIndicator | Glass tube filling with liquid (chapter progress, chest timer, milestone bar) |
| `RewardBurst` | — | Coins/stars fly from source to counter, sparkle, sound per coin (capped) |
| `GameLoader` | CircularProgressIndicator | Bubbling flask |
| `Ribbon`, `Badge`, `PriceTag`, `LockOverlay` | Text/Chip | For titles, "NEW", prices, locked items |
| `GameRoute` / transitions | MaterialPageRoute | Liquid wipe between screens, fade for popups |

Each kit widget gets a golden test and a widget test (tap → sound + callback once, back closes popups).

### 14.4 Screen by screen
| Screen | App-like now (likely) | Game version |
|---|---|---|
| Splash | Plain splash | Dark splash (done) → logo flask fills with colours, then menu |
| Main menu | Buttons in a column | Lab scene with big bobbing **Play (Level N)** button on a pedestal, top bar coins/stars/streak, side round buttons (Store, Daily, Settings), daily as glowing icon cards with timers |
| Level select | Grid of numbered boxes | Chapters as shelves of 20 jars/potions; finished levels show filled potions with stars; current level glows and auto-scrolls; boss levels bigger; locked ones corked and dim; `ProgressTube` per chapter |
| Game HUD | Icon buttons and text | Level ribbon at top, round pause button, `CoinCounter`; helpers as big round buttons with price/ad badges under the board |
| Pause | Gear exits to menu | `GameSheet`: Resume (big), Restart (confirm), sound/music toggles, Menu |
| Win | Overlay | Corks pop, stars stamp in one by one with sound, `RewardBurst` coins, x2 ad button, Next as big bouncing button, milestone `ProgressTube` |
| Stuck | Overlay text | `GameSheet` "Out of moves?": Undo / +Bottle (price or ad) / Restart |
| Daily / calendar | Plain list | 7 potion bottles on a shelf, today's glows, claim pops it open with `RewardBurst`; challenge card shows reward and streak flame |
| Store | Grid in a page | Shop counter scene, `GameTabs` as shelf signs, items on shelves, preview board on the counter, `PriceTag`s, shimmer on affordable |
| Settings | ListTiles and Switches | `GamePanel` with `GameToggle` rows (sound, music, vibration, colour-blind, reduce motion), cloud save row, privacy and version as small buttons |
| Messages | SnackBars | `GameToast` for info; `GamePopup` for choices |
| Loading/ads wait | Spinner | `GameLoader` bubbling flask with a tip line |
| Empty/error | Text | Friendly panel with icon ("No internet: you can still play!") |

### 14.5 Phases (all before public release)
| Phase | Work | Exit criteria |
|---|---|---|
| **G0 Foundations** | Bundled OFL font (M10 item moved here), colour tokens, text styles, sfx/haptic helper, `GameRoute`, banned-widget test (warn-only at first) | Font everywhere, no Roboto |
| **G1 UI kit** | All §14.3 widgets + asset_gen panel/ribbon/toggle/tube art + goldens | Kit gallery screen (debug only) shows every widget |
| **G2 Restyle existing** | Menu, level select (chapters from M10), HUD, win, settings, shop v1, snackbars → toasts | Banned-widget test switched to **fail**; screenshots look like a game on device |
| **M9 built on kit** | Pause sheet, stuck sheet, tutorial hand, daily popup + calendar, settings additions | No new screen uses stock widgets |
| Later | Store redesign (M12 P2) and M10/M11 screens use the kit from day one | Checklist Q11 |
