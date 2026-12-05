# Tint Tangle: Google Play Rules, Unique Hooks and Coin Economy

| Field | Value |
|---|---|
| Version | 0.1 (Draft) |
| Date | 2026-12-03 |
| Decision | **No in-app purchases for now.** Revenue = ads only. Rewarded ads are always the player's choice. |
| Related | [BRD.md](BRD.md), [SRS.md](SRS.md), [GAME_DESIGN_BALANCE_MONETIZATION.md](GAME_DESIGN_BALANCE_MONETIZATION.md), [LEVEL_PLAN.md](LEVEL_PLAN.md), [RETENTION_HABIT_REVENUE.md](RETENTION_HABIT_REVENUE.md) |

This document **overrides** IAP items in the other docs for v1.x. IAP (Remove Ads, coin packs, pass, VIP) is parked for a later decision.

---

## Part A: Google Play Rules Checklist

Policies change. Re-check every item in Play Console and the Policy Center before each release.

### A.1 Account and publishing
| Rule | What we do |
|---|---|
| **New personal developer accounts** must run a **closed test with at least 12 testers opted in for 14 days in a row** before applying for production | Recruit 20+ testers (friends, family, communities) to cover dropouts. Plan 3 weeks for this in the schedule |
| **Status:** owner has a personal Play developer account (created 2020) and an AdMob account | Account predates Nov 13, 2023 → **12-tester closed test not required**; a short closed test is still recommended for quality |
| Organization accounts are exempt from the 12-tester rule but need a D-U-N-S number | Optional: register Chowdhury E Lab as organization if a D-U-N-S number is available |
| Developer identity verification | Complete verification in Play Console early |
| App Bundle (AAB) required, Play App Signing | `flutter build appbundle`, enroll in Play App Signing |
| **Target API level:** from **Aug 31, 2026**, new apps and updates on phones/tablets must target **Android 16 (API 36)** | Set `targetSdk = 36` in `android/app/build.gradle(.kts)` |
| 64-bit support | Flutter builds arm64 by default |

### A.2 Content rating and audience
| Rule | What we do |
|---|---|
| IARC content rating questionnaire required | Answer honestly: no violence, no gambling, ads present → expected rating Everyone / PEGI 3 |
| **Target audience and Families policy:** if children are a target audience, Families rules apply (certified ad SDKs only, limits on ads and data such as Advertising ID) | Set target audience **13+** for v1. Keep store art and text aimed at teens/adults (no cartoon-kid characters, no "for kids" wording) so the app is not judged as child-directed |
| If later we include under-13 | Use Families-certified ad setup, child-directed ad requests, no AD_ID, stricter ad formats |

Risk: bright colorful puzzles can be seen as appealing to kids. Mitigation: mature, elegant art style (alchemy lab, not cartoon), store text addressed to adults.

### A.3 Ads (Play + AdMob policies)
| Rule | What we do |
|---|---|
| **Better Ads Experiences:** no unexpected full-screen interstitials; none at app launch, before splash, at level start, or during play | Interstitial only after tapping "Next" on the win screen, capped (see A.5) |
| Full-screen ads must be closable (not longer than 15 s unskippable) | Use standard AdMob formats, no custom blockers |
| **Rewarded ads** must be explicitly opted in by the user; reward clearly stated | Every rewarded button says exactly what you get ("Watch ad: +1 bottle"). Never auto-play |
| Reward must be given when the ad completes | Grant only in `onUserEarnedReward`; if no ad loads, show "No ad available" and consume nothing |
| **No incentivized ad clicks** (AdMob) | Never reward clicking an ad, never say "tap the ad" |
| No accidental clicks: ads must not sit next to game buttons | Banner (if any) only on menu screens, with spacing; never in gameplay |
| Ads must not imitate app UI or system notifications | Standard ad formats only |
| No ads in push notifications or outside the app | Notifications are plain game reminders |
| Interstitial cannot follow a rewarded ad immediately | Rule in ad manager: skip interstitial for 3 min after rewarded |

