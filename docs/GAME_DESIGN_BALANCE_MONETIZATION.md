# Tint Tangle: Game Design, Difficulty Balance and Monetization Plan

| Field | Value |
|---|---|
| Version | 0.1 (Draft) |
| Date | 2026-12-03 |
| Related | [BRD.md](BRD.md), [SRS.md](SRS.md) |

## 1. Goal
Make Tint Tangle **engaging for months, not minutes**: hard enough to feel smart, never so hard that players quit. Monetize with ads and IAP in a way players accept, and stay fully compliant with Google Play policy.

Design rule: **every level is solvable without ads or purchases.** Helpers save time and frustration, they never gate progress. This keeps ratings high, keeps us policy-safe, and builds long-term retention, which earns more than aggressive ads.

## 2. Competitor Research Summary
Findings from store listings and player reviews of similar water sort games (anecdotal, but consistent):

| Observation | Lesson for Tint Tangle |
|---|---|
| "Watch ad for extra bottle" is the standard helper | Use it, but make it optional and reliable |
| Top complaint: too many ads, ads right after each level, a second ad after a rewarded ad | Cap interstitials, never chain ads, grace period for new players |
| Ads that freeze or fail to grant rewards cost players progress | Grant reward only on completion callback, always handle failure gracefully, never lose progress |
| No way to remove ads draws 1-star reviews | Offer Remove Ads IAP (market price about $2.99 to $3.99) |
| "No forced ads" apps market that as a feature | Ad restraint is a selling point; mention it in store text |
| Difficulty arrives too early for some players | Gentle first 20 levels, then sawtooth |
| Rising colors and bottles is the main difficulty lever | Add extra mechanics later for variety |

## 3. Engagement Loops

### 3.1 Core loop (seconds)
Select bottle, pour, see color settle with satisfying sound and splash, get closer to solved.

### 3.2 Level loop (1 to 4 minutes)
Start level, plan, pour, maybe undo, solve, win burst, stars and coins, next level.

### 3.3 Meta loop (days and weeks)
| System | What it does | Unlock |
|---|---|---|
| **Stars (1 to 3)** | Based on moves vs. solver optimal. Replay value for perfectionists | Level 1 |
| **Coins** | Earned per level and stars; spent on hints, extra bottles, cosmetics | Level 1 |
| **Bottle and background skins** | Cosmetic goals, potion/magic theme | Level 10 |
| **Daily Challenge** | One hand-picked hard puzzle per day, bonus reward | Level 15 |
| **Login streak** | Small daily coin reward, escalating to day 7, resets gently (no punishing loss) | Level 5 |
| **Chapters** | Every 20 levels a new themed backdrop; chapter-complete reward chest | Level 20 |
| **New mechanic reveals** | Fresh twist every 25 to 50 levels (see section 5) | Level 25+ |

Why this works: short-term (next level), mid-term (chapter, skin), long-term (streak, collection) goals overlap, so there is always a reason to play "one more."

## 4. Difficulty Design

### 4.1 Difficulty levers
| Lever | Effect |
|---|---|
| Number of colors | More to sort, longer solutions |
| Empty bottles (2 to 1) | Fewer free spaces, much harder planning |
| Bottle capacity (4, later 5) | Longer runs to manage |
| Shuffle depth | How mixed the start is |
| Mechanics (hidden layers, locked bottles) | Variety and new thinking |

### 4.2 Measured difficulty score
Do not guess difficulty from color count alone. The solver measures each generated level:
- `optimalMoves`: shortest solution length
- `deadEnds`: share of random play paths that reach a stuck state
- `branching`: average legal moves per state
- `trapMoves`: moves that look good but make the level unsolvable

`difficulty = w1*optimalMoves + w2*deadEnds + w3*trapMoves - w4*branching`

The generator produces many candidates per level slot and keeps the one closest to the target score for that slot. Weights are tuned with playtest data.

### 4.3 Sawtooth curve
Steady ramps make players feel they are failing. A sawtooth (rise, peak, breather) gives tension, then a feeling of mastery. Pattern per block of 10 levels:

| Slot in block | Type | Target first-try win rate |
|---|---|---|
| 1 | Breather (easy) | 90%+ |
| 2-3 | Normal | 75-85% |
| 4 | Medium | 60-70% |
| 5 | **Hard** | 35-45% |
| 6 | Breather | 90%+ |
| 7-8 | Normal / medium | 65-80% |
| 9 | Medium-hard | 50% |
| 10 | **Boss** (special frame, bigger reward) | 20-30% |

Each block's baseline is slightly higher than the last, so the whole game slowly climbs.

### 4.4 Phase plan
| Levels | Phase | Design |
|---|---|---|
| 1-3 | Tutorial | 2-3 colors, hand pointer, cannot fail meaningfully |
| 4-20 | Onboarding | 3-6 colors, 2 empty bottles, **no hard spikes**, no interstitials |
| 21-50 | Learn | Sawtooth begins, first hard and boss levels |
| 51-150 | Core | 7-10 colors, occasional 1-empty-bottle boss, hidden layers |
| 151-300 | Mastery | 10-12 colors, all mechanics mixed |
| 300+ | Endless | Procedural, sawtooth continues, difficulty plateau with variety |

