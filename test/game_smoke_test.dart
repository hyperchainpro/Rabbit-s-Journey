import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rabbits_journey/core/app_state.dart';
import 'package:rabbits_journey/core/feedback.dart';
import 'package:rabbits_journey/game/rabbit_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<RabbitGame> _mount(WidgetTester tester, int levelIndex) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final state = await AppState.load();
  final game = RabbitGame(
    levelIndex: levelIndex,
    state: state,
    feedback: GameFeedback(() => false, () => false),
    onCompleted: (_) {},
    onExitToMenu: () {},
    onNextLevel: () {},
  );
  await tester.pumpWidget(MaterialApp(home: GameWidget(game: game)));
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
  return game;
}

void main() {
  for (var levelIndex = 0; levelIndex < kLevelCount; levelIndex++) {
    testWidgets('level ${levelIndex + 1} mounts and spawns its world',
        (tester) async {
      final game = await _mount(tester, levelIndex);

      expect(game.status, GameStatus.playing);
      expect(game.solids, isNotEmpty);
      expect(game.collectibles, isNotEmpty);
      expect(game.checkpoints, isNotEmpty);
      expect(game.hud.value.hearts, 3);
      expect(game.hud.value.totalCarrots, greaterThan(0));
      expect(game.gate, isNotNull);

      // The gate and the 3-star threshold must both be reachable.
      final level = game.level;
      expect(level.requiredCarrots, lessThanOrEqualTo(level.totalCarrots));
      expect(
        level.carrotsForThreeStars,
        lessThanOrEqualTo(level.totalCarrots),
      );
      expect(level.goal.dx, greaterThan(0));
      expect(level.enemies, isNotEmpty);
    });
  }

  testWidgets('the rabbit jumps and runs', (tester) async {
    final game = await _mount(tester, 0);

    final startY = game.player.position.y;
    game.jumpPressed();
    // The first frame consumes the jump buffer and applies the impulse, the
    // following frames actually move the rabbit upwards.
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 120));
    expect(game.player.position.y, lessThan(startY - 20));

    final startX = game.player.position.x;
    game.setMoveAxis(1);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 200));
    game.setMoveAxis(0);
    expect(game.player.position.x, greaterThan(startX));
  });
}
