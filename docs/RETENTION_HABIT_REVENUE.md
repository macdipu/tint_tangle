# Tint Tangle: Daily Habit, Retention and Revenue Model

| Field | Value |
|---|---|
| Version | 0.1 (Draft) |
| Date | 2026-12-03 |
| Related | [BRD.md](BRD.md), [GAME_DESIGN_BALANCE_MONETIZATION.md](GAME_DESIGN_BALANCE_MONETIZATION.md), [LEVEL_PLAN.md](LEVEL_PLAN.md) |

## 1. Goal
1. Make Tint Tangle a **daily habit**: a few short sessions every day (morning, break, evening).
2. Keep players **happy so they never uninstall**.
3. Use a **revenue model already proven** by top puzzle games, adapted to stay fair.

## 2. What Successful Games Do (and What We Take)

| Game / genre | Revenue model | What works | What players hate | We take |
|---|---|---|---|---|
| **Royal Match / Homescapes** (match-3) | IAP-heavy: coins for extra moves, lives refills, passes, live events | Win streak rewards, a dense live-ops calendar (passes, album collections, events), meta progression | Difficulty walls built to sell moves: the most common complaint | Win streak, season pass, album, events calendar. **Not** lives or paywall levels |
| **Block Blast / Woodoku** (block puzzle) | Ad-heavy (some hybrid) | Super simple, endless, a daily habit with zero friction | Ad volume | Zero-friction quick play, Daily mode |
| **Color Block Jam / hybridcasual puzzles** | Hybrid: ads + IAP | **Fail offers** (help bundle when stuck), starter packs, IAP is the bigger share of revenue in top titles | Aggressive offers | Fail offer at the stuck moment, starter pack |
| **Wordscapes / daily-puzzle apps** | Hybrid | Daily puzzle + calm theme, collections, a daily ritual | — | Daily Challenge, calm brand, collection |
| **Water sort apps** (our genre) | Mostly ads | Rewarded "extra bottle" | Ad spam, no remove ads, broken rewards | Rewarded helpers, fair ad caps, Remove Ads |

**Our model: hybrid (ads + IAP), "Royal Match meta, Block Blast simplicity, fair ads."**
- Launch: ads earn most of the revenue.
- Over 3-6 months: IAP grows through live ops (pass, piggy bank, offers) to about half.

## 3. Why Players Uninstall, and Our Fix
| Reason (surveys and reviews) | Our protection |
|---|---|
| **Bored / game feels the same** (top reason in surveys) | New mechanic every 25-50 levels, chapters, weekly events, album collection, seasonal themes |
| **Game no longer relevant** (forgot about it) | Daily Challenge, streak, 1 smart notification a day (opt-in) |
| **Too pay-to-win** (ranked first in a gamer survey) | Every level solvable free; no lives; no paid-only content in gameplay |
| **Bugs, crashes** | Crash-free 99.5% target, Crashlytics, staged rollouts |
| **Ad spam** (top genre complaint) | No interstitials levels 1-20, caps, never during play, Remove Ads |
| **Difficulty wall** | Sawtooth, two-path levels, free safety nets (see LEVEL_PLAN) |
| **Phone storage / battery** | AAB under 40 MB, game loop pauses in background, dark theme |
| **Notification spam** | Max 1 per day, user chooses time, stop after 3 ignored days |
| **Lost progress** (new phone) | Optional cloud save (Google Play Games) from v1.1 |

## 4. Daily Habit Design (Hook model)
**Trigger → Action → Reward → Investment**, repeated each day.

| Step | In Tint Tangle |
|---|---|
| **Trigger** (external) | One daily notification at the player's usual time: "Today's Grand Brew is ready" |
| **Trigger** (internal) | Boredom on a break, wish to keep the streak, curiosity about today's puzzle |
| **Action** (easy) | Open app → one tap "Play" continues the next level or Daily Challenge. Under 3 s to gameplay |
| **Reward** (variable) | Coins, stars, album cards, chest contents, streak milestones, new skin |
| **Investment** | Streak days, album progress, tower/lab rooms built, skins owned, pass progress. All of these make leaving feel like a loss |

### 4.1 Daily ritual (5-15 min total, spread across the day)
| Feature | What | Reward | Unlock |
|---|---|---|---|
| **Daily reward calendar** | Open app → claim a stamp; 7-day and 28-day milestones | Coins, hints, skin on day 28 | L5 |
| **Daily Challenge** | One curated puzzle per day, same for everyone | 100 coins, album card, streak | L15 |
| **Daily missions (3)** | E.g., "Win 5 levels", "Get 3 stars twice", "Use no undo once" | Coins + pass points | L12 |
| **Free daily chest** | Opens every 4 hours (max 2 stored) | Coins, hint, extra bottle | L8 |
| **Win streak** | Consecutive wins without restart; shown on HUD | Streak 3: free hint at level start. Streak 5: +1 undo pack. Streak 10: free extra bottle on next hard level | L21 |

