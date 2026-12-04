# ADR-0003: Data-driven store, coin ledger, versioned saves, PGS cloud save, game UI kit

- Status: Accepted
- Date: 2026-12-04

## Context
M12 adds a Store with many cosmetics, more coin sources and sinks, and cloud save; M9 adds several new screens. Hardcoded items, int prices, per-item prefs keys or Material screens would each force a rewrite when the catalog grows, when Remote Config/IAP arrives, or when the screens are restyled. Full design: `docs/design/store-and-economy.md`.

## Decision
1. **Catalog**: one `assets/catalog/catalog.json` with stable string ids (never renamed or reused; `retired` instead of delete), a fixed slot list (`jar`, `background`, `shelf`, `liquid`, `cork`, `pour`, reserved `sound`, `menuTheme`), price objects `{currency, amount}`, and unlock rules as data. No store item in Dart enums or widgets.
2. **Ledger**: every coin change goes through one Ledger with a reason code. Purchases are atomic (debit + grant + equip in one persisted write, busy guard).
3. **EconomyConfig**: all rewards, prices, caps and timers in JSON config; a simulation test guards the balance.
4. **Ad-free passes** are timed entitlements (max 24 h ahead, no stacking, clock-clamped). No permanent ad removal for coins.
5. **Versioned, mergeable persistence**: economy, progress, daily and settings are each one JSON blob with `schemaVersion`, `seq`, pure migrations and a pure `merge(local, cloud)`. `_prev` copy as corruption fallback.
6. **Cloud save = Play Games Services Saved Games only**, one `PlayerSnapshot` format. Android Auto Backup and device transfer disabled (`allowBackup="false"` + `dataExtractionRules`). Coins merge by higher `seq`, never `max`; different accounts are never merged.
7. **Rendering through a resolved `Look`**; jar shapes are `JarSpec` data, not new components. Cosmetics never change gameplay or palette. The flask refactor must keep goldens pixel-identical before any new shape.
8. **Store content rules** (design §11) and the review checklist (§12) gate every new item.
9. **Game UI kit** (`lib/ui_kit/`) built before M9; stock Material widgets are banned in screens and checked by a test.

## Consequences
- New items are JSON rows plus generated art; Remote Config and future IAP are additive.
- More up-front work (P0 foundations, P0b cloud save, M9a kit) before visible features.
- Players not signed in to Play Games lose progress on uninstall (accepted, mitigated by a "not backed up" row and a one-time, reward-free sign-in prompt).
- Owner must set up Play Games Services and register SHA-1s for debug, upload and Play App Signing keys.
