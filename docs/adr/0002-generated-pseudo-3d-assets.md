# ADR-0002: Code-generated pseudo-3D assets

- Status: Accepted
- Date: 2026-12-03

## Context
The game must look 3D (glossy glass, glowing liquid, like the reference art) and **every asset must be produced by agents, not humans**. No external image or audio generation service is assumed.

## Decision
- Visuals are **pseudo-3D 2D**: lighting gradients, specular highlights, shadows, and GLSL fragment shaders. No real 3D models or 3D engine.
- Static art is drawn by Dart painter code in `tool/asset_gen` and exported to PNG through `dart:ui` inside `flutter test`.
- Dynamic art (liquid levels, wobble, glow) is rendered at runtime with cached paints and `shaders/*.frag`.
- Sounds and music are synthesized by pure Dart in `tool/sfx_gen` (WAV).
- The only external asset is one SIL OFL font, with its license bundled.

## Consequences
- Fully reproducible, version-controlled assets; agents can restyle by editing code.
- Art quality depends on painter/shader craft; golden tests guard against regressions.
- A later switch to AI-generated bitmaps would only replace files in `assets/`, not game code.
