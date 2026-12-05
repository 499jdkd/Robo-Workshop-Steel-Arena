import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'volt_motion.dart' show VoltFrame, VoltCue;

const cobraActionSeconds = <String, double>{
  'attack': 1.3,
  'quick': .95,
  'special': 2.3,
  'ultimate': 5.2,
  'guard': 1.8,
  'dodge': 1.05,
  'charge': 2.1,
  'victory': 2.2,
  'defeat': 2.8,
  'joy': 1.5,
  'jump': 1.4,
  'dance': 2.8,
  'anger': 1.5,
  'surprise': 1.2,
  'inspect': 1.9,
  'wave': 1.5,
  'playful': 1.7,
  'feed': 1.7,
};
const cobraReleases = <String, double>{
  'attack': .28,
  'quick': .25,
  'special': .42,
  'ultimate': .30,
  'pierce': .28,
  'burst': .25,
  'emp': .42,
};
const cobraCues = <String, List<VoltCue>>{
  'attack': [
    VoltCue(.13, 'cobra_servo'),
    VoltCue(.27, 'cobra_hiss'),
    VoltCue(.86, 'cobra_bite'),
  ],
  'quick': [VoltCue(.12, 'cobra_slide'), VoltCue(.86, 'cobra_whip')],
  'special': [
    VoltCue(.14, 'cobra_charge'),
    VoltCue(.24, 'cobra_hiss'),
    VoltCue(.42, 'cobra_spit'),
    VoltCue(.90, 'cobra_lock'),
  ],
  'ultimate': [
    VoltCue(.08, 'cobra_charge'),
    VoltCue(.20, 'cobra_slide'),
    VoltCue(.28, 'cobra_hiss'),
    VoltCue(.64, 'cobra_lock'),
    VoltCue(.67, 'cobra_crush'),
    VoltCue(.77, 'cobra_crush'),
    VoltCue(.87, 'cobra_crush'),
  ],
  'guard': [VoltCue(.09, 'cobra_servo'), VoltCue(.28, 'cobra_lock')],
  'dodge': [VoltCue(.14, 'cobra_slide')],
  'charge': [VoltCue(.17, 'cobra_charge')],
  'joy': [VoltCue(.22, 'robot_reply_beast')],
  'dance': [
    VoltCue(.1, 'cobra_servo'),
    VoltCue(.16, 'robot_dance_tick'),
    VoltCue(.43, 'robot_dance_tick'),
    VoltCue(.72, 'robot_dance_tick'),
  ],
  'victory': [VoltCue(.12, 'victory'), VoltCue(.55, 'cobra_lock')],
  'defeat': [VoltCue(.16, 'cobra_shutdown')],
  'anger': [VoltCue(.19, 'cobra_hiss')],
  'surprise': [VoltCue(.12, 'robot_surprise')],
  'jump': [VoltCue(.13, 'cobra_servo'), VoltCue(.76, 'cobra_slide')],
  'inspect': [VoltCue(.22, 'cobra_servo')],
  'wave': [VoltCue(.20, 'robot_reply_beast')],
  'playful': [VoltCue(.32, 'cobra_spit')],
};
Iterable<String> cobraCuesCrossed(
  String name,
  double before,
  double after,
) sync* {
  if (!before.isFinite || !after.isFinite || after < before) return;
  for (final cue in cobraCues[name] ?? const <VoltCue>[]) {
    if (before < cue.at && after >= cue.at) yield cue.name;
  }
}

double _hold(double t, double a, double b, double c, double d) =>
    smooth((t - a) / (b - a)) * (1 - smooth((t - c) / (d - c)));
double cobraPressure(double t) => math.max(
  pulse(t, .63, .71),
  math.max(pulse(t, .73, .81), pulse(t, .83, .91)),
);

