import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'octopus_motion.dart';

const octopusViolet = Color(0xFF9F93FF),
    octopusCyan = Color(0xFF85FBE9),
    octopusAmber = Color(0xFFFFA75C);
const _silver = Color(0xFFBDC9DF),
    _edge = Color(0xFFF1EFFB),
    _dark = Color(0xFF172139),
    _black = Color(0xFF070D1B),
    _purple = Color(0xFF514C84);
const _density = 3.0;
const _bounds = <String, Rect>{
  'link': Rect.fromLTWH(-15, -13, 30, 26),
  'linkSilver': Rect.fromLTWH(-15, -13, 30, 26),
  'mantle': Rect.fromLTWH(-94, -215, 188, 251),
  'face': Rect.fromLTWH(-62, -173, 124, 102),
  'panel': Rect.fromLTWH(-15, -183, 67, 191),
  'mount': Rect.fromLTWH(-18, -18, 36, 36),
  'drone': Rect.fromLTWH(-32, -26, 64, 52),
  'claw': Rect.fromLTWH(3, 1, 41, 25),
  'iris': Rect.fromLTWH(7, -13, 30, 24),
};

class _Part {
  const _Part(this.image, this.bounds);
  final ui.Image image;
  final Rect bounds;
}

final _parts = <String, _Part>{};
ui.Image? _atlas;
final _rects = <String, Rect>{};
int _recordings = 0;
Map<String, int> get octopusModelCacheStats => {
  'parts': _parts.length,
  'recordings': _recordings,
  'budgetBytes': 8 * 1024 * 1024,
  'rasterBytes':
      (_atlas == null ? 0 : _atlas!.width * _atlas!.height * 4) +
      _parts.values.fold(0, (n, p) => n + p.image.width * p.image.height * 4),
};
void clearOctopusModelCaches() {
  _atlas?.dispose();
  _atlas = null;
  _rects.clear();
  for (final p in _parts.values) {
    p.image.dispose();
  }
  _parts.clear();
}

_Part _part(String name) => _parts.putIfAbsent(name, () {
  final rect = _bounds[name]!,
      recorder = ui.PictureRecorder(),
      c = Canvas(recorder);
  c.scale(_density);
  c.translate(-rect.left, -rect.top);
  _art(c, name);
  final picture = recorder.endRecording(),
      image = picture.toImageSync(
        (rect.width * _density).ceil(),
        (rect.height * _density).ceil(),
      );
  picture.dispose();
  _recordings++;
  return _Part(image, rect);
});
void warmOctopusModel() {
  for (final key in _bounds.keys) {
    _part(key);
  }
  if (_atlas != null) return;
  final recorder = ui.PictureRecorder(), c = Canvas(recorder);
  var x = 2.0;
  for (final key in ['link', 'linkSilver']) {
    final part = _part(key);
    c.drawImage(part.image, Offset(x, 2), Paint());
    _rects[key] = Rect.fromLTWH(
      x,
      2,
      part.image.width.toDouble(),
      part.image.height.toDouble(),
    );
    x += part.image.width + 4;
  }
  final picture = recorder.endRecording();
  _atlas = picture.toImageSync(x.ceil(), 84);
  picture.dispose();
}

void _draw(Canvas c, String name) {
  final p = _part(name);
  c.drawImageRect(
    p.image,
    Rect.fromLTWH(0, 0, p.image.width.toDouble(), p.image.height.toDouble()),
    p.bounds,
    Paint()..filterQuality = FilterQuality.low,
  );
}

