import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'titan_model.dart';
import 'titan_motion.dart';
import 'showroom_finish.dart';

const _atlasBounds = Rect.fromLTRB(-230, -210, 230, 160);
const _density = 2.0;
const showroomPieceBounds = <Rect>[
  Rect.fromLTRB(-230, -210, -70, 160),
  Rect.fromLTRB(70, -210, 230, 160),
  Rect.fromLTRB(-70, -210, 70, -78),
  Rect.fromLTRB(-70, -78, 70, -34),
  Rect.fromLTRB(-70, -34, 70, 14),
  Rect.fromLTRB(-70, 14, 70, 48),
  Rect.fromLTRB(-70, 48, 0, 160),
  Rect.fromLTRB(0, 48, 70, 160),
];
const showroomPieceCenters = <Offset>[
  Offset(-130, -20),
  Offset(130, -20),
  Offset(0, -126),
  Offset(0, -56),
  Offset(0, -10),
  Offset(0, 31),
  Offset(-35, 104),
  Offset(35, 104),
];
const _radii = [75.0, 75.0, 48.0, 35.0, 32.0, 28.0, 22.0, 22.0];
ui.Image? _atlas;
ui.Picture? _picture;
int _recordings = 0;

Map<String, int> get showroomTargetCacheStats => {
  'atlases': _atlas == null ? 0 : 1,
  'pictures': _picture == null ? 0 : 1,
  'recordings': _recordings,
  'parts': 8,
  'rasterBytes': _atlas == null ? 0 : _atlas!.width * _atlas!.height * 4,
  'budgetBytes': 4 * 1024 * 1024,
};
void clearShowroomTargetCaches() {
  _atlas?.dispose();
  _picture?.dispose();
  _atlas = null;
  _picture = null;
}

void warmShowroomTarget() {
  if (_picture != null) return;
  final recorder = ui.PictureRecorder(), c = Canvas(recorder);
  final pose = GamePose(0);
  applyTitanPose(pose, 'idle', 0, clock: 0);
  pose.bodyY = 0;
  pose.head = 0;
  pose.headY = -117;
  pose.armL = pose.armR = 0;
  pose.foreL = pose.foreR = 0;
  pose.weapon = '';
  pose.deploy = 0;
  // A blue-grey training duplicate, not a combatant. The ordinary Titan
  // renderer retains its default shadow and every existing animation.
  drawTitanModel(
    c,
    pose,
    Offset.zero,
    1,
    1,
    accent: const Color(0xFF86B6D2),
    cacheStaticAssemblies: false,
    contactShadow: false,
  );
  _picture = recorder.endRecording();
  _recordings++;
  try {
    final raster = ui.PictureRecorder(), rc = Canvas(raster);
    rc.scale(_density);
    rc.translate(-_atlasBounds.left, -_atlasBounds.top);
    rc.drawPicture(_picture!);
    final imagePicture = raster.endRecording();
    _atlas = imagePicture.toImageSync(
      (_atlasBounds.width * _density).round(),
      (_atlasBounds.height * _density).round(),
    );
    imagePicture.dispose();
  } on UnsupportedError {
    /* The clipped vector fallback uses the same parts. */
  }
}

class ShowroomPiecePose {
  const ShowroomPiecePose(this.offset, this.rotation, this.scale);
  final Offset offset;
  final double rotation, scale;
}

