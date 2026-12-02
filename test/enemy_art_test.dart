import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rabbits_journey/core/palette.dart';
import 'package:rabbits_journey/game/components/enemies.dart';
import 'package:rabbits_journey/game/components/props.dart';
import 'package:rabbits_journey/game/level.dart';

/// Renders one of every enemy archetype into `docs/screenshots/enemies.png` so
/// the art can be reviewed without launching the game, and proves that every
/// renderer runs without throwing.
void main() {
  test('every enemy archetype appears in the fifty challenges', () {
    final seen = <EnemyKind>{};
    for (final level in Levels.all) {
      for (final enemy in level.enemies) {
        seen.add(enemy.kind);
      }
    }
    expect(seen, containsAll(EnemyKind.values));
  });

  test('all enemy renderers paint without errors', () async {
    const width = 940.0;
    const height = 150.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFEFF8EE),
    );

    final look = GameLook(
      palette: CozyPalette.normal,
      theme: LevelTheme.mistyForest,
    );

    var x = 24.0;
    for (final kind in EnemyKind.values) {
      final size = enemySizeFor(kind);
      final enemy = Enemy(EnemySpec(0, 0, -1000, 1000, kind), look);
      canvas.save();
      canvas.translate(x, height - size.height - 18);
      enemy.render(canvas);
      canvas.restore();
      x += size.width + 48;
    }

    final image = await recorder
        .endRecording()
        .toImage(width.toInt(), height.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    expect(bytes, isNotNull);

    final file = File('docs/screenshots/enemies.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
    expect(file.lengthSync(), greaterThan(1000));
  });
}
