# Tint Tangle: Level Plan, Difficulty Progression and Helper Balance

| Field | Value |
|---|---|
| Version | 0.1 (Draft) |
| Date | 2026-12-03 |
| Related | [GAME_DESIGN_BALANCE_MONETIZATION.md](GAME_DESIGN_BALANCE_MONETIZATION.md), [SRS.md](SRS.md) |

All numbers are **starting targets**. The offline level tool and playtest analytics will tune them.

## 1. Niche and Positioning
Water sort games are crowded, so Tint Tangle needs a clear angle.

**Niche: "The calm, fair potion puzzle for thinkers."**

| Pillar | What it means in the game | Why players pick us |
|---|---|---|
| Potion/magic world | Bottles are potions, chapters are alchemy rooms, bosses are "Grand Brews" | Fresh look vs. plain test tubes |
| Fair ads | No ads in first 20 levels, never mid-level, every level free to solve | Top complaint in the genre is ad spam |
| Real puzzles | Levels scored by a solver, sawtooth curve, new mechanics every 25-50 levels | Competitors feel random and repetitive |
| Relaxing | No timers (except optional boss move limits), no lives, soft sounds | Stress-free play on breaks and before sleep |
| Accessible | Color-blind symbols on every color | Large underserved group |

Store tagline idea: *"Untangle the tints. Brew the perfect potion. No ad spam, no timers."*

Primary audience: adults 18-45 who play casual puzzles in short breaks. Secondary: teens 13+.

## 2. What Makes a Level Hard
| Parameter | Easy → Hard | Effect |
|---|---|---|
| `colors` | 3 → 12 | More sorting work, longer solutions |
| `emptyBottles` | 2 → 1 | Biggest single jump in difficulty: little room to maneuver |
| `capacity` | 4 (5 for tall bottles later) | Longer color runs to manage |
| `shuffleDepth` | low → high | How mixed the start state is |
| `hiddenLayers` | 0 → 40% of layers | Planning without full information |
| `lockedBottles` | 0 → 2 | Fewer usable bottles until a color is finished |
| `moveLimit` | none → optimal + 40% | Boss only, pressure without a clock |

Solver-measured score (see design doc 4.2) decides the final pick, so two levels with the same color count can still be easy or hard.

## 3. Difficulty Formula

### 3.1 Base tier by level
`tier(L)` grows slowly with the level number:

| Levels | Colors | Bottles total | Empty | Capacity | Hidden layers | Notes |
|---|---|---|---|---|---|---|
| 1 | 2 | 3 | 1 | 4 | 0 | Tutorial: one obvious pour wins |
| 2-3 | 3 | 5 | 2 | 4 | 0 | Tutorial with hand hint |
| 4-10 | 3-4 | 5-6 | 2 | 4 | 0 | Easy wins, build confidence |
| 11-20 | 4-6 | 6-8 | 2 | 4 | 0 | Onboarding, still no real spikes |
| 21-40 | 6-7 | 8-9 | 2 | 4 | 0 | Sawtooth starts |
| 41-60 | 7-8 | 9-10 | 2 | 4 | up to 15% | Hidden layers from L41 intro (as built) |
| 61-100 | 8-9 | 10-11 | 2 (boss 1) | 4 / some 5 | up to 22% | Tall bottles from L50 |
| 101-150 | 9-10 | 11-12 | 2 (hard/boss 1) | 4 / 5 | up to 30% | Locked bottles from L101 (as built) |
| 151-300 | 10-12 | 12-14 | 1-2 | 4 / 5 | up to 40% | All mechanics mixed |
| 300+ | 10-12 | 12-14 | 1-2 | 4 / 5 | up to 40% | Endless, plateau + variety |

### 3.2 Slot modifier inside each block of 10
Block = levels `10k+1 ... 10k+10`. Slot changes difficulty around the base tier.

