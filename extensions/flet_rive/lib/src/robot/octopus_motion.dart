import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game_motion.dart';
import 'volt_motion.dart' show VoltFrame, VoltCue;

const octopusActionSeconds = <String, double>{
  'attack': 1.35,
  'quick': 1.1,
  'special': 2.6,
  'ultimate': 5.8,
  'guard': 1.9,
  'dodge': 1.1,
  'charge': 2.2,
  'joy': 1.7,
  'feed': 1.7,
  'jump': 1.6,
  'surprise': 1.4,
  'anger': 1.8,
  'dance': 3.2,
  'inspect': 2.0,
  'wave': 1.7,
  'playful': 1.9,
  'victory': 2.6,
  'defeat': 3.1,
};
const octopusReleases = <String, double>{
  'attack': .30,
  'pierce': .30,
  'quick': .26,
  'burst': .26,
  'special': .40,
  'emp': .40,
  'ultimate': .35,
};
// Eight visual contacts still resolve as the original single combat action.
const octopusComboArms = [5, 4, 6, 3, 7, 2, 0, 1];
const octopusComboBeats = [.30, .38, .46, .54, .62, .70, .78, .86];
double octopusComboPulse(double t, int beat) => _hold(
  t,
  octopusComboBeats[beat] - .07,
  octopusComboBeats[beat],
  octopusComboBeats[beat] + .015,
  octopusComboBeats[beat] + .085,
);
double octopusArmForce(GamePose p, int index) {
  var force = index == 4 || index == 5 ? p.extra['octStrike'] ?? 0.0 : 0.0;
  if (index >= 4) force = math.max(force, p.extra['octCut'] ?? 0);
  for (var beat = 0; beat < 8; beat++) {
    if (octopusComboArms[beat] == index) {
      force = math.max(force, p.extra['octCombo$beat'] ?? 0);
    }
  }
  return force;
}

const octopusCues = <String, List<VoltCue>>{
  'attack': [VoltCue(.14, 'octopus_servo'), VoltCue(.81, 'octopus_press')],
  'quick': [VoltCue(.12, 'octopus_servo'), VoltCue(.30, 'octopus_combo')],
  'special': [
    VoltCue(.10, 'octopus_charge'),
    VoltCue(.42, 'octopus_servo'),
    VoltCue(.64, 'octopus_cutter'),
    VoltCue(.87, 'octopus_clamp'),
  ],
  'ultimate': [
    VoltCue(.05, 'octopus_anchor'),
    VoltCue(.17, 'octopus_charge'),
    VoltCue(.43, 'octopus_repair'),
    VoltCue(.66, 'octopus_swarm'),
    VoltCue(.70, 'octopus_vortex'),
    VoltCue(.88, 'octopus_collapse'),
  ],
  'guard': [
    VoltCue(.12, 'octopus_anchor'),
    VoltCue(.28, 'octopus_bulkhead'),
    VoltCue(.60, 'shield'),
  ],
  'dodge': [VoltCue(.14, 'octopus_jet')],
  'charge': [VoltCue(.12, 'octopus_charge'), VoltCue(.53, 'octopus_repair')],
  'joy': [VoltCue(.2, 'robot_reply_bio')],
  'feed': [VoltCue(.20, 'feed')],
  'surprise': [VoltCue(.12, 'octopus_servo')],
  'anger': [VoltCue(.18, 'octopus_anchor')],
  'jump': [VoltCue(.13, 'octopus_servo'), VoltCue(.76, 'octopus_anchor')],
  'inspect': [VoltCue(.2, 'octopus_servo')],
  'wave': [VoltCue(.22, 'robot_reply_bio')],
  'playful': [VoltCue(.22, 'octopus_servo'), VoltCue(.63, 'octopus_clamp')],
  'dance': [
    VoltCue(.12, 'robot_dance_bass'),
    VoltCue(.38, 'robot_dance_tick'),
    VoltCue(.65, 'robot_dance_chime'),
  ],
  'victory': [VoltCue(.08, 'victory'), VoltCue(.48, 'octopus_servo')],
  'defeat': [VoltCue(.13, 'octopus_shutdown')],
};
Iterable<String> octopusCuesCrossed(
  String action,
  double before,
  double after,
) sync* {
  if (!before.isFinite || !after.isFinite || after < before) return;
  for (final cue in octopusCues[action] ?? const <VoltCue>[]) {
    if (before < cue.at && after >= cue.at) yield cue.name;
  }
}

