import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/app_strings.dart';
import '../core/palette.dart';
import 'game_screen.dart';
import 'level_select_screen.dart';
import 'settings_screen.dart';
import 'widgets.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppStateScope.of(context).reduceMotion) {
      _bob.stop();
    } else if (!_bob.isAnimating) {
      _bob.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  void _play() {
    final app = AppStateScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(levelIndex: app.nextLevelIndex),
      ),
    );
  }

  void _openLevels() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LevelSelectScreen()),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final strings = AppStrings.of(context);
    final palette = CozyPalette.of(app.highContrast);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MenuBackground(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final portrait = constraints.maxHeight > constraints.maxWidth;
                final compact = constraints.maxWidth < 700;
                final mascotSize = portrait
                    ? Size(120, 150)
                    : Size(compact ? 120 : 180, compact ? 150 : 225);

                final hero = Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: portrait
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    AnimatedBuilder(
                      animation: _bob,
                      builder: (context, _) => RabbitMascot(
                        size: mascotSize,
                        bob: app.reduceMotion ? 0 : _bob.value * 10 - 5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strings.appTitle,
                      textAlign: portrait ? TextAlign.center : TextAlign.start,
                      style: TextStyle(
                        fontSize: portrait ? 30 : (compact ? 30 : 42),
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                        color: palette.primaryDark,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      strings.tagline,
                      textAlign: portrait ? TextAlign.center : TextAlign.start,
                      style: TextStyle(
                        fontSize: portrait ? 13 : (compact ? 13 : 16),
                        color: palette.inkSoft,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StarRow(earned: 1, total: 1, size: compact ? 18 : 22),
                        const SizedBox(width: 6),
                        Text(
                          '${app.totalStars} / ${kLevelCount * 3} '
                          '${strings.totalStars}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: palette.cream.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(13),
                        border:
                            Border.all(color: palette.outline, width: 2),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.flag_rounded,
                              size: 14, color: palette.primaryDark),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${strings.worldName(app.nextLevelIndex ~/ kLevelsPerWorld)}'
                              ' · ${strings.level} ${app.nextLevelIndex + 1}'
                              ' / $kLevelCount',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: palette.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                final buttons = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: _play,
                      icon: const Icon(Icons.play_arrow_rounded, size: 26),
                      label: Text(strings.play),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openLevels,
                      icon: const Icon(Icons.map_rounded),
                      label: Text(strings.levelSelect),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openSettings,
                      icon: const Icon(Icons.tune_rounded),
                      label: Text(strings.settings),
                    ),
                  ],
                );

                final content = portrait
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          hero,
                          const SizedBox(height: 28),
                          buttons,
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: hero),
                          SizedBox(width: compact ? 20 : 48),
                          SizedBox(
                            width: compact ? 250 : 300,
                            child: buttons,
                          ),
                        ],
                      );

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: content,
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
