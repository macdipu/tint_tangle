import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/widgets/image_button.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';

/// Home: continue at the next level or open the level grid.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/backgrounds/bg_lab.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SizedBox.expand(
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Tint Tangle',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                  ),
                ),
                const SizedBox(height: 48),
                BlocBuilder<ProgressCubit, ProgressState>(
                  builder: (context, p) => CandyButton(
                    label: p.nextLevel == 1 ? 'Play' : 'Level ${p.nextLevel}',
                    width: 240,
                    onPressed: () => context.go('/play/${p.nextLevel}'),
                  ),
                ),
                const SizedBox(height: 16),
                CandyButton(
                  label: 'Levels',
                  base: 'button_purple',
                  width: 240,
                  onPressed: () => context.go('/levels'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
