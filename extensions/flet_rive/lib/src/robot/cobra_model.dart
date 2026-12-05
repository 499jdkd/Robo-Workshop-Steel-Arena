import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'cobra_motion.dart';

// Authored mechanical parts. A single raster of each part is shared by every
// vertebra and both fighters; joints, depth, jaws, iris and lights remain live.
const _mint = Color(0xFF8FFFD2),
    _green = Color(0xFF51B78C),
    _silver = Color(0xFFB7D0DB),
    _edge = Color(0xFFE3FFF6),
    _dark = Color(0xFF112E32),
    _black = Color(0xFF061B22),
    _amber = Color(0xFFFFCF70);

class _CobraPart {
  const _CobraPart(this.image, this.bounds);
  final ui.Image image;
  final Rect bounds;
}

final _parts = <String, _CobraPart>{};
ui.Image? _bodyAtlas;
final _bodyRects = <String, Rect>{};
int _recordings = 0;
const _density = 3.0;
const _partBounds = <String, Rect>{
  'segment': Rect.fromLTWH(-27, -24, 54, 48),
  'segmentSilver': Rect.fromLTWH(-27, -24, 54, 48),
  'hood': Rect.fromLTWH(-84, -94, 98, 182),
  'head': Rect.fromLTWH(-66, -55, 138, 135),
  'jaw': Rect.fromLTWH(-52, -8, 119, 59),
  'tail': Rect.fromLTWH(-48, -21, 65, 42),
};
Map<String, int> get cobraModelCacheStats => {
  'parts': _parts.length,
  'recordings': _recordings,
  'rasterBytes':
      (_bodyAtlas == null ? 0 : _bodyAtlas!.width * _bodyAtlas!.height * 4) +
      _parts.values.fold(0, (n, p) => n + p.image.width * p.image.height * 4),
  'budgetBytes': 8 * 1024 * 1024,
  'spineLinks': 56,
};
void clearCobraModelCaches() {
  _bodyAtlas?.dispose();
  _bodyAtlas = null;
  _bodyRects.clear();
  for (final p in _parts.values) {
    p.image.dispose();
  }
  _parts.clear();
}

void warmCobraModel() {
  for (final name in _partBounds.keys) {
    _part(name);
  }
  _warmBodyAtlas();
}

void _warmBodyAtlas() {
  if (_bodyAtlas != null) return;
  final recorder = ui.PictureRecorder(), canvas = Canvas(recorder);
  var x = 2.0;
  for (final name in ['tail', 'segment', 'segmentSilver']) {
    final part = _part(name);
    canvas.drawImage(part.image, Offset(x, 2), Paint());
    _bodyRects[name] = Rect.fromLTWH(
      x,
      2,
      part.image.width.toDouble(),
      part.image.height.toDouble(),
    );
    x += part.image.width + 4;
  }
  final picture = recorder.endRecording();
  _bodyAtlas = picture.toImageSync(x.ceil(), 148);
  picture.dispose();
}

_CobraPart _part(String name) => _parts.putIfAbsent(name, () {
  final bounds = _partBounds[name]!, r = ui.PictureRecorder(), c = Canvas(r);
  c.scale(_density);
  c.translate(-bounds.left, -bounds.top);
  _art(c, name);
  final picture = r.endRecording();
  final image = picture.toImageSync(
    (bounds.width * _density).ceil(),
    (bounds.height * _density).ceil(),
  );
  picture.dispose();
  _recordings++;
  return _CobraPart(image, bounds);
});

