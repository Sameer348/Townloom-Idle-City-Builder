import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'goals.dart';
import 'kinds.dart';

const side = 26, roadCost = 5, bridgeCost = 60, awayLimit = 8 * 3600.0;

enum Ground { grass, water, forest, rock, oil, motorway }

/// Repeatable scatter for the map and its decoration.
int hash(int x, int y, [int k = 0]) {
  var h = (x * 374761393 + y * 668265263 + k * 982451653) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  return h ^ (h >> 16);
}

/// First of the two rows the river covers in column [x]; also defined past the map edge.
int riverRow(int x) => x < 7 ? 15 : x < 14 ? 16 : x < 21 ? 15 : 14;

Ground groundAt(int x, int y) {
  if (x == 0 || x == 1) return Ground.motorway;
  final r = riverRow(x);
  if (y == r || y == r + 1) return Ground.water;
  if (y <= 5 && x >= 17 && (x - 16) + (4 - y) * 1.5 + hash(x, y) % 3 > 3) return Ground.forest;
  if (y >= 9 && y <= 12 && x >= 22 && (x - 21) + (hash(x, y) % 2) > 1) return Ground.rock;
  if (y >= 21 && y <= 24 && x >= 9 && x <= 13 && hash(x, y) % 5 < 4) return Ground.oil;
  return Ground.grass;
}

final List<Ground> ground = List.unmodifiable([for (var y = 0; y < side; y++) for (var x = 0; x < side; x++) groundAt(x, y)]);

int cell(int x, int y) => y * side + x;
bool inside(int x, int y) => x >= 0 && y >= 0 && x < side && y < side;
const ways = [(1, 0), (0, 1), (-1, 0), (0, -1)];

class Building {
  Building(this.kind, this.x, this.y, [this.level = 1]);
  final Kind kind;
  int x, y, level;

  /// Has a road all the way to the motorway.
  bool linked = false;
  int get size => kind.size;
}

/// What a neighbouring town asks for.
class Order {
  const Order(this.good, this.amount, this.pay);
  final Good good;
  final int amount, pay;
}

const neighbours = ['Harrowmere', 'Saltwick', 'Kestrel Bay'];

/// The whole simulation. It knows nothing about drawing or storage.
class Town extends ChangeNotifier {
  Town();

  double coins = 320, people = 0;
  int peak = 0, goal = 0, jacks = 1, axes = 1, delivered = 0;

  /// Sells spare power to the neighbours.
  bool selling = false;
  final goods = {for (final g in Good.values) g: 0.0};
  final buildings = <Building>[];
  final roads = <int>{};
  final linked = <int>{};
  late final List<Order> orders = [for (var i = 0; i < 3; i++) _newOrder(i)];
  int _asked = 0;
  List<Building?> grid = List.filled(side * side, null);

  // Totals, refreshed whenever the map changes.
  int homes = 0, jobs = 0, powerMade = 0, powerUsed = 0, waterMade = 0, waterUsed = 0, parkJoy = 0;
  double fullIncome = 0, smog = 0;
  double _clock = 0;

  Building? at(int x, int y) => inside(x, y) ? grid[cell(x, y)] : null;
  int count(Kind k) => buildings.where((b) => b.kind == k).length;
  Iterable<Building> of(Kind k) => buildings.where((b) => b.kind == k);
  int served(Kind k) => of(k).where((b) => b.linked).fold(0, (s, b) => s + k.servesAt(b.level));

  double get staffing => jobs == 0 ? 1 : min(1, people / jobs);
  double get powerShare => powerUsed <= powerMade ? 1 : powerMade / powerUsed;
  double get waterShare => waterUsed <= waterMade ? 1 : waterMade / waterUsed;
  double get running => min(powerShare, waterShare);
  int get sparePower => max(0, powerMade - powerUsed);
  double get jackRate => count(Kind.camp) == 0 || !of(Kind.camp).first.linked ? 0 : jacks * (.10 + .05 * axes);
  int get maxJacks => count(Kind.camp) == 0 ? 0 : 2 + 2 * of(Kind.camp).first.level;
  int get hireCost => (60 * pow(1.9, jacks - 1)).round();
  int get axeCost => (90 * pow(2.3, axes - 1)).round();
  static const maxAxes = 8;

  int get storage => buildings.fold(150, (s, b) => s + b.kind.storeAt(b.level));

  static const needs = [(Kind.school, 40), (Kind.fire, 80), (Kind.police, 130), (Kind.clinic, 200)];

