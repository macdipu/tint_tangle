import 'dart:io';

/// Stock Material names that make a screen look like an app (§14.2 rule 1).
/// Each maps to a pattern; widgets that are also common words elsewhere are
/// only matched when called, so a type named e.g. `CardData` never matches.
final Map<String, RegExp> bannedWidgetPatterns = {
  for (final name in _bannedNames) name: RegExp('\\b$name\\b'),
  for (final name in _bannedCalls) '$name(': _call(name),
};

const _bannedNames = [
  'AppBar',
  'SnackBar',
  'ScaffoldMessenger',
  'AlertDialog',
  'SimpleDialog',
  'showModalBottomSheet',
  'ListTile',
  // ListTile + control combos: `\bListTile\b` cannot see inside them.
  'SwitchListTile',
  'CheckboxListTile',
  'RadioListTile',
  'ElevatedButton',
  'TextButton',
  'OutlinedButton',
  'TabBar',
  'CircularProgressIndicator',
  'LinearProgressIndicator',
  'InkWell',
  'MaterialPageRoute',
];

const _bannedCalls = ['Switch', 'Checkbox', 'Radio', 'Card'];

// Matches `Name(`, `Name.adaptive(` and `Name<int>(`.
RegExp _call(String name) =>
    RegExp('\\b$name\\s*(?:\\.\\s*\\w+\\s*)?(?:<[^>()]*>\\s*)?\\(');

/// One banned name found in source.
class BannedHit {
  const BannedHit({required this.path, required this.line, required this.name});

  final String path;

  /// 1-based.
  final int line;
  final String name;

  @override
  String toString() => '$path:$line  $name';
}

/// Finds banned names in Dart [source], ignoring comments and string
/// contents so docs and UI text never count as uses.
List<BannedHit> scanSource(String source, {String path = '<source>'}) {
  final lines = stripCommentsAndStrings(source).split('\n');
  final hits = <BannedHit>[];
  for (var i = 0; i < lines.length; i++) {
    for (final entry in bannedWidgetPatterns.entries) {
      if (entry.value.hasMatch(lines[i])) {
        hits.add(BannedHit(path: path, line: i + 1, name: entry.key));
      }
    }
  }
  return hits;
}

/// Scans every .dart file under [root], skipping [excluded] folders (the UI
/// kit itself is allowed to wrap stock widgets).
List<BannedHit> scanDirectory(
  Directory root, {
  List<String> excluded = const [],
}) {
  final normalizedExcluded = [for (final e in excluded) _normalize(e)];
  final files =
      root
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) {
            final p = _normalize(f.path);
            return !normalizedExcluded.any(p.startsWith);
          })
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final f in files)
      ...scanSource(f.readAsStringSync(), path: _normalize(f.path)),
  ];
}

String _normalize(String path) => path.replaceAll(r'\', '/');

/// Replaces comments and string literal contents with spaces, keeping
/// newlines so line numbers stay right. Handles nested block comments, raw
/// strings, triple quotes and `${...}` interpolation (whose code is kept).
String stripCommentsAndStrings(String src) {
  final out = StringBuffer();
  var i = 0;
  // Each open string remembers its quote and the brace depth of its
  // interpolation, so `'${a('b')}'` is handled.
  final stack = <_StringFrame>[];
  var braceDepth = 0;

  void blank(int from, int to) {
    for (var k = from; k < to; k++) {
      out.write(src[k] == '\n' ? '\n' : ' ');
    }
  }

  while (i < src.length) {
    final inString = stack.isNotEmpty && stack.last.interpDepth < 0;
    if (inString) {
      final frame = stack.last;
      if (src.startsWith(frame.quote, i)) {
        blank(i, i + frame.quote.length);
        i += frame.quote.length;
        stack.removeLast();
      } else if (!frame.raw && src[i] == r'\' && i + 1 < src.length) {
        blank(i, i + 2);
        i += 2;
      } else if (!frame.raw && src.startsWith(r'${', i)) {
        out.write(r'${');
        i += 2;
        frame.interpDepth = braceDepth;
        braceDepth++;
      } else {
        blank(i, i + 1);
        i++;
      }
      continue;
    }
    if (src.startsWith('//', i)) {
      final end = src.indexOf('\n', i);
      final stop = end < 0 ? src.length : end;
      blank(i, stop);
      i = stop;
    } else if (src.startsWith('/*', i)) {
      var depth = 0;
      final start = i;
      while (i < src.length) {
        if (src.startsWith('/*', i)) {
          depth++;
          i += 2;
        } else if (src.startsWith('*/', i)) {
          depth--;
          i += 2;
          if (depth == 0) break;
        } else {
          i++;
        }
      }
      blank(start, i);
    } else if (_quoteAt(src, i) case final q?) {
      blank(i, i + q.length);
      final raw = q.raw;
      i += q.length;
      stack.add(_StringFrame(q.quote, raw: raw));
    } else {
      final c = src[i];
      if (c == '{') {
        braceDepth++;
      } else if (c == '}') {
        braceDepth--;
        if (stack.isNotEmpty && stack.last.interpDepth == braceDepth) {
          stack.last.interpDepth = -1;
        }
      }
      out.write(c);
      i++;
    }
  }
  return out.toString();
}

({String quote, bool raw, int length})? _quoteAt(String src, int i) {
  var raw = false;
  var j = i;
  if (src[j] == 'r' && j + 1 < src.length && "'\"".contains(src[j + 1])) {
    // Only a raw prefix when `r` is not the end of an identifier.
    if (i == 0 || !RegExp(r'[\w$]').hasMatch(src[i - 1])) {
      raw = true;
      j++;
    }
  }
  if (j >= src.length || !"'\"".contains(src[j])) return null;
  final triple = src.startsWith(src[j] * 3, j);
  final quote = triple ? src[j] * 3 : src[j];
  return (quote: quote, raw: raw, length: j - i + quote.length);
}

class _StringFrame {
  _StringFrame(this.quote, {required this.raw});

  final String quote;
  final bool raw;

  /// Brace depth where a `${` opened, or -1 while reading string text.
  int interpDepth = -1;
}
