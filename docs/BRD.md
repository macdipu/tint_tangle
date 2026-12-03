# Tint Tangle: Business Requirements Document (BRD)

| Field | Value |
|---|---|
| Product | Tint Tangle |
| Publisher | Chowdhury E Lab (`com.chowdhuryelab`) |
| Package ID | `com.chowdhuryelab.tint_tangle` |
| Platforms | Android first; iOS later; Web for testing only |
| Tech | Flutter + Flame engine (Dart) |
| Version | 0.1 (Draft) |
| Date | 2026-12-03 |

## 1. Purpose
Define the business goals, scope, audience, and success measures for **Tint Tangle**, a casual color-sorting puzzle game. Players pour colored liquid between bottles until every bottle holds a single color.

## 2. Background and Opportunity
Water/color sort puzzles are a proven hyper-casual and casual genre with high install volume, short sessions, and strong retention through level progression. The mechanic is simple to learn, needs no physics engine, and suits a single Flutter codebase across mobile and web. Chowdhury E Lab can enter the genre with low development cost and a distinct visual identity (potion/magic theme, "tangle" naming).

## 3. Business Objectives
| ID | Objective | Measure |
|---|---|---|
| BO-1 | Ship a polished MVP to Google Play | Published within 8 weeks of kickoff |
| BO-2 | Build a retained player base | D1 retention >= 35%, D7 >= 12% |
| BO-3 | Generate revenue without harming play | Ad + IAP ARPDAU target set after soft launch |
| BO-4 | Establish a reusable Flame puzzle codebase | Logic layer reusable for future puzzle titles |
| BO-5 | Keep quality high | Crash-free sessions >= 99.5%, Play rating >= 4.3 |

## 4. Scope
### 4.1 In scope (MVP)
- Core pour-and-sort gameplay with auto-generated, always-solvable levels
- Level progression with rising difficulty
- Undo, restart, and add-bottle helpers
- Local progress save, sound, haptics, settings
- Rewarded and interstitial ads (ads-only revenue; **no in-app purchases in v1.x**, see [PLAY_POLICY_HOOKS_COIN_ECONOMY.md](PLAY_POLICY_HOOKS_COIN_ECONOMY.md))
- Coin economy, Potion Shop, Familiar pet, Color Mixing, Zen Mode
- Android release; web build for demo and testing

### 4.2 Out of scope (MVP)
- Online multiplayer, leaderboards, accounts
- Server-side backend
- User-generated levels
- Localization beyond English (planned post-MVP)

## 5. Stakeholders
| Role | Responsibility |
|---|---|
| Product owner (Chowdhury E Lab) | Vision, priorities, approval |
| Developer(s) | Implementation, testing, release |
| Artist/audio (contract or asset packs) | Visuals, SFX, music |
| Players | End users |

## 6. Target Audience
- Ages 10+, casual mobile players, all genders
- Commuters and short-break players: sessions of 2 to 10 minutes
- Puzzle fans who like relaxing, no-timer gameplay

## 7. Business Requirements
| ID | Requirement | Priority |
|---|---|---|
| BR-1 | Game must be learnable in under 30 seconds without text tutorial walls | Must |
| BR-2 | Every generated level must be solvable | Must |
| BR-3 | Game must offer at least 200 levels at launch (procedural allowed) | Must |
| BR-4 | Game must run smoothly (60 fps) on mid-range Android devices from 2019 onward | Must |
| BR-5 | Game must work fully offline | Must |
| BR-6 | Monetization via opt-in rewarded ads and capped interstitials only; IAP parked | Should |
| BR-7 | Player progress persists between sessions | Must |
| BR-8 | Visual style: bright, glossy glass bottles on a dark purple magic backdrop | Should |
| BR-9 | Accessibility: color-blind-friendly mode with symbols/patterns per color | Should |
| BR-10 | Comply with Google Play policies, COPPA/GDPR consent flow for ads | Must |
| BR-11 | Analytics for level completion, retries, drop-off | Should |

## 8. Monetization Strategy
- **Rewarded ads**: extra bottle, undo refill, hint. Player opt-in only.
- **Interstitials**: after every N levels (start N=3), never mid-level, frequency capped.
- **Remove Ads IAP**: one-time purchase, keeps rewarded ads optional.
- **Cosmetic IAP (post-MVP)**: bottle skins, backgrounds, pour effects.

## 9. Competitive Landscape
Existing "Water Sort Puzzle" apps are numerous and visually similar. Differentiators for Tint Tangle:
- Distinct potion/magic art direction and name
- Smooth, satisfying pour animation and audio feedback
- Fair ad cadence and a clean, uncluttered UI
- Color-blind support as a first-class feature

## 10. Assumptions and Constraints
- Solo or very small team; budget favors free or low-cost assets
- Flutter stable channel and Flame are used throughout
- Ad network (e.g., AdMob) and Play Billing available in target regions
- Release must follow store review timelines

## 11. Risks
| Risk | Impact | Mitigation |
|---|---|---|
| Saturated genre, low discoverability | High | Strong icon/screenshots, ASO, polish, small UA test |
| Ad overuse hurts retention | High | Frequency caps, A/B tests, rewarded-first design |
| Unsolvable or trivial levels | Medium | Reverse-move generator plus solver validation tests |
| Performance on low-end devices | Medium | Profile early, simple draw calls, avoid per-frame allocations |
| Policy rejection (ads, kids data) | Medium | Early policy review, consent SDK |

## 12. Success Metrics (KPIs)
- Installs, D1/D7/D30 retention
- Average session length and sessions per day
- Level completion rate and average retries per level
- Ad impressions per DAU, ARPDAU, IAP conversion
- Crash-free rate, ANR rate, store rating

## 13. Milestones
| Phase | Deliverable | Target |
|---|---|---|
| M0 | BRD, SRS approved | Week 0 |
| M1 | Logic layer + generator + unit tests | Week 1 |
| M2 | Playable prototype (render, tap, pour) | Week 2 |
| M3 | Animation, audio, undo/restart/add bottle | Week 3-4 |
| M4 | Level progression, save, settings, color-blind mode | Week 5 |
| M5 | Ads, IAP, analytics, consent | Week 6 |
| M6 | QA, performance, store assets | Week 7 |
| M7 | Soft launch, then global release | Week 8 |

## 14. Approval
| Name | Role | Date | Signature |
|---|---|---|---|
|  | Product owner |  |  |