VoltFrame applyCobraPose(
  GamePose p,
  String action,
  double t, {
  String equippedWeapon = '',
  double clock = 0,
  double? guardImpact,
}) {
  t = unit(t);
  p.x = p.y = p.rotation = p.body = p.bodyY = 0;
  p.armL = p.armR = p.foreL = p.foreR = 0;
  p.headY = -80;
  p.weapon = equippedWeapon;
  p.deploy = equippedWeapon.isEmpty ? 0 : 1;
  p.eyeX = 1;
  p.eyeY = clock % 4.9 > 4.77 ? .14 : 1;
  p.head = .035 * math.sin(clock * 1.6);
  p.smile = .1;
  p.sad = p.focus = p.brow = p.shield = 0;
  var hood = .65, jaw = .03, tongue = 0.0, charge = 0.0, lunge = 0.0;
  var whip = 0.0, coil = 0.0, wrap = 0.0, pressure = 0.0, power = 1.0;
  var growth = 0.0, gait = .2, sweep = 0.0, discharge = 0.0;
  var advance = 0.0, tension = 0.0, threat = 0.0;
  switch (action) {
    case 'attack':
      charge = _hold(t, .05, .24, .27, .46);
      advance = _hold(t, .15, .52, .91, 1);
      tension = _hold(t, .03, .23, .66, .76);
      threat = math.max(tension, pulse(t, .70, .95));
      lunge = _hold(t, .72, .86, .9, 1);
      sweep = -.35 * tension;
      gait = .2 + 1.5 * advance;
      p.x = -13 * charge;
      hood += .22 * charge;
      jaw = .85 * _hold(t, .2, .52, .9, 1);
      discharge = pulse(t, .85, .99);
      p.focus = charge;
      p.eyeY *= .72;
    case 'quick':
      advance = _hold(t, .08, .34, .91, 1);
      gait = .2 + 1.8 * advance;
      whip = _hold(t, .25, .86, .90, 1);
      sweep = math.sin(t * math.pi * 2) * .25;
      hood = .45;
      p.x = -10 * math.sin(t * math.pi);
      discharge = pulse(t, .84, .99);
      threat = .65 * whip;
    case 'special':
      charge = _hold(t, .03, .4, .42, .69);
      jaw = 1.2 * _hold(t, .24, .40, .61, .82);
      hood = .68 + .35 * charge;
      tongue = .4 * charge;
      p.x = -15 * charge - 12 * pulse(t, .42, .63);
      p.head -= .14 * pulse(t, .42, .63);
      tension = .55 * charge;
      threat = .9 * charge;
      discharge = pulse(t, .86, .99);
    case 'ultimate':
      charge = _hold(t, .02, .28, .31, .60);
      growth = .24 * _hold(t, .06, .27, .92, 1);
      advance = _hold(t, .18, .40, .95, 1);
      wrap = _hold(t, .40, .65, .90, .96);
      gait = .2 + 1.6 * advance * (1 - wrap);
      pressure = cobraPressure(t) * wrap;
      hood = .65 + .6 * math.max(charge, wrap);
      jaw = .7 * _hold(t, .2, .42, .92, 1);
      tongue = .5 * charge;
      discharge = pressure;
      p.eyeY *= .65;
      threat = math.max(charge, wrap);
      tension = .4 * charge * (1 - wrap);
    case 'guard':
      coil = _hold(t, .02, .2, .82, 1);
      hood = .6 + .35 * coil;
      p.shield = _hold(t, .04, .30, .84, 1);
      pressure = guardImpact ?? 0;
      p.head = -.16 * pressure;
      threat = .65 * coil;
    case 'dodge':
      final slip = _hold(t, .05, .20, .54, 1);
      p.x = -88 * slip;
      p.y = 38 * slip;
      coil = .78 * slip;
      hood = .65 - .40 * slip;
      gait = 1.2 * slip;
      sweep = .7 * slip;
    case 'charge':
      coil = _hold(t, .04, .32, .82, 1);
      charge = _hold(t, .09, .4, .79, 1);
      hood = .65 + .23 * charge;
      tongue = .6 * charge;
    case 'defeat':
      power = 1 - smooth((t - .12) / .75);
      p.y = 58 * (1 - power);
      p.head = .26 * (1 - power);
      p.sad = 1 - power;
      hood = .65 - .42 * (1 - power);
      jaw = .17 * (1 - power);
    case 'victory':
      hood = .65 + .4 * pulse(t, .05, .95);
      sweep = .24 * math.sin(t * math.pi * 6);
      tongue = pulse(t, .32, .58);
      p.y = -14 * pulse(t, .05, .95);
      p.eyeY *= .7;
      p.smile = 1;
    case 'dance':
      sweep = .65 * math.sin(t * math.pi * 8) * pulse(t, 0, 1);
      hood = .65 + .25 * math.sin(t * math.pi * 6) * pulse(t, 0, 1);
      p.head = .22 * math.sin(t * math.pi * 8);
      p.y = -9 * math.sin(t * math.pi * 8).abs();
      gait = .75;
      p.eyeY *= .75;
    case 'jump':
      final jump = pulse(t, .18, .82);
      p.y = -62 * math.pow(jump, 1.4) + 12 * pulse(t, .02, .18);
      coil = .6 * _hold(t, .01, .16, .35, .85);
      hood = .65 + .25 * jump;
    case 'joy':
    case 'feed':
      sweep = .2 * math.sin(t * math.pi * 4) * pulse(t, 0, 1);
      hood = .65 + .25 * pulse(t, .03, .92);
      tongue = pulse(t, .25, .55);
      p.y = -12 * pulse(t, .03, .92);
      p.eyeY *= .64;
      p.smile = 1;
    case 'anger':
      hood = .65 + .45 * pulse(t, .02, .96);
      jaw = .45 * pulse(t, .12, .8);
      tongue = .7 * pulse(t, .2, .52);
      p.eyeY *= .6;
      p.head = .10 * math.sin(t * 20) * pulse(t, .1, .8);
      threat = pulse(t, .02, .96);
      tension = .65 * threat;
    case 'surprise':
      p.x = -23 * pulse(t, .03, .85);
      p.y = -14 * pulse(t, .05, .85);
      hood = .65 + .35 * pulse(t, .05, .85);
      p.eyeY *= 1.2;
      jaw = .4 * pulse(t, .12, .78);
    case 'wave':
      p.head = .18 * math.sin(t * math.pi * 4) * pulse(t, 0, 1);
      tongue = pulse(t, .25, .54);
      hood = .65 + .3 * pulse(t, .1, .9);
    case 'playful':
    case 'inspect':
      tongue = pulse(t, .25, .54);
      p.head = .16 * math.sin(t * math.pi * 2) * pulse(t, 0, 1);
      hood = .65 + .2 * pulse(t, .12, .85);
    case 'move':
      gait = 1;
      hood = .45;
    default:
      tongue = clock % 9.3 > 8.8
          ? math.sin((clock % 9.3 - 8.8) * math.pi / .5)
          : 0;
  }
  final breath = math.sin(clock * 2.1) * power;
  if (action == 'idle' || action == 'move') hood += .025 * breath;
  if (action == 'defeat') gait *= power;
  p.extra.addAll({
    'cobraMuzzle':
        equippedWeapon.isNotEmpty && {'attack', 'quick'}.contains(action)
        ? pulse(t, cobraReleases[action]!, cobraReleases[action]! + .12)
        : 0,
    'cobraAdvance': advance,
    'cobraTension': tension,
    'cobraThreat': threat,
    'cobraBreath': breath,
    'cobraHood': hood,
    'cobraJaw': jaw,
    'cobraTongue': tongue,
    'cobraCharge': charge,
    'cobraLunge': lunge,
    'cobraWhip': whip,
    'cobraCoil': coil,
    'cobraWrap': wrap,
    'cobraPressure': pressure,
    'cobraPower': power,
    'cobraGrowth': growth,
    'cobraGait': gait,
    'cobraSweep': sweep,
  });
  return VoltFrame(
    action: action,
    t: t,
    charge: charge,
    discharge: discharge,
    shield: p.shield,
    shieldHit: guardImpact ?? 0,
    power: power,
    coilGlow: power,
    coreGlow: charge,
    trail: action == 'dodge' ? _hold(t, .08, .18, .55, .94) : 0,
    smoke: action == 'defeat' ? pulse(t, .2, 1) : 0,
    sparks: action == 'victory' ? pulse(t, .12, .95) : 0,
    camera: action == 'ultimate' ? pressure * .7 : 0,
    flash: action == 'ultimate' ? pulse(t, .88, .96) * .3 : 0,
  );
}