| Slot | Type | Colors | Empty | Solver score target | First-try win target |
|---|---|---|---|---|---|
| 1 | Breather | base - 1 | 2 | 0.6 x base | 90%+ |
| 2 | Normal | base | 2 | 0.9 x base | 80% |
| 3 | Normal | base | 2 | 1.0 x base | 75% |
| 4 | Medium | base | 2 | 1.15 x base | 65% |
| 5 | **Hard** | base + 1 | 2 (1 after L60) | 1.4 x base | 40% |
| 6 | Breather | base - 1 | 2 | 0.6 x base | 90%+ |
| 7 | Normal | base | 2 | 1.0 x base | 75% |
| 8 | Medium | base | 2 | 1.15 x base | 65% |
| 9 | Medium-hard | base + 1 | 2 | 1.25 x base | 50% |
| 10 | **Boss (Grand Brew)** | base + 1 | 1 (after L40) | 1.6 x base | 25% |

Each block's base score is about **+6%** over the previous block, so the game always moves forward, but breathers keep players feeling skilled.

### 3.3 Curve sketch (solver score)
```
score
  ^                                        B
  |                              B      H /\
  |                    B      H /\   /\/ /  \
  |          B      H /\   /\/ /  \_/    \/
  |       H /\   /\/ /  \_/    \/
  |    /\/ /  \_/    \/
  |___/ \/
  +--------------------------------------------> level
   1   10   20   30   40   50   60
   H = hard (slot 5)   B = boss (slot 10)   dips = breathers
```
Levels 1-20 stay low and smooth on purpose: no player should quit before learning to love the game.

## 4. First 30 Levels (hand-tuned)
| Lvl | Colors | Bottles | Empty | Type | New thing | Free helpers |
|---|---|---|---|---|---|---|
| 1 | 2 | 3 | 1 | Tutorial | Tap, pour | Hint arrow |
| 2 | 3 | 5 | 2 | Tutorial | Pour onto same color | Hint arrow |
| 3 | 3 | 5 | 2 | Tutorial | Empty bottle use | Hint arrow |
| 4 | 3 | 5 | 2 | Easy | Undo button shown | 1 free hint |
| 5 | 4 | 6 | 2 | Easy+ | Restart shown | 1 free hint |
| 6 | 3 | 5 | 2 | Breather | — | |
| 7 | 4 | 6 | 2 | Normal | Stars explained | |
| 8 | 4 | 6 | 2 | Normal | | |
| 9 | 4 | 6 | 2 | Normal+ | | |
| 10 | 5 | 7 | 2 | Mini boss | Extra bottle introduced (free) | 1 free extra bottle |
| 11-14 | 4-5 | 6-7 | 2 | Normal | Coins + skins shop opens at 10 | 1 free extra bottle per level until 20 |
| 15 | 5 | 7 | 2 | Medium | Daily challenge unlocks | |
| 16 | 4 | 6 | 2 | Breather | | |
| 17-19 | 5-6 | 7-8 | 2 | Normal/medium | | |
| 20 | 6 | 8 | 2 | Boss | Chapter 1 complete chest | |
| 21-24 | 6 | 8 | 2 | Sawtooth | Rewarded ads begin to matter | Ads only optional |
| 25 | 5 | 7 | 2 | Breather intro | **Hidden layers** (few, easy) | Free hint |
| 26-29 | 6-7 | 8-9 | 2 | Sawtooth w/ hidden | | |
| 30 | 7 | 9 | 2 | Boss | Mixed hidden layers | |

**As built (2026-12-05):** hidden layers start at level 41 (2 covered layers and a one-time tip), not 25, because levels 25-40 had already shipped without them. The share is 15% (41-60), 22% (61-100), 30% (101-150), 40% (151-300), halved on breathers, at most 2 per bottle, never the top layer. Covering is worked out from the level number (`HiddenLayers.apply` in the engine), so the bundled pack is unchanged. A covered layer shows when it reaches the top and stays shown; a finished bottle shows everything. Pours, the solver and par use the real colors. The "no forced guessing" rule below is checked by `ForcedGuessCheck` (see the next note).

