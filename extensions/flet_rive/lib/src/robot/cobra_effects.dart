import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'cobra_motion.dart';
import 'volt_motion.dart' show VoltFrame;

/// Residual magnetic bands explain the existing two-turn movement lock after
/// the serpent has returned home; they follow the affected fighter, not a marker.
void paintCobraLock(Canvas c, Offset target, double s, double clock) {
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3 * s
    ..color = const Color(
      0xFF8FFFD2,
    ).withValues(alpha: .55 + .15 * math.sin(clock * 4));
  for (var i = 0; i < 2; i++) {
    final center = target + Offset(0, 40 + i * 33.0) * s;
    c.drawOval(
      Rect.fromCenter(center: center, width: 105 * s, height: 22 * s),
      p,
    );
    c.drawLine(center + Offset(-24, -7) * s, center + Offset(-18, 8) * s, p);
    c.drawLine(center + Offset(24, -7) * s, center + Offset(18, 8) * s, p);
  }
}

void paintCobraEffects(
  Canvas c,
  VoltFrame frame,
  GamePose pose,
  CobraRig rig,
  Offset target,
  Offset face,
  double floor, {
  bool reduced = false,
}) {
  final s = rig.scale, t = frame.t;
  const green = Color(0xFF79FFD0),
      white = Color(0xFFE0FFF2),
      amber = Color(0xFFFFCD78);
  final p = Paint()..strokeCap = StrokeCap.round;
  void line(Offset a, Offset b, Color color, double width, [double alpha = 1]) {
    c.drawLine(
      a,
      b,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * s
        ..color = color.withValues(alpha: unit(alpha))
        ..shader = null,
    );
  }

  void ring(
    Offset at,
    double rx,
    double ry,
    Color color,
    double alpha, {
    double width = 2,
  }) {
    c.drawOval(
      Rect.fromCenter(center: at, width: rx * 2 * s, height: ry * 2 * s),
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * s
        ..color = color.withValues(alpha: unit(alpha))
        ..shader = null,
    );
  }

  void sparks(Offset at, double strength) {
    for (var i = 0; i < (reduced ? 4 : 10); i++) {
      final a = i * math.pi * 2 / 10 + t * 3,
          v = Offset(math.cos(a), math.sin(a));
      line(
        at + v * (7 + strength * 12) * s,
        at + v * (16 + strength * 27) * s,
        i.isEven ? white : amber,
        2,
        strength,
      );
    }
    ring(
      at,
      10 + strength * 24,
      10 + strength * 24,
      white,
      strength,
      width: 2.8,
    );
  }

  if (frame.charge > .01) {
    for (var i = 1; i <= 3; i++) {
      final at = rig.links[rig.links.length - i * 6].position;
      ring(
        at,
        14 + 5.0 * i,
        9 + 3.0 * i,
        green,
        frame.charge * .40,
        width: 1.5,
      );
    }
    for (final side in [-1, 1]) {
      line(
        rig.head + Offset(side * 42, -16) * s,
        rig.head + Offset(side * 66, -32) * s,
        white,
        2,
        frame.charge * .8,
      );
    }
  }
  if (frame.action == 'special' && t >= .42 && t <= .98) {
    final u = smooth((t - .42) / .48),
        from = rig.head + Offset(44 * rig.facing, 19) * s;
    final at =
        Offset.lerp(from, face, u)! +
        Offset(0, -math.sin(u * math.pi) * 34 * s);
    if (t < .90) {
      for (var i = 0; i < (reduced ? 2 : 5); i++) {
        final v = (u - i * .035).clamp(0.0, 1.0);
        final q =
            Offset.lerp(from, face, v)! +
            Offset(0, -math.sin(v * math.pi) * 34 * s);
        c.drawCircle(
          q,
          (8 - i * .9) * s,
          p
            ..style = PaintingStyle.fill
            ..color = green.withValues(alpha: .65 - i * .1),
        );
      }
      c.drawCircle(at, 4 * s, p..color = white);
    } else {
      final hit = pulse(t, .89, 1);
      sparks(face, hit);
      ring(target + Offset(0, 40 * s), 56, 15, green, hit, width: 4);
      for (var i = 0; i < (reduced ? 3 : 7); i++) {
        final a = i * 1.9,
            point =
                face +
                Offset(math.cos(a) * 25, math.sin(a) * 24 + 55 * (t - .9)) * s;
        line(point, point + Offset(2, 12) * s, green, 3, hit);
      }
    }
  }
  if ({'attack', 'quick'}.contains(frame.action) && frame.discharge > .01) {
    sparks(target, frame.discharge);
  }
  if (frame.action == 'ultimate' && rig.wrap > .25) {
    final pressure = rig.pressure;
    // Pressure ripples stay on the trapped chassis, never become a ground wave.
    for (var i = 0; i < 3; i++) {
      final at = target + Offset(0, (i - 1) * 41) * s;
      ring(
        at,
        77 - 8 * pressure,
        18,
        green,
        rig.wrap * (.15 + .65 * pressure),
        width: 2 + 3 * pressure,
      );
    }
    if (pressure > .01) {
      sparks(target + Offset(0, -30) * s, pressure * .8);
      for (var i = 0; i < (reduced ? 3 : 8); i++) {
        final a = i * 2.37;
        final q =
            target +
            Offset(math.cos(a) * 92, math.sin(a) * 61 + pressure * 12) * s;
        c.drawRect(
          Rect.fromCenter(center: q, width: 5 * s, height: 3 * s),
          p
            ..style = PaintingStyle.fill
            ..color = _metal(i).withValues(alpha: pressure),
        );
      }
    }
  }
  if (frame.shield > .02) {
    final center = rig.head + Offset(-18 * rig.facing, 64) * s;
    ring(center, 91, 102, green, frame.shield * .5, width: 3);
    c.drawArc(
      Rect.fromCenter(center: center, width: 178 * s, height: 204 * s),
      -.95,
      1.9,
      false,
      p
        ..color = white.withValues(alpha: frame.shield * .9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * s,
    );
    for (var i = 0; i < 5; i++) {
      final at = center + Offset(rig.facing * 68, -52 + i * 25.0) * s;
      line(
        at,
        at + Offset(rig.facing * 13, -5) * s,
        green,
        3,
        frame.shield * .8,
      );
    }
  }
  if (frame.trail > .01) {
    for (var i = 0; i < (reduced ? 3 : 7); i++) {
      final link = rig.links[7 + i * 6];
      line(
        link.position + Offset(25 * rig.facing, 6) * s,
        link.position + Offset(65 * rig.facing, 8) * s,
        green,
        2.2,
        frame.trail * (.6 - i * .06),
      );
    }
  }
  if (frame.smoke > .01) {
    for (var i = 0; i < (reduced ? 3 : 6); i++) {
      final u = (t * 1.8 + i / 6) % 1,
          point = rig.head + Offset(-28 + i * 10, -34 - u * 63) * s;
      c.drawCircle(
        point,
        (4 + u * 11) * s,
        p
          ..style = PaintingStyle.fill
          ..color = const Color(
            0xFFB4CFCA,
          ).withValues(alpha: frame.smoke * (1 - u) * .4),
      );
    }
  }
  if (frame.sparks > .01)
    sparks(rig.head + Offset(-42, -35) * s, frame.sparks * .4);
}

Color _metal(int i) =>
    i.isEven ? const Color(0xFFCDDCE0) : const Color(0xFFFFD784);
