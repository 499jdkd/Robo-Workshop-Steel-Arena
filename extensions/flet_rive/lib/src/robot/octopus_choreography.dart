import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'volt_motion.dart' show VoltFrame;
import 'octopus_motion.dart';
import 'octopus_model.dart';

/// Authored mechanical action beats, independent from combat resolution.
void paintOctopusChoreography(
  Canvas c,
  VoltFrame frame,
  GamePose pose,
  OctopusRig rig, {
  bool reduced = false,
  bool preview = false,
}) {
  final fx = _KrakenFx(c, rig.scale), t = frame.t, s = rig.scale;
  double f(String key) => pose.extra[key] ?? 0;
  if (frame.action == 'attack') {
    final arm = rig.arms[5], force = f('octStrike'), wind = f('octWindup');
    fx.ribbon(arm.points, octopusAmber, math.max(force, wind * .55));
    if (wind > .02) {
      fx.ring(arm.tip, 23 + 9 * math.sin(t * 22), 23, octopusAmber, wind, 2.5);
      for (var i = 0; i < 3; i++) {
        final a = i * math.pi * 2 / 3 + t * 7;
        fx.line(
          arm.tip + Offset(math.cos(a), math.sin(a)) * 37 * s,
          arm.tip + Offset(math.cos(a), math.sin(a)) * 22 * s,
          octopusAmber,
          2,
          wind,
        );
      }
    }
    if (force > .1) {
      final at = rig.target;
      final sweep = Path()
        ..moveTo(at.dx - 76 * s * rig.facing, at.dy - 68 * s)
        ..quadraticBezierTo(
          at.dx + 90 * s * rig.facing,
          at.dy - 57 * s,
          at.dx + 39 * s * rig.facing,
          at.dy + 67 * s,
        );
      fx.path(sweep, octopusAmber, 14, force * .22);
      fx.path(sweep, const Color(0xFFFFE6B8), 3.2, force * .9);
      fx.impact(at, octopusWhipPulse(t), 8);
    }
  }
  if (frame.action == 'quick') {
    for (var beat = 0; beat < 8; beat++) {
      final force = f('octCombo$beat');
      if (force < .02) continue;
      final arm = rig.arms[octopusComboArms[beat]];
      fx.ribbon(arm.points, beat.isEven ? octopusAmber : octopusCyan, force);
      fx.impact(
        arm.tip,
        pulse(
          t,
          octopusComboBeats[beat] - .015,
          octopusComboBeats[beat] + .095,
        ),
        reduced ? 4 : 6,
      );
      final dir = Offset(math.cos(arm.toolAngle), math.sin(arm.toolAngle));
      fx.line(
        arm.tip - dir * 75 * s,
        arm.tip - dir * 12 * s,
        octopusAmber,
        3.5,
        force,
      );
    }
  }
  if (frame.shield > .01) {
    final power = frame.shield,
        hit = math.max(frame.shieldHit, preview ? pulse(t, .55, .73) : 0.0);
    final center =
        rig.origin +
        Offset((105 - 15 * f('octGuardRecoil')) * rig.facing, -60) * s;
    fx.fillOval(center, 87, 130, const Color(0xFF142443), power * .36);
    for (var i = 0; i < 8; i++) {
      final dock =
          smooth((t - .035 - i * .024) / .18) * (1 - smooth((t - .86) / .14));
      if (dock < .01) continue;
      final a = rig.arms[i].tip, b = rig.arms[(i + 1) % 8].tip;
      final spin = .24 * math.sin(rig.clock * 2.2 + i * .45) * (1 - dock);
      Offset blade(Offset p, double inset) {
        final q = (p - center) * inset;
        return center +
            Offset(
              q.dx * math.cos(spin) - q.dy * math.sin(spin),
              q.dx * math.sin(spin) + q.dy * math.cos(spin),
            );
      }

      final innerA = blade(a, .48 + .15 * (1 - dock)),
          innerB = blade(b, .48 + .15 * (1 - dock));
      final panel = Path()..addPolygon([a, b, innerB, innerA], true);
      fx.fillPath(
        panel,
        i.isEven ? const Color(0xFF6F74A1) : const Color(0xFF343F68),
        dock * .78,
      );
      fx.path(panel, octopusViolet, 2, dock);
      fx.line(a, b, const Color(0xFFD7FFF5), 5.5, power);
      fx.line(a, innerA, octopusCyan, 2.8, dock);
      fx.ring(a, 9, 9, octopusCyan, power, 2.4);
      final bolt = Offset.lerp(a, b, .5)!;
      fx.line(bolt, Offset.lerp(bolt, center, .17)!, octopusAmber, 3, dock);
    }
    fx.ring(center, 45, 68, octopusCyan, power * .9, 2.8);
    fx.ring(center, 37 + 6 * hit, 56 + 8 * hit, octopusViolet, power, 3);
    // Four circulating chevrons make the assembled iris readable at phone size.
    for (var i = 0; i < 4; i++) {
      final a = rig.clock * 1.1 + i * math.pi / 2;
      final at = center + Offset(math.cos(a) * 58, math.sin(a) * 87) * s;
      final d = Offset(-math.sin(a), math.cos(a));
      final n = Offset(math.cos(a), math.sin(a));
      fx.path(
        Path()
          ..moveTo(
            (at - d * 9 * s - n * 4 * s).dx,
            (at - d * 9 * s - n * 4 * s).dy,
          )
          ..lineTo(at.dx, at.dy)
          ..lineTo(
            (at - d * 9 * s + n * 4 * s).dx,
            (at - d * 9 * s + n * 4 * s).dy,
          ),
        octopusCyan,
        3,
        power,
      );
    }
    if (hit > .01) {
      final at = center + Offset(68 * rig.facing, -10) * s;
      fx.impact(at, hit, 8);
      fx.ring(
        at,
        20 + 45 * (1 - hit),
        30 + 55 * (1 - hit),
        octopusCyan,
        hit,
        4,
      );
    }
  }
  if (frame.action == 'ultimate') {
    final crown = f('octCrown'), charge = f('octCharge'), swarm = f('octSwarm');
    final anchor = f('octAnchor'),
        vortex = f('octVortex'),
        compress = f('octCompress');
    final floor = rig.origin.dy + (126 - pose.y) * s;
    if (anchor > .01) {
      for (final i in [2, 3, 4, 5]) {
        final at = Offset(rig.arms[i].tip.dx, floor);
        fx.ring(
          at,
          30 + 25 * unit(t / .2),
          9 + 8 * unit(t / .2),
          octopusAmber,
          anchor * (1 - unit(t / .4)),
          2.5,
        );
        fx.line(at, at + Offset(0, -25 * s), octopusAmber, 3, anchor * .6);
      }
    }
    if (crown > .01) {
      for (var i = 0; i < 8; i++) {
        final ignite =
            smooth((t - .24 - i * .025) / .10) * (1 - smooth((t - .87) / .13));
        if (ignite < .01) continue;
        final at = rig.arms[i].tip;
        fx.line(at, rig.core, octopusViolet, 6, ignite * .2);
        fx.line(at, rig.core, octopusCyan, 1.9, ignite * .8);
        fx.ring(at, 17 + 9 * charge, 17 + 9 * charge, octopusCyan, ignite, 2.4);
        final u = (t * 3.2 + i * .125) % 1;
        fx.fillOval(
          Offset.lerp(at, rig.core, u)!,
          4.5,
          4.5,
          const Color(0xFFE5FFF9),
          ignite,
        );
      }
      final r = 26 + 70 * charge;
      fx.glow(rig.core, r, octopusCyan, charge * .65);
      for (var i = 0; i < 2; i++) {
        c.save();
        c.translate(rig.core.dx, rig.core.dy);
        c.rotate((i == 0 ? 1 : -1) * t * 3.4);
        fx.ring(
          Offset.zero,
          148 + 20 * charge,
          46 + i * 18.0,
          i == 0 ? octopusViolet : octopusCyan,
          crown * .85,
          2.5,
        );
        c.restore();
      }
      fx.ring(
        rig.core,
        34 + 48 * charge,
        34 + 48 * charge,
        const Color(0xFFD4FFF5),
        charge * .9,
        3,
      );
    }
    if (swarm > .01) {
      final drones = octopusDrones(rig, t);
      for (var i = 0; i < 8; i++) {
        if (t > .56 && t < .98) {
          final trail = <Offset>[];
          for (var j = reduced ? 2 : 4; j >= 0; j--) {
            trail.add(octopusDroneAt(rig, math.max(.46, t - j * .012), i));
          }
          fx.ribbon(trail, i.isEven ? octopusCyan : octopusViolet, swarm * .85);
        }
        final direction = t < .94
            ? rig.target - drones[i]
            : rig.arms[i].tip - drones[i];
        drawOctopusDrone(
          c,
          drones[i],
          s * (.72 + .28 * swarm),
          math.atan2(direction.dy, direction.dx),
          swarm,
        );
      }
    }
    if (vortex > .01) {
      final r = 110 - 76 * compress;
      fx.glow(rig.target, r, octopusViolet, vortex * .28);
      for (var i = 0; i < 3; i++) {
        c.save();
        c.translate(rig.target.dx, rig.target.dy);
        c.rotate(i * math.pi / 3 + (i.isEven ? 1 : -1) * t * 4);
        fx.ring(
          Offset.zero,
          r,
          r * .60,
          i.isEven ? octopusCyan : octopusViolet,
          vortex,
          3.5,
        );
        c.restore();
      }
      if (compress > .1) {
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4 + t * math.pi * 5;
          final at =
              rig.target + Offset(math.cos(a) * r, math.sin(a) * r * .85) * s;
          fx.line(at, rig.target, octopusCyan, 2.5, compress * vortex);
        }
      }
    }
    final hit = octopusCollapsePulse(t), expand = unit((t - .86) / .13);
    if (hit > .01) {
      fx.glow(rig.target, 40 + 45 * hit, const Color(0xFFE8FFF8), hit * .8);
      fx.impact(rig.target, hit, reduced ? 8 : 16);
      final star = Path();
      for (var i = 0; i < 16; i++) {
        final a = i * math.pi / 8 + t;
        final r = i.isEven ? 58 + 72 * expand : 26 + 12 * expand;
        final at = rig.target + Offset(math.cos(a) * r, math.sin(a) * r) * s;
        if (i == 0) {
          star.moveTo(at.dx, at.dy);
        } else {
          star.lineTo(at.dx, at.dy);
        }
      }
      star.close();
      fx.path(star, octopusViolet, 8, hit * .35);
      fx.path(star, const Color(0xFFDDFFF4), 2.8, hit);
      fx.ring(
        Offset(rig.target.dx, floor),
        55 + 195 * expand,
        12 + 42 * expand,
        octopusCyan,
        hit,
        4,
      );
    }
  }
}