**As built (2026-12-05), no forced guessing:** `ForcedGuessCheck` (engine) walks from the start to each reveal. At every step it shuffles the still-covered colors into up to 6 other colorings the player cannot tell apart (dropping ones that cannot be won) and looks for a line of pours ending in a reveal that keeps the level winnable in all of them: the solver's line first, then the shortest line of up to 5 quiet pours. The default covering passed on 117 of 260 covered pack levels; most failures are tight late levels with one empty bottle, where every reveal commits the empty bottle. The level tool (`level_gen.dart --covers`, also run by every pack build) then stores `"cover": [attempt, count]`: another spread of the same count (69 levels), or fewer covered layers when no spread of 8 is fair (74 levels, mostly hard and boss from 119). The pack keeps 2681 of 3308 covered layers (81%). Levels past 300 come from the runtime generator and are not checked.

**As built (2026-12-05), locked bottles:** from level 101 every medium, hard, medium-hard and boss level tries to lock one filled bottle (level 101 always tries). The padlock shows a key color; the bottle cannot be poured from or into while no bottle is full of that color. Locked or not is worked out from the board, so an undo that breaks the key bottle locks it again. The locked bottle never holds its own key color. The level tool (`level_gen.dart --locks`) adds the lock to the existing pack, keeping layouts, and only when the level still solves and its opening stays safe; par is re-measured. 80 of 101 eligible levels got a lock, 19 of them one move more par. A one-time tip explains it on the first locked board.

**As built (2026-12-05), small bottles:** from level 151 (the intro) and then on normal-slot levels, one empty bottle holds 3 layers instead of 4. It shows a cork plug in its top slot. Locks sit on the harder slots, so a level never has both. A small bottle full of one color is not a finished color (`Bottle.isComplete`), so it never opens a lock, corks or counts as a potion. Added by `level_gen.dart --small` with the same rules as locks (solvable, safe opening, par re-measured): 34 of 46 eligible levels, 24 of them with a higher par (average +0.7). A one-time tip explains it.

Interstitials start only after level 20.

## 5. How Watching an Ad Makes It Easier

### 5.0 Core balance rule: two paths through every level
Every level is built and verified for **two paths**:

| Path | Player experience | Target |
|---|---|---|
| **Free path** (no ads, no coins) | Tough but fair. Needs planning, undo, maybe restarts | Hard: solved in 2-4 tries. Boss: 3-6 tries. 100% solvable, no luck needed |
| **Helped path** (watch ad) | Clearly easier, relaxing, quick win | With extra bottle: Hard and Boss solved in 1-2 tries by most players |

So the free player feels proud ("I beat it myself"), and the ad player feels relief ("that was worth 30 seconds"). Both are happy, and the ad has real value, which is what makes players choose to watch.

### 5.0.1 Fair-tough rules (free path)
A level can be hard, but never unfair:
- **Always solvable** from the start state without helpers (solver proof).
- **No forced guessing:** with hidden layers, the solver must find a solution that works whatever the hidden colors turn out to be (or the hidden reveals come before any risky move). Hard should come from planning, not luck.
- **No instant traps early:** the first 3 moves of a level may not lead to an unsolvable state. Players should get stuck from deep planning, not from move 1.
- **Undo always rescues:** the 5 free undos must be enough to back out of any single wrong path in Normal/Medium levels (solver checks dead-end depth is 5 or less). In Hard/Boss, a restart may be needed, which is fine.
- **Visible progress:** at least one bottle can be completed within the first 40% of the optimal solution, so the player sees progress.

### 5.0.2 Ad-eased rules (helped path)
- **Extra bottle** turns a 1-empty level into 2-empty: the level tool requires the helped score to fall to **at most 0.6 x** the free score (Hard → Easy/Normal, Boss → Normal/Medium).
- But helped score must stay **at least 0.3 x** the free score, so it still feels like playing, not like being handed the answer.
- **Hint** shows the next optimal move from the current state; 3 hints in a row should get a stuck player out of any dead-end region.
- Helps stack: extra bottle + hint makes even a Boss easy.