void _art(Canvas c, String name) {
  final p = Paint()
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);
  void line(Offset a, Offset b, Color col, double w) {
    c.drawLine(
      a,
      b,
      p
        ..shader = null
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeWidth = w,
    );
  }

  void plate(List<Offset> points, List<Color> colors, {double bevel = 1.4}) {
    final path = poly(points), bounds = path.getBounds();
    c.drawPath(
      path,
      p
        ..style = PaintingStyle.fill
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(bounds),
    );
    c.drawPath(
      path,
      p
        ..shader = null
        ..style = PaintingStyle.stroke
        ..strokeWidth = bevel
        ..color = _dark,
    );
    if (points.length > 2)
      line(points[0], points[1], _edge.withValues(alpha: .7), .9);
  }

  void oval(Rect rect, List<Color> colors) {
    c.drawOval(
      rect,
      p
        ..style = PaintingStyle.fill
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.45),
          colors: colors,
        ).createShader(rect),
    );
    p.shader = null;
  }

  void bolt(double x, double y, [double r = 2.4]) {
    oval(Rect.fromCircle(center: Offset(x, y), radius: r + 1.3), [
      _dark,
      _black,
    ]);
    oval(Rect.fromCircle(center: Offset(x, y), radius: r), [
      _edge,
      _silver,
      const Color(0xFF52767B),
    ]);
    line(Offset(x - r * .5, y), Offset(x + r * .5, y), _black, .8);
  }

  switch (name) {
    case 'segment':
    case 'segmentSilver':
      final silver = name == 'segmentSilver';
      // Ball bearing, flexible black bellows and overlapping dovetail armor.
      oval(const Rect.fromLTWH(-26, -18, 52, 36), [_silver, _dark, _black]);
      for (var i = 0; i < 5; i++) {
        c.drawArc(
          Rect.fromCenter(
            center: Offset(-17 + i * 4.0, 0),
            width: 10,
            height: 31,
          ),
          -1.3,
          2.6,
          false,
          p
            ..style = PaintingStyle.stroke
            ..color = const Color(0xFF527773)
            ..strokeWidth = 1.8,
        );
      }
      plate(
        const [
          Offset(-21, -14),
          Offset(-9, -23),
          Offset(15, -20),
          Offset(25, -8),
          Offset(21, 13),
          Offset(8, 22),
          Offset(-14, 18),
          Offset(-24, 5),
        ],
        silver
            ? const [_edge, _silver, Color(0xFF537B80)]
            : const [Color(0xFFAFF4C8), _green, Color(0xFF245C54)],
      );
      plate(
        const [
          Offset(-15, -11),
          Offset(3, -16),
          Offset(17, -8),
          Offset(13, 8),
          Offset(-2, 14),
          Offset(-17, 7),
        ],
        const [Color(0xFF2C5959), _dark, _black],
      );
      for (var i = 0; i < 3; i++)
        line(
          Offset(-9 + i * 6.0, -8),
          Offset(-11 + i * 6.0, 7),
          const Color(0xFF739D91),
          1.3,
        );
      line(const Offset(16, -12), const Offset(19, -1), _edge, 1.4);
      bolt(-15, -14, 1.8);
      bolt(11, 15, 1.8);
      plate(
        const [
          Offset(-4, -21),
          Offset(6, -25),
          Offset(11, -19),
          Offset(1, -15),
        ],
        const [_silver, _dark],
        bevel: .7,
      );
    case 'hood':
      plate(
        const [
          Offset(8, -37),
          Offset(-18, -90),
          Offset(-45, -84),
          Offset(-77, -39),
          Offset(-81, 8),
          Offset(-54, 70),
          Offset(-12, 85),
          Offset(7, 32),
        ],
        const [Color(0xFF50655E), _dark, _black],
        bevel: 2.7,
      );
      for (var i = 0; i < 6; i++) {
        final y = -72 + i * 24.0,
            w = (48 - math.pow(i - 2.0, 2) * 2).toDouble();
        plate(
          [
            Offset(-18, y - 10),
            Offset(-w, y - 1),
            Offset(-w - 8, y + 17),
            Offset(-18, y + 8),
            Offset(-6, y - 1),
          ],
          i.isEven
              ? const [Color(0xFFCCFFE0), _green, Color(0xFF24574D)]
              : const [_edge, _silver, Color(0xFF496E73)],
        );
        line(Offset(-w + 4, y + 5), Offset(-20, y - 3), _black, 3);
        line(
          Offset(-w + 7, y + 5),
          Offset(-22, y - 1),
          _mint.withValues(alpha: .65),
          .9,
        );
      }
      for (var i = 0; i < 4; i++) {
        line(
          Offset(-12, -52 + i * 26.0),
          Offset(-48, -42 + i * 26.0),
          _silver,
          3.3,
        );
        bolt(-11, -52 + i * 26.0, 2);
      }
      bolt(-35, -80, 3);
      bolt(-65, -25, 3);
      bolt(-53, 44, 3);
      plate(
        const [
          Offset(-15, -50),
          Offset(3, -43),
          Offset(10, 45),
          Offset(-8, 65),
          Offset(-19, 51),
        ],
        const [_dark, _black],
      );
      for (var i = 0; i < 5; i++)
        line(
          Offset(-9, -31 + i * 16.0),
          Offset(3, -27 + i * 16.0),
          _green,
          3.1,
        );
    case 'head':
      // A single optical eye and green/silver armor retain Cobra's identity.
      plate(
        const [
          Offset(-53, -31),
          Offset(-30, -50),
          Offset(30, -47),
          Offset(63, -20),
          Offset(64, 27),
          Offset(38, 46),
          Offset(-35, 39),
          Offset(-57, 17),
        ],
        const [_silver, Color(0xFF617E7D), _black],
        bevel: 2.5,
      );
      plate(
        const [
          Offset(-45, -31),
          Offset(-22, -45),
          Offset(33, -41),
          Offset(56, -18),
          Offset(47, 16),
          Offset(-35, 25),
          Offset(-50, 10),
        ],
        const [Color(0xFFD8FFE4), _green, Color(0xFF2A6958)],
        bevel: 2,
      );
      plate(
        const [
          Offset(-33, -27),
          Offset(-5, -35),
          Offset(29, -29),
          Offset(44, -8),
          Offset(31, 24),
          Offset(-24, 27),
          Offset(-41, 7),
        ],
        const [Color(0xFF2B4445), _black, Color(0xFF213B43)],
        bevel: 2,
      );
      oval(const Rect.fromLTWH(-28, -28, 61, 61), const [
        _silver,
        Color(0xFF526B69),
        _dark,
      ]);
      oval(const Rect.fromLTWH(-23, -23, 51, 51), const [
        _black,
        _dark,
        _black,
      ]);
      for (var side in [-1, 1]) {
        bolt(side * 42.0, -13, 3.7);
        bolt(side * 37.0, 25, 2.4);
        for (var i = 0; i < 3; i++)
          line(
            Offset(side * 42.0, -31 + i * 6),
            Offset(side * 51.0, -25 + i * 6),
            _dark,
            2,
          );
      }
      plate(
        const [
          Offset(-38, -34),
          Offset(-17, -44),
          Offset(21, -43),
          Offset(42, -26),
          Offset(17, -32),
          Offset(-13, -28),
        ],
        const [_edge, _silver, Color(0xFF427567)],
      );
      for (var side in [-1, 1]) {
        oval(
          Rect.fromCenter(
            center: Offset(side * 49.0, 20),
            width: 12,
            height: 22,
          ),
          const [_silver, _dark],
        );
        line(Offset(side * 49.0, 15), Offset(side * 49.0, 26), _mint, 2);
      }
    case 'jaw':
      plate(
        const [
          Offset(-47, 1),
          Offset(-23, -5),
          Offset(47, -3),
          Offset(64, 14),
          Offset(49, 37),
          Offset(-29, 40),
          Offset(-50, 24),
        ],
        const [_silver, Color(0xFF4D6C68), _dark],
      );
      plate(
        const [
          Offset(-31, 3),
          Offset(35, 2),
          Offset(48, 12),
          Offset(33, 23),
          Offset(-29, 24),
          Offset(-41, 14),
        ],
        const [_black, _dark],
      );
      for (var i = 0; i < 5; i++) {
        line(
          Offset(-22 + i * 14.0, 9),
          Offset(-25 + i * 14.0, 18),
          _silver,
          2.3,
        );
      }
      plate(
        const [
          Offset(-29, 28),
          Offset(36, 25),
          Offset(49, 34),
          Offset(30, 44),
          Offset(-22, 45),
          Offset(-37, 36),
        ],
        const [Color(0xFFC5FFE0), _green, _dark],
      );
      bolt(-39, 17, 5.5);
      bolt(49, 20, 3.4);
    case 'tail':
      plate(
        const [
          Offset(10, -14),
          Offset(-14, -18),
          Offset(-45, 0),
          Offset(-15, 17),
          Offset(11, 13),
          Offset(15, 0),
        ],
        const [_edge, _silver, Color(0xFF46706B)],
        bevel: 2,
      );
      plate(
        const [Offset(-3, -10), Offset(-35, 0), Offset(-3, 8), Offset(8, 1)],
        const [_mint, _green, _dark],
        bevel: 1,
      );
      bolt(9, 0, 3.5);
  }
}