double _hold(double t, double a, double b, double c, double d) =>
    smooth((t - a) / (b - a)) * (1 - smooth((t - c) / (d - c)));

double octopusCollapsePulse(double t) => _hold(t, .86, .885, .90, .99);
double octopusWhipPulse(double t) => _hold(t, .79, .82, .85, .99);

VoltFrame applyOctopusPose(
  GamePose p,
  String action,
  double normalizedT, {
  String equippedWeapon = '',
  double clock = 0,
  double? guardImpact,
}) {
  final t = unit(normalizedT);
  p.x = p.y = p.rotation = p.body = p.bodyY = 0;
  p.armL = p.armR = p.foreL = p.foreR = 0;
  p.headY = -130;
  p.head = .035 * math.sin(clock * 1.7);
  p.eyeX = 1;
  p.eyeY = clock % 5.3 > 5.16 ? .15 : 1;
  p.sad = p.focus = p.brow = p.shield = 0;
  p.smile = .05;
  p.weapon = equippedWeapon;
  p.deploy = equippedWeapon.isEmpty ? 0 : 1;
  var advance = 0.0,
      strike = 0.0,
      cut = 0.0,
      crown = 0.0,
      open = 0.0,
      swarm = 0.0;
  var shield = 0.0,
      charge = 0.0,
      power = 1.0,
      gait = .2,
      curl = .0,
      jaw = .1,
      threat = .15;
  var q0 = 0.0, q1 = 0.0, q2 = 0.0, gesture = 0.0, ink = 0.0, repair = 0.0;
  var windup = 0.0,
      anchor = 0.0,
      rotor = 0.0,
      vortex = 0.0,
      compress = 0.0,
      guardRecoil = 0.0,
      scissor = 0.0;
  final combo = List<double>.filled(8, 0);
  switch (action) {
    case 'attack':
      charge = _hold(t, .03, .24, .43, .64);
      advance = _hold(t, .17, .55, .91, 1);
      windup = _hold(t, .02, .28, .55, .78);
      strike = _hold(t, .56, .81, .87, 1);
      jaw = .15 + .65 * strike;
      curl = .45 * charge;
      threat = math.max(charge, strike);
      p.x = -20 * windup - 15 * pulse(t, .84, .99);
      p.head = -.13 * windup + .12 * strike;
      open = .18 * windup;
    case 'quick':
      advance = _hold(t, .06, .29, .92, 1);
      for (var i = 0; i < 8; i++) {
        combo[i] = octopusComboPulse(t, i);
      }
      q0 = combo[0];
      q1 = combo[1];
      q2 = combo[2];
      threat = .8;
      gait = .8;
      jaw = .25;
      p.x = -7 * combo.reduce(math.max);
      p.head = .08 * math.sin(t * math.pi * 16) * pulse(t, .12, .99);
      open = .18 * pulse(t, .08, .98);
    case 'special':
      charge = _hold(t, .03, .34, .53, .81);
      advance = .75 * _hold(t, .20, .52, .92, 1);
      cut = _hold(t, .38, .69, .89, 1);
      scissor = _hold(t, .18, .48, .91, 1);
      open = .3 * charge;
      repair = .45 * _hold(t, .58, .72, .89, 1);
      jaw = .3 + .5 * cut;
      curl = .35 * charge;
      threat = math.max(charge, cut);
      p.head = -.08 * charge;
    case 'ultimate':
      anchor = _hold(t, .01, .12, .26, .40);
      charge = _hold(t, .07, .42, .68, .91);
      crown = _hold(t, .18, .43, .91, 1);
      open = _hold(t, .14, .40, .88, 1);
      swarm = _hold(t, .42, .66, .91, 1);
      rotor = _hold(t, .25, .55, .84, .99);
      vortex = _hold(t, .59, .76, .89, .98);
      compress = smooth((t - .75) / .12) * (1 - smooth((t - .92) / .08));
      repair = _hold(t, .35, .54, .86, .99);
      jaw = .3 + .55 * swarm;
      threat = crown;
      p.y = 12 * anchor - 38 * crown + 14 * pulse(t, .87, .98);
      p.head = -.09 * crown;
      p.eyeY *= 1 - .3 * crown;
    case 'guard':
      shield = _hold(t, .03, .32, .85, 1);
      guardRecoil = math.max(guardImpact ?? 0, pulse(t, .55, .73));
      curl = .45 * shield;
      threat = .6 * shield;
      p.x = -14 * guardRecoil;
      p.y = 9 * shield;
      jaw = .18;
      open = .15 * shield;
    case 'dodge':
      final dash = _hold(t, .08, .22, .55, 1);
      p.x = -105 * dash;
      p.y = 24 * dash;
      curl = .75 * dash;
      gait = 1.2;
      ink = pulse(t, .12, .82);
      p.head = .12 * dash;
    case 'charge':
      charge = _hold(t, .06, .39, .80, 1);
      repair = .8 * charge;
      open = .55 * charge;
      curl = .4 * charge;
      threat = .25;
      p.head = -.08 * charge;
    case 'defeat':
      power = 1 - smooth((t - .08) / .80);
      p.y = 68 * (1 - power);
      p.head = .24 * (1 - power);
      p.sad = 1 - power;
      curl = .7 * (1 - power);
      gait *= power;
      jaw = .40 * (1 - power);
      threat = 0;
    case 'victory':
      crown = .55 * pulse(t, .02, .96);
      gesture = pulse(t, .03, .97);
      p.smile = 1;
      p.y = -16 * pulse(t, .06, .89);
      open = .35 * gesture;
      repair = .5 * gesture;
    case 'dance':
      gesture = pulse(t, .01, .99);
      p.y = -12 * math.sin(t * math.pi * 10).abs() * gesture;
      p.head = .13 * math.sin(t * math.pi * 8) * gesture;
      open = .2 * gesture;
      gait = .8;
    case 'jump':
      p.y = 14 * pulse(t, .01, .18) - 76 * pulse(t, .20, .82);
      curl = .8 * _hold(t, .02, .19, .67, .97);
      jaw = .25;
      p.eyeY *= 1.12;
    case 'surprise':
      crown = .45 * pulse(t, .04, .89);
      p.x = -18 * pulse(t, .04, .88);
      jaw = .75 * pulse(t, .08, .90);
      p.eyeY *= 1.2;
    case 'anger':
      threat = pulse(t, .02, .98);
      open = .35 * threat;
      curl = .55 * threat;
      jaw = .6 * threat;
      p.head = .07 * math.sin(t * 32) * threat;
    case 'joy':
    case 'feed':
      gesture = .6 * pulse(t, .02, .98);
      p.smile = 1;
      p.eyeY *= .72;
      p.y = -10 * pulse(t, .03, .94);
      repair = .25 * gesture;
      threat = 0;
    case 'wave':
      gesture = pulse(t, .02, .98);
      p.smile = .7;
      jaw = .2;
    case 'inspect':
      gesture = .4 * pulse(t, .02, .98);
      p.head = .15 * math.sin(t * math.pi * 2);
      charge = .25 * pulse(t, .12, .83);
      jaw = .2;
    case 'playful':
      gesture = .6 * pulse(t, .02, .98);
      q1 = .35 * pulse(t, .4, .85);
      p.smile = .65;
    case 'move':
      gait = 1;
      curl = .2;
      p.head = -.04;
  }
  p.shield = shield;
  p.extra.addAll({
    'octAdvance': advance,
    'octStrike': strike,
    'octPress': action == 'attack' ? math.max(windup, strike) : 0,
    'octCut': cut,
    'octCrown': crown,
    'octOpen': open,
    'octSwarm': swarm,
    'octGuard': shield,
    'octCharge': charge,
    'octPower': power,
    'octGait': gait,
    'octCurl': curl,
    'octJaw': jaw,
    'octThreat': threat,
    'octQuick0': q0,
    'octQuick1': q1,
    'octQuick2': q2,
    'octGesture': gesture,
    'octRepair': repair,
    'octBreath': math.sin(clock * 2.1) * power,
    'octDance': action == 'dance' ? 1 : 0,
    'octMuzzle':
        equippedWeapon.isNotEmpty && {'attack', 'quick'}.contains(action)
        ? pulse(t, octopusReleases[action]!, octopusReleases[action]! + .12)
        : 0,
    'octWindup': windup,
    'octAnchor': anchor,
    'octRotor': rotor,
    'octVortex': vortex,
    'octCompress': compress,
    'octGuardRecoil': guardRecoil,
    'octScissor': scissor,
    for (var i = 0; i < 8; i++) 'octCombo$i': combo[i],
  });
  return VoltFrame(
    action: action,
    t: t,
    charge: charge,
    discharge: math.max(
      math.max(strike, cut),
      action == 'quick'
          ? combo.reduce(math.max)
          : action == 'ultimate'
          ? octopusCollapsePulse(t)
          : 0.0,
    ),
    coilGlow: power,
    coreGlow: charge,
    power: power,
    shield: shield,
    shieldHit: guardImpact ?? 0,
    trail: ink,
    smoke: action == 'defeat' ? pulse(t, .18, .95) : 0,
    sparks: action == 'victory' ? pulse(t, .12, .94) : 0,
    camera: action == 'ultimate' ? pulse(t, .87, .95) * .7 : 0,
    cameraZoom: action == 'ultimate' ? crown * .65 : 0,
    flash: action == 'ultimate' ? pulse(t, .89, .96) * .22 : 0,
  );
}

