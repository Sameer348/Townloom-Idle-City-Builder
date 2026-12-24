import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:townloom/game/kinds.dart';
import 'package:townloom/game/town.dart';

Town rich() => Town.load(jsonEncode({'coins': 1e7, 'peak': 5000, 'goods': {for (final g in Good.values) g.name: 5000}}))..pave([for (var x = 2; x < 20; x++) (x, 8)]);

void main() {
  test('only buildings with a road to the motorway work', () {
    final t = rich();
    expect(t.build(Kind.home, 4, 7), isTrue);
    expect(t.build(Kind.home, 4, 3), isTrue);
    expect(t.homes, 4);
    t.unpave(3, 8);
    expect(t.homes, 0);
  });

  test('placing follows the ground rules and charges once', () {
    final t = rich(), before = t.coins;
    expect(t.build(Kind.home, 5, 8), isFalse, reason: 'road');
    expect(t.build(Kind.home, 5, riverRow(5)), isFalse, reason: 'river');
    expect(t.build(Kind.home, -1, 3), isFalse);
    expect(t.build(Kind.hall, side - 1, 7), isFalse, reason: 'hangs over the edge');
    expect(t.build(Kind.camp, 5, 7), isFalse, reason: 'no forest');
    expect(t.coins, before);
    final price = t.price(Kind.home);
    expect(t.build(Kind.home, 5, 7), isTrue);
    expect(t.coins, before - price);
    expect(t.build(Kind.shop, 5, 7), isFalse, reason: 'taken');
    expect(t.build(Kind.hall, 7, 6), isTrue);
    expect(t.at(8, 7)?.kind, Kind.hall);
    expect(t.build(Kind.hall, 10, 6), isFalse, reason: 'one only');
  });

  test('locked or unaffordable buildings are refused', () {
    final t = Town.load(null)..pave([(2, 8), (3, 8)]);
    expect(t.build(Kind.nuclear, 3, 6), isFalse);
    t.coins = 10;
    expect(t.build(Kind.home, 3, 7), isFalse);
    expect(t.coins, 10);
  });

  test('bridges cost more and carry the road over', () {
    final t = rich();
    expect(t.roadPrice(12, riverRow(12)), bridgeCost);
    t.pave([for (var y = 9; y < 20; y++) (12, y)]);
    expect(t.linked, contains(cell(12, 19)));
  });

  test('a shortage of power lowers joy and income', () {
    final t = rich();
    for (var x = 3; x < 9; x++) {
      t.build(x.isEven ? Kind.home : Kind.shop, x, 7);
    }
    t.people = 12;
    final dark = (t.joy, t.income);
    t..build(Kind.wind, 10, 7)..build(Kind.tower, 11, 7);
    expect(t.joy, greaterThan(dark.$1));
    expect(t.income, greaterThan(dark.$2));
  });

  test('goods never pass storage or go below zero', () {
    final t = rich()..build(Kind.sawmill, 5, 7)..build(Kind.wind, 6, 7)..build(Kind.home, 7, 7)..build(Kind.home, 8, 7)..build(Kind.tower, 9, 7);
    t.goods..updateAll((_, _) => 0)..[Good.logs] = 40;
    t.people = 50;
    t.away(3600);
    expect(t.goods[Good.logs], closeTo(0, 1e-6));
    expect(t.goods[Good.planks], closeTo(40, 1e-6));
    t.goods[Good.logs] = 100000;
    t.away(awayLimit);
    expect(t.goods[Good.planks], lessThanOrEqualTo(t.storage));
    expect(t.goods[Good.logs], greaterThan(90000), reason: 'a store that is over its limit is not thrown away');
  });

  test('time away is capped and a clock set back gives nothing', () {
    final a = Town.load(null), b = Town.load(null);
    a.away(awayLimit);
    b.away(awayLimit * 50);
    expect(a.coins, b.coins);
    final c = Town.load(null)..away(-9999);
    expect(c.coins, 320);
  });

  test('orders can always be filled and pay once', () {
    for (final peak in [0, 60, 240, 400, 5000]) {
      final t = Town.load(null)..peak = peak;
      for (var n = 0; n < 60; n++) {
        for (var i = 0; i < 3; i++) {
          final o = t.orders[i];
          expect(o.amount, inInclusiveRange(5, t.storage));
          expect(o.pay, greaterThan(0));
          t.swapOrder(i);
        }
      }
    }
    final kept = Town.load(null), first = kept.orders[0];
    kept.peak = 900;
    expect(kept.orders[0], same(first), reason: 'an order stays as it was asked');
    final t = rich(), c = t.coins, o = t.orders[0];
    expect(t.deliver(0), isTrue);
    expect(t.coins, c + o.pay);
    t.goods.updateAll((_, _) => 0);
    expect(t.deliver(0), isFalse);
  });

  test('bought goods are paid for and must fit in the store', () {
    final t = rich();
    expect(t.import(Good.planks), isFalse, reason: 'store is full');
    t.goods[Good.planks] = 0;
    final c = t.coins;
    expect(t.import(Good.planks), isTrue);
    expect((t.goods[Good.planks], t.coins), (Town.importSize, c - t.importPrice(Good.planks)));
    expect(Town.load(null).import(Good.steel), isFalse, reason: 'not known yet');
  });

  test('moving and demolishing', () {
    final t = rich()..build(Kind.home, 5, 7);
    final b = t.at(5, 7)!;
    expect(t.move(b, 6, 7), isTrue);
    expect(t.at(5, 7), isNull);
    expect(t.move(b, 6, 8), isFalse);
    final c = t.coins;
    t..demolish(b)..demolish(b);
    expect(t.coins, c + t.refund(b));
    expect(t.buildings, isEmpty);
  });

  test('save and load agree', () {
    final t = rich()..build(Kind.home, 5, 7)..build(Kind.hall, 7, 6);
    t..upgrade(t.at(5, 7)!)..toggleSelling()..away(500);
    expect(Town.load(t.save()).save(), t.save());
  });

  test('damaged saves are survived', () {
    expect(Town.load('{"orders":[["gold",5,5],["logs",-4,9],7]}').orders.length, 3);
    for (final s in ['', '[]', '{', 'null', '{"coins":"x","roads":[-4,99999,"a"],"buildings":[["home",5,7],["zzz",1,1,1],["home",500,7,1],["home",5,7,99],["shop",5,7,1]],"goal":9999,"orders":[1],"goods":[]}', '{"coins":-5,"jacks":500}']) {
      final t = Town.load(s)..away(60);
      expect(t.coins.isFinite && t.coins >= 0, isTrue);
    }
    final t = Town.load('{"buildings":[["home",5,7,99],["shop",5,7,1]]}');
    expect(t.buildings.single.level, 6);
  });

  test('every building has a full set of levels', () {
    for (final k in Kind.values) {
      for (var l = 1; l <= k.max; l++) {
        expect(k.jobsAt(l) + k.homes(l) + k.powerAt(l).abs() + k.waterAt(l).abs() + k.joyAt(l) + k.servesAt(l), greaterThan(0));
        if (l < k.max) expect(k.upgrade(l).$1, greaterThan(0));
      }
    }
  });
}