void _drawPart(
  Canvas c,
  String name, {
  bool cached = true,
  double opacity = 1,
}) {
  if (cached) {
    final part = _part(name);
    c.drawImageRect(
      part.image,
      Rect.fromLTWH(
        0,
        0,
        part.image.width.toDouble(),
        part.image.height.toDouble(),
      ),
      part.bounds,
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = Colors.white.withValues(alpha: unit(opacity)),
    );
  } else {
    _art(c, name);
  }
}

void drawCobraBody(
  Canvas c,
  CobraRig rig,
  GamePose pose, {
  required bool behind,
  bool cached = true,
}) {
  final power = pose.extra['cobraPower'] ?? 1;
  final light = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.3;
  final transforms = <ui.RSTransform>[], rects = <Rect>[];
  if (cached) _warmBodyAtlas();
  for (var i = 0; i < rig.links.length; i++) {
    final link = rig.links[i];
    if (link.behind != behind) continue;
    final name = i == 0
        ? 'tail'
        : i % 4 == 0
        ? 'segmentSilver'
        : 'segment';
    if (cached) {
      final bounds = _partBounds[name]!;
      transforms.add(
        ui.RSTransform.fromComponents(
          rotation: link.angle,
          scale: rig.scale * link.radius / _density,
          anchorX: -bounds.left * _density,
          anchorY: -bounds.top * _density,
          translateX: link.position.dx,
          translateY: link.position.dy,
        ),
      );
      rects.add(_bodyRects[name]!);
    } else {
      c.save();
      c.translate(link.position.dx, link.position.dy);
      c.rotate(link.angle);
      c.scale(rig.scale * link.radius, rig.scale * link.radius);
      _art(c, name);
      c.restore();
    }
  }
  if (cached && transforms.isNotEmpty) {
    c.drawAtlas(
      _bodyAtlas!,
      transforms,
      rects,
      null,
      null,
      null,
      Paint()..filterQuality = FilterQuality.low,
    );
  }
  // Service lights at every third joint remain live without a separate canvas
  // transform for every vertebra. Armor, bolts and vents stay in the atlas.
  for (var i = 3; i < rig.links.length; i += 3) {
    final link = rig.links[i];
    if (link.behind != behind) continue;
    final s = rig.scale * link.radius,
        co = math.cos(link.angle),
        si = math.sin(link.angle);
    Offset point(double x, double y) =>
        link.position + Offset(x * co - y * si, x * si + y * co) * s;
    c.drawLine(
      point(6, -9),
      point(6, 8),
      light
        ..strokeWidth = 2.3 * s
        ..color = _mint.withValues(
          alpha: power * (.38 + .5 * (pose.extra['cobraCharge'] ?? 0)),
        ),
    );
    c.drawCircle(
      point(-10, 11),
      1.9 * s,
      light
        ..style = PaintingStyle.fill
        ..color = _amber.withValues(alpha: power * .8),
    );
    light.style = PaintingStyle.stroke;
  }
}

