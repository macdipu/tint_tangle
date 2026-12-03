import 'package:tint_engine/tint_engine.dart';

/// A playable level: the starting layout and the solver's move count ("par").
class LevelData {
  const LevelData({
    required this.number,
    required this.board,
    required this.par,
  });

  final int number;
  final LevelState board;

  /// Solution length found by the solver, used for star ratings.
  final int par;
}

/// Source of levels. M4 adds a pack-backed implementation for levels 1-300.
abstract interface class LevelRepository {
  Future<LevelData> load(int level);
}

/// Generates levels on the fly from the level number.
///
/// Prototype only: levels with a single empty bottle are too slow to generate
/// at runtime (see SRS 5.4), so this raises them to two empty bottles until
/// the offline level packs exist.
class RuntimeLevelRepository implements LevelRepository {
  const RuntimeLevelRepository({this.generator = const LevelGenerator()});

  final LevelGenerator generator;

  @override
  Future<LevelData> load(int level) async {
    final params = LevelCurve.paramsFor(level);
    final runtimeParams = params.emptyBottles >= 2
        ? params
        : LevelParams(colors: params.colors, capacity: params.capacity);
    final generated = generator.generate(runtimeParams, level);
    return LevelData(
      number: level,
      board: generated.state,
      par: generated.solutionLength,
    );
  }
}
