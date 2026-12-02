import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/app_strings.dart';
import '../core/palette.dart';
import 'widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double? _scaleDraft;

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final strings = AppStrings.of(context);
    final palette = CozyPalette.of(app.highContrast);
    final settings = app.settings;
    final scale = _scaleDraft ?? settings.uiScale;

    void update(GameSettings Function(GameSettings current) change) {
      app.updateSettings(change(app.settings));
    }

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MenuBackground(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: strings.back,
                        style: IconButton.styleFrom(
                          backgroundColor: palette.cream,
                          foregroundColor: palette.ink,
                          side: BorderSide(
                              color: palette.outline,
                              width: palette.borderWidth),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          strings.settings,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: palette.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      _SectionTitle(text: strings.audioAndFeedback),
                      CozyPanel(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        child: Column(
                          children: [
                            SwitchListTile(
                              value: settings.soundOn,
                              onChanged: (v) =>
                                  update((s) => s.copyWith(soundOn: v)),
                              title: Text(strings.sound),
                              secondary: const Icon(Icons.volume_up_rounded),
                              dense: true,
                            ),
                            SwitchListTile(
                              value: settings.musicOn,
                              onChanged: (v) =>
                                  update((s) => s.copyWith(musicOn: v)),
                              title: Text(strings.music),
                              secondary: const Icon(Icons.music_note_rounded),
                              dense: true,
                            ),
                            SwitchListTile(
                              value: settings.vibrationOn,
                              onChanged: (v) =>
                                  update((s) => s.copyWith(vibrationOn: v)),
                              title: Text(strings.vibration),
                              secondary: const Icon(Icons.vibration_rounded),
                              dense: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _SectionTitle(text: strings.howToPlay),
                      CozyPanel(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            _HelpRow(
                              icon: Icons.gamepad_rounded,
                              title: strings.howMove,
                            ),
                            _HelpRow(
                              icon: Icons.keyboard_double_arrow_up_rounded,
                              title: strings.howJump,
                              note: strings.howDoubleJump,
                            ),
                            _HelpRow(
                              icon: Icons.bolt_rounded,
                              title: strings.howDash,
                            ),
                            _HelpRow(
                              icon: Icons.door_front_door_rounded,
                              title: strings.howGoal,
                            ),
                            _HelpRow(
                              icon: Icons.star_rounded,
                              title: strings.howStars,
                            ),
                            _HelpRow(
                              icon: Icons.flag_rounded,
                              title: strings.howCheckpoint,
                              last: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _SectionTitle(text: strings.accessibility),
                      CozyPanel(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        child: Column(
                          children: [
                            SwitchListTile(
                              value: settings.highContrast,
                              onChanged: (v) =>
                                  update((s) => s.copyWith(highContrast: v)),
                              title: Text(strings.highContrast),
                              secondary: const Icon(Icons.contrast_rounded),
                              dense: true,
                            ),
                            SwitchListTile(
                              value: settings.reduceMotion,
                              onChanged: (v) =>
                                  update((s) => s.copyWith(reduceMotion: v)),
                              title: Text(strings.reduceMotion),
                              secondary:
                                  const Icon(Icons.motion_photos_off_rounded),
                              dense: true,
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.format_size_rounded),
                                      const SizedBox(width: 14),
                                      Expanded(child: Text(strings.uiScale)),
                                      Text(
                                        '${(scale * 100).round()}%',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: palette.primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Slider(
                                    value: scale.clamp(0.85, 1.3),
                                    min: 0.85,
                                    max: 1.3,
                                    divisions: 9,
                                    label: '${(scale * 100).round()}%',
                                    onChanged: (v) =>
                                        setState(() => _scaleDraft = v),
                                    onChangeEnd: (v) {
                                      update((s) => s.copyWith(uiScale: v));
                                      setState(() => _scaleDraft = null);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _SectionTitle(text: strings.language),
                      CozyPanel(
                        padding: const EdgeInsets.all(14),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final entry in <(GameLanguage, String)>[
                              (GameLanguage.system, strings.languageSystem),
                              (GameLanguage.indonesian, strings.languageId),
                              (GameLanguage.english, strings.languageEn),
                            ])
                              ChoiceChip(
                                label: Text(entry.$2),
                                selected: settings.language == entry.$1,
                                onSelected: (_) => update(
                                  (s) => s.copyWith(language: entry.$1),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      CozyPanel(
                        padding: const EdgeInsets.all(14),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final title = Text(
                              strings.resetProgress,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700),
                            );
                            final button = OutlinedButton(
                              onPressed: () => _confirmReset(context, app),
                              child: Text(strings.resetProgress),
                            );
                            if (constraints.maxWidth < 380) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  title,
                                  const SizedBox(height: 10),
                                  SizedBox(
                                      width: double.infinity, child: button),
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: title),
                                const SizedBox(width: 12),
                                button,
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, AppState app) async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.resetProgress),
        content: Text(strings.resetConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.erase),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await app.resetProgress();
    }
  }
}

/// One line of the in-app controls guide: a tinted icon badge plus the rule.
class _HelpRow extends StatelessWidget {
  const _HelpRow({
    required this.icon,
    required this.title,
    this.note,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String? note;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: palette.outline.withValues(alpha: 0.35),
              ),
            ),
            child: Icon(icon, size: 19, color: palette.primaryDark),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    note!,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.3,
                      color: palette.inkSoft,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w800,
          color: palette.inkSoft,
        ),
      ),
    );
  }
}
