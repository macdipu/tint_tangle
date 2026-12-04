import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

Widget _app(Widget child) => BlocProvider(
  create: (_) => SettingsCubit(FakeSettingsRepository()),
  child: MaterialApp(home: child),
);

void main() {
  testWidgets('shows title, child and a working back button', (tester) async {
    var backs = 0;
    await tester.pumpWidget(
      _app(
        GameScreen(
          title: 'Settings',
          onBack: () => backs++,
          trailing: const [Text('42')],
          child: const Text('body'),
        ),
      ),
    );
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('body'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    await tester.tap(find.byType(GameBackButton));
    await tester.pumpAndSettle();
    expect(backs, 1);
  });

  testWidgets('no back button without onBack', (tester) async {
    await tester.pumpWidget(
      _app(const GameScreen(title: 'Store', child: SizedBox())),
    );
    expect(find.byType(GameBackButton), findsNothing);
  });
}
