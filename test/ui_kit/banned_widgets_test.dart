import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'banned_widgets_scanner.dart';

/// G0: report only. Switch to true in G2 once screens use the UI kit
/// (store-and-economy.md §14.5); from then on a stock widget fails the build.
const failOnBannedWidgets = false;

void main() {
  group('scanner', () {
    test('finds banned names with their line numbers', () {
      const src = '''
Widget build() {
  return Scaffold(
    appBar: AppBar(title: x),
    body: ElevatedButton(onPressed: f, child: y),
  );
}
''';
      final hits = scanSource(src, path: 'a.dart');
      expect(hits.map((h) => '${h.line}:${h.name}'), [
        '3:AppBar',
        '4:ElevatedButton',
      ]);
      expect(hits.first.toString(), 'a.dart:3  AppBar');
    });

    test('ignores line, doc and nested block comments', () {
      const src = '''
// AppBar here
/// Replaces [SnackBar].
/* InkWell /* Card( */ ListTile */
final a = 1; // TextButton
''';
      expect(scanSource(src), isEmpty);
    });

    test('ignores string contents but keeps interpolated code', () {
      const src = r'''
final a = 'AppBar';
final b = "Card(";
final c = r'InkWell\';
final d = """
ListTile
""";
final e = '${TabBar()}';
''';
      final hits = scanSource(src);
      expect(hits.map((h) => '${h.line}:${h.name}'), ['7:TabBar']);
    });

    test('uses word boundaries', () {
      const src = '''
final a = MyAppBarWidget();
final b = AppBarTheme();
final c = CardData();
final d = SwitchTheme();
final e = isSwitch(x);
final f = _InkWellish();
''';
      expect(scanSource(src), isEmpty);
    });

    test('combined tiles are reported once under their own name', () {
      final hits = scanSource('SwitchListTile(value: v)');
      expect(hits.map((h) => h.name), ['SwitchListTile']);
    });

    test('control widgets match only as calls', () {
      const src = '''
Switch(value: v, onChanged: f);
Switch.adaptive(value: v, onChanged: f);
Radio<int>(value: 1);
Card (child: x);
class Switch2 {}
final Card? card = null;
''';
      final hits = scanSource(src);
      expect(hits.map((h) => '${h.line}:${h.name}'), [
        '1:Switch(',
        '2:Switch(',
        '3:Radio(',
        '4:Card(',
      ]);
    });
  });

  test('lib/ has no stock app widgets outside lib/ui_kit (§14.2)', () {
    final hits = scanDirectory(Directory('lib'), excluded: ['lib/ui_kit/']);
    if (hits.isNotEmpty) {
      final byFile = <String, int>{};
      for (final h in hits) {
        byFile[h.path] = (byFile[h.path] ?? 0) + 1;
      }
      // Printed even in warn-only mode so the G2 restyle has a worklist.
      // ignore: avoid_print
      print(
        'Banned widgets (${hits.length}):\n'
        '${byFile.entries.map((e) => '  ${e.key}: ${e.value}').join('\n')}\n'
        '${hits.map((h) => '  $h').join('\n')}',
      );
    }
    if (failOnBannedWidgets) expect(hits, isEmpty);
  });
}
