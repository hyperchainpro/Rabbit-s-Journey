import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'audio/game_audio.dart';
import 'core/app_state.dart';
import 'core/app_strings.dart';
import 'core/palette.dart';
import 'ui/main_menu_screen.dart';

class RabbitApp extends StatelessWidget {
  const RabbitApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final palette = CozyPalette.of(state.highContrast);
        return AppStateScope(
          state: state,
          child: MaterialApp(
            title: "Rabbit's Journey",
            debugShowCheckedModeBanner: false,
            theme: palette.toTheme(),
            locale: state.settings.language.locale,
            supportedLocales: const [Locale('en'), Locale('id')],
            localizationsDelegates: const [
              AppStrings.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return Listener(
                behavior: HitTestBehavior.translucent,
                // Unlocks the menu soundtrack on the first tap on web, where
                // autoplay is blocked until the player interacts.
                onPointerDown: (_) => GameAudio.instance.unlockMusic(),
                child: MediaQuery(
                  data: media.copyWith(
                    textScaler:
                        TextScaler.linear(state.settings.uiScale.clamp(0.8, 1.4)),
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: const MainMenuScreen(),
          ),
        );
      },
    );
  }
}