ShowroomPiecePose sampleShowroomPiece(
  ShowroomFinishFrame f,
  int i, {
  bool reduced = false,
}) {
  if (f.intact) return const ShowroomPiecePose(Offset.zero, 0, 1);
  final home = showroomPieceCenters[i];
  ShowroomPiecePose at(double age) {
    final implode = f.style == ShowroomFinishStyle.implode;
    final delay = switch (f.style) {
      ShowroomFinishStyle.fracture => i * .025,
      ShowroomFinishStyle.salvo => const [
        0.0,
        .045,
        .19,
        .10,
        .14,
        .22,
        .26,
        .29,
      ][i],
      ShowroomFinishStyle.melt => const [
        .18,
        .24,
        .40,
        .08,
        0.0,
        .14,
        .48,
        .53,
      ][i],
      ShowroomFinishStyle.implode => .18,
    };
    final center = const Offset(0, -30);
    if (implode && age < .18) {
      final compress = .55 * smooth(age / .18);
      return ShowroomPiecePose(
        (center - home) * compress,
        (i.isEven ? 1 : -1) * compress * .16,
        1 - compress * .20,
      );
    }
    final t = math.max(0.0, age - delay), power = reduced ? .55 : 1.0;
    final side = i == 0
        ? -1.0
        : i == 1
        ? 1.0
        : (i.isEven ? -1.0 : 1.0);
    final seed = f.seed.isEven ? 1.0 : -1.0;
    final speed = switch (f.style) {
      ShowroomFinishStyle.fracture => 1.0,
      ShowroomFinishStyle.salvo => .85,
      ShowroomFinishStyle.melt => .48,
      ShowroomFinishStyle.implode => 1.45,
    };
    final start = implode ? (center - home) * .55 : Offset.zero;
    final vx =
        side *
        (i < 2
            ? 105.0
            : i == 2
            ? 72.0
            : 40.0) *
        speed *
        power *
        (i == 2 ? seed : 1);
    final vy =
        -(i == 2
            ? 235.0
            : i < 2
            ? 190.0
            : 125.0) *
        speed *
        power;
    const gravity = 560.0;
    final distance = math.max(0.0, 126 - _radii[i] - home.dy - start.dy);
    final ground =
        (-vy + math.sqrt(vy * vy + 2 * gravity * distance)) / gravity;
    final flight = math.min(t, ground), land = math.max(0.0, t - ground);
    final x = start.dx + vx * flight + vx * .13 * (1 - math.exp(-5 * land));
    final y =
        start.dy +
        vy * flight +
        .5 * gravity * flight * flight -
        (land > 0 ? math.sin(land * 11).abs() * 9 * math.exp(-4 * land) : 0);
    final rotation =
        (i.isEven ? 1 : -1) * (1.5 + (i % 3) * .55) * flight * speed * power;
    return ShowroomPiecePose(
      Offset(x, y),
      rotation,
      f.style == ShowroomFinishStyle.melt ? 1 - .16 * unit(t / .8) : 1,
    );
  }

  if (f.rebuilding) {
    final fallen = at(2.1), u = f.rebuild;
    return ShowroomPiecePose(
      fallen.offset * (1 - u) + Offset(0, -65 * math.sin(math.pi * u)),
      fallen.rotation * (1 - u),
      fallen.scale + (1 - fallen.scale) * u,
    );
  }
  return at(f.age);
}

