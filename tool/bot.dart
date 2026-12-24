// Plays Townloom by itself. Used by the balance test and by the demo on a real phone.
import 'package:townloom/game/kinds.dart';
import 'package:townloom/game/town.dart';

/// Streets in the order the bot lays them.
final List<List<(int, int)>> plan = [
  [for (var x = 2; x < 8; x++) (x, 8)],
  [for (var x = 8; x < 17; x++) (x, 8)],
  [for (var y = 7; y > 2; y--) (16, y)],
  [for (var y = 9; y < 14; y++) (6, y)],
  [for (var x = 17; x < 22; x++) (x, 8)],
  [for (var y = 9; y < 13; y++) (21, y)],
  [for (var y = 7; y > 0; y--) (6, y)],
  [for (var y = 7; y > 0; y--) (11, y)],
  [for (var y = 9; y < 15; y++) (12, y)],
  [for (var x = 7; x < 12; x++) (x, 13)],
  [for (var x = 7; x < 16; x++) (x, 4)],
  [for (var y = 9; y < 14; y++) (16, y)],
  [for (var x = 13; x < 21; x++) (x, 12)],
  [for (var y = 15; y < 23; y++) (12, y)].where((c) => c.$2 < 21).toList(),
  [for (var x = 11; x > 3; x--) (x, 20)],
  [for (var x = 13; x < 24; x++) (x, 20)],
  [for (var y = 21; y < 25; y++) (17, y)],
  [for (var y = 21; y < 25; y++) (22, y)],
  [for (var y = 21; y < 25; y++) (6, y)],
];

class Bot {
  Bot(this.t);
  final Town t;
  int street = 0;
  final _kept = {for (final s in plan) for (final (x, y) in s) cell(x, y)};

  /// Like Town.spot, but only on finished streets and never on a planned one.
  (int, int)? _spot(Kind k, int cx, int cy) {
    (int, int)? best;
    var low = 1 << 30;
    for (var c = 0; c < side * side; c++) {
      final x = c % side, y = c ~/ side, d = (x - cx) * (x - cx) + (y - cy) * (y - cy);
      if (d >= low || t.blocked(k, x, y) != null || !t.reaches(k, x, y)) continue;
      // Leaves the edges of the forest, hills, river and oil field to the buildings that need them.
      if (k.near == null && ways.any((w) => inside(x + w.$1, y + w.$2) && ground[cell(x + w.$1, y + w.$2)] != Ground.grass && x > 2)) continue;
      if (k.size == 1 && (const [13, 14].contains(x) && const [6, 7].contains(y) || const [18, 19].contains(x) && const [21, 22].contains(y))) continue; // sites for the big two
      if (y > 18 && k.grows && t.goal < 29) continue; // the south bank is for industry first
      if ([for (var i = 0; i < k.size * k.size; i++) cell(x + i % k.size, y + i ~/ k.size)].any(_kept.contains)) continue;
      (best, low) = ((x, y), d);
    }
    return best;
  }

  bool _street() {
    if (street >= plan.length) return false;
    final path = plan[street].where((c) => t.canRoad(c.$1, c.$2)).toList(), cost = path.fold(0, (s, c) => s + t.roadPrice(c.$1, c.$2));
    if (t.coins < cost) return false;
    t.pave(path);
    street++;
    return true;
  }

  bool put(Kind k) {
    if (!t.isOpen(k) || !t.affords(t.price(k), k.goods) || k.only && t.count(k) > 0) return false;
    final s = _spot(k, k.dirty || k == Kind.nuclear ? 20 : 9, k.dirty || k == Kind.nuclear ? 22 : 7);
    if (s == null) {
      if (street < plan.length || t.coins < 50000 || k == Kind.shop || k.size > 1 || k.near != null) return _street();
      // The map is full: a shop makes way.
      final shop = (t.of(Kind.shop).toList()..sort((a, b) => a.level - b.level)).firstOrNull;
      if (shop == null) return false;
      t.demolish(shop);
      return t.build(k, shop.x, shop.y);
    }
    return t.build(k, s.$1, s.$2);
  }

  bool lift(Kind k) {
    final list = t.of(k).where((b) => b.level < k.max).toList()..sort((a, b) => a.level - b.level);
    return list.isNotEmpty && t.upgrade(list.first);
  }

  /// One decision. Returns true when something was done.
  bool act() {
    if (t.claim()) return true;
    if (street == 0) return _street();
    if (t.powerUsed + 2 > t.powerMade) return (t.now?.kind == Kind.nuclear && put(Kind.nuclear)) || (t.isOpen(Kind.solar) && t.affords(t.price(Kind.solar), Kind.solar.goods) && put(Kind.solar)) || (t.isOpen(Kind.gas) && t.count(Kind.gas) < 4 && put(Kind.gas)) || lift(Kind.gas) || put(Kind.wind) || lift(Kind.wind) || lift(Kind.solar);
    if (t.waterUsed + 2 > t.waterMade) return put(Kind.pump) || lift(Kind.pump) || put(Kind.tower) || lift(Kind.tower);
    final g = t.now;
    if (g?.kind != null && put(g!.kind!)) return true;
    if (g?.kind != null && t.isOpen(g!.kind!) && t.coins > g.kind!.cost * .3 && t.coins < g.kind!.cost * 1.2) return false; // save up
    if (g?.kind != null && t.isOpen(g!.kind!) && t.coins >= g.kind!.cost * 1.2) {
      for (final MapEntry(key: k, value: v) in g.kind!.goods.entries) {
        if (t.goods[k]! < v) return t.import(k);
      }
    }
    for (final k in Good.values.skip(1)) {
      if (t.goods[k]! < 60 && t.coins > t.importPrice(k) * 5 && t.import(k)) return true;
    }
    for (final (k, from) in Town.needs) {
      if (t.people > from && t.served(k) < t.people && put(k)) return true;
    }
    if (t.people > 20 && t.parkJoy < t.people && put(Kind.park)) return true;
    if (t.count(Kind.camp) > 0) {
      if (t.hire()) return true;
      if (t.axeCost < t.coins * .4 && t.sharpen()) return true;
    }
    if (t.count(Kind.depot) < 3 && t.isOpen(Kind.depot) && t.coins > 900 && put(Kind.depot)) return true;
    for (final k in [Kind.sawmill, Kind.quarry, Kind.foundry, Kind.refinery, Kind.rig, Kind.factory]) {
      if (t.count(k) > 0 && t.goods[k.makes]! < 60 && t.coins > k.cost * 3 && lift(k)) return true;
    }
    for (var i = 0; i < 3; i++) {
      final o = t.orders[i];
      if (t.goods[o.good]! > o.amount * 1.5 && t.deliver(i)) return true;
    }
    if (!t.selling && t.sparePower > 0 && (g?.title.startsWith('Sell') ?? false)) t.toggleSelling();
    final homesShort = t.homes < t.jobs + 6;
    bool people() => lift(Kind.home) || put(Kind.home);
    bool work() => lift(Kind.office) || lift(Kind.shop) || (t.count(Kind.office) < 24 && put(Kind.office)) || put(Kind.shop);
    return homesShort ? people() || work() : work() || people();
  }
}