  /// 0 to 100.
  double get joy {
    var j = 62.0 - 40 * (1 - powerShare) - 40 * (1 - waterShare) - 18 * smog;
    if (people > 0) j += min(20, parkJoy / people * 20);
    for (final (k, from) in needs) {
      if (people < from) continue;
      j += 14 * min(1, served(k) / people) - 9;
    }
    return j.clamp(0, 100);
  }

  double get mood => .5 + joy / 125;
  double get tax => people * .12 * mood * (1 + .1 * of(Kind.hall).fold(0, (s, b) => s + b.level));

  /// Coins a second right now; the small grant means nobody can ever get stuck.
  double get income => 1 + tax + fullIncome * staffing * running * mood + (selling ? sparePower * .15 : 0);

  double get _target => min(homes.toDouble(), jobs + 8.0) * (.45 + joy / 110).clamp(.3, 1);

  void tick(double dt) {
    _step(dt);
    final before = _clock;
    _clock += dt;
    if (before ~/ .25 != _clock ~/ .25) notifyListeners();
  }

  void _step(double dt) {
    coins += income * dt;
    final gap = _target - people;
    people = max(0, people + gap * (1 - exp(-dt / 14)) + (gap > .05 ? min(gap, .12 * dt) : 0));
    peak = max(peak, (people + 1e-6).floor());
    final cap = storage.toDouble(), pace = staffing * powerShare;
    void add(Good g, double n) => goods[g] = max(goods[g]!, min(cap, goods[g]! + n));
    add(Good.logs, jackRate * dt);
    for (final b in buildings) {
      final k = b.kind;
      if (k.makes == null || !b.linked) continue;
      var n = k.rateAt(b.level) * pace * dt;
      n = min(n, max(0, cap - goods[k.makes]!));
      for (final MapEntry(key: g, value: v) in k.uses.entries) {
        n = min(n, goods[g]! / v);
      }
      if (n <= 0) continue;
      k.uses.forEach((g, v) => goods[g] = goods[g]! - n * v);
      add(k.makes!, n);
    }
  }

  /// Plays the time spent away. Returns what it brought in.
  ({double seconds, double coins, Goods goods}) away(double seconds) {
    final s = seconds.clamp(0.0, awayLimit), c = coins, g = {...goods};
    for (var left = s; left > 0; left -= 10) {
      _step(min(10, left));
    }
    notifyListeners();
    return (seconds: s, coins: coins - c, goods: {for (final k in Good.values) if ((goods[k]! - g[k]!).floor() > 0) k: (goods[k]! - g[k]!).floor()});
  }

  void _mark(Building b) {
    for (var i = 0; i < b.size * b.size; i++) {
      grid[cell(b.x + i % b.size, b.y + i ~/ b.size)] = b;
    }
  }

  void _refresh() {
    grid = List.filled(side * side, null);
    buildings.forEach(_mark);
    linked.clear();
    final open = [for (final r in roads) if (r % side == 2) r];
    linked.addAll(open);
    while (open.isNotEmpty) {
      final r = open.removeLast(), x = r % side, y = r ~/ side;
      for (final (dx, dy) in ways) {
        final n = cell(x + dx, y + dy);
        if (inside(x + dx, y + dy) && roads.contains(n) && linked.add(n)) open.add(n);
      }
    }
    homes = jobs = powerMade = powerUsed = waterMade = waterUsed = parkJoy = 0;
    fullIncome = 0;
    var smoky = 0;
    for (final b in buildings) {
      b.linked = _edge(b.x, b.y, b.size).any((c) => linked.contains(cell(c.$1, c.$2)));
      if (!b.linked) continue;
      final k = b.kind, l = b.level, p = k.powerAt(l), w = k.waterAt(l);
      homes += k.homes(l);
      jobs += k.jobsAt(l);
      fullIncome += k.income(l);
      parkJoy += k.joyAt(l);
      p > 0 ? powerMade += p : powerUsed -= p;
      w > 0 ? waterMade += w : waterUsed -= w;
      if (k == Kind.home && buildings.any((o) => o.kind.dirty && (o.x - b.x).abs() <= 3 && (o.y - b.y).abs() <= 3)) smoky += k.homes(l);
    }
    smog = homes == 0 ? 0 : smoky / homes;
    notifyListeners();
  }

  /// The cells that share a side with a square footprint.
  static Iterable<(int, int)> _edge(int x, int y, int n) sync* {
    for (var i = 0; i < n; i++) {
      for (final c in [(x + i, y - 1), (x + i, y + n), (x - 1, y + i), (x + n, y + i)]) {
        if (inside(c.$1, c.$2)) yield c;
      }
    }
  }