class _KrakenFx {
  _KrakenFx(this.c, this.s);
  final Canvas c;
  final double s;
  final Paint p = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  void path(Path path, Color color, double width, double alpha) => c.drawPath(
    path,
    p
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * s
      ..color = color.withValues(alpha: unit(alpha)),
  );
  void fillPath(Path path, Color color, double alpha) => c.drawPath(
    path,
    p
      ..shader = null
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: unit(alpha)),
  );
  void line(Offset a, Offset b, Color color, double width, double alpha) =>
      c.drawLine(
        a,
        b,
        p
          ..shader = null
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * s
          ..color = color.withValues(alpha: unit(alpha)),
      );
  void ring(
    Offset at,
    double rx,
    double ry,
    Color color,
    double alpha,
    double width,
  ) => c.drawOval(
    Rect.fromCenter(center: at, width: rx * 2 * s, height: ry * 2 * s),
    p
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * s
      ..color = color.withValues(alpha: unit(alpha)),
  );
  void fillOval(Offset at, double rx, double ry, Color color, double alpha) =>
      c.drawOval(
        Rect.fromCenter(center: at, width: rx * 2 * s, height: ry * 2 * s),
        p
          ..shader = null
          ..style = PaintingStyle.fill
          ..color = color.withValues(alpha: unit(alpha)),
      );
  void glow(Offset at, double radius, Color color, double alpha) {
    final rect = Rect.fromCircle(center: at, radius: radius * s);
    c.drawOval(
      rect,
      p
        ..style = PaintingStyle.fill
        ..color = Colors.white
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: unit(alpha)),
            color.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    p.shader = null;
  }

  void ribbon(List<Offset> points, Color color, double strength) {
    if (strength < .01 || points.length < 2) return;
    final shape = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      shape.lineTo(points[i].dx, points[i].dy);
    }
    path(shape, color, 11, strength * .22);
    path(shape, color, 2.3, strength * .9);
  }

  void impact(Offset at, double energy, int count) {
    if (energy < .01) return;
    for (var i = 0; i < count; i++) {
      final a = i * math.pi * 2 / count + energy * .7;
      final d = Offset(math.cos(a), math.sin(a));
      line(
        at + d * (9 + energy * 13) * s,
        at + d * (30 + energy * 57) * s,
        i.isEven ? octopusAmber : const Color(0xFFEBFFF4),
        2.8,
        energy,
      );
    }
    ring(at, 12 + 16 * energy, 12 + 16 * energy, octopusAmber, energy, 3.4);
  }
}
