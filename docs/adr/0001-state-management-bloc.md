# ADR-0001: Bloc + flame_bloc for state management

- Status: Accepted
- Date: 2026-12-03

## Context
Tint Tangle mixes a Flame game canvas with many Flutter screens (shop, familiar, daily, settings) that share state: coins, progress, settings, ad timers. We need one state approach for both worlds, testable and agent-friendly.

## Options
1. **flutter_bloc + flame_bloc**: official Flame bridge, event-driven, strong testing (`bloc_test`).
2. Riverpod: flexible DI and state, but no official Flame bridge; components would need custom wiring.
3. ValueNotifier/Provider only: simple, but weak structure as features grow.

## Decision
Use **flutter_bloc** for app/feature state and **flame_bloc** to let Flame components listen to the same blocs. Game rules stay in the pure-Dart `tint_engine` package; blocs orchestrate, components render.

## Consequences
- More boilerplate (events/states) than Riverpod; accepted for clarity and testability.
- Every rule change is covered by engine tests; every flow by bloc tests.
- Agents follow one pattern everywhere, reducing inconsistent code.
