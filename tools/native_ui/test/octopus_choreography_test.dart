import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flet_rive/src/robot/game_motion.dart';
import 'package:flet_rive/src/robot/octopus_motion.dart';
import 'package:flet_rive/src/game_scene.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'practice feedback tracks all eight contacts and the collapse sound beat',
    () {
      for (final beat in octopusComboBeats) {
        final frame = applyOctopusPose(GamePose(0), 'quick', beat);
        expect(frame.discharge, 1);
      }
      final hit = applyOctopusPose(GamePose(0), 'ultimate', .88);
      expect(hit.discharge, greaterThan(.85));
      expect(octopusWhipPulse(.82), 1);
      expect(octopusCollapsePulse(1), 0);
      expect(applyOctopusPose(GamePose(0), 'ultimate', .60).discharge, 0);
    },
  );
  test(
    'quick has eight ordered contacts, each on a distinct live tentacle',
    () {
      expect(octopusComboArms.toSet().length, 8);
      for (var beat = 0; beat < 8; beat++) {
        final p = GamePose(0);
        applyOctopusPose(p, 'quick', octopusComboBeats[beat]);
        expect(p.extra['octCombo$beat'], 1);
        final rig = sampleOctopusRig(
          p,
          const Offset(120, 220),
          const Offset(650, 150),
          .7,
          1,
        );
        expect(
          (rig.arms[octopusComboArms[beat]].tip - rig.target).distance,
          lessThan(41),
        );
      }
    },
  );
  test('pressure jaws open vertically, close on the foe, then retract', () {
    const o = Offset(200, 230), target = Offset(650, 150);
    final p = GamePose(0);
    applyOctopusPose(p, 'attack', .42);
    final wind = sampleOctopusRig(p, o, target, .7, 1);
    expect(wind.arms[4].tip.dy - wind.arms[5].tip.dy, greaterThan(100));
    applyOctopusPose(p, 'attack', .84);
    final hit = sampleOctopusRig(p, o, target, .7, 1);
    for (final i in [4, 5]) {
      expect((octopusPressContact(hit, p, i) - target).distance, lessThan(10));
      expect(octopusArmForce(p, i), 1);
    }
    applyOctopusPose(p, 'attack', 1);
    expect(p.extra['octWindup'], 0);
    expect(p.extra['octStrike'], 0);
  });
  test(
    'swarm spirals, compresses on the live foe, returns continuously and mirrors',
    () {
      for (final facing in [-1.0, 1.0]) {
        final p = GamePose(0);
        applyOctopusPose(p, 'ultimate', .8);
        final rig = sampleOctopusRig(
          p,
          const Offset(600, 220),
          Offset(600 + 450 * facing, 140),
          .65,
          facing,
        );
        var largestStep = 0.0;
        for (var j = 460; j < 1000; j++) {
          for (var i = 0; i < 8; i++) {
            largestStep = math.max(
              largestStep,
              (octopusDroneAt(rig, (j + 1) / 1000, i) -
                      octopusDroneAt(rig, j / 1000, i))
                  .distance,
            );
          }
        }
        expect(largestStep, lessThan(19));
        final wide = octopusDrones(rig, .76), tight = octopusDrones(rig, .90);
        expect(
          tight.fold<double>(0, (a, b) => a + (b - rig.target).distance),
          lessThan(
            wide.fold<double>(0, (a, b) => a + (b - rig.target).distance) * .55,
          ),
        );
        for (var i = 0; i < 8; i++) {
          expect(
            (octopusDroneAt(rig, 1, i) - rig.arms[i].tip).distance,
            lessThan(.001),
          );
        }
      }
    },
  );
  test(
    'new geometry channels invalidate the shared rig cache at the same clock',
    () {
      final s = GameSceneClock()..viewport = const Size(390, 300);
      s.update({
        'robot': 'octopus',
        'arena': false,
        'demonstration': true,
        'phase': 'workshop',
        'action': 'idle',
        'combatAction': 'idle',
        'sound': false,
        'event': 'cache-v48',
      });
      s.advance(0);
      var previous = s.octopusRig(s.player);
      for (final key in [
        'octWindup',
        'octAnchor',
        'octRotor',
        'octScissor',
        'octPress',
        'octGuardRecoil',
        for (var i = 0; i < 8; i++) 'octCombo$i',
      ]) {
        s.player.pose.extra[key] = 1;
        final now = s.octopusRig(s.player);
        expect(identical(previous, now), false, reason: key);
        previous = now;
      }
      s.dispose();
    },
  );
}