**Measured (2026-12-05):** `tool/level_gen/helped_report.dart` scores every pack level with and without the extra bottle. On the analyzer score the helped/free ratio averages 0.59 (0.58-0.63 per slot): 135 levels inside 0.3-0.6, 152 just above, 11 below. The rule above assumed the extra bottle turns 1 empty into 2; the pack has 2 empties everywhere (M8), so help adds a third. Counting risk only (traps and dead ends, without par, since help barely shortens a solution) the ratio is near 0 on easy slots and 0.2-0.25 on hard and boss: the extra bottle removes almost every trap. Levels were not re-picked: the band cannot be met by choosing among 2-empty layouts, and moving to 1-empty levels is a design change for the owner. Re-run the report after any pack change.

Helpers are tuned to **lower difficulty by one to two slot types**, never to auto-win.

| Helper | How player gets it | Effect on level | Approx. difficulty drop |
|---|---|---|---|
| **Undo +5** | Rewarded ad or 30 coins (5 free per level) | Take back mistakes | Small: removes punishment, not the puzzle |
| **Hint** | Rewarded ad or 50 coins | Highlights next best move from solver | Medium: one step guidance, about -10% to -15% score per use |
| **Extra bottle** | Rewarded ad or 100 coins | Adds one empty bottle | Large: score falls to 0.3-0.6x. Hard → Easy/Normal, Boss → Normal/Medium |
| **Double coins** | Rewarded ad on win screen | 2x level coins | No gameplay change; speeds cosmetics and helpers |

### 5.1 Limits (keep balance)
| Level type | Extra bottles allowed | Hints allowed |
|---|---|---|
| Breather / normal | 1 | 3 |
| Hard | 1 | 3 |
| Boss | 2 | 3 |
| Daily challenge | 1 | 1 |

Why limits: unlimited extra bottles make every level trivial, players stop feeling smart, and long-term retention drops.

### 5.2 Level tool checks (both paths)
Every level is scored twice by the solver: free and with +1 bottle.

| Check | Free path | Helped path (+1 bottle) |
|---|---|---|
| Solvable | Required | Required |
| Score vs. slot target | Within ±10% | 0.3x to 0.6x of free score |
| Forced guess with hidden layers | Not allowed | Not allowed |
| Trap in first 3 moves | Not allowed | Not allowed |
| Dead-end depth (Normal/Medium) | 5 moves or less | — |

Targets: average player beats **Hard in 2-4 tries free, 1-2 with an extra bottle**; **Boss in 3-6 tries free, 1-2 with an extra bottle**.

**As implemented (2026-12, after the audit):** the tool (`tool/level_gen`) enforces the opening rule with `OpeningCheck`:
no losing position within 3 moves on levels 1-20 and on breather/normal/medium slots; hard, medium-hard and boss
slots may have traps from move 2 on, never a fatal first move. Layouts with a single empty bottle almost always have a
fatal first move (measured 0 of 24 candidates safe), so **every level after the tutorial keeps 2 empty bottles**;
hard slots add a colour, bosses after L40 add two, and the tool picks the candidates with the most opening traps.
Par is the exact minimum (optimal A*) when it finishes within budget. Levels 1-2 are hand-made (one pour, two pours);
level 3 introduces the empty bottle. "Fewer empty bottles" returns with the special mechanics (M11).
From about 10 colours almost no random layout is safe to 3 moves (20-25% of those positions are provably lost at
12 colours; 160 seeds per level found none), so when no seed passes the tool runs `OpeningRepair`: it swaps single
layers between bottles and keeps a swap only when it adds no traps (fatal first moves weigh most), until the opening
is safe. Colour counts and bottle counts stay as the curve asked.