void _weapon(Canvas c, String id, double fire) {
  if (id.isEmpty) return;
  final p = Paint()..strokeCap = StrokeCap.round;
  c.save();
  c.translate(-25, -27);
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-22, -12, 40, 22),
      const Radius.circular(5),
    ),
    p..color = _dark,
  );
  if ({'shield', 'repair', 'emp'}.contains(id)) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, -25, 32, 48),
        const Radius.circular(10),
      ),
      p..color = _silver,
    );
    c.drawCircle(const Offset(18, -1), 12, p..color = _dark);
    c.drawCircle(const Offset(18, -1), 7, p..color = _mint);
    if (id == 'repair') {
      c.drawLine(
        const Offset(12, -1),
        const Offset(24, -1),
        p
          ..color = _edge
          ..strokeWidth = 3,
      );
      c.drawLine(const Offset(18, -7), const Offset(18, 5), p);
    }
  } else if ({'sword', 'drill', 'fist', 'disc'}.contains(id)) {
    final blade = Path()
      ..moveTo(0, -9)
      ..lineTo(48, -21)
      ..lineTo(64, -4)
      ..lineTo(39, 4)
      ..lineTo(0, 7)
      ..close();
    c.drawPath(blade, p..color = _silver);
    c.drawLine(
      const Offset(18, -5),
      const Offset(49, -8),
      p
        ..color = _mint
        ..strokeWidth = 3,
    );
    if (id == 'disc')
      c.drawCircle(const Offset(47, -6), 15, p..color = _silver);
    if (id == 'drill')
      for (var i = 0; i < 4; i++)
        c.drawLine(
          Offset(18 + i * 9.0, -13),
          Offset(12 + i * 9.0, 4),
          p
            ..strokeWidth = 2
            ..color = _dark,
        );
  } else if ({'rocket', 'grenade', 'drone'}.contains(id)) {
    for (var i = 0; i < 3; i++) {
      final rect = Rect.fromLTWH(i * 10.0, -23 - i * 2, 13, 36);
      c.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        p..color = _silver,
      );
      c.drawCircle(Offset(6 + i * 10.0, -15 - i * 2), 3, p..color = _black);
    }
  } else {
    final long = {'sniper', 'laser', 'ion'}.contains(id),
        barrels = id == 'machinegun' ? 3 : 1;
    for (var i = 0; i < barrels; i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, -9 + i * 8.0, long ? 74 : 47, 11),
          const Radius.circular(3),
        ),
        p..color = i.isEven ? _silver : _dark,
      );
      c.drawLine(
        Offset(13, -5 + i * 8.0),
        Offset(long ? 65 : 40, -5 + i * 8.0),
        p
          ..strokeWidth = 2
          ..color = {'flame', 'electric'}.contains(id) ? _amber : _mint,
      );
    }
  }
  if (fire > 0)
    c.drawCircle(
      const Offset(60, -4),
      9 * fire,
      p..color = _mint.withValues(alpha: .7 * fire),
    );
  c.restore();
}