  bool isOpen(Kind k) => peak >= k.unlock;
  int price(Kind k) => (k.cost * pow(k.step, count(k))).round();
  bool affords(int c, Goods g) => coins >= c && g.entries.every((e) => goods[e.key]! >= e.value);
  void _pay(int c, Goods g) {
    coins -= c;
    g.forEach((k, v) => goods[k] = goods[k]! - v);
  }

  /// Why [k] cannot stand here, or null when it can. [moving] ignores a building's own spot.
  String? blocked(Kind k, int x, int y, {Building? moving}) {
    for (var i = 0; i < k.size * k.size; i++) {
      final cx = x + i % k.size, cy = y + i ~/ k.size;
      if (!inside(cx, cy)) return 'Outside the town';
      if (ground[cell(cx, cy)] != Ground.grass) return 'Needs open grass';
      if (roads.contains(cell(cx, cy))) return 'A road is in the way';
      final b = at(cx, cy);
      if (b != null && b != moving) return 'Already built here';
    }
    if (k.near != null) {
      final (g, text) = switch (k.near!) { Near.forest => (Ground.forest, 'Place it beside the forest'), Near.rock => (Ground.rock, 'Place it beside the rocks'), Near.oil => (Ground.oil, 'Place it beside the oil field'), Near.water => (Ground.water, 'Place it on the river bank') };
      if (!_edge(x, y, k.size).any((c) => ground[cell(c.$1, c.$2)] == g)) return text;
    }
    return null;
  }

  bool reaches(Kind k, int x, int y) => _edge(x, y, k.size).any((c) => linked.contains(cell(c.$1, c.$2)));

