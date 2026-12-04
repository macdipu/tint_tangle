import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/controls/tab_sign_geometry.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Tab strip that replaces `TabBar`: wooden signs hanging from a brass rail
/// (Store shelves, Level select chapters). The selected sign lifts and
/// glows; the others are dimmed. Scrolls sideways when the signs do not fit
/// and keeps the selected one in view.
///
/// Controlled and needs no `TabController`: show [selectedIndex], hear taps
/// through [onSelected], and swap the page below in the parent.
class GameTabs extends StatefulWidget {
  const GameTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Total height: rail, ropes, sign and room for the lift and shadow.
  static const double height = _railTop + TabSignGeometry.height + 8;

  static const double _railTop = 6;

  @override
  State<GameTabs> createState() => _GameTabsState();
}

class _GameTabsState extends State<GameTabs> {
  final ScrollController _scroll = ScrollController();
  List<GlobalKey> _keys = const [];

  @override
  void initState() {
    super.initState();
    _syncKeys();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _reveal(animate: false),
    );
  }

  @override
  void didUpdateWidget(GameTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _reveal(animate: true),
      );
    }
  }

  void _syncKeys() {
    if (_keys.length == widget.labels.length) return;
    _keys = List.generate(widget.labels.length, (_) => GlobalKey());
  }

  void _reveal({required bool animate}) {
    if (!mounted) return;
    final i = widget.selectedIndex;
    if (i < 0 || i >= _keys.length) return;
    final target = _keys[i].currentContext?.findRenderObject();
    if (target == null || !_scroll.hasClients) return;
    // Scroll only this strip. Scrollable.ensureVisible would also scroll
    // every scrollable above it and jump a scrolling page (Store) to the tabs.
    final viewport = RenderAbstractViewport.maybeOf(target);
    if (viewport == null) return;
    final position = _scroll.position;
    final offset = viewport
        .getOffsetToReveal(target, 0.5)
        .offset
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (!animate) {
      _scroll.jumpTo(offset);
      return;
    }
    _scroll.animateTo(
      offset,
      duration: GameMotion.duration(context, const Duration(milliseconds: 300)),
      curve: Curves.easeOutCubic,
    );
  }

  void _tap(int i) {
    GameFeedbackScope.of(context).tap();
    if (i != widget.selectedIndex) widget.onSelected(i);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: GameTabs.height,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    10,
                    GameTabs._railTop,
                    10,
                    0,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < widget.labels.length; i++)
                        Padding(
                          key: _keys[i],
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: _TabSign(
                            label: widget.labels[i],
                            selected: i == widget.selectedIndex,
                            index: i,
                            count: widget.labels.length,
                            onTap: () => _tap(i),
                          ),
                        ),
                    ],
                  ),
                ),
                // Drawn over the signs so ropes of a lifted sign tuck
                // behind the rail instead of poking out above it.
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 12,
                  child: CustomPaint(painter: _RailPainter()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabSign extends StatelessWidget {
  const _TabSign({
    required this.label,
    required this.selected,
    required this.index,
    required this.count,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final int index;
  final int count;
  final VoidCallback onTap;

  static const _plankTop = 18.0;
  static const _plankBottomGap = 8.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      hint: 'Tab ${index + 1} of $count',
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1 : 0),
          duration: GameMotion.duration(
            context,
            const Duration(milliseconds: 200),
          ),
          curve: Curves.easeOutBack,
          builder: (context, lift, child) {
            final l = lift.clamp(0.0, 1.0);
            return Transform.translate(
              offset: Offset(0, -4 * lift),
              child: Transform.scale(
                scale: 1 + 0.06 * lift,
                alignment: Alignment.topCenter,
                child: _sign(l),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _sign(double lift) {
    return SizedBox(
      height: TabSignGeometry.height,
      child: Stack(
        children: [
          Positioned.fill(
            top: _plankTop + 2,
            bottom: _plankBottomGap + 2,
            left: 6,
            right: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  TabSignGeometry.plankRadius,
                ),
                boxShadow: [
                  BoxShadow(
                    color: GameColors.gold.withValues(alpha: 0.9 * lift),
                    blurRadius: 18,
                    spreadRadius: 4,
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: Image.asset(
              TabSignGeometry.asset,
              scale: TabSignGeometry.exportScale,
              centerSlice: TabSignGeometry.centerSlice,
              fit: BoxFit.fill,
              excludeFromSemantics: true,
              // Unselected signs sit in the shade.
              color: Color.fromRGBO(20, 6, 43, 0.4 * (1 - lift)),
              colorBlendMode: BlendMode.srcATop,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              26,
              _plankTop,
              26,
              _plankBottomGap,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 52),
              child: Center(
                widthFactor: 1,
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    style: GameTextStyles.button.copyWith(
                      fontSize: 18,
                      color: Color.lerp(
                        GameColors.textSecondary,
                        GameColors.textPrimary,
                        lift,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Brass rail the signs hang from. Static, so it never repaints.
class _RailPainter extends CustomPainter {
  const _RailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    final rod = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 2, size.width, size.height - 4),
      r,
    );
    canvas
      ..drawRRect(
        rod.shift(const Offset(0, 2)),
        Paint()..color = const Color(0x66000000),
      )
      ..drawRRect(
        rod,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFE2A8),
              GameColors.brassLight,
              GameColors.brass,
              GameColors.brassDark,
            ],
            stops: [0, 0.25, 0.6, 1],
          ).createShader(rod.outerRect),
      );
  }

  @override
  bool shouldRepaint(_RailPainter oldDelegate) => false;
}