void blendOctopusPose(GamePose pose, GamePose previous, double weight) {
  final w = smooth(weight);
  pose.blendFrom(previous, w);
  for (final k in pose.extra.keys.where((k) => k.startsWith('oct')).toList()) {
    final from = previous.extra[k] ?? pose.extra[k]!;
    pose.extra[k] = from + (pose.extra[k]! - from) * w;
  }
}

class OctopusArm {
  const OctopusArm(this.index, this.points, this.behind, this.toolAngle);
  final int index;
  final List<Offset> points;
  final bool behind;
  final double toolAngle;
  Offset get tip => points.last;
}

/// Pressure contact is at the extended jaw, rather than its wrist joint.
Offset octopusPressContact(OctopusRig rig, GamePose pose, int index) {
  final arm = rig.arms[index];
  final reach = 40.0 + 10.0 * (pose.extra['octPress'] ?? 0.0);
  return arm.tip +
      Offset(math.cos(arm.toolAngle), math.sin(arm.toolAngle)) *
          reach *
          rig.scale;
}

class OctopusRig {
  const OctopusRig(
    this.origin,
    this.target,
    this.arms,
    this.scale,
    this.facing,
    this.clock,
  );
  final Offset origin, target;
  final List<OctopusArm> arms;
  final double scale, facing, clock;
  Offset get face => origin + Offset(0, -132) * scale;
  Offset get core => origin + Offset(0, -39) * scale;
  Rect get visualBounds {
    var left = origin.dx - 125 * scale, right = origin.dx + 125 * scale;
    var top = origin.dy - 215 * scale, bottom = origin.dy + 150 * scale;
    for (final arm in arms) {
      for (final point in arm.points) {
        left = math.min(left, point.dx - 19 * scale);
        right = math.max(right, point.dx + 19 * scale);
        top = math.min(top, point.dy - 19 * scale);
        bottom = math.max(bottom, point.dy + 19 * scale);
      }
      left = math.min(left, arm.tip.dx - 49 * scale);
      right = math.max(right, arm.tip.dx + 49 * scale);
      top = math.min(top, arm.tip.dy - 49 * scale);
      bottom = math.max(bottom, arm.tip.dy + 49 * scale);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}

Offset _bezier(Offset a, Offset b, Offset c, Offset d, double t) {
  final v = 1 - t;
  final aa = v * v * v, bb = 3 * v * v * t, cc = 3 * v * t * t, dd = t * t * t;
  return Offset(
    a.dx * aa + b.dx * bb + c.dx * cc + d.dx * dd,
    a.dy * aa + b.dy * bb + c.dy * cc + d.dy * dd,
  );
}

/// Eight complete flexible manipulators. The continuous cable under their
/// overlapping armor remains connected during long strikes and fast curls.
OctopusRig sampleOctopusRig(
  GamePose p,
  Offset origin,
  Offset target,
  double s,
  double facing, {
  double clock = 0,
}) {
  double f(String k, double fallback) => p.extra[k] ?? fallback;
  final advance = f('octAdvance', 0),
      crown = f('octCrown', 0),
      shield = f('octGuard', 0);
  final strike = f('octStrike', 0),
      cut = f('octCut', 0),
      gait = f('octGait', .2),
      curl = f('octCurl', 0);
  final gesture = f('octGesture', 0),
      breath = f('octBreath', 0),
      power = f('octPower', 1);
  final windup = f('octWindup', 0),
      rotor = f('octRotor', 0),
      anchor = f('octAnchor', 0),
      scissor = f('octScissor', 0);
  final delta = math.max(0.0, (target.dx - origin.dx) * facing - 260 * s);
  final base = origin + Offset(delta * facing * advance, 0);
  Offset world(Offset v) => base + Offset(v.dx * facing, v.dy) * s;
  final arms = <OctopusArm>[];
  const roots = [
    Offset(-48, -113),
    Offset(-65, -65),
    Offset(-63, -12),
    Offset(-36, 18),
    Offset(36, 18),
    Offset(63, -12),
    Offset(65, -65),
    Offset(48, -113),
  ];
  const ends = [
    Offset(-205, -64),
    Offset(-222, 26),
    Offset(-205, 118),
    Offset(-115, 139),
    Offset(115, 139),
    Offset(205, 118),
    Offset(222, 26),
    Offset(205, -64),
  ];
  for (var i = 0; i < 8; i++) {
    final side = i < 4 ? -1.0 : 1.0, level = i < 4 ? i : 7 - i;
    final root = roots[i] + Offset(0, breath * (i.isEven ? 2 : -2));
    var end =
        ends[i] +
        Offset(
          math.sin(clock * 2.2 - i * .71) * 8 * gait,
          math.sin(clock * 2.6 - i * .8) * 6 * gait,
        );
    if (gait > .6) {
      end = Offset(end.dx * (1 - .22 * unit(gait)), end.dy);
    }
    var c1 = root + Offset(side * (78 + 12 * level), -52 + level * 23.0);
    var c2 = end + Offset(side * (55 - 10 * level), level < 2 ? -83 : 40);
    end = Offset.lerp(
      end,
      Offset(side * (92 + level * 18), 40 + level * 22.0),
      curl,
    )!;
    if ((i == 4 || i == 5) && windup > 0) {
      final sign = i == 4 ? 1.0 : -1.0;
      // The two pressure heads open above/below the foe, then close together.
      end = Offset.lerp(end, Offset(190, -50 + sign * 115), windup)!;
      c1 = Offset.lerp(c1, root + Offset(95, sign * 85), windup)!;
      c2 = Offset.lerp(c2, end + Offset(-85, sign * 70), windup)!;
    }
    var active = 0.0;
    Offset? contact;
    if (i == 4 || i == 5) {
      active = strike;
      contact = target + Offset(-40 * facing, i == 4 ? 30 : -30) * s;
    }
    var quick = i == 5
        ? f('octQuick0', 0)
        : i == 4
        ? f('octQuick1', 0)
        : i == 6
        ? f('octQuick2', 0)
        : 0.0;
    var quickHeight = (i - 5) * 22.0;
    for (var beat = 0; beat < 8; beat++) {
      final weight = f('octCombo$beat', 0);
      if (octopusComboArms[beat] == i && weight > 0 && weight >= quick) {
        quick = weight;
        quickHeight = const [
          -45.0,
          38.0,
          -22.0,
          54.0,
          -52.0,
          18.0,
          -10.0,
          0.0,
        ][beat];
      }
    }
    if (quick > active) {
      active = quick;
      contact = target + Offset(-7 * facing, quickHeight) * s;
    }
    if (i >= 4 && cut > active) {
      active = cut;
      const offsets = [
        Offset(-36, 48),
        Offset(-36, -48),
        Offset(40, 48),
        Offset(40, -48),
      ];
      final at = offsets[i - 4];
      contact = target + Offset(at.dx * facing, at.dy) * s;
    }
    if (gesture > 0 && (i == 1 || i == 6)) {
      final wave = f('octDance', 0) > 0
          ? math.sin(clock * 9 + i)
          : math.sin(clock * 5 + i);
      end = Offset.lerp(
        end,
        Offset(side * (175 + 30 * wave), -95 - 40 * wave),
        gesture,
      )!;
      c2 = end + Offset(side * 40, -55);
    }
    final angle =
        -math.pi +
        i * math.pi * 2 / 8 +
        rotor * .38 * math.sin(clock * 3 + i * .12);
    final crownEnd = Offset(
      math.cos(angle) * (182 + 12 * rotor),
      -66 + math.sin(angle) * (152 + 8 * rotor),
    );
    end = Offset.lerp(end, crownEnd, crown)!;
    c1 = Offset.lerp(c1, root + Offset(side * 90, -70), crown)!;
    c2 = Offset.lerp(c2, crownEnd + Offset(side * 36, -40), crown)!;
    if (anchor > 0 && {2, 3, 4, 5}.contains(i)) {
      final anchorEnd = Offset(
        (i < 4 ? -1 : 1) * (85 + (i.isEven ? 40 : 0)),
        126 - p.y,
      );
      end = Offset.lerp(end, anchorEnd, anchor)!;
      c2 = Offset.lerp(c2, anchorEnd + Offset(side * 35, -38), anchor)!;
    }
    final guardAngle =
        -math.pi / 2 + i * math.pi / 4 + .14 * shield * math.sin(clock * 2);
    final guardEnd = Offset(
      105 + 87 * math.cos(guardAngle) - 15 * f('octGuardRecoil', 0),
      -60 + 130 * math.sin(guardAngle),
    );
    end = Offset.lerp(end, guardEnd, shield)!;
    c2 = Offset.lerp(c2, guardEnd + Offset(-45, i.isEven ? -28 : 28), shield)!;
    var a = world(root), b = world(c1), c = world(c2), d = world(end);
    if (contact != null && active > 0) {
      d = Offset.lerp(d, contact, active)!;
      b = Offset.lerp(b, a + Offset(85 * facing, -70) * s, active)!;
      c = Offset.lerp(
        c,
        d + Offset((-105 + 22 * scissor) * facing, i.isEven ? 75 : -85) * s,
        active,
      )!;
    }
    if (power < 1) {
      final floor = origin.dy + (126 - p.y) * s;
      d = Offset(d.dx, math.min(floor, d.dy + 42 * (1 - power) * s));
      c = Offset(c.dx, math.min(floor, c.dy + 42 * (1 - power) * s));
    }
    var length = 0.0;
    final samples = <Offset>[a], distances = <double>[0];
    for (var j = 1; j <= 32; j++) {
      final u = j / 32, at = _bezier(a, b, c, d, u);
      final wave =
          math.sin(u * math.pi) *
          math.sin(clock * 3 - i * .7 - u * 9) *
          gait *
          3 *
          s;
      final point = Offset(at.dx, at.dy + wave);
      length += (point - samples.last).distance;
      samples.add(point);
      distances.add(length);
    }
    final count = (length / math.max(1.0, 15 * s)).ceil().clamp(14, 30);
    final points = <Offset>[];
    var segment = 0;
    for (var j = 0; j <= count; j++) {
      final distance = length * j / count;
      while (segment < 31 && distances[segment + 1] < distance) {
        segment++;
      }
      final span = distances[segment + 1] - distances[segment];
      final u = span < .00001 ? 0.0 : (distance - distances[segment]) / span;
      points.add(Offset.lerp(samples[segment], samples[segment + 1], u)!);
    }
    final tangent = points.last - points[points.length - 2];
    arms.add(
      OctopusArm(
        i,
        points,
        {0, 1, 6, 7}.contains(i) && active < .15 && shield < .2,
        math.atan2(tangent.dy, tangent.dx),
      ),
    );
  }
  return OctopusRig(base, target, arms, s, facing, clock);
}

List<Offset> octopusDrones(OctopusRig rig, double t) {
  return List<Offset>.generate(8, (i) => octopusDroneAt(rig, t, i));
}

/// Corkscrew departure, target orbit, contraction and individual return paths.
/// Time is authored action progress, so pausing and battle speed stay coherent.
Offset octopusDroneAt(OctopusRig rig, double t, int i) {
  final s = rig.scale, phase = i * math.pi / 4;
  final depart = smooth((t - .46) / .13), outbound = smooth((t - .58) / .20);
  final compression = smooth((t - .76) / .12), back = smooth((t - .94) / .06);
  final angle = phase + t * math.pi * 5;
  final orbit =
      rig.core + Offset(math.cos(angle) * 160, math.sin(angle) * 110 - 15) * s;
  final home = rig.arms[i].tip;
  final from = Offset.lerp(home, orbit, depart)!;
  final radius = 94 - 68 * compression;
  final hit =
      rig.target +
      Offset(math.cos(angle) * radius, math.sin(angle) * radius * .82 - 8) * s;
  final spiral =
      Offset(math.cos(angle + phase) * 42, math.sin(angle + phase) * 65) *
      s *
      math.sin(outbound * math.pi);
  final at = Offset.lerp(from, hit, outbound)! + spiral;
  return Offset.lerp(at, home, back)!;
}
