import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';

/// Owned cosmetics and the one currently equipped.
class CosmeticsSave extends Equatable {
  const CosmeticsSave({
    this.ownedBackgrounds = const {Cosmetics.defaultBackgroundId},
    this.background = Cosmetics.defaultBackgroundId,
  });

  final Set<String> ownedBackgrounds;
  final String background;

  @override
  List<Object?> get props => [ownedBackgrounds, background];
}

abstract interface class CosmeticsRepository {
  Future<CosmeticsSave> load();
  Future<void> save(CosmeticsSave save);
}

class PrefsCosmeticsRepository implements CosmeticsRepository {
  PrefsCosmeticsRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<CosmeticsSave> load() async {
    final owned = _prefs.getStringList('owned_backgrounds');
    return CosmeticsSave(
      ownedBackgrounds: {Cosmetics.defaultBackgroundId, ...?owned},
      background:
          _prefs.getString('background') ?? Cosmetics.defaultBackgroundId,
    );
  }

  @override
  Future<void> save(CosmeticsSave save) async {
    await _prefs.setStringList(
      'owned_backgrounds',
      save.ownedBackgrounds.toList(),
    );
    await _prefs.setString('background', save.background);
  }
}

/// In-memory repository for tests.
class FakeCosmeticsRepository implements CosmeticsRepository {
  CosmeticsSave saved = const CosmeticsSave();

  @override
  Future<CosmeticsSave> load() async => saved;

  @override
  Future<void> save(CosmeticsSave save) async => saved = save;
}
