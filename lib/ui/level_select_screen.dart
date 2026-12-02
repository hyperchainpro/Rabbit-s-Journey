import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/app_strings.dart';
import '../core/palette.dart';
import '../game/level.dart';
import 'game_screen.dart';
import 'widgets.dart';

/// Level picker for fifty challenges. A world selector keeps ten cards on
/// screen at a time, so phones never have to scroll through a wall of levels.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  int? _selectedWorld;

  void _open(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => GameScreen(levelIndex: index)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final strings = AppStrings.of(context);
    final palette = CozyPalette.of(app.highContrast);
    final next = app.nextLevelIndex;
    final world = (_selectedWorld ?? next ~/ kLevelsPerWorld)
        .clamp(0, kWorldCount - 1)
        .toInt();
    final worldTheme = Levels.byIndex(world * kLevelsPerWorld).theme;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MenuBackground(starry: true),
          // A soft tint of the world palette so each world feels distinct.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    worldTheme.skyTop.withValues(alpha: 0.28),
                    Colors.transparent,
                    worldTheme.accent.withValues(alpha: 0.16),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final portrait = constraints.maxHeight > constraints.maxWidth;
                final wide = constraints.maxWidth >= 900;

                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: portrait ? 14 : 24,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ---- header
                      Row(
                        children: [
                          IconButton.filledTonal(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded),
                            tooltip: strings.back,
                            style: IconButton.styleFrom(
                              backgroundColor: palette.cream,
                              foregroundColor: palette.ink,
                              minimumSize: const Size(46, 46),
                              side: BorderSide(
                                color: palette.outline,
                                width: palette.borderWidth,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  strings.levelSelect,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: portrait ? 19 : 23,
                                    fontWeight: FontWeight.w900,
                                    height: 1.1,
                                    color: palette.cream,
                                  ),
                                ),
                                Text(
                                  '${strings.world} ${world + 1} · '
                                  '${strings.worldName(world)}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        palette.cream.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StarCounter(
                            stars: app.totalStars,
                            total: kLevelCount * 3,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // ---- world selector
                      SizedBox(
                        height: 52,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: kWorldCount,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 8),
                          itemBuilder: (context, i) => _WorldChip(
                            world: i,
                            selected: i == world,
                            unlocked: app.isUnlocked(i * kLevelsPerWorld),
                            stars: app.starsInWorld(i),
                            onTap: () => setState(() => _selectedWorld = i),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // ---- the ten challenges of this world, grouped with
                      // the continue action so the screen reads as one column
                      // instead of a grid floating in empty space.
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GridView.builder(
                                  padding: EdgeInsets.zero,
                                  shrinkWrap: true,
                                  physics:
                                      const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount:
                                        portrait ? 2 : (wide ? 5 : 4),
                                    mainAxisSpacing: 10,
                                    crossAxisSpacing: 10,
                                    childAspectRatio:
                                        portrait ? 1.12 : 1.4,
                                  ),
                                  itemCount: kLevelsPerWorld,
                                  itemBuilder: (context, i) {
                                    final index = world * kLevelsPerWorld + i;
                                    final unlocked = app.isUnlocked(index);
                                    return _LevelTile(
                                      index: index,
                                      unlocked: unlocked,
                                      stars: app.starsFor(index),
                                      best: app.bestScore(index),
                                      isNext: index == next,
                                      onTap: unlocked
                                          ? () => _open(context, index)
                                          : null,
                                    );
                                  },
                                ),
                                const SizedBox(height: 12),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 460),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () => _open(context, next),
                                      icon: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 24),
                                      label: Text(
                                        '${strings.continueAdventure} · '
                                        '${strings.level} ${next + 1}',
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${strings.levelLockedHint} · '
                                  '${strings.worldName(world)}',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color:
                                        palette.cream.withValues(alpha: 0.75),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StarCounter extends StatelessWidget {
  const _StarCounter({required this.stars, required this.total});

  final int stars;
  final int total;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.outline, width: palette.borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StarRow(earned: 1, total: 1, size: 16),
          const SizedBox(width: 6),
          Text(
            '$stars / $total',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorldChip extends StatelessWidget {
  const _WorldChip({
    required this.world,
    required this.selected,
    required this.unlocked,
    required this.stars,
    required this.onTap,
  });

  final int world;
  final bool selected;
  final bool unlocked;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    final theme = Levels.byIndex(world * kLevelsPerWorld).theme;
    final accent = Levels.accentFor(world * kLevelsPerWorld);

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: '${strings.worldName(world)}, $stars / ${kLevelsPerWorld * 3}'
          '${unlocked ? '' : ', ${strings.locked}'}',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [accent, theme.platform],
                    )
                  : null,
              color: selected ? null : palette.cream.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? palette.cream : palette.outline,
                width: selected ? 2.5 : palette.borderWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.25)
                        : theme.platform.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: unlocked
                      ? Text(
                          '${world + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: selected ? palette.cream : palette.ink,
                          ),
                        )
                      : Icon(
                          Icons.lock_rounded,
                          size: 13,
                          color: selected ? palette.cream : palette.inkSoft,
                        ),
                ),
                const SizedBox(width: 7),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.worldName(world),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: selected ? palette.cream : palette.ink,
                      ),
                    ),
                    Text(
                      '$stars / ${kLevelsPerWorld * 3}',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: selected
                            ? palette.cream.withValues(alpha: 0.85)
                            : palette.inkSoft,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.index,
    required this.unlocked,
    required this.stars,
    required this.best,
    required this.isNext,
    this.onTap,
  });

  final int index;
  final bool unlocked;
  final int stars;
  final int best;
  final bool isNext;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final strings = AppStrings.of(context);
    final palette = CozyPalette.of(app.highContrast);
    final theme = Levels.byIndex(index).theme;
    final accent = Levels.accentFor(index);
    final stage = index % kLevelsPerWorld + 1;

    return Semantics(
      container: true,
      button: true,
      enabled: unlocked,
      label: '${strings.levelName(index)}, ${strings.stage} $stage, '
          '$stars / 3 ${strings.totalStars}'
          '${unlocked ? '' : ', ${strings.locked}'}',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: palette.cream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isNext ? palette.accent : palette.outline,
                width: isNext ? 3 : palette.borderWidth,
              ),
              boxShadow: [
                BoxShadow(
                  color: palette.outline.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _LevelPreview(
                        index: index,
                        theme: theme,
                        accent: accent,
                      ),
                      if (unlocked)
                        Center(
                          child: Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.94),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: palette.cream,
                                width: 2.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              '$stage',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: palette.cream,
                              ),
                            ),
                          ),
                        )
                      else
                        ColoredBox(
                          color: palette.night.withValues(alpha: 0.38),
                          child: Center(
                            child: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: palette.ink.withValues(alpha: 0.55),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: palette.cream.withValues(alpha: 0.7),
                                  width: 1.6,
                                ),
                              ),
                              child: Icon(
                                Icons.lock_rounded,
                                color: palette.cream,
                                size: 17,
                              ),
                            ),
                          ),
                        ),
                      if (isNext && unlocked)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: palette.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: palette.cream,
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              Icons.play_arrow_rounded,
                              size: 13,
                              color: palette.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                  child: Row(
                    children: [
                      if (unlocked)
                        StarRow(earned: stars, size: 13)
                      else
                        Icon(
                          Icons.lock_rounded,
                          size: 12,
                          color: palette.inkSoft,
                        ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          unlocked
                              ? (best > 0 ? '$best' : '—')
                              : strings.locked,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: palette.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Deterministic miniature of a generated level: sky, hills, a few platforms
/// and collectible dots. It makes fifty challenges feel like places instead of
/// numbered boxes, and it is cheap because everything is drawn from math.
class _LevelPreview extends StatelessWidget {
  const _LevelPreview({
    required this.index,
    required this.theme,
    required this.accent,
  });

  final int index;
  final LevelTheme theme;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LevelPreviewPainter(
        index: index,
        theme: theme,
        accent: accent,
      ),
    );
  }
}

class _LevelPreviewPainter extends CustomPainter {
  const _LevelPreviewPainter({
    required this.index,
    required this.theme,
    required this.accent,
  });

  final int index;
  final LevelTheme theme;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final rect = Offset.zero & size;
    final rng = math.Random(index * 4177 + 13);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.skyTop, theme.skyBottom],
        ).createShader(rect),
    );

    // Sun or moon.
    canvas.drawCircle(
      Offset(size.width * (0.72 + rng.nextDouble() * 0.12),
          size.height * 0.24),
      size.height * 0.1,
      Paint()
        ..color = (theme.starry ? const Color(0xFFFFF3D0) : Colors.white)
            .withValues(alpha: 0.85),
    );

    // Two rolling hill bands.
    _hills(canvas, size, theme.hillFar, 0.72, 0.1);
    _hills(canvas, size, theme.hillNear, 0.86, 0.07);

    // Platform slabs at pseudo-random heights.
    final slab = Paint()..color = theme.platform;
    final slabEdge = Paint()
      ..color = theme.accent.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < 3; i++) {
      final w = size.width * (0.18 + rng.nextDouble() * 0.16);
      final x = size.width * (0.08 + rng.nextDouble() * 0.55);
      final y = size.height * (0.34 + i * 0.14 + rng.nextDouble() * 0.05);
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, size.height * 0.055),
        const Radius.circular(3),
      );
      canvas.drawRRect(rrect, slab);
      canvas.drawRRect(rrect, slabEdge);
    }

    // A dotted trail of carrots and the odd star.
    final carrot = Paint()..color = const Color(0xFFF08A3C);
    final star = Paint()..color = accent;
    for (var i = 0; i < 4; i++) {
      final x = size.width * (0.12 + i * 0.22);
      final y = size.height * (0.5 + (i.isEven ? 0 : 0.16));
      if (i == 3) {
        canvas.drawCircle(Offset(x, y), size.height * 0.035, star);
      } else {
        canvas.drawCircle(Offset(x, y), size.height * 0.028, carrot);
      }
    }

    // Ground strip.
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.93, size.width, size.height * 0.07),
      Paint()..color = theme.hillNear,
    );
  }

  void _hills(
    Canvas canvas,
    Size size,
    Color color,
    double baseline,
    double amplitude,
  ) {
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width + 6; x += 6) {
      final y = size.height * baseline -
          math.sin((x / size.width) * math.pi * 2 + index) *
              size.height *
              amplitude -
          math.sin((x / size.width) * math.pi * 4.4) * size.height * amplitude * 0.4;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.75));
  }

  @override
  bool shouldRepaint(_LevelPreviewPainter oldDelegate) =>
      oldDelegate.index != index ||
      oldDelegate.theme != theme ||
      oldDelegate.accent != accent;
}
