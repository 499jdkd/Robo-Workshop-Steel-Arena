import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flet_rive/src/game_scene.dart';
import 'package:flet_rive/src/robot/cobra_acid.dart';
import 'package:flet_rive/src/robot/cobra_motion.dart';
import 'package:flet_rive/src/robot/game_motion.dart';
import 'package:flet_rive/src/robot/robot_audio.dart';

void runScene(GameSceneClock scene, double seconds) {
  final frames = (seconds * 120).ceil();
  for (var i = 0; i < frames; i++) {
    scene.advance(seconds / frames);
  }
}

GameSceneClock sceneFor({
  bool arena = false,
  bool enemyCobra = false,
  void Function(RobotAudioCue)? cue,
  bool reduced = false,
}) {
  final scene = GameSceneClock(onCharacterCue: cue)
    ..viewport = const Size(390, 300);
  scene.update({
    'robot': enemyCobra ? 'titan' : 'cobra',
    'enemy': enemyCobra ? 'cobra' : 'titan',
    'arena': arena,
    'demonstration': !arena,
    'sound': cue != null,
    'reducedEffects': reduced,
    'phase': arena ? 'flight' : 'workshop',
    'action': 'idle',
    'combatAction': arena ? 'special' : 'idle',
    'enemyCombatAction': 'special',
    'result': 'active',
    'event': 'fight:0:0:start',
  });
  scene.advance(0);
  return scene;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'corrosion is bounded, refreshed per surface and expires without timers',
    () {
      final acid = CobraCorrosion();
      for (var i = 0; i < 200; i++) {
        acid.hit(CobraAcidSurface.values[i % 3], i / 100, .8);
        expect(acid.count, lessThanOrEqualTo(3));
      }
      acid.hit(CobraAcidSurface.enemy, double.nan, .7);
      expect(acid.count, 3);
      acid.advance(10);
      expect(acid.count, 0);
    },
  );
  test(
    'preview acid outlives the spit, pauses locally and clears on navigation',
    () {
      final cues = <RobotAudioCue>[];
      final scene = sceneFor(cue: cues.add);
      addTearDown(scene.dispose);
      scene.showcase('special');
      runScene(scene, 2.5);
      expect(scene.playerVoltFrame!.action, 'idle');
      expect(scene.cobraCorrosion.count, 1);
      expect(cues.where((c) => c.name == 'cobra_acid').length, 1);
      final mark = scene.cobraCorrosion.marks.single;
      final now = scene.clock;
      scene.suspended = true;
      scene.advance(30);
      expect(scene.clock, now);
      expect(scene.cobraCorrosion.marks.single, same(mark));
      scene.suspended = false;
      runScene(scene, 1);
      expect(scene.cobraOpponentVisible, true);
      expect(
        scene.player.facing,
        1,
        reason: 'The inspecting serpent keeps watching its victim',
      );
      expect(mark.opacity(scene.clock), greaterThan(.9));
      scene.update({...scene.data, 'robot': 'volt', 'event': 'navigation'});
      expect(scene.cobraCorrosion.count, 0);
    },
  );
  test(
    'workshop opponent stays for the acid reaction and leaves after it fades',
    () {
      final scene = sceneFor();
      addTearDown(scene.dispose);
      scene.update({
        ...scene.data,
        'demonstration': false,
        'event': 'workshop',
      });
      scene.showcase('special');
      runScene(scene, 3.4);
      expect(scene.cobraOpponentVisible, true);
      expect(scene.cobraCorrosion.previewActive, true);
      runScene(scene, 5);
      expect(scene.cobraCorrosion.count, 0);
      expect(scene.cobraOpponentVisible, false);
    },
  );
  test(
    'confirmed arena hit produces one mark and carries it through phases',
    () {
      final cues = <RobotAudioCue>[];
      final scene = sceneFor(arena: true, cue: cues.add);
      addTearDown(scene.dispose);
      runScene(scene, .9);
      expect(
        scene.cobraCorrosion.count,
        0,
        reason: 'No predicted corrosion before damage is resolved',
      );
      final event = {
        ...scene.data,
        'phase': 'impact',
        'action': 'attack',
        'damage': 20,
        'event': 'fight:1:1:impact',
      };
      scene.update(event);
      scene.advance(0);
      final mark = scene.cobraCorrosion.marks.single;
      expect(mark.surface, CobraAcidSurface.enemy);
      scene.update(event);
      runScene(scene, .2);
      expect(scene.cobraCorrosion.marks.single, same(mark));
      scene.update({
        ...scene.data,
        'phase': 'enemy-flight',
        'event': 'fight:1:1:enemy-flight',
      });
      runScene(scene, 1);
      expect(scene.cobraCorrosion.count, 1);
      expect(cues.where((c) => c.name == 'cobra_acid').length, 1);
      final face = scene.cobraFaceAim(scene.player);
      scene.enemy.pose.y += 30;
      expect(scene.cobraFaceAim(scene.player).dy, greaterThan(face.dy));
      expect(scene.cobraCorrosion.marks.single.groundX, mark.groundX);
      scene.update({...scene.data, 'event': 'new-fight:0:0:start'});
      expect(scene.cobraCorrosion.count, 0);
    },
  );
  test('misses and fully blocked acid do not etch a fighter', () {
    final scene = sceneFor(arena: true);
    addTearDown(scene.dispose);
    scene.update({
      ...scene.data,
      'phase': 'impact',
      'damage': 0,
      'event': 'fight:1:1:impact',
    });
    scene.advance(.1);
    expect(scene.cobraCorrosion.count, 0);
    final enemy = sceneFor(arena: true, enemyCobra: true);
    addTearDown(enemy.dispose);
    enemy.update({
      ...enemy.data,
      'phase': 'reply',
      'incoming': 0,
      'dodged': true,
      'event': 'fight:1:1:reply',
    });
    enemy.advance(.1);
    expect(enemy.cobraCorrosion.count, 0);
    enemy.update({
      ...enemy.data,
      'phase': 'reply',
      'incoming': 12,
      'dodged': false,
      'event': 'fight:2:2:reply',
    });
    enemy.advance(.1);
    expect(enemy.cobraCorrosion.marks.single.surface, CobraAcidSurface.player);
  });
  test(
    'snake bite coils before a sharp strike and has independent warning channels',
    () {
      final prepare = GamePose(0), poised = GamePose(0), hit = GamePose(0);
      applyCobraPose(prepare, 'attack', .50);
      applyCobraPose(poised, 'attack', .72);
      applyCobraPose(hit, 'attack', .86);
      expect(prepare.extra['cobraTension'], greaterThan(.9));
      expect(poised.extra['cobraLunge'], 0);
      expect(hit.extra['cobraLunge'], 1);
      expect(prepare.extra['cobraThreat'], greaterThan(.9));
    },
  );
  test(
    'export persistent acid and serpent threat at real phone size',
    () async {
      final codec = await ui.instantiateImageCodec(
        File('../../src/assets/art/workshop-future-v1.png').readAsBytesSync(),
      );
      final backdrop = (await codec.getNextFrame()).image;
      final recorder = ui.PictureRecorder(), c = Canvas(recorder);
      for (var row = 0; row < 4; row++) {
        for (var col = 0; col < 5; col++) {
          c.save();
          c.translate(col * 390.0, row * 300.0);
          c.clipRect(const Rect.fromLTWH(0, 0, 390, 300));
          paintImage(
            canvas: c,
            rect: const Rect.fromLTWH(0, 0, 390, 300),
            image: backdrop,
            fit: BoxFit.cover,
          );
          final scene = sceneFor(reduced: row == 1);
          if (row < 2) {
            scene.showcase('special');
            runScene(scene, 2.0);
            final desired =
                scene.cobraCorrosion.marks.single.bornAt +
                [.10, .45, 1.2, 2.8, 4.5][col];
            runScene(scene, desired - scene.clock);
            expect(scene.cobraCorrosion.count, 1);
          } else {
            final action = row == 2 ? 'attack' : 'ultimate';
            scene.showcase(action);
            runScene(
              scene,
              cobraActionSeconds[action]! * [.15, .48, .72, .85, .92][col],
            );
          }
          GameEffectsPainter(scene).paint(c, const Size(390, 300));
          scene.dispose();
          c.restore();
        }
      }
      final picture = recorder.endRecording(),
          img = await picture.toImage(1950, 1200);
      final out = Directory('../../.cache/octopus-v47/cobra-regression')
        ..createSync(recursive: true);
      File('${out.path}/acid-aging.png').writeAsBytesSync(
        (await img.toByteData(
          format: ui.ImageByteFormat.png,
        ))!.buffer.asUint8List(),
      );
      img.dispose();
      picture.dispose();
      backdrop.dispose();
      codec.dispose();
    },
  );
}
