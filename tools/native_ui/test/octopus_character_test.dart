import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flet_rive/src/game_scene.dart';
import 'package:flet_rive/src/robot/game_motion.dart';
import 'package:flet_rive/src/robot/octopus_motion.dart';
import 'package:flet_rive/src/robot/octopus_model.dart';
import 'package:flet_rive/src/robot/robot_audio.dart';

GameSceneClock octopusScene({
  Size size = const Size(390, 300),
  bool sound = false,
  bool arena = false,
  bool opponent = false,
  bool mounted = false,
  void Function(RobotAudioCue)? onCue,
}) {
  final scene = GameSceneClock(onCharacterCue: onCue)..viewport = size;
  scene.update({
    'robot': opponent ? 'titan' : 'octopus',
    'enemy': opponent ? 'octopus' : 'titan',
    'arena': arena,
    'demonstration': true,
    'expanded': true,
    'sound': sound,
    'reducedEffects': true,
    'phase': 'workshop',
    'action': 'idle',
    'combatAction': 'idle',
    'event': 'octopus-native-review',
    'weapon': 'laser',
    'enemyWeapon': 'laser',
    'equipped': mounted ? ['laser'] : [],
    'enemyEquipped': mounted ? ['laser'] : [],
  });
  scene.advance(0);
  return scene;
}

