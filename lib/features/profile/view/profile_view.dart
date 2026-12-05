import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/features/profile/profile_stats.dart';
import 'package:tint_tangle/features/profile/widgets/chapter_mastery_row.dart';
import 'package:tint_tangle/features/profile/widgets/stat_grid.dart';
import 'package:tint_tangle/features/profile/widgets/stat_tile.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// The Profile panels for [stats]. Read-only: no rewards here, the
/// achievements that pay live on the Missions page.
class ProfileView extends StatelessWidget {
  const ProfileView({required this.stats, super.key});

  final ProfileStats stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                GamePanel(
                  title: 'Progress',
                  child: StatGrid(
                    tiles: [
                      StatTile(label: 'Levels cleared', value: '${s.cleared}'),
                      StatTile(label: 'Stars', value: '${s.stars}'),
                      StatTile(
                        label: '3-star clears',
                        value: '${s.threeStarClears}',
                      ),
                      StatTile(label: 'Days played', value: '${s.daysPlayed}'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GamePanel(
                  title: 'Streaks',
                  child: StatGrid(
                    tiles: [
                      StatTile(label: 'Win streak', value: '${s.winStreak}'),
                      StatTile(label: 'Best streak', value: '${s.bestStreak}'),
                      StatTile(
                        label: 'Daily streak',
                        value: '${s.dailyStreak}',
                      ),
                      StatTile(
                        label: 'Daily gifts',
                        value: '${s.giftsCollected}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GamePanel(
                  title: 'Lab',
                  child: StatGrid(
                    tiles: [
                      StatTile(
                        label: 'Orders served',
                        value: '${s.ordersServed}',
                      ),
                      StatTile(label: 'Missions', value: '${s.missionsDone}'),
                      StatTile(label: 'Zen solved', value: '${s.zenSolved}'),
                      StatTile(
                        label: 'Achievements',
                        value: '${s.achievements}/${Achievement.values.length}',
                      ),
                      StatTile(
                        label: 'Coins earned',
                        value: '${s.coinsEarned}',
                      ),
                      StatTile(
                        label: 'Chapters mastered',
                        value: '${s.chaptersMastered}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GamePanel(
                  title: 'Mastery',
                  // Full width like the stat panels, even with one short line.
                  child: SizedBox(
                    width: double.infinity,
                    child: s.chapters.isEmpty
                        ? const Text(
                            'Clear a level to start your first chapter.',
                            style: GameTextStyles.body,
                            textAlign: TextAlign.center,
                          )
                        : Column(
                            children: [
                              for (final c in s.chapters)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  child: ChapterMasteryRow(chapter: c),
                                ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
