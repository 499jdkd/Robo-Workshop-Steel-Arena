import 'game_motion.dart' show smooth, unit;

enum ShowroomFinishStyle { fracture, salvo, melt, implode }

enum ShowroomTargetPhase { ready, attack, breaking, debris, rebuilding }

/// Local presentation only. This director has no health, combatant, inventory,
/// random reward or Python/server callbacks. Its clock is the scene clock.
class ShowroomFinishState {
  String action = '';
  double startedAt = 0, impactAt = 0;
  int serial = 0;
  bool _broke = false, _rebuilt = false;

  void clear() {
    action = '';
    _broke = _rebuilt = false;
  }

  void begin(String next, double clock, double impactAfter) {
    if (!const {'attack', 'quick', 'special', 'ultimate'}.contains(next)) {
      clear();
      return;
    }
    action = next;
    startedAt = clock;
    impactAt = clock + impactAfter;
    serial++;
    _broke = _rebuilt = false;
  }

  ShowroomFinishStyle get style => switch (action) {
    'quick' => ShowroomFinishStyle.salvo,
    'special' => ShowroomFinishStyle.melt,
    'ultimate' => ShowroomFinishStyle.implode,
    _ => ShowroomFinishStyle.fracture,
  };

  Iterable<String> pollCues(double clock) sync* {
    if (action.isEmpty) return;
    // Consume history even while muted or during a sampling-only mount.
    if (!_broke && clock >= impactAt) {
      _broke = true;
      yield style == ShowroomFinishStyle.implode
          ? 'showroom_blast'
          : 'showroom_break';
    }
    if (!_rebuilt && clock >= impactAt + 2.1) {
      _rebuilt = true;
      yield 'showroom_rebuild';
    }
  }

  ShowroomFinishFrame sample(double clock) {
    if (action.isEmpty) return const ShowroomFinishFrame();
    final age = clock - impactAt;
    if (age >= 3.25) return ShowroomFinishFrame(seed: serial);
    return ShowroomFinishFrame(
      phase: age < 0
          ? ShowroomTargetPhase.attack
          : age < 1.3
          ? ShowroomTargetPhase.breaking
          : age < 2.1
          ? ShowroomTargetPhase.debris
          : ShowroomTargetPhase.rebuilding,
      style: style,
      age: age,
      actionAge: clock - startedAt,
      seed: serial,
      rebuild: smooth((age - 2.1) / 1.05),
    );
  }
}

class ShowroomFinishFrame {
  const ShowroomFinishFrame({
    this.phase = ShowroomTargetPhase.ready,
    this.style = ShowroomFinishStyle.fracture,
    this.age = -99,
    this.actionAge = 99,
    this.seed = 0,
    this.rebuild = 0,
  });
  final ShowroomTargetPhase phase;
  final ShowroomFinishStyle style;
  final double age, actionAge, rebuild;
  final int seed;
  bool get destroyed =>
      phase == ShowroomTargetPhase.breaking ||
      phase == ShowroomTargetPhase.debris;
  bool get rebuilding => phase == ShowroomTargetPhase.rebuilding;
  bool get intact =>
      phase == ShowroomTargetPhase.ready || phase == ShowroomTargetPhase.attack;
  double get rupture =>
      age < 0 ? 0 : (1 - smooth((age - .04) / .30)) * (1 - rebuild);
  double get darkening => intact ? 0 : unit(age / .7) * (1 - rebuild);
}

/// Authored contact times, not damage timing or combat rules. All durations in
/// the actual attack controllers remain unchanged.
double showroomImpactAfter(String robot, String action, double seconds) {
  final fraction = switch (robot) {
    'octopus' => switch (action) {
      'attack' => .81,
      'quick' => .86,
      'special' => .87,
      _ => .88,
    },
    'cobra' => action == 'attack' || action == 'quick' ? .86 : .90,
    'titan' => action == 'special' ? .78 : .90,
    'volt' => .90,
    _ => action == 'attack' ? .80 : .90,
  };
  return seconds * fraction;
}
