import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/features/engagement/engagement_save.dart';

/// Saved daily missions, win streak and chests.
abstract interface class EngagementRepository {
  Future<EngagementSave> load();
  Future<void> save(EngagementSave save);
}

class PrefsEngagementRepository implements EngagementRepository {
  PrefsEngagementRepository(this._store);

  final BlobStore _store;

  @override
  Future<EngagementSave> load() async {
    final blob = _store.read(EngagementSave.spec);
    return blob == null
        ? const EngagementSave()
        : EngagementSave.fromJson(blob);
  }

  @override
  Future<void> save(EngagementSave save) =>
      _store.write(EngagementSave.spec, save.toJson());
}

/// In-memory repository for tests.
class FakeEngagementRepository implements EngagementRepository {
  FakeEngagementRepository([this.saved = const EngagementSave()]);

  EngagementSave saved;

  @override
  Future<EngagementSave> load() async => saved;

  @override
  Future<void> save(EngagementSave save) async => saved = save;
}