void run(GameSceneClock scene, double seconds) {
  for (var i = 0; i < (seconds * 120).ceil(); i++) {
    scene.advance(1 / 120);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'eight connected flexible arms survive every action, facing and target distance',
    () {
      for (final action in octopusActionSeconds.keys) {
        for (final facing in [-1.0, 1.0]) {
          for (final distance in [160.0, 600.0, 1100.0]) {
            for (var j = 0; j <= 60; j++) {
              final p = GamePose(0);
              applyOctopusPose(p, action, j / 60, clock: j / 60);
              final r = sampleOctopusRig(
                p,
                const Offset(600, 240),
                Offset(600 + distance * facing, 160),
                .75,
                facing,
                clock: j / 60,
              );
              expect(r.arms.length, 8);
              for (final a in r.arms) {
                expect(a.points.length, inInclusiveRange(15, 31));
                expect(
                  a.points.every((v) => v.dx.isFinite && v.dy.isFinite),
                  true,
                );
                for (var k = 1; k < a.points.length; k++) {
                  expect(
                    (a.points[k] - a.points[k - 1]).distance,
                    lessThan(45),
                    reason: '$action $j arm ${a.index}',
                  );
                }
              }
              expect(p.extra.values.every((v) => v.isFinite), true);
            }
          }
        }
      }
    },
  );
  test(
    'pressure jaws, eight alternating jabs and four tool clamps reach the actual opponent',
    () {
      for (final facing in [-1.0, 1.0]) {
        const origin = Offset(600, 230);
        final target = Offset(600 + 500 * facing, 160);
        for (final sample in [
          ('attack', .84, 5),
          for (var beat = 0; beat < 8; beat++)
            ('quick', octopusComboBeats[beat], octopusComboArms[beat]),
          for (final arm in [4, 5, 6, 7]) ('special', .78, arm),
        ]) {
          final p = GamePose(0);
          applyOctopusPose(p, sample.$1, sample.$2);
          final r = sampleOctopusRig(p, origin, target, .75, facing);
          expect((r.arms[sample.$3].tip - target).distance, lessThan(50));
        }
      }
    },
  );
  test(
    'skill uses four clamps; super opens the crown and sends eight drones to the foe',
    () {
      const target = Offset(650, 180), origin = Offset(150, 240);
      final skill = GamePose(0), ult = GamePose(0);
      applyOctopusPose(skill, 'special', .78);
      applyOctopusPose(ult, 'ultimate', .9);
      expect(skill.extra['octCut'], 1);
      expect(skill.extra['octSwarm'], 0);
      expect(ult.extra['octCut'], 0);
      expect(ult.extra['octCrown'], 1);
      expect(ult.extra['octOpen'], greaterThan(.8));
      final r = sampleOctopusRig(ult, origin, target, .75, 1);
      final drones = octopusDrones(r, .9);
      expect(drones.length, 8);
      expect(drones.every((p) => (p - target).distance < 65), true);
      final home = octopusDrones(r, 1);
      for (var i = 0; i < 8; i++) {
        expect((home[i] - r.arms[i].tip).distance, lessThan(.001));
      }
    },
  );
  test(
    'guard gathers eight real arms into the front wall; defeat stays above the floor',
    () {
      final p = GamePose(0);
      applyOctopusPose(p, 'guard', .6);
      final r = sampleOctopusRig(
        p,
        const Offset(200, 200),
        const Offset(600, 140),
        .75,
        1,
      );
      expect(r.arms.every((a) => a.tip.dx > r.origin.dx), true);
      expect(p.extra['octGuard'], 1);
      applyOctopusPose(p, 'defeat', 1);
      final dead = sampleOctopusRig(
        p,
        Offset(200, 200 + p.y * .75),
        const Offset(600, 140),
        .75,
        1,
      );
      expect(p.extra['octPower'], 0);
      expect(p.sad, 1);
      expect(dead.arms.every((a) => a.tip.dy <= 200 + 126 * .75 + .001), true);
    },
  );
  test('body and tools stay inside both phone edges after floor movement', () {
    for (final size in [
      const Size(320, 294),
      const Size(390, 300),
      const Size(844, 390),
    ]) {
      final s = octopusScene(size: size);
      for (final x in [0.0, size.width]) {
        s.moveTo(Offset(x, size.height * .85));
        run(s, 2);
        final b = s.octopusRig(s.player).visualBounds;
        expect(b.left, greaterThanOrEqualTo(0), reason: '$size $x $b');
        expect(b.right, lessThanOrEqualTo(size.width), reason: '$size $x $b');
      }
      s.dispose();
    }
  });
  test(
    'live rig cache follows changed channels and relayout without waiting for a tick',
    () {
      final s = octopusScene();
      final a = s.octopusRig(s.player);
      expect(identical(a, s.octopusRig(s.player)), true);
      s.player.pose.extra['octStrike'] = 1;
      final b = s.octopusRig(s.player);
      expect(identical(a, b), false);
      expect(
        (octopusPressContact(b, s.player.pose, 5) - s.octopusAim(s.player))
            .distance,
        lessThan(10),
      );
      s.viewport = const Size(844, 390);
      final c = s.octopusRig(s.player);
      expect((c.origin - b.origin).distance, greaterThan(20));
      s.dispose();
    },
  );
  test(
    'no stock gun appears; only equipped gear fires on either arena side',
    () {
      for (final enemy in [false, true]) {
        for (final mounted in [false, true]) {
          final s = octopusScene(
            arena: true,
            opponent: enemy,
            mounted: mounted,
          );
          s.update({
            ...s.data,
            'phase': enemy ? 'enemy-flight' : 'flight',
            'action': 'attack',
            'combatAction': 'attack',
            'enemyAction': 'attack',
            'enemyCombatAction': 'attack',
            'event': 'shot-$enemy-$mounted',
          });
          s.advance(.3);
          expect(s.visibleShot, mounted);
          s.dispose();
        }
      }
    },
  );
  test(
    'eight-hit flurry, cutters and swarm play their own cues once and respect mute history',
    () {
      final cues = <RobotAudioCue>[];
      final s = octopusScene(sound: true, onCue: cues.add);
      s.showcase('quick');
      run(s, 1.3);
      expect(cues.where((c) => c.name == 'octopus_combo').length, 1);
      s.showcase('special');
      run(s, 2.8);
      expect(cues.where((c) => c.name == 'octopus_cutter').length, 1);
      s.showcase('ultimate');
      run(s, 6);
      expect(cues.where((c) => c.name == 'octopus_swarm').length, 1);
      s.update({...s.data, 'sound': false});
      cues.clear();
      s.showcase('ultimate');
      run(s, 4.5);
      expect(cues, isEmpty);
      s.update({...s.data, 'sound': true});
      run(s, .3);
      expect(cues, isEmpty);
      s.dispose();
    },
  );
  test(
    'export Octopus native showroom at five phases of twelve actions',
    () async {
      final codec = await ui.instantiateImageCodec(
        File('../../src/assets/art/workshop-future-v1.png').readAsBytesSync(),
      );
      final backdrop = (await codec.getNextFrame()).image;
      const actions = [
        'inspect',
        'attack',
        'quick',
        'special',
        'ultimate',
        'guard',
        'dodge',
        'charge',
        'joy',
        'dance',
        'victory',
        'defeat',
      ];
      const phases = [.14, .34, .58, .77, .92];
      final recorder = ui.PictureRecorder(), canvas = Canvas(recorder);
      for (var row = 0; row < actions.length; row++) {
        for (var col = 0; col < phases.length; col++) {
          canvas.save();
          canvas.translate(col * 390.0, row * 300.0);
          canvas.clipRect(const Rect.fromLTWH(0, 0, 390, 300));
          paintImage(
            canvas: canvas,
            rect: const Rect.fromLTWH(0, 0, 390, 300),
            image: backdrop,
            fit: BoxFit.cover,
          );
          final s = octopusScene();
          s.showcase(actions[row]);
          s.advance(0);
          s.advance(octopusActionSeconds[actions[row]]! * phases[col]);
          expect(s.octopusOpponentVisible, true);
          GameEffectsPainter(s).paint(canvas, const Size(390, 300));
          s.dispose();
          canvas.restore();
        }
      }
      final pic = recorder.endRecording(), img = await pic.toImage(1950, 3600);
      final out = Directory('../../.cache/showroom-v49/review')
        ..createSync(recursive: true);
      File('${out.path}/all-actions.png').writeAsBytesSync(
        (await img.toByteData(
          format: ui.ImageByteFormat.png,
        ))!.buffer.asUint8List(),
      );
      img.dispose();
      pic.dispose();
      backdrop.dispose();
      codec.dispose();
      expect(octopusModelCacheStats['parts'], 9);
      expect(
        octopusModelCacheStats['rasterBytes'],
        lessThan(octopusModelCacheStats['budgetBytes']!),
      );
    },
  );
}