  /// The free spot nearest to (cx, cy), preferring spots on a connected road.
  (int, int)? spot(Kind k, int cx, int cy) {
    (int, int)? best;
    var low = 1 << 30;
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final d = (x - cx) * (x - cx) + (y - cy) * (y - cy);
        if (d >= low || blocked(k, x, y) != null) continue;
        final s = d + (reaches(k, x, y) ? 0 : 4000);
        if (s < low) (best, low) = ((x, y), s);
      }
    }
    return best;
  }

  bool build(Kind k, int x, int y) {
    if (!isOpen(k) || k.only && count(k) > 0 || blocked(k, x, y) != null || !affords(price(k), k.goods)) return false;
    _pay(price(k), k.goods);
    buildings.add(Building(k, x, y));
    _refresh();
    return true;
  }

  bool move(Building b, int x, int y) {
    if (blocked(b.kind, x, y, moving: b) != null) return false;
    b
      ..x = x
      ..y = y;
    _refresh();
    return true;
  }

  bool upgrade(Building b) {
    if (b.level >= b.kind.max) return false;
    final (c, g) = b.kind.upgrade(b.level);
    if (!affords(c, g)) return false;
    _pay(c, g);
    b.level++;
    _refresh();
    return true;
  }

  int refund(Building b) => b.kind.cost ~/ 2;
  void demolish(Building b) {
    if (!buildings.remove(b)) return;
    coins += refund(b);
    _refresh();
  }

  bool canRoad(int x, int y) => inside(x, y) && at(x, y) == null && !roads.contains(cell(x, y)) && (ground[cell(x, y)] == Ground.grass || ground[cell(x, y)] == Ground.water);
  int roadPrice(int x, int y) => ground[cell(x, y)] == Ground.water ? bridgeCost : roadCost;

  /// Paves what it can of [path]; returns how many tiles were laid.
  int pave(Iterable<(int, int)> path) {
    var n = 0;
    for (final (x, y) in path) {
      if (!canRoad(x, y) || coins < roadPrice(x, y)) continue;
      coins -= roadPrice(x, y);
      roads.add(cell(x, y));
      n++;
    }
    if (n > 0) _refresh();
    return n;
  }

  void unpave(int x, int y) {
    if (inside(x, y) && roads.remove(cell(x, y))) _refresh();
  }

  bool hire() => _buy(jacks < maxJacks, hireCost, () => jacks++);
  bool sharpen() => _buy(count(Kind.camp) > 0 && axes < maxAxes, axeCost, () => axes++);
  bool _buy(bool ok, int cost, void Function() then) {
    if (!ok || coins < cost) return false;
    coins -= cost;
    then();
    notifyListeners();
    return true;
  }

  /// Made once and then kept, so an order never changes while the player is filling it.
  Order _newOrder(int i) {
    final h = hash(_asked++, i, 7);
    final list = [Good.logs, Good.planks, if (peak >= 60) Good.stone, if (peak >= 240) ...[Good.oil, Good.fuel], if (peak >= 260) Good.steel, if (peak >= 320) Good.furniture];
    final g = list[(h + i) % list.length];
    // Never more than half the store, so every order can be filled.
    final amount = max(5, min(storage ~/ 2, (12 + h % 14) * (1 + min(peak, 1200) ~/ 60) ~/ (1 + g.value ~/ 14)) ~/ 5 * 5);
    return Order(g, amount, (amount * g.value * (1.4 + h % 5 / 10)).round());
  }

  bool deliver(int i) {
    final o = orders[i];
    if (goods[o.good]! < o.amount) return false;
    goods[o.good] = goods[o.good]! - o.amount;
    coins += o.pay;
    delivered++;
    orders[i] = _newOrder(i);
    notifyListeners();
    return true;
  }

  void swapOrder(int i) {
    orders[i] = _newOrder(i);
    notifyListeners();
  }

  /// Goods bought in come at a high price, so a missing plank never stops the town for long.
  static const importSize = 20;
  int importPrice(Good g) => g.value * importSize * 4;
  bool canImport(Good g) => Kind.values.any((k) => k.makes == g && isOpen(k)) && goods[g]! + importSize <= storage;
  bool import(Good g) => _buy(canImport(g), importPrice(g), () => goods[g] = goods[g]! + importSize);

  void toggleSelling() {
    selling = !selling;
    notifyListeners();
  }

  Goal? get now => goal < goals.length ? goals[goal] : null;
  bool get goalDone => now != null && now!.have(this) >= now!.need;
  bool claim() {
    if (!goalDone) return false;
    coins += now!.reward;
    goal++;
    notifyListeners();
    return true;
  }

  String save() => jsonEncode({
    'v': 1, 'coins': coins, 'people': people, 'peak': peak, 'goal': goal, 'jacks': jacks, 'axes': axes, 'delivered': delivered, 'selling': selling, 'asked': _asked, 'orders': [for (final o in orders) [o.good.name, o.amount, o.pay]],
    'goods': {for (final g in Good.values) g.name: goods[g]}, 'roads': roads.toList(), 'buildings': [for (final b in buildings) [b.kind.name, b.x, b.y, b.level]],
  });

  /// Reads a save. Anything damaged or impossible is left out instead of breaking the game.
  factory Town.load(String? text) {
    final t = Town();
    if (text == null) return t.._refresh();
    Object? raw;
    try {
      raw = jsonDecode(text);
    } on FormatException {
      return t.._refresh();
    }
    if (raw is! Map) return t.._refresh();
    final m = raw;
    double real(Object? v, double d, double hi) => v is num && v.isFinite ? v.toDouble().clamp(0, hi) : d;
    int whole(String k, int d, int hi) => real(m[k], d.toDouble(), hi.toDouble()).toInt();
    t
      ..coins = real(m['coins'], 320, 1e15)
      ..people = real(m['people'], 0, 1e6)
      ..peak = whole('peak', 0, 1000000)
      ..goal = whole('goal', 0, goals.length)
      ..jacks = max(1, whole('jacks', 1, 8))
      ..axes = max(1, whole('axes', 1, maxAxes))
      ..delivered = whole('delivered', 0, 1 << 30)
      ..selling = m['selling'] == true;
    t._asked = whole('asked', 0, 1 << 30);
    if (m['orders'] case final List list when list.length == 3) {
      for (var i = 0; i < 3; i++) {
        if (list[i] case [final String name, final int amount, final int pay] when amount > 0 && pay > 0) {
          final g = Good.values.asNameMap()[name];
          if (g != null) t.orders[i] = Order(g, amount, pay);
        }
      }
    }
    if (m['goods'] case final Map g) {
      for (final k in Good.values) {
        t.goods[k] = real(g[k.name], 0, 1e9);
      }
    }
    if (m['roads'] case final List r) {
      for (final c in r.whereType<int>()) {
        if (c >= 0 && c < side * side && t.canRoad(c % side, c ~/ side)) t.roads.add(c);
      }
    }
    if (m['buildings'] case final List list) {
      for (final b in list) {
        if (b case [final String name, final int x, final int y, final int lv]) {
          final k = Kind.values.asNameMap()[name];
          if (k == null || t.blocked(k, x, y) != null || k.only && t.count(k) > 0) continue;
          final made = Building(k, x, y, lv.clamp(1, k.max));
          t.buildings.add(made);
          t._mark(made); // so the next one cannot overlap it
        }
      }
    }
    return t.._refresh();
  }
}
