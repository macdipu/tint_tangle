import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/updates/update_host.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

void main() {
  Future<void> pump(WidgetTester tester, FakeUpdateService service) async {
    await tester.pumpWidget(
      RepositoryProvider<UpdateService>.value(
        value: service,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GameFeedbackScope(
            feedback: GameFeedback(
              audio: NoopAudioService(),
              haptics: FakeHapticsService(),
              soundOn: () => false,
              vibrationOn: () => false,
            ),
            child: const GameToastHost(
              child: UpdateHost(
                firstCheckDelay: Duration(seconds: 1),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> finishToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }

  testWidgets('checks after the delay, not at once', (tester) async {
    final service = FakeUpdateService();
    await pump(tester, service);
    expect(service.checks, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(service.checks, 1);
  });

  testWidgets('a normal update downloads, then offers a restart', (
    tester,
  ) async {
    final service = FakeUpdateService(
      next: const UpdateCheck(available: true, flexibleAllowed: true),
    );
    await pump(tester, service);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(service.flexibleStarts, 1);
    expect(find.text('A new version is ready.'), findsOneWidget);
    // Let the toast slide in before tapping its button.
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('Restart'));
    await tester.pump();
    expect(service.installs, 1);
    expect(service.immediates, 0);
    await finishToast(tester);
  });

  testWidgets('only a critical update runs the full-screen flow', (
    tester,
  ) async {
    final service = FakeUpdateService(
      next: const UpdateCheck(
        available: true,
        priority: 5,
        flexibleAllowed: true,
        immediateAllowed: true,
      ),
    );
    await pump(tester, service);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(service.immediates, 1);
    expect(service.flexibleStarts, 0);
  });

  testWidgets('no update: no toast', (tester) async {
    final service = FakeUpdateService();
    await pump(tester, service);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('A new version is ready.'), findsNothing);
  });
}
