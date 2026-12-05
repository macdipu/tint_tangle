import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/updates/update_host.dart';
import 'package:tint_tangle/features/updates/update_status.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

void main() {
  late UpdateStatus status;

  Future<void> pump(
    WidgetTester tester,
    FakeUpdateService service, {
    bool withNavigator = false,
  }) async {
    status = UpdateStatus(service);
    addTearDown(status.dispose);
    final navKey = GlobalKey<NavigatorState>();
    const body = SizedBox.expand();
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<UpdateService>.value(value: service),
          RepositoryProvider<UpdateStatus>.value(value: status),
        ],
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GameFeedbackScope(
            feedback: GameFeedback(
              audio: NoopAudioService(),
              haptics: FakeHapticsService(),
              soundOn: () => false,
              vibrationOn: () => false,
            ),
            child: GameToastHost(
              child: UpdateHost(
                firstCheckDelay: const Duration(seconds: 1),
                navigatorContext: withNavigator
                    ? () => navKey.currentContext
                    : null,
                child: withNavigator
                    ? Navigator(
                        key: navKey,
                        onGenerateRoute: (_) => PageRouteBuilder<void>(
                          pageBuilder: (_, _, _) => body,
                        ),
                      )
                    : body,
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

  testWidgets('a normal update asks first; Update downloads, then restart', (
    tester,
  ) async {
    final service = FakeUpdateService(
      next: const UpdateCheck(available: true, flexibleAllowed: true),
    );
    await pump(tester, service, withNavigator: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('New version'), findsOneWidget);
    expect(service.flexibleStarts, 0);
    expect(status.available, isTrue);
    await tester.tap(find.text('Update'));
    await tester.pump();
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

  testWidgets('Later keeps playing; the update stays available', (
    tester,
  ) async {
    final service = FakeUpdateService(
      next: const UpdateCheck(available: true, flexibleAllowed: true),
    );
    await pump(tester, service, withNavigator: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(service.flexibleStarts, 0);
    expect(status.available, isTrue);
    expect(find.text('New version'), findsNothing);
  });

  testWidgets('with no navigator the question is a toast', (tester) async {
    final service = FakeUpdateService(
      next: const UpdateCheck(available: true, flexibleAllowed: true),
    );
    await pump(tester, service);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('A new version is on Google Play.'), findsOneWidget);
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
