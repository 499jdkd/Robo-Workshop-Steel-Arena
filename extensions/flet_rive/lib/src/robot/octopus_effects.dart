import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'volt_motion.dart' show VoltFrame;
import 'octopus_motion.dart';
import 'octopus_model.dart';
import 'octopus_choreography.dart';

void paintOctopusEffects(
  Canvas c,
  VoltFrame frame,
  GamePose pose,
  OctopusRig rig, {
  bool reduced = false,
  bool preview = false,
}) {
  final s = rig.scale, t = frame.t, p = Paint()..strokeCap = StrokeCap.round;
  double f(String key) => pose.extra[key] ?? 0;
  void line(Offset a, Offset b, Color color, double width, [double alpha = 1]) {
    c.drawLine(
      a,
      b,
      p
        ..shader = null
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * s
        ..color = color.withValues(alpha: unit(alpha)),
    );
  }

  void flash(Offset at, double energy) {
    if (energy <= .005) return;
    for (var i = 0; i < (reduced ? 5 : 10); i++) {
      final a = i * 2.4 + t * 3, dir = Offset(math.cos(a), math.sin(a));
      line(
        at + dir * (7 + energy * 8) * s,
        at + dir * (24 + energy * 62) * s,
        i.isEven ? const Color(0xFFF5F5FF) : octopusAmber,
        3.0,
        energy,
      );
    }
    for (final side in [-1, 1]) {
      line(
        at + Offset(-12, side * 11.0) * s,
        at + Offset(13, side * 2.0) * s,
        octopusAmber,
        3.5,
        energy,
      );
    }
  }

  final repair = f('octRepair');
  if (repair > .01) {
    final indices = frame.action == 'ultimate' ? const <int>[] : [0, 1];
    for (final i in indices) {
      final from = rig.arms[i].tip;
      line(from, rig.core, octopusCyan, 1.8, repair * .45);
      for (var j = 0; j < (reduced ? 2 : 4); j++) {
        final u = (rig.clock * .65 + j / 4 + i * .09) % 1;
        final at = Offset.lerp(from, rig.core, u)!;
        c.drawRect(
          Rect.fromCenter(center: at, width: 5 * s, height: 3 * s),
          p
            ..style = PaintingStyle.fill
            ..color = octopusCyan.withValues(alpha: repair),
        );
      }
    }
    for (var i = 0; i < 4; i++) {
      final u = (rig.clock * .65 + i * .25) % 1,
          at = rig.core + Offset((i - 1.5) * 22, -25 - 90 * u) * s;
      line(
        at + Offset(-4, 0) * s,
        at + Offset(4, 0) * s,
        octopusCyan,
        1.8,
        repair * (1 - u),
      );
      line(
        at + Offset(0, -4) * s,
        at + Offset(0, 4) * s,
        octopusCyan,
        1.8,
        repair * (1 - u),
      );
    }
    for (final side in [-1, 1]) {
      final weld =
          rig.origin +
          Offset(side * 46.0, -66 + 19 * math.sin(rig.clock * 4)) * s;
      for (var i = 0; i < 3; i++) {
        line(
          weld,
          weld + Offset(side * (9 + i * 6), -9 + i * 8.0) * s,
          i == 1 ? octopusCyan : octopusAmber,
          1.4,
          repair * (.4 + .3 * math.sin(rig.clock * 11 + i)),
        );
      }
    }
  }
  if (frame.action == 'special' && f('octCut') > .05) {
    final cut = f('octCut'), at = rig.target;
    for (final i in [4, 5, 6, 7]) {
      line(rig.arms[i].tip, at, octopusAmber, 14, cut * .26);
      line(rig.arms[i].tip, at, octopusAmber, 6, cut);
      line(rig.arms[i].tip, at, const Color(0xFFFFEDBA), 2.3, cut);
    }
    final jaws = [
      rig.arms[4].tip,
      rig.arms[6].tip,
      rig.arms[7].tip,
      rig.arms[5].tip,
    ];
    final framePath = Path()..addPolygon(jaws, true);
    c.drawPath(
      framePath,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8 * s
        ..color = octopusAmber.withValues(alpha: cut * .24),
    );
    c.drawPath(
      framePath,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8 * s
        ..color = const Color(0xFFFFE6B8).withValues(alpha: cut),
    );
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(s, s);
    c.rotate(rig.clock * 19);
    c.drawCircle(
      Offset.zero,
      34 * cut,
      p
        ..style = PaintingStyle.fill
        ..color = const Color(0xFF211D35),
    );
    c.drawCircle(
      Offset.zero,
      32 * cut,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = octopusAmber,
    );
    for (var i = 0; i < 10; i++) {
      c.rotate(math.pi / 5);
      c.drawRect(
        Rect.fromLTWH(29 * cut, -4, 15 * cut, 8),
        p
          ..style = PaintingStyle.fill
          ..color = const Color(0xFFDBDAE9),
      );
    }
    for (var i = 0; i < 3; i++) {
      c.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: (48 + 8 * i) * cut),
        i * 2.1,
        1.2,
        false,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = (4 - i).toDouble()
          ..color = octopusAmber.withValues(alpha: cut * .75),
      );
    }
    c.restore();
    flash(at, cut * (.55 + .3 * math.sin(t * 78)));
  }
  paintOctopusChoreography(
    c,
    frame,
    pose,
    rig,
    reduced: reduced,
    preview: preview,
  );
  if (frame.trail > .01) {
    final nozzle = rig.origin + Offset(75 * rig.facing, 42) * s;
    for (var i = 0; i < (reduced ? 4 : 8); i++) {
      final u = (t * 1.8 + i * .11) % 1;
      c.drawOval(
        Rect.fromCenter(
          center: nozzle + Offset(rig.facing * (10 + u * 86), u * 22 - 9) * s,
          width: (16 + 25 * u) * s,
          height: (14 + 17 * u) * s,
        ),
        p
          ..style = PaintingStyle.fill
          ..color = const Color(
            0xFF44365E,
          ).withValues(alpha: frame.trail * (1 - u) * .45),
      );
    }
    for (var i = 0; i < 3; i++) {
      line(
        nozzle + Offset(0, i * 9.0) * s,
        nozzle + Offset(55 * rig.facing, i * 13.0 - 5) * s,
        octopusCyan,
        2,
        frame.trail * .7,
      );
    }
  }
  if (frame.smoke > .01) {
    for (var i = 0; i < (reduced ? 3 : 6); i++) {
      final u = (t * 1.4 + i * .17) % 1,
          at = rig.core + Offset(-32 + i * 13.0, -20 - 75 * u) * s;
      c.drawCircle(
        at,
        (5 + 13 * u) * s,
        p
          ..style = PaintingStyle.fill
          ..color = const Color(
            0xFFB4B5CB,
          ).withValues(alpha: frame.smoke * (1 - u) * .35),
      );
    }
  }
  if (frame.sparks > .01) {
    flash(rig.core, frame.sparks * .45);
  }
}