void blendCobraPose(GamePose pose, GamePose previous, double weight) {
  final w = smooth(weight);
  pose.blendFrom(previous, w);
  for (final key
      in pose.extra.keys.where((k) => k.startsWith('cobra')).toList()) {
    final before = previous.extra[key] ?? pose.extra[key]!;
    pose.extra[key] = before + (pose.extra[key]! - before) * w;
  }
}

class CobraLink {
  const CobraLink(this.position, this.angle, this.radius, this.behind);
  final Offset position;
  final double angle, radius;
  final bool behind;
}

class CobraRig {
  const CobraRig(
    this.links,
    this.head,
    this.headAngle,
    this.strike,
    this.socket,
    this.wrap,
    this.pressure,
    this.scale,
    this.facing,
    this.origin,
  );
  final List<CobraLink> links;
  final Offset head, strike, socket, origin;
  final double headAngle, wrap, pressure, scale, facing;
}

/// Attach fluid and effects to the actual rotating, opening mouth.
Offset cobraMouth(CobraRig rig, GamePose pose) {
  final q = Offset(43, 24 + 8 * (pose.extra['cobraJaw'] ?? 0));
  final a = rig.headAngle,
      scale = rig.scale * (1 + (pose.extra['cobraGrowth'] ?? 0));
  return rig.head +
      Offset(
            (q.dx * math.cos(a) - q.dy * math.sin(a)) * rig.facing,
            q.dx * math.sin(a) + q.dy * math.cos(a),
          ) *
          scale;
}

