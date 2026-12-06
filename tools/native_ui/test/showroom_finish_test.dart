import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flet_rive/src/game_scene.dart';
import 'package:flet_rive/src/robot/robot_audio.dart';
import 'package:flet_rive/src/robot/showroom_finish.dart';
import 'package:flet_rive/src/robot/showroom_target.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  void run(GameSceneClock s, double seconds) {
    for (var i = 0; i < (seconds * 60).ceil(); i++) {
      s.advance(1 / 60);
    }
  }

  GameSceneClock create(
    String id,
    List<RobotAudioCue> cues, {
    bool arena = false,
    bool demo = true,
    bool enabled = true,
  }) {
    final s = GameSceneClock(onCharacterCue: cues.add)
      ..viewport = const Size(390, 300);
    s.update({
      'robot': id,
      'enemy': 'titan',
      'arena': arena,
      'demonstration': demo,
      'showroomFinishers': enabled,
      'sound': true,
      'event': 'test-$id',
      'phase': 'workshop',
      'action': 'idle',
      'combatAction': 'idle',
    });
    s.advance(0);
    addTearDown(s.dispose);
    return s;
  }

  test(
    'four offensive actions have different mechanical deaths and full reconstruction',
    () {
      final d = ShowroomFinishState();
      for (final action in ['attack', 'quick', 'special', 'ultimate']) {
        d.begin(action, 10, 1);
        expect(d.sample(10.9).intact, true);
        expect(d.pollCues(10.9), isEmpty);
        expect(d.sample(11.02).destroyed, true);
        expect(
          d.pollCues(11.02).single,
          action == 'ultimate' ? 'showroom_blast' : 'showroom_break',
        );
        expect(d.pollCues(11.5), isEmpty);
        expect(d.sample(12.8).phase, ShowroomTargetPhase.debris);
        expect(d.pollCues(13.2).single, 'showroom_rebuild');
        expect(d.sample(13.2).rebuilding, true);
        expect(d.sample(14.26).phase, ShowroomTargetPhase.ready);
        expect(d.pollCues(20), isEmpty);
      }
    },
  );
  test(
    'eight parts remain finite, bounce, and converge exactly to their sockets',
    () {
      for (final action in ['attack', 'quick', 'special', 'ultimate']) {
        final d = ShowroomFinishState()..begin(action, 0, 0);
        var distance = 0.0;
        for (var n = 0; n < 325; n++) {
          final frame = d.sample(n / 100);
          for (var i = 0; i < 8; i++) {
            final p = sampleShowroomPiece(frame, i);
            expect(
              [
                p.offset.dx,
                p.offset.dy,
                p.rotation,
                p.scale,
              ].every((v) => v.isFinite),
              true,
            );
            expect(p.scale, greaterThan(.7));
            distance = math.max(distance, p.offset.distance);
            final reduced = sampleShowroomPiece(frame, i, reduced: true);
            expect(reduced.offset.distance.isFinite, true);
          }
        }
        expect(distance, greaterThan(50));
        for (var i = 0; i < 8; i++) {
          final p = sampleShowroomPiece(d.sample(3.24999), i);
          expect(p.offset.distance, lessThan(.001));
          expect(p.rotation.abs(), lessThan(.001));
        }
      }
    },
  );
  test(
    'all 32 previews destroy their target once, without any combat callback',
    () {
      for (final id in robotVoices.keys) {
        final cues = <RobotAudioCue>[], s = create(id, cues);
        expect(s.showroomEnabled, true, reason: id);
        expect(s.showroomAim.dx, greaterThan(s.player.center), reason: id);
        for (final action in ['attack', 'special', 'ultimate']) {
          cues.clear();
          s.showcase(action);
          final at = s.showroom.impactAt;
          run(s, at - s.clock + .05);
          expect(
            s.showroom.sample(s.clock).destroyed,
            true,
            reason: '$id $action',
          );
          expect(cues.where((c) => c.channel == 'showroom:target').length, 1);
          run(s, 3.3);
          expect(s.showroom.sample(s.clock).intact, true);
          expect(cues.where((c) => c.name == 'showroom_rebuild').length, 1);
        }
      }
    },
  );
  test(
    'arena is a hard gate even when both demonstration flags arrive true',
    () {
      clearShowroomTargetCaches();
      final cues = <RobotAudioCue>[], s = create('octopus', cues, arena: true);
      s.showcase('ultimate');
      run(s, 12);
      expect(s.showroomEnabled, false);
      expect(s.showroom.action, isEmpty);
      expect(cues.where((c) => c.name.startsWith('showroom_')), isEmpty);
      expect(showroomTargetCacheStats['atlases'], 0);
    },
  );
  test('workshop and legacy preview retain their existing targets', () {
    for (final flags in [(false, true), (true, false)]) {
      final cues = <RobotAudioCue>[],
          s = create('octopus', cues, demo: flags.$1, enabled: flags.$2);
      s.showcase('attack');
      run(s, 5);
      expect(s.showroomEnabled, false);
      expect(s.showroom.action, isEmpty);
      expect(cues.where((c) => c.name.startsWith('showroom_')), isEmpty);
    }
  });
  test(
    'repeat, interrupt, mute, pause and navigation cannot leave a dead target behind',
    () {
      final cues = <RobotAudioCue>[], s = create('octopus', cues);
      s.showcase('attack');
      run(s, 1.3);
      expect(s.showroom.sample(s.clock).destroyed, true);
      final serial = s.showroom.serial;
      s.showcase('attack');
      expect(s.showroom.serial, serial + 1);
      expect(s.showroom.sample(s.clock).intact, true);
      s.suspended = true;
      final at = s.clock;
      run(s, 10);
      expect(s.clock, at);
      s.suspended = false;
      s.data['muted'] = true;
      run(s, 4.8);
      cues.clear();
      s.data['muted'] = false;
      run(s, 1);
      expect(cues.where((c) => c.name.startsWith('showroom_')), isEmpty);
      s.showcase('ultimate');
      run(s, 5.3);
      s.showcase('guard');
      expect(s.showroom.action, isEmpty);
      s.showcase('attack');
      run(s, 1.3);
      s.update({...s.data, 'robot': 'volt', 'event': 'next'});
      expect(s.showroom.action, isEmpty);
    },
  );
  test(
    'cached training duplicate is bounded and reused over repeated explosions',
    () {
      clearShowroomTargetCaches();
      warmShowroomTarget();
      final recordings = showroomTargetCacheStats['recordings'];
      for (var i = 0; i < 50; i++) {
        warmShowroomTarget();
      }
      expect(showroomTargetCacheStats['atlases'], 1);
      expect(showroomTargetCacheStats['recordings'], recordings);
      expect(
        showroomTargetCacheStats['rasterBytes'],
        lessThan(4 * 1024 * 1024),
      );
      clearShowroomTargetCaches();
      expect(showroomTargetCacheStats['rasterBytes'], 0);
    },
  );
}