Losing a streak never takes coins or items away; it only resets the streak bonus. Players feel a small push, not punishment.

### 4.2 Long-term investment (meta)
| System | Description | Why it retains |
|---|---|---|
| **Alchemist's Tower** (meta build) | Stars earned unlock and decorate tower rooms (lab, library, garden, observatory). Light version of Homescapes' renovation | Visible long-term goal, sense of ownership |
| **Potion Album** | Collect potion cards from levels, chests, daily challenge; complete pages for big rewards; duplicates trade for coins | Collection drive, proven in Royal Match / Monopoly Go-style games |
| **Chapters** | Every 20 levels a new room theme and backdrop | Novelty, progress milestones |
| **Skins** | Bottles, liquids, backgrounds, pour effects | Self-expression, IAP and coin sink |

### 4.3 Session pattern target
| Time | Typical session |
|---|---|
| Morning (5 min) | Claim daily reward, 2-3 levels |
| Break (5-10 min) | Daily missions, chest |
| Evening (10-15 min) | Daily Challenge, event, longer play |

### 4.4 Notification rules
- Ask permission after level 10 with a clear value message, not at first launch.
- Max **1 per day**, at the player's most common play time.
- Types: daily challenge ready, chest full, streak about to reset (once), event ending.
- After 3 ignored days, reduce to every 3 days. After 14 days inactive, one "we miss you" with a gift, then stop.

## 5. Retention Timeline (what hooks the player when)
| When | Goal | Features |
|---|---|---|
| **First 3 min** (FTUE) | "This feels good" | Instant play, juicy pour, 3 easy wins, no ads, no popups |
| **Day 0** | "I'm good at this" | Levels 1-20 smooth, first boss, coins, first skin preview |
| **Day 1** | "Come back for something" | Daily reward day 2, chest, notification |
| **Day 3** | "I have a routine" | Daily Challenge, missions, first hidden-layer twist (L25) |
| **Day 7** | "I'm invested" | 7-day reward, Tower first room done, first weekend event, album page |
| **Day 14-30** | "This is my game" | Season pass, tall bottles/locked bottles, 28-day calendar skin |
| **Day 30+** | "Always something new" | Monthly season, seasonal themes, new mechanics, events |

## 6. Revenue Model

> **Decision 2026-12-03:** v1.x is ads-only. All IAP rows below are parked. Current plan: [PLAY_POLICY_HOOKS_COIN_ECONOMY.md](PLAY_POLICY_HOOKS_COIN_ECONOMY.md).

### 6.1 Revenue streams
| Stream | Type | Description | Phase |
|---|---|---|---|
| Rewarded ads | IAA | Extra bottle, hint, undo refill, double coins, chest speed-up | MVP |
| Interstitials | IAA | End of level, capped (see design doc) | MVP |
| **Remove Ads** | IAP non-consumable | $3.99. Removes interstitials, + daily free extra bottle | MVP |
| Coin packs | IAP consumable | $0.99 to $19.99 | MVP |
| **Starter pack** | IAP one-time | $1.99: coins + 3 extra bottles + skin + removes ads for 3 days. Shown once after L25, available 48 h | MVP |
| **Fail offer** | IAP / coins | On stuck screen of hard/boss levels: "2 extra bottles + 3 hints" for 150 coins or $0.99 | v1.1 |
| **Piggy bank (Potion Jar)** | IAP | Each win adds coins to a jar; break it for $2.99 when full. Free to watch fill; strong value | v1.1 |
| **Season Pass (Brew Pass)** | IAP | 28 days. Free track + premium track ($4.99). Points from levels, missions, daily challenge | v1.2 |
| **VIP subscription** | IAP subscription | $2.99/week or $7.99/month: no ads, 2x daily rewards, 1 free extra bottle per level, exclusive skins | v1.2 |
| Skin packs | IAP | $1.99 to $4.99 themed packs | v1.1 |
| Event bundles | IAP | Limited themed bundles during seasonal events | v1.2 |

### 6.2 Revenue mix target
| Period | Ads | IAP |
|---|---|---|
| Month 1 | 80% | 20% |
| Month 3 | 65% | 35% |
| Month 6+ | 50% | 50% |

### 6.3 Player segments (personalized monetization)
| Segment | Signal | Treatment |
|---|---|---|
| New player | Levels 1-20 | No interstitials, no offers except visible shop |
| Non-payer, ad-tolerant | Watches rewarded ads often | Standard ads, rewarded opportunities, piggy bank teaser |
| Non-payer, ad-averse | Skips rewarded, quits after interstitials | Lower interstitial frequency, Remove Ads offer after ~30 interstitials seen |
| Small payer | 1 purchase | No interstitials for 7 days after purchase ("thank you" period), pass offer |
| Big payer | 3+ purchases | VIP offer, event bundles, never interstitials |
| Returning / lapsed | 7+ days away | Welcome-back gift, no ads for first 3 levels |

Remote config and analytics (Firebase) drive all segment rules, so they can change without app updates.