### 5.2.1 Example
Level 60 (Boss): 9 colors, 10 bottles, 1 empty, 15% hidden layers.
- Free: optimal 38 moves, many dead ends, usually 3-5 attempts. Score 1.6x base.
- +1 bottle (ad): optimal 31 moves, few dead ends, most players solve first try. Score 0.5x of free.

### 5.3 When to offer an ad (the right moment)
| Moment | Offer | Why |
|---|---|---|
| Stuck (no useful move) | "Add bottle (ad)" / Undo / Restart | Highest value moment, player happy to watch |
| 2nd restart of a level | Small "Need a hint?" bubble | Help before frustration |
| 3rd restart | Free hint (no ad) | Safety net, builds trust |
| 6th restart | Free extra bottle (once per level) | Last-resort safety net so nobody quits; late enough that the ad stays the faster path |
| Win screen | "Double coins (ad)" | Positive moment, no pressure |
| Boss start | Shows "2 extra bottles allowed" info only | No ad push before trying |

Never offer an ad at level start or on first attempt within the first 10 seconds.

## 6. Balance Targets
### 6.1 Per level type
| Type | Avg attempts (free) | Avg moves vs optimal | Helper usage target |
|---|---|---|---|
| Breather | 1.1 | 1.3x | under 5% of players |
| Normal | 1.3 | 1.4x | 10% |
| Medium | 1.6 | 1.5x | 20% |
| Hard | 2.5 | 1.6x | 35-45% |
| Boss | 3.5 | 1.7x | 50-60% |

### 6.2 Stars
| Stars | Rule |
|---|---|
| 3 | Moves at most optimal + 10% (or +2, whichever is larger), no helpers |
| 2 | Moves at most optimal + 40%, or used undo only |
| 1 | Level completed (any helper) |

Using an extra bottle or hint caps the level at 1 star, so skilled players have a reason to replay without help. This is the "pride" loop that keeps free players engaged.

### 6.3 Health checks (from analytics)
| Signal | Action |
|---|---|
| Any level drop-off over 2x neighbors | Lower its score target or swap with a later slot |
| Hard level free win rate under 25% | Reduce colors by 1 or regenerate |
| Breather helper use over 10% | It is not a breather; regenerate easier |
| Extra-bottle use over 70% on a level | Too hard; lower score |
| Boss win rate over 50% first try | Too easy; raise score target |
| Ad opt-in falling while retention steady | Increase helper value, not ad pressure |

## 7. Daily Challenge
- Unlocks at level 15.
- One curated puzzle per day, same for everyone (seeded by date).
- Difficulty rotates by weekday: Mon-Wed 5 colours, Thu-Sat 6, Sun 7 (capped: the challenge unlocks at L15). The first
  seeded layout with a safe 3-move opening is used, par is exact.
- Reward: 100 coins + streak progress; 7-day streak gives a skin token.
- Limits: 1 extra bottle, 1 hint. Stars shown; perfect solve gives a badge.

## 8. Level Tool Pipeline (offline)
```
for each level L in 1..300:
  params = tier(L) + slotModifier(L % 10)
  candidates = generate 200 seeded levels with params
  score each with solver (optimalMoves, deadEnds, trapMoves, branching)
  drop: unsolvable, already-solved, too easy/hard vs target
  for hard/boss: also score with +1 empty bottle (rule 5.2)
  pick candidate closest to target score
  save to assets/levels/pack_001.json
report: curve chart + any slot that missed its target
```
Then hand-play levels 1-30 and every boss before shipping.

## 9. Summary
- Difficulty rises through **more colors, fewer empty bottles, hidden/locked mechanics**, measured by a **solver score**.
- It rises in a **sawtooth**: hard at slot 5, boss at slot 10, breathers after, base +6% per block.
- **Ads make it easier by about one level type** (extra bottle = biggest help), with limits per level so the puzzle stays a puzzle.
- **Every level is free to solve**; helpers save time, stars reward skill.
- Niche: **calm, fair, real-puzzle potion game** with no ad spam and color-blind support.
