import 'package:flutter_test/flutter_test.dart';
import 'package:townloom/game/goals.dart';
import 'package:townloom/game/town.dart';
import '../tool/bot.dart';

void main() => test('a simple player finishes every goal', () {
  final t = Town.load(null), bot = Bot(t), log = <String>[], clock = Stopwatch()..start();
  var s = 0, seen = 0, last = 0;
  // Gives up when one goal takes six hours of play, or after 40 real seconds.
  while (t.now != null && s - last < 6 * 3600 && clock.elapsed.inSeconds < 40) {
    for (var n = 0; n < 4 && bot.act(); n++) {}
    t.away(5);
    s += 5;
    if (t.goal != seen) {
      log.add('${(s / 60).toStringAsFixed(1)}m  #${seen = t.goal} pop ${t.people.round()} joy ${t.joy.round()} +${t.income.round()}/s coins ${t.coins.round()} goods ${t.goods.values.map((g) => g.round()).toList()}/${t.storage}');
      last = s;
    }
  }
  printOnFailure('${log.join('\n')}\nafter ${s ~/ 60}m stuck on ${t.now?.title}: income ${t.income} homes ${t.homes} jobs ${t.jobs} joy ${t.joy} power ${t.powerUsed}/${t.powerMade} water ${t.waterUsed}/${t.waterMade} street ${bot.street} goods ${t.goods}\n${t.save()}');
  expect(t.goal, goals.length);
  expect(s, lessThan(20 * 3600));
});