### A.4 User data and privacy
| Rule | What we do |
|---|---|
| Privacy policy required (link in store + in app) | Host policy page; Settings → Privacy policy |
| **Data safety form** must match real behavior, including SDKs | Declare AdMob (device IDs, ad data), Firebase Analytics, Crashlytics |
| Consent in EEA/UK and other regions | Google UMP consent form before first ad request; "Privacy options" button in Settings |
| Advertising ID permission (`AD_ID`) declared when used | Declared; used only for ads/analytics |
| Notification permission (Android 13+) is runtime | Ask after level 10 with a reason screen, never at first launch |
| Minimal permissions | Only INTERNET, ACCESS_NETWORK_STATE, AD_ID, POST_NOTIFICATIONS, VIBRATE, RECEIVE_BOOT_COMPLETED (reminders survive a restart). No exact-alarm permission: reminders are inexact |
| Account deletion rule applies only if we create accounts | No accounts in v1. If Play Games sign-in is added for cloud save, it uses Google's account (no own accounts) |

### A.5 Monetization rules without IAP
| Rule | What we do |
|---|---|
| Digital goods sold for money must use Play Billing | **No sales in v1**, so not needed |
| **Virtual coins must have no real-money value** (no cash-out, no trading, no "earn money" claims) | Coins are earned and spent only in-game. Store text never says "earn money/rewards" |
| **Simulated gambling** is restricted (and banned in Families apps) | **No spin wheels, slot machines, scratch cards, or "watch ad to spin."** Chests and rewards show fixed or clearly listed contents |
| Loot boxes: odds disclosure required when paid | No paid randomness at all |

### A.6 Store listing and metadata
| Rule | What we do |
|---|---|
| Title max 30 characters, no "#1", "best", "free", emoji spam, misleading claims | Title: **"Tint Tangle: Potion Sort"** (24 chars) |
| Screenshots and video show real gameplay | Capture from the actual game |
| No impersonation or copying other games' names, icons, art | Original art and name; do not reuse "Water Sort" logos or icons from other apps |
| Short description (80) and full description (4000) accurate | Highlight: calm, fair ads, potion shop, color-blind mode |
| Contact email and website/privacy URL | Required in listing |

### A.7 Technical quality (affects visibility)
| Item | Target |
|---|---|
| User-perceived crash rate | Under 1.09% (Play bad-behavior threshold); our goal under 0.5% |
| User-perceived ANR rate | Under 0.47% (Play threshold); goal under 0.2% |
| Startup time | Under 3 s cold start |
| No unauthorized code download | Remote config/level JSON is data only, no executable code |

### A.8 Release flow
1. Internal testing (team) → 2. Closed testing (20+ testers, 14+ days) → 3. Apply for production → 4. Staged rollout 10% → 50% → 100%.

---

## Part B: Unique Hooks (What No Other Water Sort Has)

Normal water sort games end when the level ends. **In Tint Tangle, every sorted bottle becomes something.**

### Hook 1: The Potion Shop (core unique hook)
- Every bottle you complete in a level becomes a **potion** of that color, saved to your inventory.
- Your little **Potion Shop** has customers (wizard, knight, witch, farmer, dragon...) who arrive with **orders**: "2 Red + 1 Blue potion."
- Serve orders → earn coins + **tips** (bigger tip for 3-star potions).
- New customers and rarer orders unlock as you progress.
- **Why it hooks:** gives every level a purpose beyond "next level"; players think "I need 2 more purples for the dragon's order." Creates a reason to play a few levels every day.
- Shop restocks orders every **4 hours** (max 3 waiting orders): daily habit trigger without punishing absence.