### 6.4 Pricing anchors
- One clearly "best value" item per screen.
- First purchase is cheap ($0.99 to $1.99) to turn a player into a payer.
- Real-money prices always shown in local currency from Play Billing.

## 7. Live-Ops Calendar
### 7.1 Weekly rhythm
| Day | Event |
|---|---|
| Mon | New daily-mission set; Daily Challenge easy-medium |
| Wed | **Color Rush** (24 h): earn double album cards |
| Fri-Sun | **Weekend Tournament**: async leaderboard of 50 players, solve levels with fewest moves; top 10 get rewards |
| Sun | Daily Challenge boss-level |

### 7.2 Monthly rhythm
| Week | Event |
|---|---|
| 1 | New Brew Pass season starts with a theme |
| 2 | Album event (new page) |
| 3 | Mechanic spotlight event (e.g., hidden-layer week) |
| 4 | Pass ending push, Piggy bank bonus weekend |

### 7.3 Seasonal themes
New Year, Ramadan/Eid, Spring, Summer, Halloween, Winter holidays: themed skins, backgrounds, pass, limited bundles.

Live events are data-driven (JSON/remote config), so new events need no app update.

## 8. Fairness Guardrails (keep trust and Play compliance)
- **No lives/energy.** Royal Match-style lives earn money but cause frustration; our niche is "fair."
- **No pay-only progress.** Every level and daily challenge solvable free.
- **No paid random boxes.** Chests are free-only; anything bought shows its exact contents.
- **No fake urgency.** Timers only on real limited events.
- **Offers are capped:** max 1 popup offer per session, never during play, never at app open in the first 7 days.
- **Ads never break flow:** rules from design doc section 6.
- **Clear subscription terms,** easy cancel link in Settings.

## 9. Roadmap
| Release | Habit / retention | Revenue |
|---|---|---|
| **MVP (v1.0)** | Levels 1-300, stars, Daily Challenge, daily reward calendar, free chest, win streak, chapters, skins | Rewarded, interstitial, Remove Ads, coin packs, starter pack |
| **v1.1** (+4 weeks) | Daily missions, Potion Album, cloud save, notifications | Fail offer, Piggy bank, skin packs |
| **v1.2** (+8 weeks) | Alchemist's Tower meta, Weekend Tournament, seasonal events | Brew Pass, VIP subscription, event bundles |
| **v1.3+** | Clubs/teams (help each other with extra bottles), new mechanics | Team events, personalized offers |

## 10. KPIs
| KPI | Target |
|---|---|
| D1 / D7 / D30 retention | 40% / 15% / 6% (with meta and live ops) |
| Sessions per DAU | 3+ |
| Daily Challenge participation | 40% of DAU |
| Streak 7+ days | 15% of DAU |
| Payer conversion | 2-4% |
| Revenue mix | See 6.2 |
| Uninstall rate D7 | Under 50% of installs |
| Store rating | 4.4+ |

## 11. Sources
- Royal Match live ops: [Sensor Tower: what Royal Match's calendar teaches about live ops in 2026](https://sensortower.com/blog/what-royal-matchs-calendar-teaches-about-live-ops-in-2026), [Naavik: Royal Match, finding success through iteration](https://naavik.co/digest/royal-match-finding-success-through-iteration/), [Naavik deep dive](https://naavik.co/deep-dives/royal-match/), [ironSource design deep dive](https://medium.com/ironsource-levelup/design-deep-dive-02-royal-match-948f7af96f04), [Naavik: live-ops trends in mobile puzzle](https://naavik.co/digest/live-ops-trends-powering-mobile-puzzle/), [Adjust: puzzle games trends](https://adjust.com/blog/puzzle-games-trends-strategies)
- Hybridcasual: [AppMagic Q1 2025](https://appmagic.rocks/blog/hybridcasual-q1-2025), [AppMagic: fail offers](https://appmagic.rocks/blog/fail-offers), [Deconstructor of Fun: post-Block Blast playbook](https://www.deconstructoroffun.com/blog/2026/1/19/from-tetris-to-block-blast-why-block-puzzles-never-stop-printing), [Gamigion: hybridcasual puzzles 2026](https://www.gamigion.com/hybridcasual-puzzles-the-next-big-battleground-in-2026/)
- Uninstall reasons: [Statista: why US gamers uninstall](https://statista.com/statistics/1351023/us-mobile-gamers-uninstalling-apps-reasons), [Statista: why players stop/switch](https://statista.com/statistics/1483522/us-canada-mobile-game-stop-switch-game), [Google/AdMob: why we try, buy and say goodbye](https://blog.google/products/admob/why-we-try-buy-and-say-goodbye-to-games/), [PocketGamer.biz](https://www.pocketgamer.biz/why-are-people-uninstalling-games-ahead-of-other-apps)

Note: survey data is mostly US/Canada and 2014-2023, so treat it as directional. Block Blast's current monetization model is disputed between sources.