void _art(Canvas c, String name) {
  final p = Paint()
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  void line(Offset a, Offset b, Color color, double width) {
    c.drawLine(
      a,
      b,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color
        ..shader = null,
    );
  }

  void plate(List<Offset> vertices, List<Color> colors, {double bevel = 1.8}) {
    final path = Path()..addPolygon(vertices, true), b = path.getBounds();
    c.drawPath(
      path,
      p
        ..style = PaintingStyle.fill
        ..color = Colors.white
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(b),
    );
    c.drawPath(
      path,
      p
        ..shader = null
        ..style = PaintingStyle.stroke
        ..strokeWidth = bevel
        ..color = _black,
    );
    c.drawLine(
      vertices[0] + const Offset(1, 2),
      vertices[1] + const Offset(0, 2),
      p
        ..strokeWidth = 1.1
        ..color = _edge.withValues(alpha: .65),
    );
  }

  void ring(Offset at, double r) {
    c.drawCircle(
      at,
      r,
      p
        ..style = PaintingStyle.fill
        ..shader = null
        ..color = _silver,
    );
    c.drawCircle(at, r * .72, p..color = _black);
    c.drawCircle(at, r * .40, p..color = _purple);
  }

  void bolt(double x, double y, [double r = 2.1]) {
    c.drawCircle(
      Offset(x, y),
      r,
      p
        ..shader = null
        ..style = PaintingStyle.fill
        ..color = _black,
    );
    c.drawCircle(Offset(x - .3, y - .4), r * .65, p..color = _silver);
    line(Offset(x - r * .45, y), Offset(x + r * .45, y), _dark, .6);
  }

  switch (name) {
    case 'link':
    case 'linkSilver':
      final light = name == 'linkSilver';
      plate(
        const [
          Offset(-14, -6),
          Offset(-9, -12),
          Offset(8, -11),
          Offset(14, -4),
          Offset(11, 8),
          Offset(-6, 12),
          Offset(-14, 5),
        ],
        light
            ? const [_edge, _silver, Color(0xFF59657E)]
            : const [Color(0xFFB8B0DD), _purple, Color(0xFF242C4C)],
      );
      line(
        const Offset(-10, -6),
        const Offset(7, -7),
        _edge.withValues(alpha: .65),
        1.5,
      );
      line(const Offset(-9, -2), const Offset(5, -3), _black, 2);
      line(const Offset(-8, 1), const Offset(2, 1), _black, 1.3);
      ring(const Offset(4, 6), 4.7);
      c.drawCircle(const Offset(4, 6), 1.6, p..color = octopusCyan);
      bolt(-9, 6, 1.4);
      bolt(9, -5, 1.3);
      line(const Offset(-3, -9), const Offset(2, -9), octopusViolet, 1.6);
    case 'mantle':
      for (var i = 0; i < 5; i++) {
        final x = -34 + i * 17.0;
        plate(
          [
            Offset(x - 7, -180),
            Offset(x - 3, -204 - (i == 2 ? 9 : 0)),
            Offset(x + 7, -190),
            Offset(x + 8, -177),
          ],
          const [_silver, _purple, _black],
        );
      }
      // A deep, layered pressure vessel, with exposed service ribs and eight
      // radial shoulder sockets. The face, core iris and shell petals move live.
      plate(
        const [
          Offset(-63, -164),
          Offset(-42, -192),
          Offset(38, -194),
          Offset(66, -165),
          Offset(81, -113),
          Offset(78, -43),
          Offset(60, 12),
          Offset(25, 31),
          Offset(-30, 29),
          Offset(-64, 8),
          Offset(-81, -48),
          Offset(-80, -116),
        ],
        const [Color(0xFF9A9CC7), Color(0xFF454D75), _dark, Color(0xFF29304C)],
        bevel: 3,
      );
      plate(
        const [
          Offset(-49, -164),
          Offset(-28, -184),
          Offset(31, -184),
          Offset(54, -159),
          Offset(62, -90),
          Offset(48, -69),
          Offset(-50, -68),
          Offset(-64, -94),
        ],
        const [_black, Color(0xFF2B3557), _black],
        bevel: 2.5,
      );
      for (final side in [-1, 1]) {
        plate(
          [
            Offset(side * 65.0, -155),
            Offset(side * 82.0, -134),
            Offset(side * 88.0, -70),
            Offset(side * 70.0, -56),
            Offset(side * 58.0, -83),
          ],
          const [_silver, _dark, _black],
        );
        for (var i = 0; i < 6; i++) {
          line(
            Offset(side * 68.0, -128 + i * 10),
            Offset(side * 81.0, -122 + i * 10),
            _black,
            4,
          );
          line(
            Offset(side * 67.0, -130 + i * 10),
            Offset(side * 79.0, -124 + i * 10),
            _silver,
            1.2,
          );
        }
        final cable = Path()
          ..moveTo(side * 52.0, -86)
          ..cubicTo(side * 87.0, -71, side * 75.0, -27, side * 47.0, 1);
        c.drawPath(
          cable,
          p
            ..style = PaintingStyle.stroke
            ..strokeWidth = 11
            ..color = _black,
        );
        c.drawPath(
          cable,
          p
            ..strokeWidth = 4
            ..color = octopusViolet.withValues(alpha: .55),
        );
        for (var i = 0; i < 4; i++) {
          final y = -113 + i * 43.0;
          ring(Offset(side * (i == 3 ? 37 : 64.0), y), 13);
          bolt(side * 72.0, -151 + i * 41.0, 2.5);
        }
      }
      plate(
        const [
          Offset(-51, -65),
          Offset(-30, -81),
          Offset(33, -81),
          Offset(56, -59),
          Offset(58, -13),
          Offset(29, 17),
          Offset(-28, 17),
          Offset(-56, -11),
        ],
        const [_silver, Color(0xFF586481), _black],
        bevel: 2.8,
      );
      c.drawCircle(
        const Offset(0, -36),
        42,
        p
          ..style = PaintingStyle.fill
          ..shader = null
          ..color = _black,
      );
      c.drawCircle(const Offset(0, -36), 38, p..color = _silver);
      c.drawCircle(const Offset(0, -36), 33, p..color = _dark);
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6, dir = Offset(math.cos(a), math.sin(a));
        line(
          const Offset(0, -36) + dir * 33,
          const Offset(0, -36) + dir * 38,
          _black,
          3,
        );
      }
      for (final at in const [
        Offset(-45, -60),
        Offset(44, -60),
        Offset(-43, 0),
        Offset(43, 0),
      ]) {
        bolt(at.dx, at.dy, 3);
      }
      plate(
        const [
          Offset(-31, 12),
          Offset(29, 12),
          Offset(21, 28),
          Offset(-21, 28),
        ],
        const [_silver, _purple, _dark],
      );
      for (var i = 0; i < 4; i++) {
        line(
          Offset(-14 + i * 9.0, 17),
          Offset(-16 + i * 9.0, 22),
          octopusCyan,
          2,
        );
      }
      plate(
        const [
          Offset(-29, -184),
          Offset(-13, -194),
          Offset(15, -194),
          Offset(33, -182),
          Offset(20, -175),
          Offset(-18, -175),
        ],
        const [_edge, _silver, _purple],
      );
      for (var i = 0; i < 5; i++) {
        bolt(-23 + i * 12.0, -170, 1.4);
      }
    case 'face':
      plate(
        const [
          Offset(-48, -158),
          Offset(-30, -171),
          Offset(28, -171),
          Offset(51, -154),
          Offset(57, -116),
          Offset(34, -84),
          Offset(-33, -84),
          Offset(-56, -116),
        ],
        const [_silver, _purple, _dark],
        bevel: 2.3,
      );
      plate(
        const [
          Offset(-40, -153),
          Offset(-22, -163),
          Offset(26, -163),
          Offset(43, -147),
          Offset(43, -119),
          Offset(24, -99),
          Offset(-26, -99),
          Offset(-44, -120),
        ],
        const [_black, Color(0xFF0B152B), _dark],
      );
      // Brow plates protect the optics; the two main apertures are painted live.
      plate(
        const [
          Offset(-47, -150),
          Offset(-18, -148),
          Offset(-2, -135),
          Offset(-24, -139),
          Offset(-45, -137),
        ],
        const [_edge, _silver, _purple],
      );
      plate(
        const [
          Offset(47, -150),
          Offset(18, -148),
          Offset(2, -135),
          Offset(24, -139),
          Offset(45, -137),
        ],
        const [_edge, _silver, _purple],
      );
      for (final side in [-1, 1]) {
        bolt(side * 48.0, -129, 2.5);
        bolt(side * 29.0, -91, 2);
        for (var i = 0; i < 3; i++) {
          line(
            Offset(side * 39.0, -113 + i * 5.0),
            Offset(side * 30.0, -109 + i * 5),
            _silver,
            1.7,
          );
        }
      }
      for (var i = 0; i < 6; i++) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-21 + i * 8.0, -158, 4, 3),
            const Radius.circular(1),
          ),
          p
            ..style = PaintingStyle.fill
            ..color = octopusViolet,
        );
      }
      c.drawCircle(const Offset(0, -105), 11, p..color = _black);
      c.drawCircle(const Offset(0, -105), 8, p..color = _silver);
      c.drawCircle(const Offset(0, -105), 5, p..color = _black);
    case 'panel':
      plate(
        const [
          Offset(-7, -178),
          Offset(12, -182),
          Offset(37, -151),
          Offset(49, -97),
          Offset(46, -42),
          Offset(24, 3),
          Offset(5, -4),
          Offset(15, -60),
          Offset(9, -128),
        ],
        const [Color(0xFFD3CFEF), _purple, Color(0xFF252F4B)],
        bevel: 2.5,
      );
      for (var i = 0; i < 6; i++) {
        final y = -146 + i * 22.0, x = 15 + math.sin(i * .5) * 12;
        line(Offset(x, y), Offset(x + 17, y + 7), _black, 5.6);
        line(Offset(x, y - 2), Offset(x + 15, y + 4), _silver, 1.2);
        line(
          Offset(x + 3, y + 2),
          Offset(x + 14, y + 5),
          octopusViolet.withValues(alpha: .6),
          1.1,
        );
      }
      bolt(11, -166, 3);
      bolt(34, -102, 2.6);
      bolt(27, -26, 3);
      plate(
        const [
          Offset(11, -143),
          Offset(19, -139),
          Offset(31, -88),
          Offset(22, -91),
        ],
        const [octopusViolet, _dark],
      );
    case 'mount':
      ring(Offset.zero, 15);
      ring(Offset.zero, 10);
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2;
        bolt(math.cos(a) * 12, math.sin(a) * 12, 1.5);
      }
      line(const Offset(-4, -1), const Offset(4, -1), octopusCyan, 2);
    case 'claw':
      plate(
        const [
          Offset(7, 7),
          Offset(24, 20),
          Offset(40, 6),
          Offset(28, 4),
          Offset(19, 14),
        ],
        const [_edge, _silver, _purple],
        bevel: 1.5,
      );
      line(const Offset(17, 8), const Offset(26, 15), octopusViolet, 2);
    case 'iris':
      plate(
        const [Offset(9, -4), Offset(28, -10), Offset(33, 1), Offset(17, 8)],
        const [_edge, _silver, _purple],
        bevel: 1.3,
      );
    case 'drone':
      plate(
        const [
          Offset(-19, -13),
          Offset(2, -21),
          Offset(24, -11),
          Offset(29, 5),
          Offset(13, 17),
          Offset(-12, 15),
          Offset(-27, 3),
        ],
        const [_silver, _purple, _dark],
      );
      ring(const Offset(1, -1), 10);
      c.drawCircle(
        const Offset(1, -1),
        5,
        p
          ..style = PaintingStyle.fill
          ..color = octopusCyan,
      );
      for (final side in [-1, 1]) {
        plate(
          [
            Offset(-11, side * 9.0),
            Offset(-24, side * 21.0),
            Offset(-15, side * 22.0),
            Offset(-2, side * 12.0),
          ],
          const [_silver, _dark],
        );
        bolt(-13, side * 10.0, 2);
      }
      line(const Offset(17, -5), const Offset(29, -8), octopusViolet, 2.5);
      bolt(12, 9, 2);
      bolt(-12, -9, 2);
  }
}

