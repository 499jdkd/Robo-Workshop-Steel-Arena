import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flet_rive/src/game_scene.dart';
import 'package:flet_rive/src/robot/showroom_target.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'phone gallery includes contact, salvage and completed reconstruction',
    () async {
      final fontFile = File('C:/Windows/Fonts/segoeui.ttf');
      if (fontFile.existsSync()) {
        final font = FontLoader('UI')
          ..addFont(
            Future.value(ByteData.sublistView(fontFile.readAsBytesSync())),
          );
        await font.load();
      }
      final codec = await ui.instantiateImageCodec(
        File('../../src/assets/art/workshop-future-v1.png').readAsBytesSync(),
      );
      final back = (await codec.getNextFrame()).image;
      final out = Directory('../../.cache/showroom-v49/review')
        ..createSync(recursive: true);
      final tiles = <ui.Image>[];
      for (final action in ['attack', 'quick', 'special', 'ultimate']) {
        for (final offset in [-.2, .07, .6, 2.5, 3.3]) {
          final s = GameSceneClock()..viewport = const Size(390, 300);
          s.update({
            'robot': 'octopus',
            'arena': false,
            'demonstration': true,
            'showroomFinishers': true,
            'expanded': true,
            'sound': false,
            'phase': 'workshop',
            'action': 'idle',
            'combatAction': 'idle',
            'event': 'render',
          });
          s.advance(0);
          s.showcase(action);
          final elapsed = s.showroom.impactAt - s.clock + offset;
          for (var t = 0.0; t < elapsed; t += 1 / 60) {
            s.advance((elapsed - t).clamp(0, 1 / 60));
          }
          final rec = ui.PictureRecorder(), c = Canvas(rec);
          paintImage(
            canvas: c,
            rect: const Rect.fromLTWH(0, 0, 390, 300),
            image: back,
            fit: BoxFit.cover,
          );
          GameEffectsPainter(s).paint(c, const Size(390, 300));
          c.drawRect(
            const Rect.fromLTWH(0, 0, 390, 25),
            Paint()..color = const Color(0xD0101930),
          );
          final label = TextPainter(
            text: TextSpan(
              text: '$action / ${offset.toStringAsFixed(2)}s after contact',
              style: const TextStyle(
                fontFamily: 'UI',
                fontSize: 13,
                color: Color(0xFFFFFFFF),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          label.paint(c, const Offset(8, 4));
          label.dispose();
          final pic = rec.endRecording(), img = await pic.toImage(390, 300);
          tiles.add(img);
          pic.dispose();
          s.dispose();
        }
      }
      final rec = ui.PictureRecorder(), c = Canvas(rec);
      for (var i = 0; i < tiles.length; i++) {
        c.drawImage(tiles[i], Offset(i % 5 * 390.0, i ~/ 5 * 300.0), Paint());
      }
      final pic = rec.endRecording(), image = await pic.toImage(1950, 1200);
      File('${out.path}/showroom-actions.png').writeAsBytesSync(
        (await image.toByteData(
          format: ui.ImageByteFormat.png,
        ))!.buffer.asUint8List(),
      );
      image.dispose();
      pic.dispose();
      for (final img in tiles) {
        img.dispose();
      }
      expect(showroomTargetCacheStats['atlases'], 1);
      back.dispose();
      codec.dispose();
    },
  );
}
