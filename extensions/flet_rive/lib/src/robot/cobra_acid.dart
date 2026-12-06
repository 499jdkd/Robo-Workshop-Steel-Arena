import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';

enum CobraAcidSurface { preview, player, enemy }

/// Cosmetic damage is local to a scene. It never changes health or equipment.
class CobraAcidMark {
  const CobraAcidMark(this.surface, this.bornAt, this.groundX, this.seed);
  static const lifetime = 5.2;
  final CobraAcidSurface surface;
  final double bornAt, groundX;
  final int seed;
  double age(double clock) => math.max(0.0, clock - bornAt);
  double opacity(double clock) =>
      smooth(age(clock) / .10) * (1 - smooth((age(clock) - 4.1) / 1.1));
}

/// One patch per fighter and one per practice opponent; repeated shots replace
/// that surface's patch instead of allocating an unbounded particle history.
class CobraCorrosion {
  final _marks = <CobraAcidMark>[];
  int _serial = 0;
  Iterable<CobraAcidMark> get marks => _marks;
  int get count => _marks.length;
  bool get previewActive =>
      _marks.any((m) => m.surface == CobraAcidSurface.preview);
  void hit(CobraAcidSurface surface, double clock, double groundX) {
    if (!clock.isFinite || !groundX.isFinite) return;
    _marks.removeWhere((m) => m.surface == surface);
    _marks.add(CobraAcidMark(surface, clock, unit(groundX), _serial++ % 7));
  }

  void advance(double clock) =>
      _marks.removeWhere((m) => m.age(clock) >= CobraAcidMark.lifetime);
  void clear() {
    _marks.clear();
    _serial = 0;
  }
}

const cobraAcidColor = Color(0xFFB7F652);
const _acidLight = Color(0xFFF1FFC2), _acidDark = Color(0xFF37751E);