void drawOctopusArms(
  Canvas c,
  OctopusRig rig,
  GamePose pose, {
  required bool behind,
}) {
  if (_atlas == null) warmOctopusModel();
  final transforms = <ui.RSTransform>[], rects = <Rect>[];
  final p = Paint()
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  for (final arm in rig.arms) {
    if (arm.behind != behind) continue;
    final pts = arm.points;
    for (var section = 0; section < 3; section++) {
      final start = (section * (pts.length - 1) / 3).floor(),
          end = ((section + 1) * (pts.length - 1) / 3).floor();
      final cable = Path()..moveTo(pts[start].dx, pts[start].dy);
      for (var j = start + 1; j <= end; j++) {
        cable.lineTo(pts[j].dx, pts[j].dy);
      }
      c.drawPath(
        cable,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = (28 - section * 7) * rig.scale
          ..color = _black,
      );
      c.drawPath(
        cable,
        p
          ..strokeWidth = (17 - section * 4) * rig.scale
          ..color = const Color(0xFF67667F),
      );
    }
    for (var j = 0; j < pts.length; j++) {
      final u = j / (pts.length - 1),
          d = j == pts.length - 1 ? pts[j] - pts[j - 1] : pts[j + 1] - pts[j];
      final name = (j + arm.index) % 4 == 0 ? 'linkSilver' : 'link';
      transforms.add(
        ui.RSTransform.fromComponents(
          rotation: math.atan2(d.dy, d.dx),
          scale: rig.scale * (1.2 - .52 * u) / _density,
          anchorX: 15 * _density,
          anchorY: 13 * _density,
          translateX: pts[j].dx,
          translateY: pts[j].dy,
        ),
      );
      rects.add(_rects[name]!);
    }
  }
  if (transforms.isNotEmpty) {
    c.drawAtlas(
      _atlas!,
      transforms,
      rects,
      null,
      null,
      null,
      Paint()..filterQuality = FilterQuality.low,
    );
  }
  for (final arm in rig.arms) {
    if (arm.behind == behind) _tool(c, arm, rig, pose);
  }
}