void _hood(Canvas c, CobraRig rig, double hood, bool cached, double threat) {
  for (final side in [-1, 1]) {
    c.save();
    c.translate(-side * 24.0, 21);
    c.scale(side * (.8 + .9 * hood) * (1 - .4 * rig.wrap), 1);
    c.rotate((1 - hood) * .2);
    _drawPart(c, 'hood', cached: cached);
    if (threat > .01) {
      final warning = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..color = _amber.withValues(alpha: .8 * threat);
      for (var i = 0; i < 3; i++) {
        final y = -34 + i * 27.0;
        c.drawPath(
          Path()
            ..moveTo(-43, y)
            ..lineTo(-23, y - 8)
            ..lineTo(-35, y + 8),
          warning,
        );
      }
    }
    c.restore();
  }
}

void drawCobraHood(Canvas c, CobraRig rig, GamePose pose) {
  final growth = pose.extra['cobraGrowth'] ?? 0;
  c.save();
  c.translate(rig.head.dx, rig.head.dy);
  c.scale(rig.scale * rig.facing * (1 + growth), rig.scale * (1 + growth));
  c.rotate(rig.headAngle);
  _hood(
    c,
    rig,
    pose.extra['cobraHood'] ?? .65,
    true,
    pose.extra['cobraThreat'] ?? 0,
  );
  c.restore();
}