### 4.5 Mechanics roadmap (variety keeps players)
| Mechanic | Intro level | Description |
|---|---|---|
| Hidden layers | 25 | Lower layers show "?" until the layer above is poured away |
| Tall bottle (capacity 5) | 50 | Mix of bottle sizes in one level |
| Locked bottle | 80 | Bottle opens once a specific color is completed |
| Frozen layer | 120 | Layer thaws after a neighboring bottle is solved |
| Move-limit boss | 150 | Boss levels only; generous limit, shown clearly |

Each mechanic gets a breather introduction level, appears alone for a few levels, then mixes with others. Never introduce a mechanic on a peak level.

### 4.6 Anti-frustration safety nets (dynamic difficulty)
- After **3 failed restarts** on one level: offer a free hint (no ad).
- After **6 restarts**: offer one free extra bottle (once per level). See [LEVEL_PLAN.md](LEVEL_PLAN.md) section 5.0 for the free-path vs. helped-path balance.
- Stuck detection: if no legal useful move remains, show "No moves left" with Undo / Restart / Extra bottle buttons, instead of letting the player wander.
- Never punish failure: no lives, no energy timer.

### 4.7 Pre-generated level packs
Levels 1-300 are generated **offline** by a Dart tool, scored by the solver, curated, and shipped as JSON. This guarantees the curve, lets us fix bad levels, and keeps the phone from running heavy solving. Levels 300+ are generated on-device from a seed with lighter validation.

## 5. Economy

### 5.1 Coins
| Source | Coins |
|---|---|
| Level win | 10 |
| Per star | +5 |
| Boss win | 50 |
| Daily challenge | 100 |
| Login streak day 1 to 7 | 20, 30, 40, 50, 60, 80, 150 |
| Rewarded ad "double coins" on win screen | x2 level coins |

| Sink | Cost |
|---|---|
| Hint | 50 |
| Extra bottle | 100 |
| Undo refill (+5) | 30 |
| Bottle skin | 500 to 2,000 |
| Background | 1,000 to 3,000 |

Target: an engaged free player can afford one extra bottle every 3 to 5 levels, so helpers feel available but valuable.

### 5.2 Helpers
| Helper | Free amount | Refill |
|---|---|---|
| Undo | 5 per level | Rewarded ad or 30 coins |
| Extra bottle | 0 per level (1 free in levels 1-20) | Rewarded ad or 100 coins, max 1 per level (2 on boss) |
| Hint | 1 free on levels 1-10 | Rewarded ad or 50 coins |
| Restart | Unlimited, free | — |

## 6. Ad Plan

### 6.1 Placements
| Format | Where | Rules |
|---|---|---|
| **Rewarded** | Extra bottle, undo refill, hint, double coins, daily chest | Player taps a clearly labeled "Watch ad" button. Reward granted on completion callback only. If ad fails to load, show "No ad available, try again later" and never consume anything |
| **Interstitial** | Level complete screen, **after** the player taps Next | Never at level start, never on app open, never mid-level, never right after a rewarded ad |
| **Banner** | Optional: bottom of level select only, not during gameplay | Off by default for MVP; test later |

### 6.2 Interstitial frequency
- **No interstitials in levels 1-20** (onboarding grace).
- Then at most one every **3 levels** and at least **90 seconds** apart.
- Skip the interstitial if the player watched a rewarded ad in the last 3 minutes.
- Skip after a level that took 3 or more restarts (player already frustrated).
- Daily cap (start 20), tune by data.
- Remote config (e.g., Firebase Remote Config) controls all values so we can tune without app updates.

### 6.3 IAP (PARKED: not in v1.x)
> Decision 2026-12-03: no in-app purchases for now. See [PLAY_POLICY_HOOKS_COIN_ECONOMY.md](PLAY_POLICY_HOOKS_COIN_ECONOMY.md). Table kept for future reference.

| Product | Type | Price (suggested) |
|---|---|---|
| Remove Ads | Non-consumable | $2.99 to $3.99. Removes interstitials and banners; rewarded ads stay optional, and owners get a daily free extra bottle |
| Coin packs | Consumable | $0.99 / $2.99 / $4.99 / $9.99 |
| Starter bundle | One-time | $1.99: coins + 3 extra bottles + skin + 3 days no ads, shown once after level 25 (see [RETENTION_HABIT_REVENUE.md](RETENTION_HABIT_REVENUE.md)) |
| Skin packs | Non-consumable | $1.99 |

No loot boxes or random paid rewards: they need odds disclosure and draw scrutiny.