const cobraMaxPitch = 22.0;

Offset _bezier(Offset a, Offset b, Offset c, Offset d, double t) {
  final v = 1 - t;
  return a * (v * v * v) +
      b * (3 * v * v * t) +
      c * (3 * v * t * t) +
      d * (t * t * t);
}

Offset _rest(double u, double clock, double gait, double sweep) {
  final section = (u * 3).clamp(0.0, 2.999999), t = section % 1;
  final point = switch (section.floor()) {
    0 => _bezier(
      const Offset(-175, 112),
      const Offset(-100, 134),
      const Offset(90, 135),
      const Offset(82, 72),
      t,
    ),
    1 => _bezier(
      const Offset(82, 72),
      const Offset(80, 23),
      const Offset(-73, 64),
      const Offset(-55, -2),
      t,
    ),
    _ => _bezier(
      const Offset(-55, -2),
      const Offset(-45, -69),
      const Offset(13, -106),
      const Offset(75, -79),
      t,
    ),
  };
  return point +
      Offset(
        math.sin(u * 13 - clock * (2 + gait * 5)) * gait * 8 * (1 - u),
        math.sin(u * 10 - clock * 3) * gait * 4 * (1 - u),
      ) +
      Offset(sweep * math.sin(u * math.pi) * 45, 0);
}