/// Cached mechanical body, physical-looking salvage, and timed reconstruction.
/// The caller gates this behind demonstration && !arena.
void paintShowroomTarget(
  Canvas c,
  ShowroomFinishFrame f,
  Offset origin,
  double s,
  Size viewport, {
  double recoil = 0,
  double compression = 0,
  bool reduced = false,
  Color energy = const Color(0xFF9DB6FF),
}) {
  warmShowroomTarget();
  final p = Paint()..filterQuality = FilterQuality.low;
  final floor = origin.dy + 126 * s;
  c.drawOval(
    Rect.fromCenter(
      center: Offset(origin.dx, floor + 2 * s),
      width: 300 * s,
      height: 22 * s,
    ),
    p..color = const Color(0x55091322),
  );
  p.color = Colors.white;
  final dark = Color.lerp(
    Colors.white,
    const Color(0xFF4D5969),
    f.darkening * .75,
  )!;
  p.colorFilter = ColorFilter.mode(dark, BlendMode.modulate);
  void part(int i, ShowroomPiecePose move) {
    final bounds = showroomPieceBounds[i], home = showroomPieceCenters[i];
    var at =
        origin +
        Offset(-(home.dx + move.offset.dx), home.dy + move.offset.dy) * s;
    final margin = _radii[i] * s * .7 + 4;
    at = Offset(
      at.dx.clamp(margin, math.max(margin, viewport.width - margin)),
      at.dy,
    );
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(-move.rotation);
    c.scale(-s * move.scale, s * move.scale);
    if (_atlas != null) {
      final src = Rect.fromLTWH(
        (bounds.left - _atlasBounds.left) * _density,
        (bounds.top - _atlasBounds.top) * _density,
        bounds.width * _density,
        bounds.height * _density,
      );
      c.drawImageRect(_atlas!, src, bounds.shift(-home), p);
    } else {
      c.translate(-home.dx, -home.dy);
      c.clipRect(bounds);
      c.drawPicture(_picture!);
    }
    c.restore();
  }

  if (f.intact) {
    c.save();
    c.translate(origin.dx + recoil * 5 * s, origin.dy);
    c.scale(-s * (1 + compression * .06), s * (1 - compression * .13));
    c.rotate(-recoil * .055);
    if (_atlas != null)
      c.drawImageRect(
        _atlas!,
        Rect.fromLTWH(
          0,
          0,
          _atlas!.width.toDouble(),
          _atlas!.height.toDouble(),
        ),
        _atlasBounds,
        p,
      );
    else
      c.drawPicture(_picture!);
    c.restore();
  } else {
    for (var i = 0; i < 8; i++)
      part(i, sampleShowroomPiece(f, i, reduced: reduced));
  }
  p.colorFilter = null;
  void line(Offset a, Offset b, Color col, double width, double alpha) =>
      c.drawLine(
        a,
        b,
        p
          ..shader = null
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * s
          ..color = col.withValues(alpha: unit(alpha))
          ..strokeCap = StrokeCap.round,
      );
  final core = origin + Offset(0, -8) * s;
  if (f.age >= 0 && f.age < 1.2 && !f.rebuilding) {
    final delayed = f.style == ShowroomFinishStyle.implode
        ? f.age - .18
        : f.age;
    final burst = delayed < 0 ? 0.0 : math.exp(-delayed * 5.0);
    if (f.style == ShowroomFinishStyle.implode && f.age < .18) {
      final r = (130 - 90 * smooth(f.age / .18)) * s;
      c.drawCircle(
        core,
        r,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * s
          ..color = energy,
      );
    }
    if (burst > .01) {
      final r = (22 + 105 * unit(math.max(0, delayed) / .4)) * s;
      final rect = Rect.fromCircle(center: core, radius: r);
      c.drawCircle(
        core,
        r,
        p
          ..style = PaintingStyle.fill
          ..color = Colors.white
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFEFFFFF).withValues(alpha: burst * .85),
              energy.withValues(alpha: burst * .32),
              const Color(0x00102030),
            ],
          ).createShader(rect),
      );
      p.shader = null;
      for (var i = 0; i < (reduced ? 8 : 16); i++) {
        final a = i * 2.4 + f.seed * .7, dir = Offset(math.cos(a), math.sin(a));
        line(
          core + dir * (12 + 25 * unit(delayed / .3)) * s,
          core + dir * (35 + 100 * unit(delayed / .45)) * s,
          i.isEven ? energy : const Color(0xFFFFD4A1),
          i.isEven ? 3 : 1.8,
          burst,
        );
      }
      c.drawOval(
        Rect.fromCenter(
          center: Offset(core.dx, floor),
          width: (70 + 240 * unit(delayed / .5)) * s,
          height: (16 + 32 * unit(delayed / .5)) * s,
        ),
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * s
          ..color = energy.withValues(alpha: burst),
      );
    }
  }
  if (!f.intact && f.age < 2.2) {
    for (var i = 0; i < (reduced ? 3 : 6); i++) {
      final t = unit((f.age - i * .04) / 1.9), side = i.isEven ? -1.0 : 1.0;
      final smoke = core + Offset(side * (13 + i * 10.0), -35 - 105 * t) * s;
      c.drawCircle(
        smoke,
        (5 + 13 * t) * s,
        p
          ..shader = null
          ..style = PaintingStyle.fill
          ..color = const Color(0xFFA9BAC9).withValues(alpha: (1 - t) * .32),
      );
      if (f.style == ShowroomFinishStyle.melt) {
        line(
          core + Offset(side * i * 8, -10 + 20 * t) * s,
          core + Offset(side * i * 8, 15 + 45 * t) * s,
          const Color(0xFFFFA95F),
          2.5,
          (1 - t) * .8,
        );
      }
    }
  }
  if (f.rebuilding) {
    final u = f.rebuild;
    c.drawOval(
      Rect.fromCenter(
        center: Offset(origin.dx, floor),
        width: 300 * s,
        height: 42 * s,
      ),
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * s
        ..color = const Color(0xFF91F5D8),
    );
    final scan = origin.dy + (130 - 315 * u) * s;
    line(
      Offset(origin.dx - 115 * s, scan),
      Offset(origin.dx + 115 * s, scan),
      const Color(0xFFC2FFF0),
      3,
      math.sin(math.pi * u),
    );
    for (var i = 0; i < 4; i++) {
      final x = origin.dx + (i - 1.5) * 49 * s;
      line(
        Offset(x, floor),
        Offset(x, scan),
        const Color(0xFF75E6CE),
        1.3,
        math.sin(math.pi * u) * .4,
      );
    }
  }
}