## 7. Google Play Policy Compliance Checklist
| Policy | What we do |
|---|---|
| Better Ads Experiences | Interstitials only at natural breaks (end of level). None on app launch, before splash, at level start, or unexpectedly during play. All full-screen ads closable within 15 seconds (ad SDK default) |
| Rewarded ads | Explicit user opt-in only, clear label of reward, reward always granted when the ad completes, never forced |
| Ads policy (deceptive ads) | No ads that look like game UI, no fake close buttons, no accidental-tap layouts near gameplay buttons |
| Families / target audience | Set target audience **13+** in Play Console to stay out of the Families program for MVP (simpler ad SDK rules). If we target kids later, switch to Families-certified ad SDKs and child-directed ad requests |
| User consent | Google UMP consent form before ad requests (GDPR/EEA, UK, US state laws) |
| Advertising ID | Declare AD_ID permission; use only for ads and analytics |
| Data safety form | Declare data collected by AdMob, Firebase Analytics, Crashlytics |
| Payments | All digital goods through Google Play Billing |
| Privacy policy | Hosted URL linked in store listing and in Settings |
| Metadata | No misleading screenshots; store art shows real gameplay |

## 8. Ethical Engagement Rules
Engaging, not exploitative:
- No energy/lives systems that block play
- No fake countdown timers or pressure sales
- No streak loss shaming; a missed day only resets the streak reward tier
- Clear prices, easy restore purchases
- Every level beatable for free

These also protect store rating, which drives organic installs.

## 9. Analytics and Tuning
| Event | Use |
|---|---|
| `level_start`, `level_complete` (moves, time, restarts, stars) | Win rate and attempts per level |
| `level_restart`, `undo_used`, `stuck_shown` | Frustration signals |
| `helper_used` (type, source: free/coins/ad) | Helper economy balance |
| `ad_offer_shown`, `ad_rewarded_complete`, `ad_interstitial_shown` | Ad funnel and fatigue |
| `iap_view`, `iap_purchase` | Store conversion |
| `session_start`, `session_end` | Session length and frequency |

### Tuning rules
- Level funnel chart: find any level where drop-off is more than 2x its neighbors, then make it easier or move it.
- Compare measured first-try win rate per slot with targets in 4.3; adjust the solver score target.
- A/B test interstitial frequency (every 3 vs. every 4 levels) by D7 retention **and** ad revenue together, not revenue alone.
- Remember: longer time on a hard level can look like drop-off. Check whether players return next session before changing it.

## 10. Target KPIs (initial, refine after soft launch)
| KPI | Target |
|---|---|
| D1 / D7 / D30 retention | 35% / 12% / 5% |
| Avg session length | 8 to 12 min |
| Sessions per day | 3+ |
| Level 20 reach rate | 60% of installs |
| Rewarded ad opt-in per DAU | 2 to 4 |
| Interstitials per DAU | 4 to 8 |
| Store rating | 4.3+ |

## 11. Implementation Impact on SRS
New or changed requirements to add to SRS:
- FR-34 Stars per level from moves vs. solver optimal
- FR-35 Coin economy and helper costs (remote-configurable)
- FR-36 Daily challenge, login streak, chapters, skins
- FR-37 Mechanics: hidden layers, tall bottles, locked bottles, frozen layers, move-limit boss
- FR-38 Offline level-pack tool with solver scoring and curation (levels 1-300)
- FR-39 Anti-frustration safety nets (free hint after 3 restarts, offer after 5)
- FR-40 Ad frequency rules and grace period, all values via remote config
- FR-41 Stuck detection with recovery options
- FR-13 updated: extra bottle via rewarded ad or coins, max 1 per level (2 on boss), 1 free per level for levels 1-20

## 12. Sources
- Water sort app listings and reviews: [Love Water](https://apps.apple.com/app/id1580061135), [Water Sort - No Forced Ads](https://apps.apple.com/us/app/id6754541677), [Water Sort Color Puzzle](https://apps.apple.com/us/app/water-sort-color-puzzle-game/id1585297796?uo=4), [Water Sort Puzzle](https://apps.apple.com/us/app/1514542157), [Cocktail Sort](https://apps.apple.com/us/app/cocktail-sort-puzzle/id1569558837?uo=4), [Happy Glass design analysis](https://www.gamedeveloper.com/design/happy-glass-design-analysis)
- Google Play Better Ads Experiences policy: [support.google.com/googleplay/android-developer/answer/12271244](https://support.google.com/googleplay/android-developer/answer/12271244), Ads policy: [answer/9857753](https://support.google.com/googleplay/android-developer/answer/9857753), Rewarded ad unit policy: [Ad Manager 7496282](https://support.google.com/admanager/answer/7496282)
- Difficulty design: [bugnet.io difficulty curves](https://bugnet.io/blog/difficulty-curves-how-to-get-them-right), [Puzzledorf difficulty pacing](https://www.gamedeveloper.com/game-platforms/reflections-on-difficulty-pacing-in-i-puzzledorf-i-), [SayGames on hybrid puzzle difficulty](https://blog.say.games/posts/how-to-work-with-difficulty-in-hybrid-puzzles-so-players-dont-leave--but-stay-and-pay), [PocketGamer.biz on SayGames analytics](https://www.pocketgamer.biz/how-saygames-uses-game-analytics-to-balance-difficulty-in-hybrid-puzzle-games/)

Note: Play policy pages found date mainly from the 2022 rollout. Recheck current policy text in Play Console before release.