void drawCobraHead(
  Canvas c,
  CobraRig rig,
  GamePose pose, {
  bool cached = true,
  Offset gaze = Offset.zero,
  bool includeHood = true,
}) {
  final power = pose.extra['cobraPower'] ?? 1,
      hood = pose.extra['cobraHood'] ?? .65,
      jaw = pose.extra['cobraJaw'] ?? 0,
      tongue = pose.extra['cobraTongue'] ?? 0,
      charge = pose.extra['cobraCharge'] ?? 0,
      growth = pose.extra['cobraGrowth'] ?? 0,
      threat = pose.extra['cobraThreat'] ?? 0;
  c.save();
  c.translate(rig.head.dx, rig.head.dy);
  c.scale(rig.scale * rig.facing * (1 + growth), rig.scale * (1 + growth));
  c.rotate(rig.headAngle);
  if (includeHood) _hood(c, rig, hood, cached, threat);
  _weapon(c, pose.weapon, pose.extra['cobraMuzzle'] ?? 0);
  c.save();
  c.translate(-30, 20);
  c.rotate(jaw * .40);
  c.translate(30, 0);
  _drawPart(c, 'jaw', cached: cached);
  c.restore();
  if (tongue > .01) {
    final p = Paint()
      ..color = _amber.withValues(alpha: power)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final start = Offset(31, 26 + jaw * 13),
        end = start + Offset(38 * tongue, 3 * math.sin(tongue * 6));
    c.drawLine(start, end, p);
    c.drawLine(end, end + Offset(12 * tongue, -5 * tongue), p);
    c.drawLine(end, end + Offset(12 * tongue, 6 * tongue), p);
  }
  _drawPart(c, 'head', cached: cached);
  final p = Paint();
  c.drawOval(
    Rect.fromCenter(
      center: const Offset(1, 39),
      width: 58,
      height: 9 + 18 * jaw,
    ),
    p..color = _black,
  );
  // Each hollow fang folds on its own socket. The venom channel remains
  // visible along the metal needle when the jaws open for the strike or spit.
  for (final side in [-1, 1]) {
    c.save();
    c.translate(side < 0 ? -23 : 31, side < 0 ? 28 : 24);
    c.rotate((side < 0 ? -.14 : .10) + .16 * jaw);
    final length = 36 + 18 * jaw;
    final fang = Path()
      ..moveTo(-6, 0)
      ..quadraticBezierTo(-8, 21, 0, length)
      ..quadraticBezierTo(8, 22, 7, -2)
      ..close();
    c.drawPath(
      fang,
      p
        ..style = PaintingStyle.fill
        ..color = _silver,
    );
    c.drawPath(
      fang,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = _dark,
    );
    c.drawLine(
      const Offset(-2, 3),
      Offset(-1, length - 9),
      p
        ..strokeWidth = 2.5
        ..color = _mint.withValues(alpha: power * (.45 + .55 * charge)),
    );
    c.drawCircle(
      const Offset(1, 0),
      4,
      p
        ..style = PaintingStyle.fill
        ..color = _dark,
    );
    if (charge > .2) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(0, length + 2),
          width: 4 + 3 * charge,
          height: 6 + 6 * charge,
        ),
        p..color = const Color(0xFFB7F652).withValues(alpha: charge * power),
      );
    }
    c.restore();
  }
  // Visible pressure chambers drive the spit: pistons compress the fluid before
  // the jaw opens, so the attack reads as a squirt rather than a tiny bullet.
  for (final side in [-1, 1]) {
    final center = Offset(side * 37.0, 27);
    final r = 8 + 4 * charge;
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 2 * r, height: 25 + 8 * charge),
        const Radius.circular(6),
      ),
      p
        ..color = _silver
        ..style = PaintingStyle.fill,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: 2 * r - 5,
          height: 19 + 8 * charge,
        ),
        const Radius.circular(4),
      ),
      p..color = _green.withValues(alpha: .5 + .5 * power),
    );
    c.drawLine(
      center + Offset(-r + 3, 7 - 12 * charge),
      center + Offset(r - 3, 7 - 12 * charge),
      p
        ..color = _mint.withValues(alpha: power)
        ..strokeWidth = 3,
    );
    c.drawCircle(
      center + const Offset(-2, -5),
      2.2,
      p..color = _edge.withValues(alpha: power * .8),
    );
  }
  final eye = Offset(3 + gaze.dx.clamp(-3, 3), 3 + gaze.dy.clamp(-2, 2));
  c.save();
  c.translate(eye.dx, eye.dy);
  c.scale(pose.eyeX, pose.eyeY);
  c.drawCircle(
    Offset.zero,
    22,
    p
      ..color = Colors.white
      ..shader = RadialGradient(
        colors: [
          _mint.withValues(alpha: power),
          const Color(0xFF2D9890).withValues(alpha: power),
          _black,
        ],
      ).createShader(const Rect.fromLTWH(-22, -22, 44, 44)),
  );
  p.shader = null;
  c.save();
  c.rotate(charge * 2 + rig.pressure * .3);
  for (var i = 0; i < 8; i++) {
    c.rotate(math.pi / 4);
    c.drawLine(
      const Offset(14, -4),
      const Offset(18, 3),
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _silver.withValues(alpha: power),
    );
  }
  c.restore();
  c.drawOval(
    Rect.fromCenter(
      center: Offset(3 + gaze.dx.clamp(-3, 3), 0),
      width: 6 - 3.5 * threat,
      height: 27,
    ),
    p
      ..style = PaintingStyle.fill
      ..color = _black,
  );
  c.drawCircle(
    const Offset(-7, -8),
    4,
    p..color = _edge.withValues(alpha: power * .85),
  );
  c.restore();
  if (threat > .01) {
    c.drawLine(
      const Offset(-20, -14),
      Offset(0, -15 + 6 * threat),
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * threat
        ..color = _silver,
    );
    c.drawLine(Offset(0, -15 + 6 * threat), const Offset(21, -14), p);
  }
  // Hinged armored eyelids show intent without a cartoon mouth.
  if (pose.sad > 0)
    c.drawLine(
      const Offset(-16, 2),
      const Offset(21, -3),
      p
        ..color = _silver
        ..strokeWidth = 4,
    );
  c.restore();
}
