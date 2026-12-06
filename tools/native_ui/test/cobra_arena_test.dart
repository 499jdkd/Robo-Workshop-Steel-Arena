import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;
import 'package:flet_rive/src/game_scene.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late rive.File file;
  setUpAll(() async {
    await rive.RiveNative.init();
    file = (await rive.File.path(
      File('../../src/assets/animation/game_robot.riv').absolute.path,
      riveFactory: rive.Factory.flutter,
    ))!;
  });
  tearDownAll(() => file.dispose());
  testWidgets(
    'Cobra constricts real native and Rive opponents from both arena sides',
    (tester) async {
      final frames = <ui.Image>[];
      for (final victim in ['spark', 'volt', 'titan', 'cobra']) {
        for (final opponent in [false, true]) {
          tester.view.physicalSize = const Size(844, 390);
          tester.view.devicePixelRatio = 1;
          final painter = GameScenePainter(file), key = GlobalKey();
          final scene = painter.scene..viewport = const Size(844, 390);
          scene.update({
            'robot': opponent ? victim : 'cobra',
            'enemy': opponent ? 'cobra' : victim,
            'arena': true,
            'expanded': true,
            'sound': false,
            'reducedEffects': true,
            'action': opponent ? 'idle' : 'special',
            'combatAction': opponent ? 'idle' : 'ultimate',
            'enemyAction': opponent ? 'special' : 'idle',
            'enemyCombatAction': opponent ? 'ultimate' : 'idle',
            'phase': opponent ? 'enemy-flight' : 'flight',
            'flightSeconds': .72,
            'event': 'wrap-$victim-$opponent',
          });
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                backgroundColor: const Color(0xFF283848),
                body: RepaintBoundary(
                  key: key,
                  child: GameSceneView(file: file, painter: painter),
                ),
              ),
            ),
          );
          scene.advance(0);
          scene.advance(opponent ? .72 * .90 : .72 * .85);
          await tester.pump();
          final actor = opponent ? scene.enemy : scene.player,
              rig = scene.cobraRig(actor);
          final target = scene.cobraAim(actor);
          expect(rig.wrap, greaterThan(.95));
          expect(rig.links.any((l) => l.behind), true);
          expect(rig.links.any((l) => !l.behind), true);
          expect(
            rig.links.every(
              (l) => (l.position - target).distance < 160 * scene.scale,
            ),
            true,
          );
          expect(tester.takeException(), isNull);
          await tester.runAsync(() async {
            frames.add(
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(),
            );
          });
          await tester.pumpWidget(const SizedBox.shrink());
          painter.dispose();
        }
      }
      await tester.runAsync(() async {
        final recorder = ui.PictureRecorder(), canvas = Canvas(recorder);
        for (var i = 0; i < frames.length; i++) {
          canvas.drawImage(
            frames[i],
            Offset((i % 2) * 844.0, (i ~/ 2) * 390.0),
            Paint(),
          );
        }
        final picture = recorder.endRecording(),
            img = await picture.toImage(1688, 1560);
        final png = (await img.toByteData(format: ui.ImageByteFormat.png))!;
        final out = Directory('../../.cache/octopus-v48/cobra-regression')
          ..createSync(recursive: true);
        File(
          '${out.path}/arena-wrap.png',
        ).writeAsBytesSync(png.buffer.asUint8List());
        img.dispose();
        picture.dispose();
        for (final f in frames) {
          f.dispose();
        }
      });
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
