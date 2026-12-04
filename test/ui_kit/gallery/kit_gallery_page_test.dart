import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/ui_kit/gallery/kit_gallery_page.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_host.dart';

void main() {
  testWidgets('kit gallery builds every section', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => SettingsCubit(FakeSettingsRepository()),
        child: MaterialApp(
          home: const KitGalleryPage(),
          builder: (context, child) => GameToastHost(child: child!),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('UI kit'), findsOneWidget);
    for (final section in [
      'Counters',
      'Buttons',
      'Tags',
      'Controls',
      'Loader',
    ]) {
      await tester.scrollUntilVisible(
        find.text(section),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(section), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
