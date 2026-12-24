import 'dart:math';
import '../game/town.dart';

/// Something moving along the roads. Positions are in tiles.
class Mover {
  Mover(this.x, this.y, this.dir, this.look);
  int x, y, dir, look;
  double t = 0, wait = 0, stuck = 0;
  late double px = x + .5, py = y + .5;
  double fade = 0;
  bool turnedAt = false;
}

/// Cars, lorries and walkers. Only for looks: the simulation never reads this.
class Traffic {
  Traffic(this.town);
  final Town town;
  final cars = <Mover>[], walkers = <Mover>[];
  final _rng = Random();
  double clock = 0;

  bool _road(int x, int y) => inside(x, y) && town.linked.contains(cell(x, y));
  int _links(int x, int y) => ways.where((w) => _road(x + w.$1, y + w.$2)).length;

  void step(double dt) {
    clock += dt;
    final roads = town.linked.length;
    _fill(cars, roads < 4 ? 0 : min(26, min(roads ~/ 3, 2 + town.people ~/ 10)), true);
    _fill(walkers, roads < 2 ? 0 : min(34, town.people ~/ 5), false);
    // One car per lane of a tile; a junction holds one car at a time.
    final taken = <int, Mover>{for (final c in cars) _slot(c.x, c.y, c.dir): c};
    for (final c in cars) {
      _drive(c, dt, taken);
    }
    for (final w in walkers) {
      w.t += dt * .32;
      if (w.t >= 1) _advance(w);
    }
    for (final (list, lane) in [(cars, .2), (walkers, .41)]) {
      for (final m in list) {
        final (dx, dy) = ways[m.dir];
        // Keep to the right-hand lane.
        final gx = m.x + .5 + dx * (m.t - .5) - dy * lane, gy = m.y + .5 + dy * (m.t - .5) + dx * lane;
        final k = m.fade == 0 ? 1.0 : 1 - exp(-dt * 9);
        m
          ..px += (gx - m.px) * k
          ..py += (gy - m.py) * k
          ..fade = min(1, m.fade + dt * 2);
      }
      list.removeWhere((m) => !_road(m.x, m.y) || m.stuck > 7);
    }
  }

  int _slot(int x, int y, int dir) => cell(x, y) * 5 + (_links(x, y) > 2 ? 4 : dir);

  void _fill(List<Mover> list, int want, bool car) {
    if (list.length > want) list.removeLast();
    if (list.length >= want) return;
    final r = town.linked.elementAt(_rng.nextInt(town.linked.length)), x = r % side, y = r ~/ side;
    final open = [for (var d = 0; d < 4; d++) if (_road(x + ways[d].$1, y + ways[d].$2)) d];
    if (open.isEmpty || _links(x, y) > 2) return;
    final m = Mover(x, y, open[_rng.nextInt(open.length)], _rng.nextInt(car ? 8 : 6));
    if (car && list.any((c) => c.x == x && c.y == y)) return;
    list.add(m);
  }

  int? _next(Mover m) {
    final (dx, dy) = ways[m.dir];
    final x = m.x + dx, y = m.y + dy;
    if (!_road(x, y)) return null;
    final back = (m.dir + 2) % 4, on = [for (var d = 0; d < 4; d++) if (d != back && _road(x + ways[d].$1, y + ways[d].$2)) d];
    return on.isEmpty ? back : on[_rng.nextInt(on.length)];
  }

  void _advance(Mover m) {
    final n = _next(m);
    if (n == null) {
      m
        ..dir = (m.dir + 2) % 4
        ..t = 0;
      return;
    }
    final (dx, dy) = ways[m.dir];
    m
      ..x += dx
      ..y += dy
      ..dir = n
      ..t = 0
      ..turnedAt = false;
  }

  void _drive(Mover c, double dt, Map<int, Mover> taken) {
    if (c.wait > 0) {
      c.wait -= dt;
      return;
    }
    final (dx, dy) = ways[c.dir];
    final nx = c.x + dx, ny = c.y + dy, junction = _links(nx, ny) > 2;
    // Stop at the line before a junction, then look.
    if (junction && c.t > .8 && !c.turnedAt) {
      c
        ..turnedAt = true
        ..wait = .7;
      return;
    }
    if (c.t < 1) {
      c.t += dt * (c.look > 5 ? .75 : 1.0);
      return;
    }
    final before = _slot(c.x, c.y, c.dir), n = _next(c), dir = n ?? (c.dir + 2) % 4;
    final slot = n == null ? _slot(c.x, c.y, dir) : _slot(nx, ny, dir);
    if (taken[slot] != null && taken[slot] != c) {
      c.stuck += dt;
      return;
    }
    if (taken[before] == c) taken.remove(before);
    taken[slot] = c;
    final keep = n;
    c.stuck = 0;
    if (keep == null) {
      c
        ..dir = dir
        ..t = 0;
    } else {
      c
        ..x = nx
        ..y = ny
        ..dir = keep
        ..t = 0
        ..turnedAt = false;
    }
  }
}
