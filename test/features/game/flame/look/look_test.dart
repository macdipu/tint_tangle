import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';

void main() {
  group('JarSpec', () {
    test('flask.json describes the built-in flask', () {
      final json = jsonDecode(
        File('assets/jars/flask.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(JarSpec.fromJson(json), JarSpec.flask);
    });

    test('missing fields fall back to the flask', () {
      final jar = JarSpec.fromJson(const {
        'id': 'jar.test',
        'back': 'b.png',
        'front': 'f.png',
        'neckTop': 50,
      });
      expect(jar.neckTop, 50);
      expect(jar.liquidTop, JarSpec.flask.liquidTop);
      expect(jar.corkRect, JarSpec.flask.corkRect);
    });

    test('flask glass matches the art geometry', () {
      final a = JarSpec.flask.glass.getBounds();
      final b = BottleGeometry.glassPath().getBounds();
      expect(a, b);
      for (final p in const [Offset(128, 400), Offset(128, 60)]) {
        expect(JarSpec.flask.glass.contains(p), isTrue);
      }
      expect(JarSpec.flask.glass.contains(const Offset(10, 400)), isFalse);
    });

    test('every jar holds four layers', () {
      expect(JarSpec.layerCount, 4);
      expect(JarSpec.flask.layerHeight, BottleGeometry.layerHeight);
    });
  });

  group('LookResolver', () {
    const resolver = LookResolver();

    test('nothing equipped gives the standard look', () {
      expect(resolver.resolve(const {}), Look.standard);
      expect(Look.standard.backgroundKey, 'backgrounds/bg_lab.png');
    });

    test('backgrounds map to their generated art', () {
      final look = resolver.resolve(const {'background': 'bg.ocean'});
      expect(look.backgroundKey, 'backgrounds/bg_ocean.png');
      expect(look.imageKeys, contains('backgrounds/bg_ocean.png'));
    });

    test('unknown ids fall back per slot', () {
      final look = resolver.resolve(const {
        'jar': 'jar.retired',
        'cork': 'cork.future',
        'pour': 'pour.nope',
        'shelf': 'shelf.nope',
        'liquid': 'liquid.nope',
        'background': 'weird',
      });
      expect(look, Look.standard);
    });

    test('image keys cover the jar, shelf and background', () {
      expect(Look.standard.imageKeys, [
        'backgrounds/bg_lab.png',
        'bottles/bottle_back.png',
        'bottles/bottle_front.png',
        'bottles/pedestal.png',
      ]);
    });
  });
}
