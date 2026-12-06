import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'cobra_motion.dart';
import 'cobra_acid.dart';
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
  bool preview = false,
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
  if (frame.action == 'special' && t >= .42 && t <= 1) {
    final u = unit((t - .42) / .44), from = cobraMouth(rig, pose);
    Offset point(double v) =>
        Offset.lerp(from, face, v)! +
        Offset(0, -math.sin(v * math.pi) * 65 * s);
    final at = point(u);
    if (t < .86) {
      final left = <Offset>[], right = <Offset>[];
      const steps = 12;
      for (var i = 0; i <= steps; i++) {
        final f = i / steps, v = (u - .26 * (1 - f)).clamp(0.0, 1.0);
        final q = point(v),
            d =
                point((v + .005).clamp(0.0, 1.0)) -
                point((v - .005).clamp(0.0, 1.0));
        final n = d.distance < .001
            ? const Offset(0, 1)
            : Offset(-d.dy, d.dx) / d.distance;
        final w =
            (3 + 18 * math.sin(f * math.pi / 2)) *
            (1 + .12 * math.sin(i * 2.1 + t * 53)) *
            s;
        left.add(q + n * w);
        right.add(q - n * w);
      }
      final blob = Path()..addPolygon([...left, ...right.reversed], true);
      c.drawPath(
        blob,
        p
          ..style = PaintingStyle.fill
          ..color = const Color(0xFF518522),
      );
      c.drawPath(
        blob,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * s
          ..color = cobraAcidColor,
      );
      c.drawOval(
        Rect.fromCenter(center: at, width: 42 * s, height: 35 * s),
        p
          ..style = PaintingStyle.fill
          ..color = cobraAcidColor,
      );
      c.drawOval(
        Rect.fromCenter(
          center: at + Offset(-4, -6) * s,
          width: 18 * s,
          height: 7 * s,
        ),
        p..color = white.withValues(alpha: .85),
      );
      for (var i = 0; i < (reduced ? 3 : 7); i++) {
        final v = (u - .04 - i * .028).clamp(0.0, 1.0);
        final q =
            point(v) +
            Offset(
                  math.sin(i * 2.4) * 11,
                  (i.isEven ? -1 : 1) * (15 + i * 3.0),
                ) *
                s;
        c.drawCircle(
          q,
          (3.5 + i % 3) * s,
          p..color = cobraAcidColor.withValues(alpha: .8),
        );
      }
      final expel = pulse(t, .42, .60);
      for (final side in [-1, 1]) {
        line(
          from + Offset(0, side * 6) * s,
          from + Offset(25 * rig.facing, side * 16) * s,
          cobraAcidColor,
          4,
          expel,
        );
      }
    } else {
      final hit = 1 - smooth((t - .86) / .14);
      c.drawOval(
        Rect.fromCenter(
          center: face + Offset(0, 12 * (1 - hit)) * s,
          width: 75 * s,
          height: 52 * s,
        ),
        p
          ..style = PaintingStyle.fill
          ..color = cobraAcidColor.withValues(alpha: hit * .34),
      );
      for (var i = 0; i < (reduced ? 7 : 12); i++) {
        final a = i * 2.4, dir = Offset(math.cos(a), math.sin(a));
        final q =
            face +
            dir * (20 + 55 * (1 - hit)) * s +
            Offset(0, 22 * (1 - hit)) * s;
        line(face + dir * 12 * s, q, cobraAcidColor, 5.0 - i % 3, hit * .85);
        c.drawCircle(
          q,
          (4 + i % 3) * s,
          p
            ..style = PaintingStyle.fill
            ..color = cobraAcidColor.withValues(alpha: hit),
        );
      }
      for (var i = 0; i < 4; i++) {
        final q =
            face + Offset(-25 + i * 17.0, 20 + (1 - hit) * (25 + i * 7)) * s;
        line(
          q,
          q + Offset(0, 10 + 10 * (1 - hit)) * s,
          cobraAcidColor,
          4,
          hit * .8,
        );
      }
      ring(
        face,
        30 + 45 * (1 - hit),
        24 + 25 * (1 - hit),
        white,
        hit * .5,
        width: 2,
      );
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
    final shield = frame.shield,
        center = rig.origin + Offset(15 * rig.facing, 0) * s;
    final hit = math.max(frame.shieldHit, preview ? pulse(t, .52, .74) : 0.0);
    final rx = 180 * shield, ry = 155 * shield;
    c.drawOval(
      Rect.fromCenter(center: center, width: rx * 2 * s, height: ry * 2 * s),
      p
        ..style = PaintingStyle.fill
        ..color = green.withValues(alpha: .06 * shield + .1 * hit),
    );
    ring(center, rx, ry, green, shield * .85, width: 4 + 3 * hit);
    ring(center, rx - 9, ry - 9, white, shield * .45, width: 1.7);
    for (var i = 0; i < 7; i++) {
      final a = -1.28 + i * .425,
          deploy =
              smooth((t - .035 - i * .018) / .23) *
              (1 - smooth((t - .84) / .16));
      final at =
          center +
          Offset(rig.facing * 180 * math.cos(a), 155 * math.sin(a)) *
              s *
              deploy;
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(a * rig.facing);
      c.scale(s * deploy, s * deploy);
      final plate = Path()
        ..addPolygon(const [
          Offset(-11, -25),
          Offset(8, -30),
          Offset(18, -13),
          Offset(17, 20),
          Offset(-4, 29),
          Offset(-14, 11),
        ], true);
      c.drawPath(
        plate,
        p
          ..style = PaintingStyle.fill
          ..color = const Color(0xE52E5351),
      );
      c.drawPath(
        plate,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = green,
      );
      c.drawLine(
        const Offset(5, -17),
        const Offset(7, 16),
        p
          ..strokeWidth = 4
          ..color = white.withValues(alpha: .7 + .3 * hit),
      );
      c.restore();
    }
    for (var i = 0; i < 4; i++) {
      final v = ((t * 2 + i / 4) % 1) * 2 - 1, y = v * 132;
      final width = math.sqrt(math.max(0.0, 1 - v * v)) * 158;
      line(
        center + Offset(-width, y) * s,
        center + Offset(width, y) * s,
        green,
        1.5,
        shield * .32,
      );
    }
    if (hit > .01) {
      final at = center + Offset(rig.facing * (180 - 8 * hit), -5) * s;
      sparks(at, hit);
      ring(at, 12 + 25 * (1 - hit), 20 + 38 * (1 - hit), white, hit, width: 3);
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