/// A continuous spine: the body itself leaves its place and wraps the live foe.
/// Depth is retained per link so the same body can pass behind and in front.
CobraRig sampleCobraRig(
  GamePose pose,
  Offset origin,
  Offset target,
  double s,
  double facing, {
  double clock = 0,
  double targetRadius = 74,
}) {
  double f(String key, double fallback) => pose.extra[key] ?? fallback;
  final wrap = f('cobraWrap', 0),
      pressure = f('cobraPressure', 0),
      coil = f('cobraCoil', 0),
      lunge = f('cobraLunge', 0),
      whip = f('cobraWhip', 0),
      gait = f('cobraGait', .2),
      sweep = f('cobraSweep', 0);
  final advance = f('cobraAdvance', 0);
  final tension = f('cobraTension', 0), breath = f('cobraBreath', 0);
  final approach = math.max(0.0, (target.dx - origin.dx) * facing - 160 * s);
  final base = origin + Offset(approach * facing * advance, 0);
  Offset world(Offset p) => base + Offset(p.dx * facing, p.dy) * s;
  Offset rest(double u) =>
      _rest(u, clock, gait, sweep) +
      Offset(
        -35 * tension * math.pow(u, 2) + 4 * breath * math.pow(u, 3),
        14 * tension * math.pow(u, 2) - 3 * breath * math.pow(u, 3),
      );
  final restHead = world(rest(1));
  final biteHead = target - Offset(44 * facing, 19) * s;
  final points = <Offset>[];
  final depths = <bool>[];
  const count = 56;
  for (var i = 0; i < count; i++) {
    final u = i / (count - 1);
    var p = world(rest(u));
    p += (biteHead - restHead) * (lunge * math.pow(u, 3));
    p += (target - world(rest(0))) * (whip * math.pow(1 - u, 3));
    final theta =
        (1 - u) * math.pi * 3.5 + math.pi + (1 - wrap) * math.pi * 1.4;
    final defensiveTheta = u * math.pi * 4.6 + math.pi / 2;
    var defensive =
        origin +
        Offset(
              math.cos(defensiveTheta) * 68 * facing,
              79 - u * 70 + math.sin(defensiveTheta) * 15,
            ) *
            s;
    if (pose.shield > 0) {
      defensive = Offset.lerp(
        defensive,
        origin + Offset(35 * facing, -55) * s,
        smooth((u - .72) / .28) * pose.shield,
      )!;
    }
    p = Offset.lerp(p, defensive, coil)!;
    final radius = targetRadius * (1 - .15 * pressure);
    final around =
        target +
        Offset(
              math.cos(theta) * radius * facing,
              78 - u * 150 + math.sin(theta) * 19,
            ) *
            s;
    final localWrap = smooth((wrap - (1 - u) * .3) / .7);
    p = Offset.lerp(p, around, localWrap)!;
    points.add(p);
    depths.add(localWrap > .25 && math.sin(theta) < -.08 && u < .94);
  }
  double radius(int i) =>
      (.35 + .65 * smooth(i / 13)) * (1 + f('cobraGrowth', 0) * .6);
  // Inextensible mechanical joints: let the rest of the body follow a strike
  // rather than stretching the neck into a row of separated balls.
  if (whip > .01) {
    for (var i = 1; i < count; i++) {
      final d = points[i] - points[i - 1],
          limit = cobraMaxPitch * s * math.min(radius(i), radius(i - 1));
      if (d.distance > limit)
        points[i] = points[i - 1] + d * (limit / d.distance);
    }
  } else {
    for (var i = count - 2; i >= 0; i--) {
      final d = points[i] - points[i + 1],
          limit = cobraMaxPitch * s * math.min(radius(i), radius(i + 1));
      if (d.distance > limit)
        points[i] = points[i + 1] + d * (limit / d.distance);
    }
  }
  final links = <CobraLink>[];
  for (var i = 0; i < count; i++) {
    final delta = i == count - 1
        ? points[i] - points[i - 1]
        : points[i + 1] - points[i];
    links.add(
      CobraLink(
        points[i],
        math.atan2(delta.dy, delta.dx),
        radius(i),
        depths[i],
      ),
    );
  }
  final head = points.last;
  final headTarget = target - Offset(0, 85 * s * wrap);
  final aim = math.atan2(
    (headTarget - head).dy,
    (headTarget - head).dx * facing,
  );
  final headAngle = pose.head + (aim - pose.head) * math.max(lunge, wrap * .75);
  final growth = 1 + f('cobraGrowth', 0);
  Offset headPoint(Offset q) =>
      head +
      Offset(
            (q.dx * math.cos(headAngle) - q.dy * math.sin(headAngle)) * facing,
            q.dx * math.sin(headAngle) + q.dy * math.cos(headAngle),
          ) *
          (s * growth);
  final strike = Offset.lerp(
    head + Offset(44 * facing, 19) * s,
    target,
    lunge,
  )!;
  return CobraRig(
    links,
    head,
    headAngle,
    strike,
    headPoint(const Offset(-25, -27)),
    wrap,
    pressure,
    s,
    facing,
    origin,
  );
}