void _tool(Canvas c, OctopusArm arm, OctopusRig rig, GamePose pose) {
  final s = rig.scale,
      charge = pose.extra['octCharge'] ?? 0,
      power = pose.extra['octPower'] ?? 1;
  c.save();
  c.translate(arm.tip.dx, arm.tip.dy);
  c.rotate(arm.toolAngle);
  c.scale(s, s);
  _draw(c, 'mount');
  final p = Paint()
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  final bite = octopusArmForce(pose, arm.index);
  final press = (arm.index == 4 || arm.index == 5)
      ? pose.extra['octPress'] ?? 0.0
      : 0.0;
  if (press > 0) {
    c.drawLine(
      const Offset(10, 0),
      Offset(20 + 10 * press, 0),
      p
        ..color = _silver
        ..strokeWidth = 7
        ..style = PaintingStyle.stroke,
    );
    c.drawLine(
      const Offset(10, -4),
      Offset(20 + 10 * press, -4),
      p
        ..color = octopusAmber
        ..strokeWidth = 2,
    );
  }
  for (final side in [-1, 1]) {
    c.save();
    c.translate(10 * press, 0);
    c.scale(1, side.toDouble());
    c.rotate(
      .18 +
          .15 * charge -
          .39 * bite +
          .18 * math.sin(arm.index + rig.clock * 2) * (1 - bite),
    );
    _draw(c, 'claw');
    c.restore();
  }
  if (arm.index == 4 || arm.index == 1) {
    c.save();
    c.translate(20, 0);
    c.rotate(rig.clock * (4 + charge * 20));
    c.drawCircle(
      Offset.zero,
      9,
      p
        ..style = PaintingStyle.fill
        ..color = _dark,
    );
    for (var j = 0; j < 8; j++) {
      c.rotate(math.pi / 4);
      c.drawLine(
        const Offset(5, 0),
        const Offset(11, 0),
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = _silver,
      );
    }
    c.restore();
  }
  c.drawCircle(
    const Offset(5, 0),
    3,
    p
      ..style = PaintingStyle.fill
      ..color = (charge > .2 ? octopusAmber : octopusCyan).withValues(
        alpha: power,
      ),
  );
  c.restore();
}

