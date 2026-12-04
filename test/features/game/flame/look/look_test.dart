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

    test('every jar has a JSON file equal to its spec', () {
      for (final jar in JarSpec.all.values) {
        final name = jar.id.substring('jar.'.length);
        final json = jsonDecode(
          File('assets/jars/$name.json').readAsStringSync(),
        ) as Map<String, Object?>;
        expect(JarSpec.fromJson(json), jar, reason: jar.id);
      }
    });

    test('every jar keeps the flask footprint and four layers (D11)', () {
      const f = JarSpec.flask;
      for (final jar in JarSpec.all.values) {
        expect(jar.designSize, f.designSize, reason: jar.id);
        expect(jar.neckTop, f.neckTop, reason: jar.id);
        expect(jar.bottom, f.bottom, reason: jar.id);
        expect(jar.liquidBottom, f.liquidBottom, reason: jar.id);
        expect(jar.layerHeight * JarSpec.layerCount, greaterThan(300));
        // The column fits inside the glass at its top.
        expect(jar.liquidTop, greaterThan(jar.shoulderStart), reason: jar.id);
      }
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

    test('new items resolve to their styles', () {
      final look = resolver.resolve(const {
        'jar': 'jar.apothecary',
        'liquid': 'liquid.velvet',
        'cork': 'cork.wax',
        'pour': 'pour.silk',
        'shelf': 'shelf.stone',
        'background': 'bg.library',
      });
      expect(look.jar, JarSpec.apothecary);
      expect(look.liquid, isA<VelvetLiquid>());
      expect(look.cork, isA<WaxSeal>());
      expect(look.pour, PourStyle.silk);
      expect(look.imageKeys, [
        'backgrounds/bg_library.png',
        'bottles/apothecary_back.png',
        'bottles/apothecary_front.png',
        'bottles/pedestal_stone.png',
      ]);
      for (final key in look.imageKeys) {
        expect(File('assets/images/$key').existsSync(), isTrue, reason: key);
      }
    });

    test('content-fill items resolve to their styles', () {
      final look = resolver.resolve(const {
        'jar': 'jar.round',
        'liquid': 'liquid.luminous',
        'cork': 'cork.glass',
        'pour': 'pour.sparkle',
        'shelf': 'shelf.jade',
        'background': 'bg.cave',
      });
      expect(look.jar, JarSpec.round);
      expect(look.liquid, isA<LuminousLiquid>());
      expect(look.cork, isA<GlassStopper>());
      expect(look.pour.sparkles, isTrue);
      final more = resolver.resolve(const {
        'jar': 'jar.tube',
        'cork': 'cork.gold',
        'shelf': 'shelf.wood',
      });
      expect(more.jar, JarSpec.tube);
      expect(more.cork, isA<GoldCap>());
      final fizz = resolver.resolve(const {
        'jar': 'jar.fizz',
        'cork': 'cork.crown',
      });
      expect(fizz.jar, JarSpec.fizz);
      expect(fizz.jar.ribs, greaterThan(0));
      expect(fizz.cork, isA<CrownCap>());
      expect(
        resolver.resolve(const {'cork': 'cork.crown_red'}).cork.id,
        'cork.crown_red',
      );
      for (final key in fizz.imageKeys) {
        expect(File('assets/images/$key').existsSync(), isTrue, reason: key);
      }
      for (final key in [...look.imageKeys, ...more.imageKeys]) {
        expect(File('assets/images/$key').existsSync(), isTrue, reason: key);
      }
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
