import 'dart:convert';
import 'dart:io';

import 'package:tint_tangle/features/store/catalog/catalog.dart';

/// The shipped catalog, read from disk (tests run from the project root).
Catalog testCatalog() => Catalog.fromJson(
  jsonDecode(File(Catalog.asset).readAsStringSync()) as Map<String, Object?>,
);
