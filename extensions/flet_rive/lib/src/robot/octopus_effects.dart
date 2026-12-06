import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'volt_motion.dart' show VoltFrame;
import 'octopus_motion.dart';
import 'octopus_model.dart';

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

  final repair = f('octRepair'), charge = f('octCharge'), crown = f('octCrown');
  if (repair > .01) {
    final indices = frame.action == 'ultimate'
        ? [0, 1, 2, 3, 4, 5, 6, 7]
        : [0, 1];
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
  void thrustTrail(int index, double force) {
    if (force < .08) return;
    final arm = rig.arms[index], tip = arm.tip;
    final direction = Offset(math.cos(arm.toolAngle), math.sin(arm.toolAngle));
    for (final side in [-1.0, 1.0]) {
      final normal = Offset(-direction.dy, direction.dx) * side;
      line(
        tip - direction * 78 * s + normal * 17 * s,
        tip - direction * 12 * s + normal * 11 * s,
        octopusAmber,
        7,
        force * .24,
      );
      line(
        tip - direction * 70 * s + normal * 17 * s,
        tip + normal * 10 * s,
        const Color(0xFFFFE3A1),
        2.8,
        force * .9,
      );
    }
  }

  if (frame.action == 'attack') {
    thrustTrail(5, f('octStrike'));
    flash(rig.target, pulse(t, .81, 1));
  }
  if (frame.action == 'quick') {
    thrustTrail(5, f('octQuick0'));
    thrustTrail(4, f('octQuick1'));
    thrustTrail(6, f('octQuick2'));
    for (final peak in [.52, .70, .88]) {
      flash(
        rig.target + Offset(0, (peak - .7) * 90) * s,
        pulse(t, peak - .035, peak + .10),
      );
    }
  }
  if (frame.action == 'special' && f('octCut') > .05) {
    final cut = f('octCut'), at = rig.target;
    for (final i in [4, 5]) {
      line(rig.arms[i].tip, at, octopusAmber, 14, cut * .26);
      line(rig.arms[i].tip, at, octopusAmber, 6, cut);
      line(rig.arms[i].tip, at, const Color(0xFFFFEDBA), 2.3, cut);
    }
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
  if (frame.shield > .01) {
    final strength = frame.shield,
        hit = math.max(frame.shieldHit, preview ? pulse(t, .53, .75) : 0.0);
    final tips = rig.arms.map((a) => a.tip).toList();
    final center = rig.origin + Offset(135 * rig.facing, -54) * s;
    final border = Path()..addPolygon(tips, true);
    c.drawPath(
      border,
      p
        ..style = PaintingStyle.fill
        ..color = const Color(0xFF223654).withValues(alpha: strength * .88),
    );
    c.drawPath(
      border,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = (5 + 4 * hit) * s
        ..color = octopusCyan.withValues(alpha: strength),
    );
    for (var i = 0; i < 7; i++) {
      final a = tips[i],
          b = tips[i + 1],
          innerA = Offset.lerp(a, center, .31)!,
          innerB = Offset.lerp(b, center, .31)!;
      final plate = Path()..addPolygon([a, b, innerB, innerA], true);
      c.drawPath(
        plate,
        p
          ..style = PaintingStyle.fill
          ..color =
              (i.isEven ? const Color(0xFF727B99) : const Color(0xFF454B78))
                  .withValues(alpha: strength),
      );
      c.drawPath(
        plate,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 * s
          ..color = octopusViolet.withValues(alpha: strength),
      );
      final mid = Offset.lerp(a, b, .5)!;
      line(mid, Offset.lerp(mid, center, .2)!, octopusCyan, 2.2, strength);
    }
    for (var i = 0; i < 4; i++) {
      final y = (-75 + i * 45 + ((t * 45) % 25)) * s;
      line(
        center + Offset(-22 * s, y),
        center + Offset(25 * s, y),
        octopusCyan,
        3.5,
        strength * .95,
      );
    }
    if (hit > .01) {
      flash(rig.origin + Offset(215 * rig.facing, -55) * s, hit);
    }
  }
  if (frame.action == 'ultimate' && crown > .01) {
    c.save();
    c.translate(rig.core.dx, rig.core.dy);
    c.scale(s, s);
    final radius = 20 + 48 * charge;
    c.drawCircle(
      Offset.zero,
      radius,
      p
        ..style = PaintingStyle.fill
        ..color = Colors.white
        ..shader = RadialGradient(
          colors: [
            octopusCyan.withValues(alpha: .65 * charge),
            octopusViolet.withValues(alpha: .35 * charge),
            const Color(0x00132045),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius)),
    );
    p.shader = null;
    for (var ring = 0; ring < 2; ring++) {
      c.save();
      c.rotate(
        (ring == 0 ? -.32 : .4) + rig.clock * .10 * (ring == 0 ? 1 : -1),
      );
      c.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 330 * crown,
          height: (115 + ring * 35) * crown,
        ),
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = octopusViolet.withValues(alpha: crown * .65),
      );
      c.restore();
    }
    for (var i = 0; i < 8; i++) {
      c.save();
      c.rotate(i * math.pi / 4 + rig.clock * .35);
      c.translate(84 + 34 * crown, 0);
      final plate = Path()
        ..addPolygon(const [
          Offset(-7, -15),
          Offset(7, -11),
          Offset(10, 9),
          Offset(-5, 14),
        ], true);
      c.drawPath(
        plate,
        p
          ..style = PaintingStyle.fill
          ..color = const Color(0xFF7B7FA2).withValues(alpha: crown),
      );
      c.drawLine(
        const Offset(0, -9),
        const Offset(2, 7),
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = octopusCyan.withValues(alpha: crown),
      );
      c.restore();
    }
    c.restore();
    final swarm = f('octSwarm');
    if (swarm > .01) {
      final drones = octopusDrones(rig, t);
      for (var i = 0; i < 8; i++) {
        final a = math.atan2(
          (rig.target - drones[i]).dy,
          (rig.target - drones[i]).dx,
        );
        line(
          drones[i] - Offset(math.cos(a), math.sin(a)) * 30 * s,
          drones[i],
          octopusCyan,
          2.1,
          swarm * .6,
        );
        drawOctopusDrone(c, drones[i], s * (.65 + .35 * swarm), a, swarm);
        if (t > .84 && t < .95) {
          line(
            drones[i],
            rig.target,
            octopusCyan,
            1.8,
            swarm * pulse(t, .84, .95),
          );
        }
      }
      flash(rig.target, pulse(t, .86, .98));
      final impact = pulse(t, .85, .99), travel = unit((t - .85) / .14);
      if (impact > .01) {
        c.drawOval(
          Rect.fromCenter(
            center: rig.target,
            width: (45 + 200 * travel) * s,
            height: (85 + 100 * travel) * s,
          ),
          p
            ..style = PaintingStyle.stroke
            ..strokeWidth = (5 - 3 * travel) * s
            ..color = octopusCyan.withValues(alpha: impact),
        );
      }
    }
  }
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