/// Deterministic liquid, pits and vapour. No blur layers or per-frame particles.
void paintCobraCorrosion(
  Canvas c,
  CobraAcidMark mark,
  Offset face,
  double scale,
  double clock, {
  bool reduced = false,
}) {
  final age = mark.age(clock), opacity = mark.opacity(clock);
  if (opacity <= .001 || scale <= 0) return;
  c.save();
  c.translate(face.dx, face.dy + 22 * scale);
  c.scale(scale, scale);
  final p = Paint()..strokeCap = StrokeCap.round;
  final spread = .45 + .55 * smooth(age / .7);
  // A scalloped wet film spreads into armor seams rather than an energy ring.
  final film = Path();
  for (var i = 0; i <= 20; i++) {
    final a = i * math.pi / 10;
    final r = 1 + .13 * math.sin(i * 2.31 + mark.seed);
    final q = Offset(
      math.cos(a) * 43 * r * spread,
      math.sin(a) * 29 * r * spread + 8,
    );
    if (i == 0) {
      film.moveTo(q.dx, q.dy);
    } else {
      film.lineTo(q.dx, q.dy);
    }
  }
  film.close();
  c.drawPath(film, p..color = _acidDark.withValues(alpha: opacity * .65));
  c.drawPath(film, p..color = cobraAcidColor.withValues(alpha: opacity * .28));
  c.drawPath(
    film,
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..color = cobraAcidColor.withValues(alpha: opacity * .85),
  );
  // Dark pits grow inside the liquid. Jagged bright rims and exposed silver
  // make the corrosion readable against both light and dark enemy chassis.
  for (var pit = 0; pit < 3; pit++) {
    final at = Offset(-23 + pit * 22.0, pit.isEven ? 5 : 19);
    final radius = (13 - pit * 2) * smooth((age + .1 - pit * .12) / .9);
    final path = Path();
    for (var i = 0; i <= 12; i++) {
      final a = i * math.pi / 6;
      final r = radius * (1 + .20 * math.sin(i * 3.4 + pit));
      final q = at + Offset(math.cos(a) * r, math.sin(a) * r * .75);
      if (i == 0) {
        path.moveTo(q.dx, q.dy);
      } else {
        path.lineTo(q.dx, q.dy);
      }
    }
    path.close();
    c.drawPath(
      path,
      p
        ..style = PaintingStyle.fill
        ..color = const Color(0xFF172117).withValues(alpha: opacity * .9),
    );
    c.drawPath(
      path,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFFD8E6B3).withValues(alpha: opacity * .75),
    );
    for (var j = 0; j < 3; j++) {
      final a = j * 2.1 + pit;
      final from = at + Offset(math.cos(a), math.sin(a) * .75) * radius;
      c.drawLine(
        from,
        from + Offset(math.cos(a + .3), math.sin(a + .3)) * 8,
        p
          ..strokeWidth = 1.7
          ..color = cobraAcidColor.withValues(alpha: opacity),
      );
    }
  }
  final wet = opacity * (1 - smooth((age - 2.9) / 1.7));
  for (var i = 0; i < 4; i++) {
    final x = -30 + i * 20.0;
    final length = (16 + 10 * i) * smooth((age - i * .09) / 1.3);
    final drip = Path()
      ..moveTo(x, 20)
      ..quadraticBezierTo(x - 4, 30, x + 2, 27 + length);
    c.drawPath(
      drip,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5 - i * .6
        ..color = cobraAcidColor.withValues(alpha: wet * .8),
    );
    c.drawCircle(
      Offset(x + 2, 27 + length),
      3.5 - i * .3,
      p
        ..style = PaintingStyle.fill
        ..color = _acidLight.withValues(alpha: wet * .8),
    );
  }
  for (var i = 0; i < (reduced ? 5 : 9); i++) {
    final u = (age * (1.1 + i * .07) + i * .173) % 1;
    final at = Offset(math.sin(i * 2.4 + mark.seed) * 34, 10 - 15 * u);
    final radius = (2 + 5 * u) * (1 - smooth((age - 3.8) / .8));
    if (radius <= .05) continue;
    c.drawCircle(
      at,
      radius,
      p
        ..style = PaintingStyle.fill
        ..color = _acidLight.withValues(alpha: wet * .38 * (1 - u)),
    );
    c.drawCircle(
      at,
      radius,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..color = cobraAcidColor.withValues(alpha: wet * (1 - u)),
    );
    if (u > .72) {
      c.drawCircle(
        at,
        radius + (u - .72) * 13,
        p
          ..strokeWidth = 1.1
          ..color = _acidLight.withValues(alpha: wet * (1 - u)),
      );
    }
  }
  // Small drifting lobes retain the important steam silhouette in reduced mode.
  for (var i = 0; i < (reduced ? 3 : 6); i++) {
    final u = (age * .52 + i * .19) % 1;
    final at = Offset(
      -29 + i * (reduced ? 29.0 : 12.0) + 8 * math.sin(u * 4 + i),
      -6 - 81 * u,
    );
    final alpha = wet * .26 * math.sin(u * math.pi);
    p
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFDCEDAC).withValues(alpha: alpha);
    c.drawOval(
      Rect.fromCenter(center: at, width: 13 + u * 22, height: 11 + u * 16),
      p,
    );
    c.drawCircle(at + Offset(5, -5 - 4 * u), 5 + 7 * u, p);
  }
  for (var i = 0; i < (reduced ? 2 : 4); i++) {
    final u = (age * .7 + i * .23) % 1;
    final at = Offset(
      -27 + i * 18.0 + 5 * math.sin(u * 3 + i),
      23 + 74 * u * u,
    );
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(u * 4 + i);
    c.drawRect(
      const Rect.fromLTWH(-3, -1.5, 6, 3),
      p..color = const Color(0xFFBBC8B1).withValues(alpha: wet * (1 - u) * .75),
    );
    c.restore();
  }
  if (age < .5) {
    final u = age / .5;
    for (var i = 0; i < (reduced ? 7 : 11); i++) {
      final a = i * 2.4;
      final q = Offset(
        math.cos(a) * (20 + 58 * u),
        math.sin(a) * (15 + 40 * u) + 25 * u * u,
      );
      c.drawOval(
        Rect.fromCenter(center: q, width: 8 * (1 - u), height: 13 * (1 - u)),
        p..color = cobraAcidColor.withValues(alpha: opacity * (1 - u)),
      );
    }
  }
  c.restore();
}

void paintCobraAcidPuddle(
  Canvas c,
  CobraAcidMark mark,
  Size size,
  double floor,
  double s,
  double clock,
) {
  final age = mark.age(clock), opacity = mark.opacity(clock);
  if (age < .35 || opacity <= .001) return;
  final spread = smooth((age - .35) / 1.0);
  final at = Offset(mark.groundX * size.width, floor + 2 * s);
  final p = Paint()
    ..color = const Color(0xFF16251B).withValues(alpha: opacity * .85);
  final rect = Rect.fromCenter(
    center: at,
    width: (25 + 65 * spread) * s,
    height: 17 * s,
  );
  c.drawOval(rect, p);
  c.drawOval(
    rect.deflate(2 * s),
    p..color = cobraAcidColor.withValues(alpha: opacity * .3),
  );
  c.drawArc(
    rect,
    .1,
    math.pi * 1.45,
    false,
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s
      ..color = cobraAcidColor.withValues(alpha: opacity * .75),
  );
}
