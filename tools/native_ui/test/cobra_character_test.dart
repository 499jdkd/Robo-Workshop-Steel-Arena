import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flet_rive/src/game_scene.dart';
import 'package:flet_rive/src/robot/game_motion.dart';
import 'package:flet_rive/src/robot/cobra_motion.dart';
import 'package:flet_rive/src/robot/cobra_model.dart';
import 'package:flet_rive/src/robot/robot_audio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Cobra joints never separate during close, far and mirrored attacks',
    () {
      for (final action in [
        'attack',
        'quick',
        'special',
        'ultimate',
        'guard',
      ]) {
        for (final facing in [-1.0, 1.0]) {
          for (final distance in [140.0, 500.0, 1100.0]) {
            for (var j = 0; j <= 120; j++) {
              final pose = GamePose(0);
              applyCobraPose(pose, action, j / 120);
              final rig = sampleCobraRig(
                pose,
                const Offset(600, 220),
                Offset(600 + distance * facing, 170),
                .75,
                facing,
              );
              for (var i = 1; i < rig.links.length; i++) {
                final a = rig.links[i - 1], b = rig.links[i];
                expect(
                  (a.position - b.position).distance,
                  lessThanOrEqualTo(
                    cobraMaxPitch *
                            .75 *
                            (a.radius < b.radius ? a.radius : b.radius) +
                        .00001,
                  ),
                  reason: '$action t=${j / 120} gap $i',
                );
              }
            }
          }
        }
      }
    },
  );
  test(
    'Cobra approaches on the floor before progressively winding around its victim',
    () {
      const origin = Offset(120, 240), target = Offset(650, 210);
      final approach = GamePose(0);
      applyCobraPose(approach, 'ultimate', .35);
      final a = sampleCobraRig(approach, origin, target, .75, 1);
      expect(approach.extra['cobraWrap'], 0);
      expect(a.links[25].position.dx, greaterThan(origin.dx + 150));
      expect(approach.y, 0);
      final winding = GamePose(0);
      applyCobraPose(winding, 'ultimate', .54);
      final b = sampleCobraRig(winding, origin, target, .75, 1);
      expect(b.wrap, greaterThan(.2));
      expect(b.wrap, lessThan(.95));
      expect(
        (b.links.first.position - target).distance,
        greaterThan((b.head - target).distance),
      );
    },
  );
  test(
    'Cobra preserves its flared hood inside phone edges after floor movement',
    () {
      for (final size in [
        const Size(320, 230),
        const Size(390, 300),
        const Size(844, 390),
      ]) {
        final scene = GameSceneClock()..viewport = size;
        scene.update({
          'robot': 'cobra',
          'arena': false,
          'sound': false,
          'action': 'idle',
          'combatAction': 'idle',
          'phase': 'workshop',
          'event': 'edge-check',
        });
        scene.advance(0);
        for (final x in [0.0, size.width]) {
          scene.moveTo(Offset(x, size.height * .85));
          for (var i = 0; i < 120; i++) {
            scene.advance(1 / 60);
          }
          final rig = scene.cobraRig(scene.player);
          final hood = 145 * scene.scale;
          expect(
            rig.head.dx - hood,
            greaterThanOrEqualTo(0),
            reason: '$size $x left hood',
          );
          expect(
            rig.head.dx + hood,
            lessThanOrEqualTo(size.width),
            reason: '$size $x right hood',
          );
        }
        scene.dispose();
      }
    },
  );
  test(
    'shared Cobra spine cache follows pose changes and relayouts at the same clock time',
    () {
      final scene = GameSceneClock()..viewport = const Size(390, 300);
      scene.update({
        'robot': 'cobra',
        'arena': false,
        'demonstration': true,
        'sound': false,
        'action': 'idle',
        'combatAction': 'idle',
        'phase': 'workshop',
        'event': 'spine-cache',
      });
      scene.advance(0);
      final a = scene.cobraRig(scene.player);
      expect(identical(a, scene.cobraRig(scene.player)), true);
      scene.player.pose.extra['cobraLunge'] = 1;
      final b = scene.cobraRig(scene.player);
      expect(
        (b.strike - scene.cobraAim(scene.player)).distance,
        lessThan(.001),
      );
      expect((b.head - a.head).distance, greaterThan(20));
      scene.viewport = const Size(844, 390);
      final c = scene.cobraRig(scene.player);
      expect(
        (c.strike - scene.cobraAim(scene.player)).distance,
        lessThan(.001),
      );
      expect((c.head - b.head).distance, greaterThan(20));
      scene.dispose();
    },
  );
  test(
    'Cobra arena uses its body without a stock gun and fires only an actual mount',
    () {
      for (final opponent in [false, true]) {
        for (final mounted in [false, true]) {
          final scene = GameSceneClock()..viewport = const Size(844, 390);
          scene.update({
            'robot': opponent ? 'titan' : 'cobra',
            'enemy': opponent ? 'cobra' : 'titan',
            'arena': true,
            'sound': false,
            'phase': opponent ? 'enemy-flight' : 'flight',
            'action': 'attack',
            'combatAction': 'attack',
            'enemyAction': 'attack',
            'enemyCombatAction': 'attack',
            'equipped': mounted ? ['laser'] : [],
            'enemyEquipped': mounted ? ['laser'] : [],
            'weapon': 'laser',
            'enemyWeapon': 'laser',
            'event': 'mounted-$opponent-$mounted',
          });
          scene.advance(0);
          scene.advance(.3);
          expect(scene.visibleShot, mounted);
          scene.dispose();
        }
      }
    },
  );
  test(
    'Cobra mounted release and three crush beats remain synchronized and muted history is not replayed',
    () {
      final cues = <RobotAudioCue>[];
      final scene = GameSceneClock(onCharacterCue: cues.add)
        ..viewport = const Size(390, 300);
      addTearDown(scene.dispose);
      scene.update({
        'robot': 'cobra',
        'arena': false,
        'demonstration': true,
        'sound': true,
        'phase': 'workshop',
        'action': 'idle',
        'combatAction': 'idle',
        'weapon': 'laser',
        'equipped': ['laser'],
        'event': 'cobra-sound',
      });
      void run(double seconds) {
        for (var i = 0; i < (seconds * 120).ceil(); i++) {
          scene.advance(1 / 120);
        }
      }

      scene.advance(0);
      scene.showcase('attack');
      run(.30);
      expect(cues.where((c) => c.name == 'laser'), isEmpty);
      run(.20);
      expect(cues.where((c) => c.name == 'laser').length, 1);
      expect(scene.player.pose.weapon, 'laser');
      run(1.5);
      expect(cues.where((c) => c.name == 'cobra_bite').length, 1);
      cues.clear();
      scene.showcase('ultimate');
      run(5.3);
      expect(cues.where((c) => c.name == 'cobra_crush').length, 3);
      expect(cues.where((c) => c.name == 'laser'), isEmpty);
      cues.clear();
      scene.audio.muted = true;
      scene.showcase('ultimate');
      run(5.3);
      scene.audio.muted = false;
      run(.2);
      expect(cues, isEmpty);
    },
  );
  test(
    'Cobra part cache stays bounded through animation and releases on pressure',
    () {
      clearCobraModelCaches();
      warmCobraModel();
      final recordings = cobraModelCacheStats['recordings'];
      for (var i = 0; i < 120; i++) {
        final pose = GamePose(i / 60);
        applyCobraPose(pose, 'ultimate', i / 120);
        final rig = sampleCobraRig(
          pose,
          const Offset(90, 150),
          const Offset(310, 130),
          .7,
          1,
        );
        final recorder = ui.PictureRecorder(), c = Canvas(recorder);
        drawCobraBody(c, rig, pose, behind: true);
        drawCobraBody(c, rig, pose, behind: false);
        drawCobraHead(c, rig, pose);
        recorder.endRecording().dispose();
      }
      expect(cobraModelCacheStats['recordings'], recordings);
      expect(cobraModelCacheStats['rasterBytes'], lessThan(8 * 1024 * 1024));
      clearCobraModelCaches();
      expect(cobraModelCacheStats['rasterBytes'], 0);
      warmCobraModel();
      expect(cobraModelCacheStats['parts'], 6);
    },
  );
  test(
    'Cobra moves independent finite mechanical channels for all eighteen actions',
    () {
      expect(cobraActionSeconds.length, 18);
      for (final action in cobraActionSeconds.keys) {
        final changed = <String>{};
        Map<String, double>? before;
        for (var i = 0; i <= 120; i++) {
          final pose = GamePose(0);
          applyCobraPose(pose, action, i / 120, clock: i / 60);
          final channels = Map<String, double>.fromEntries(
            pose.extra.entries.where((e) => e.key.startsWith('cobra')),
          );
          expect(
            channels.values.every((v) => v.isFinite),
            true,
            reason: action,
          );
          if (before != null)
            for (final k in channels.keys) {
              if ((channels[k]! - before[k]!).abs() > .00001) changed.add(k);
            }
          before = channels;
          for (final facing in [-1.0, 1.0]) {
            final rig = sampleCobraRig(
              pose,
              const Offset(150, 190),
              const Offset(620, 140),
              .8,
              facing,
              clock: i / 60,
            );
            expect(rig.links.length, 56);
            expect(
              rig.links.every(
                (l) =>
                    l.position.dx.isFinite &&
                    l.position.dy.isFinite &&
                    l.angle.isFinite,
              ),
              true,
            );
          }
        }
        expect(changed.length, greaterThanOrEqualTo(2), reason: action);
      }
    },
  );
  test(
    'constriction is the continuous body around the live target, with real depth',
    () {
      for (final target in [const Offset(260, 150), const Offset(750, 150)]) {
        final pose = GamePose(0);
        applyCobraPose(pose, 'ultimate', .87);
        final rig = sampleCobraRig(pose, const Offset(130, 220), target, .7, 1);
        expect(rig.wrap, 1);
        expect(rig.links.any((l) => l.behind), true);
        expect(rig.links.any((l) => !l.behind), true);
        expect(
          rig.links.every((l) => (l.position - target).distance < 120),
          true,
        );
        expect(rig.pressure, greaterThan(.5));
        final skill = GamePose(0);
        applyCobraPose(skill, 'special', .9);
        expect(skill.extra['cobraWrap'], 0);
        expect(skill.extra['cobraLunge'], 0);
      }
    },
  );
  test('bite and tail whip contact different ends of the same spine', () {
    const target = Offset(620, 170), origin = Offset(150, 220);
    for (final action in ['attack', 'quick']) {
      final pose = GamePose(0);
      applyCobraPose(pose, action, .9);
      final rig = sampleCobraRig(pose, origin, target, .8, 1);
      if (action == 'attack')
        expect((rig.strike - target).distance, lessThan(.001));
      else
        expect((rig.links.first.position - target).distance, lessThan(.001));
    }
  });
  test('export native Cobra showroom with a real reactive opponent', () async {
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
    for (var row = 0; row < actions.length; row++)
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
        final scene = GameSceneClock()..viewport = const Size(390, 300);
        scene.update({
          'robot': 'cobra',
          'enemy': 'titan',
          'arena': false,
          'demonstration': true,
          'sound': false,
          'reducedEffects': true,
          'phase': 'workshop',
          'action': 'idle',
          'combatAction': 'idle',
          'event': 'cobra-native-review',
        });
        scene.advance(0);
        scene.showcase(actions[row]);
        scene.advance(0);
        scene.advance(cobraActionSeconds[actions[row]]! * phases[col]);
        expect(scene.cobraOpponentVisible, true);
        GameEffectsPainter(scene).paint(canvas, const Size(390, 300));
        scene.dispose();
        canvas.restore();
      }
    final picture = recorder.endRecording(),
        image = await picture.toImage(1950, 3600);
    final originalCodec = await ui.instantiateImageCodec(
      File('../../docs/cobra-v46/all-actions.png').readAsBytesSync(),
    );
    final original = (await originalCodec.getNextFrame()).image;
    final beforePixels = (await original.toByteData())!.buffer.asUint8List();
    final afterPixels = (await image.toByteData())!.buffer.asUint8List();
    expect(afterPixels.length, beforePixels.length);
    var differences = 0;
    for (var i = 0; i < beforePixels.length; i++) {
      if (beforePixels[i] != afterPixels[i]) differences++;
    }
    expect(
      differences,
      0,
      reason: 'Cobra v46 sixty approved frames must remain pixel-identical',
    );
    original.dispose();
    originalCodec.dispose();
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    final out = Directory('../../.cache/octopus-v47/cobra-regression')
      ..createSync(recursive: true);
    File(
      '${out.path}/all-actions.png',
    ).writeAsBytesSync(png.buffer.asUint8List());
    image.dispose();
    picture.dispose();
    backdrop.dispose();
    codec.dispose();
    expect(cobraModelCacheStats['parts'], 6);
    expect(
      cobraModelCacheStats['rasterBytes'],
      lessThan(cobraModelCacheStats['budgetBytes']!),
    );
  });
}