### Hook 2: Familiar (pet companion)
- A small magical pet (owl, cat, slime, fox; player chooses) lives in the shop.
- It **reacts** to your play (cheers on pours, sleeps when you're idle) and **grows** through stages with days played (not hours played).
- Feed it with coins-bought treats → it gives a small **daily gift** (coins, hint, or extra bottle).
- Unlock outfits/hats with coins.
- **Why it hooks:** emotional attachment; "check on my familiar" is a gentle daily reason to open the app. It never dies or gets sad-shamed if you miss days; it just naps.
- **As built (v1, 2026-12-05):** one potion per bottle that ends a level full of one color (cap 99 per color). Max 3 orders; empty slots refill 4 h after the shop was last full; swap an order for 30 coins. An order pays 20 + 10 per potion plus the customer's tip (farmer 10%, knight 15%, wizard 20% from L10, witch 30% from L25, dragon 50% from L50). The familiar (owl, cat, slime or fox, picked once) grows at 3, 7 and 14 days played, naps until the day's first win, and gives 20-50 coins a day; a 25-coin treat before the gift adds one hint. Not yet: outfits, shop upgrades, x2 order ad, 3-star tips.

### Hook 3: Color Mixing levels (unique mechanic)
- From level 40, special **Cauldron bottles** appear: pour Blue onto Yellow inside a cauldron and it becomes Green.
- Some levels need you to **brew** a target color that doesn't exist at the start.
- **Why it hooks:** a fresh puzzle idea in a crowded genre, fits the alchemy theme, great for store video ("the water sort where colors mix").

### Hook 4: Global Daily Brew
- The Daily Challenge shows a global stat after solving: "You solved it in 24 moves. 31% of players got 3 stars."
- Weekly "Brew Master" badge for 7 daily solves.
- No accounts needed (stats come from anonymous analytics aggregates via remote config).

### Hook 5: Zen Mode
- Endless relaxing levels, no stars, no ads mid-session (interstitials off in Zen), soft music. Unlocks at level 30.
- Earns small coins. Good for "before sleep" sessions.

### Supporting hooks (from proven games)
- Win streak bonuses, daily reward calendar, free chest every 4 h, daily missions, chapters, Alchemist's Tower decorating with stars (see RETENTION_HABIT_REVENUE.md).

---

## Part C: Currencies

| Currency | How you get it | What it's for |
|---|---|---|
| **Coins** (main) | Levels, stars, orders, daily rewards, missions, chests, rewarded ads | Helpers, skins, shop upgrades, familiar items, Calm Hour |
| **Stars** (progress) | 1-3 per level | Building/decorating Alchemist's Tower rooms (not spendable elsewhere) |
| **Potions** (items) | Completed bottles in levels | Customer orders in the Potion Shop |

Only one spendable currency (coins) keeps it simple. No real money anywhere.

---

## Part D: Coin Economy

### D.1 Coin sources
| Source | Coins | Notes |
|---|---|---|
| Level win | 8 (+2 per 10 levels, max 25) | Scales with progress |
| Star bonus | +4 per star | 3-star = +12 |
| Boss win | +40 | |
| Customer order | 30-150 + tip 10-50% | Bigger orders, rarer customers pay more |
| Daily Challenge | 100 | |
| Daily reward calendar | 20 → 150 over 7 days | Day 7 also gives a hint + extra bottle |
| Free chest (every 4 h) | 20-60 + item chance | Contents listed on chest (no hidden paid odds) |
| Daily missions (3) | 30 each, +50 all done | |
| Familiar daily gift | 20-50 or a helper | Grows with familiar stage |
| Achievements | 50-500 one-time | E.g., "Serve 100 orders" |
| **Rewarded ad: Double reward** | x2 level or order coins | Optional, on win screen |
| **Rewarded ad: Bonus coins** | 60 | From shop, max 6 per day |

### D.2 Coin sinks (what players buy with coins)
| Item | Price (coins) | Effect |
|---|---|---|
| **Extra bottle** (in level) | 160 | Same as ad version |
| **Hint** | 80 | Shows next best move |
| **Undo pack (+5)** | 50 | |
| **Calm Hour** | 400 | No interstitial ads for 60 minutes |
| **Order refresh** | 30 | Swap a waiting customer order |
| **Shop upgrades** | 500 → 5,000 | More order slots (3 → 5), faster restock, better tips |
| **Familiar treats** | 25 | Feed familiar, boosts gift |
| **Familiar outfits** | 300-1,500 | Cosmetic |
| **Bottle skins** | 500-3,000 | Glass shapes: flask, vial, heart, crystal |
| **Liquid effects** | 800-2,500 | Sparkle, glow, lava, galaxy |
| **Backgrounds** | 1,000-4,000 | Lab, forest, night sky, ocean |
| **Pour sounds / music packs** | 400-1,200 | Cosmetic |
| **Tower decorations** | Stars + coins | Long-term goal |

### D.3 Balance targets (per day, engaged player)
| Player type | Coins earned / day | Can afford |
|---|---|---|
| Free, no ads (20 levels + daily stuff) | about 500-700 | 2-3 helpers **or** save for a skin in 2-4 days |
| Free + watches 5-8 optional rewarded ads | about 900-1,200 | Helpers freely, skins weekly, shop upgrades |

Rules:
- Cheapest cosmetic reachable on **day 2**, so players learn that saving is worth it.
- A "dream item" (galaxy liquid, crystal bottle) takes **2-3 weeks** free, **1-2 weeks** with ads: long-term goal.
- Helper prices stay so a free player can use about **1 extra bottle per 6-8 levels** (tuned 2026-12-05 so optional rewarded ads matter more; every level stays solvable without help); hard levels stay tough, help stays valuable (LEVEL_PLAN two-path rule).
- **Helper pricing in a level** (2026-12-05): each further use of the same helper in one level costs +50% of its base price (resets next level); after 3 restarts of a level helpers cost 25% less. The price on the button is always what is charged; the ad option stays free. Prices never depend on hidden player data (spend history, ad habits).
- **Helper inventory:** helpers bought in the Store or given by gifts and chests are held and used before coins.
- Inflation control: level coin rewards cap at 25; new sinks (skins, upgrades) arrive with each update.
- All values in remote config for tuning.

---

## Part E: Ads Plan (ads-only model)

### E.1 Rewarded ads (always optional)
| Placement | Reward | Daily cap |
|---|---|---|
| Stuck / in-level button | +1 extra bottle | 1 per level (2 on boss) |
| In-level | Hint | 3 per level |
| In-level | Undo +5 | 3 per level |
| Win screen | Double coins | Every level |
| Order delivered | Double order coins | Every order |
| Shop | +50 coins | 5 per day |
| Chest | Open now (skip 4 h wait) | 3 per day |
| **Ad break pass** | 30 min without interstitials | 4 per day |
| Familiar | Extra daily gift | 1 per day |

### E.2 Interstitials (main ad revenue, carefully capped)
- None in levels 1-20, none in Zen Mode, none during Daily Challenge.
- After level 20: at most 1 every 3 levels, at least 90 s apart, only after tapping Next.
- Skipped after a rewarded ad (3 min), after a frustrated level (3+ restarts), during Calm Hour / Ad break pass.
- Daily cap 15 (tune).

Without a Remove Ads purchase, **Calm Hour (coins)** and **Ad break pass (rewarded)** give players control over ads. This keeps reviews positive while keeping ad revenue.

### E.3 Banner
None in v1. Test later on menu screens only.

### E.4 Revenue drivers to watch
| Metric | Target |
|---|---|
| Rewarded ads per DAU | 4-8 |
| Interstitials per DAU | 3-6 |
| Rewarded opt-in rate (offers shown → watched) | 25%+ |
| ARPDAU | Measure in soft launch, tune caps vs. retention together |

---

## Part F: Changes to Other Docs
- IAP items in BRD, SRS, GAME_DESIGN_BALANCE_MONETIZATION and RETENTION_HABIT_REVENUE are **parked** (not in v1.x).
- Remove Ads replaced by **Calm Hour** (coins) and **Ad break pass** (rewarded).
- Starter pack, piggy bank, Brew Pass, VIP subscription, coin packs: parked.
- New v1 features: **Potion Shop, Familiar, Color Mixing (L40), Global Daily Brew, Zen Mode (L30).**
- No spin wheel or any gambling-like feature.

## Sources
- Target API level: [Play Console Help: target API level requirements](https://support.google.com/googleplay/android-developer/answer/11926878), [Android Developers: target SDK](https://developer.android.com/google/play/requirements/target-sdk)
- Testing requirement: [Play Console Help: app testing requirements for new personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465)
- Families and policies: [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335), [Ads policy](https://support.google.com/googleplay/android-developer/answer/9857753), [Better Ads Experiences](https://support.google.com/googleplay/android-developer/answer/12271244), [Rewarded ad unit policy](https://support.google.com/admanager/answer/7496282), [Restricted content](https://support.google.com/googleplay/android-developer/answer/15759508), [Upcoming new policies](https://support.google.com/googleplay/android-developer/answer/14554743), [Ad ID](https://play.google.com/about/monetization-ads/ads/ad-id)

Note: crash/ANR thresholds, title length and metadata rules are from general Play Console knowledge; verify in Android vitals and listing guidelines before launch.