void drawOctopusBody(
  Canvas c,
  OctopusRig rig,
  GamePose pose, {
  Offset gaze = Offset.zero,
}) {
  final power = pose.extra['octPower'] ?? 1, open = pose.extra['octOpen'] ?? 0;
  final charge = pose.extra['octCharge'] ?? 0, jaw = pose.extra['octJaw'] ?? .1;
  final threat = pose.extra['octThreat'] ?? .15,
      breath = pose.extra['octBreath'] ?? 0;
  final p = Paint()..strokeCap = StrokeCap.round;
  c.save();
  c.translate(rig.origin.dx, rig.origin.dy);
  c.scale(rig.scale * rig.facing, rig.scale);
  c.drawOval(
    Rect.fromCenter(center: Offset(0, 131 - pose.y), width: 350, height: 30),
    p..color = const Color(0x65050B1C),
  );
  _draw(c, 'mantle');
  // Shell petals expose the reactor and service ribs instead of scaling the
  // whole image. All eight manipulators retain their individual shoulder roots.
  for (final side in [-1, 1]) {
    c.save();
    c.translate(side * (42 + 23 * open), -10 * open);
    c.scale(side.toDouble(), 1);
    c.rotate(side * .16 * open);
    _draw(c, 'panel');
    c.restore();
  }
  final core = Offset(0, -36 + breath * 1.3), r = 27 + 5 * open;
  c.drawCircle(
    core,
    r + 9,
    p
      ..color = Colors.white
      ..shader = RadialGradient(
        colors: [
          octopusCyan.withValues(alpha: power * (.5 + .4 * charge)),
          const Color(0xFF287A86).withValues(alpha: power),
          _black,
        ],
      ).createShader(Rect.fromCircle(center: core, radius: r + 9)),
  );
  p.shader = null;
  for (var i = 0; i < 8; i++) {
    final rotor = pose.extra['octRotor'] ?? 0;
    final a =
        i * math.pi / 4 +
        rig.clock * .16 * (1 + charge) +
        rotor * math.sin(rig.clock * 4) * .8;
    c.save();
    c.translate(core.dx, core.dy);
    c.rotate(a);
    c.translate(9 * open, 0);
    _draw(c, 'iris');
    c.restore();
  }
  c.drawCircle(
    core,
    8 + 6 * open,
    p
      ..style = PaintingStyle.fill
      ..color = octopusCyan.withValues(alpha: power),
  );
  c.drawCircle(
    core + const Offset(-3, -3),
    3,
    p..color = _edge.withValues(alpha: power),
  );
  c.save();
  c.translate(0, -130);
  c.rotate(pose.head);
  c.translate(0, 130);
  _draw(c, 'face');
  final color = pose.smile > .6
      ? Color.lerp(octopusCyan, octopusAmber, .15)!
      : Color.lerp(
          const Color(0xFFFF7045),
          const Color(0xFFFFD27A),
          unit(threat * .8),
        )!;
  for (final side in [-1, 1]) {
    c.save();
    c.translate(
      side * 22.0 + gaze.dx.clamp(-3, 3),
      -131 + gaze.dy.clamp(-2, 2),
    );
    c.rotate(side * -.17);
    c.scale(pose.eyeX, pose.eyeY);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-14, -5, 28, 10),
        const Radius.circular(3),
      ),
      p..color = color.withValues(alpha: power),
    );
    c.drawRect(
      Rect.fromCenter(center: Offset(side * 4.0, 0), width: 3, height: 11),
      p..color = _black,
    );
    c.drawLine(
      const Offset(-9, -2),
      const Offset(-3, -2),
      p
        ..color = _edge.withValues(alpha: power * .8)
        ..strokeWidth = 1.5,
    );
    c.restore();
  }
  // Four beak plates close independently around the pressure-fed tool port.
  c.drawOval(
    Rect.fromCenter(
      center: const Offset(0, -85),
      width: 40 + 12 * jaw,
      height: 23 + 14 * jaw,
    ),
    p..color = _black,
  );
  for (var i = 0; i < 4; i++) {
    c.save();
    c.translate(0, -86);
    c.rotate(i * math.pi / 2 + math.pi / 4);
    c.translate(0, -3 - 8 * jaw);
    final tooth = Path()
      ..moveTo(-12, -10)
      ..lineTo(10, -12)
      ..lineTo(5, 8)
      ..lineTo(0, 14)
      ..lineTo(-6, 6)
      ..close();
    c.drawPath(
      tooth,
      p
        ..style = PaintingStyle.fill
        ..color = i.isEven ? _silver : _purple,
    );
    c.drawPath(
      tooth,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = _black,
    );
    c.restore();
  }
  if (pose.sad > 0) {
    c.drawLine(
      const Offset(-38, -130),
      const Offset(-8, -136),
      p
        ..color = _silver
        ..strokeWidth = 4 * pose.sad,
    );
    c.drawLine(const Offset(8, -136), const Offset(38, -130), p);
  }
  c.restore();
  c.restore();
}

