import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';

const _v2 = BlobSpec(key: 'thing', version: 2, migrations: {1: _oneToTwo});

Map<String, Object?> _oneToTwo(Map<String, Object?> b) => {
  ...b,
  'total': (b['count']! as int) * 10,
};

Future<(BlobStore, SharedPreferences, List<(String, BlobRecovery)>)> _store([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final recoveries = <(String, BlobRecovery)>[];
  final store = BlobStore(
    prefs,
    random: Random(1),
    onRecovery: (k, how) => recoveries.add((k, how)),
  );
  return (store, prefs, recoveries);
}

void main() {
  test('nothing saved and nothing to import reads as null', () async {
    final (store, _, _) = await _store();
    expect(store.read(_v2), isNull);
  });

  test('writes stamp version, a growing seq and the device id', () async {
    final (store, prefs, _) = await _store();
    await store.write(_v2, {'count': 1, 'total': 10});
    await store.write(_v2, {'count': 2, 'total': 20});
    final blob = store.read(_v2)!;
    expect(blob['count'], 2);
    expect(blob['schemaVersion'], 2);
    expect(blob['seq'], 2);
    expect(blob['deviceId'], store.deviceId);
    expect(prefs.getString(BlobStore.deviceIdKey), store.deviceId);
    expect((jsonDecode(prefs.getString('thing_prev')!) as Map)['count'], 1);
  });

  test('the device id is made once and kept', () async {
    final (store, prefs, _) = await _store();
    final id = store.deviceId;
    expect(id, hasLength(32));
    expect(BlobStore(prefs).deviceId, id);
  });

  test('old blobs are migrated step by step', () async {
    final (store, _, _) = await _store({
      'thing': jsonEncode({'schemaVersion': 1, 'seq': 4, 'count': 3}),
    });
    final blob = store.read(_v2)!;
    expect(blob['total'], 30);
    expect(blob['schemaVersion'], 2);
    await store.write(_v2, blob);
    expect(store.read(_v2)!['seq'], 5);
  });

  test('a corrupt main copy falls back to the previous one', () async {
    final (store, _, recoveries) = await _store({
      'thing': '{not json',
      'thing_prev': jsonEncode({'schemaVersion': 2, 'seq': 7, 'count': 9}),
    });
    expect(store.read(_v2)!['count'], 9);
    expect(recoveries, [('thing', BlobRecovery.usedPrevious)]);
    await store.write(_v2, {'count': 10});
    expect(store.read(_v2)!['seq'], 8);
  });

  test('both copies broken is reported, never imported over', () async {
    var imported = false;
    final spec = BlobSpec(
      key: 'thing',
      version: 2,
      importLegacy: (_) {
        imported = true;
        return {'count': 1};
      },
    );
    final (store, _, recoveries) = await _store({'thing': '[]'});
    expect(store.read(spec), isNull);
    expect(imported, isFalse);
    expect(recoveries, [('thing', BlobRecovery.unreadable)]);
  });

  test('a blob from a newer build is not trusted', () async {
    final (store, _, _) = await _store({
      'thing': jsonEncode({'schemaVersion': 3, 'count': 1}),
    });
    expect(store.read(_v2), isNull);
  });

  test('legacy keys are imported when no blob exists yet', () async {
    final spec = BlobSpec(
      key: 'thing',
      version: 2,
      importLegacy: (p) {
        final old = p.getInt('old_count');
        return old == null ? null : {'count': old, 'total': old * 10};
      },
    );
    final (store, _, _) = await _store({'old_count': 4});
    expect(store.read(spec), {'count': 4, 'total': 40});
  });
}