void drawOctopusDrone(
  Canvas c,
  Offset at,
  double s,
  double angle,
  double power,
) {
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(angle);
  c.scale(s, s);
  final p = Paint()..color = octopusCyan.withValues(alpha: power * .45);
  c.drawOval(const Rect.fromLTWH(-47, -6, 27, 12), p);
  _draw(c, 'drone');
  c.restore();
}

void drawOctopusMountedWeapon(Canvas c, OctopusRig rig, GamePose pose) {
  if (pose.weapon.isEmpty) return;
  final at = rig.origin + Offset(-62 * rig.facing, -107) * rig.scale;
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(rig.scale * rig.facing, rig.scale);
  final p = Paint()..strokeCap = StrokeCap.round;
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-19, -14, 38, 28),
      const Radius.circular(6),
    ),
    p..color = _dark,
  );
  if ({'shield', 'repair', 'drone', 'emp'}.contains(pose.weapon)) {
    c.drawCircle(const Offset(12, 0), 21, p..color = _silver);
    c.drawCircle(const Offset(12, 0), 14, p..color = _black);
    c.drawCircle(const Offset(12, 0), 8, p..color = octopusCyan);
  } else if ({'rocket', 'grenade', 'missile'}.contains(pose.weapon)) {
    for (var i = 0; i < 2; i++) {
      final y = -15.0 + i * 22;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-4, y, 62, 19),
          const Radius.circular(5),
        ),
        p..color = _silver,
      );
      c.drawOval(Rect.fromLTWH(48, y + 2, 15, 15), p..color = _black);
      c.drawOval(Rect.fromLTWH(52, y + 6, 7, 7), p..color = octopusViolet);
      for (var j = 0; j < 3; j++) {
        c.drawLine(
          Offset(8 + j * 9.0, y + 4),
          Offset(8 + j * 9.0, y + 15),
          p
            ..color = _dark
            ..strokeWidth = 2,
        );
      }
    }
  } else if ({'sword', 'drill', 'fist', 'disc'}.contains(pose.weapon)) {
    final path = Path()
      ..addPolygon(const [
        Offset(3, -9),
        Offset(57, -22),
        Offset(70, -3),
        Offset(40, 8),
        Offset(3, 9),
      ], true);
    c.drawPath(path, p..color = _silver);
    c.drawLine(
      const Offset(16, -4),
      const Offset(54, -7),
      p
        ..color = octopusCyan
        ..strokeWidth = 3,
    );
  } else {
    final length = {'sniper', 'laser', 'ion'}.contains(pose.weapon)
        ? 78.0
        : 52.0;
    for (var i = 0; i < (pose.weapon == 'machinegun' ? 3 : 1); i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, -10 + i * 8.0, length, 10),
          const Radius.circular(3),
        ),
        p..color = _silver,
      );
      c.drawLine(
        Offset(10, -5 + i * 8.0),
        Offset(length - 5, -5 + i * 8.0),
        p
          ..color = octopusViolet
          ..strokeWidth = 2,
      );
    }
  }
  final flash = pose.extra['octMuzzle'] ?? 0;
  if (flash > .01)
    c.drawCircle(
      Offset({'sniper', 'laser', 'ion'}.contains(pose.weapon) ? 78 : 52, 0),
      12 * flash,
      p..color = octopusCyan.withValues(alpha: flash),
    );
  c.restore();
}
