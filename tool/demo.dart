// Plays on a real phone through real touches, then stresses a full city, and prints what it saw.
// flutter run --profile -t tool/demo.dart
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Tab;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:townloom/audio.dart';
import 'package:townloom/city/painter.dart';
import 'package:townloom/game/kinds.dart';
import 'package:townloom/main.dart';
import 'package:townloom/store.dart';
import 'package:townloom/ui/city.dart';
import 'bot.dart';

// ignore_for_file: avoid_print, use_build_context_synchronously
int _pointer = 900;
final _times = <ui.FrameTiming>[];
int bad = 0;

Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));
void send(PointerEvent e) => GestureBinding.instance.handlePointerEvent(e);
Future<void> drag(List<Offset> path) async {
  final id = _pointer++;
  send(PointerDownEvent(pointer: id, position: path.first));
  for (var n = 1; n < path.length; n++) {
    await wait(16);
    send(PointerMoveEvent(pointer: id, position: path[n], delta: path[n] - path[n - 1]));
  }
  await wait(30);
  send(PointerUpEvent(pointer: id, position: path.last));
  await wait(400);
}
Future<void> tapAt(Offset o) => drag([o]);

Element? find(bool Function(Widget w) test) {
  Element? hit;
  void walk(Element e) {
    if (test(e.widget)) hit = e; // the last match is the topmost
    e.visitChildren(walk);
  }
  WidgetsBinding.instance.rootElement!.visitChildren(walk);
  return hit;
}
Offset centre(Element e) {
  final b = e.renderObject! as RenderBox;
  return b.localToGlobal(b.size.center(Offset.zero));
}
Future<void> tapText(String t) async {
  final e = find((w) => w is Text && w.data == t);
  if (e == null) return check('find "$t"', false);
  await tapAt(centre(e));
  await wait(450);
}
void check(String what, bool ok) {
  if (!ok) bad++;
  print('TL ${ok ? 'ok  ' : 'FAIL'} $what');
}
void fps(String name) {
  if (_times.isEmpty) return;
  final build = [for (final f in _times) f.buildDuration.inMicroseconds / 1000]..sort(), raster = [for (final f in _times) f.rasterDuration.inMicroseconds / 1000]..sort();
  double p(List<double> l, double q) => l[(l.length * q).floor().clamp(0, l.length - 1)];
  print('TL $name: ${_times.length} frames, build p50 ${p(build, .5).toStringAsFixed(1)} p95 ${p(build, .95).toStringAsFixed(1)} ms, raster p50 ${p(raster, .5).toStringAsFixed(1)} p95 ${p(raster, .95).toStringAsFixed(1)} p99 ${p(raster, .99).toStringAsFixed(1)} ms');
  _times.clear();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (d) => check('no error: ${d.exceptionAsString().split('\n').first}', false);
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  final store = Store(prefs), sound = Sound(store);
  sound.init().ignore();
  runApp(Townloom(store: store, sound: sound));
  WidgetsBinding.instance.addTimingsCallback(_times.addAll);
  await wait(1500);
  fps('empty town');
  final s = (find((w) => w is City)! as StatefulElement).state as CityState;
  Offset at(double x, double y) => s.scene.toScreen(Scene.middle(x, y));

  // The phone locks itself after 30 seconds without a real touch, so each run does one half.
  if (const bool.fromEnvironment('CITY')) return city(s, store);
  await tapText('Roads');
  await drag([for (var x = 2.5; x < 8; x += .25) at(x, 8.5)]);
  check('drew a road by finger (${s.town.linked.length} tiles)', s.town.linked.length == 6);
  await tapText('Remove');
  await tapAt(at(7.5, 8.5));
  check('removed one tile', s.town.linked.length == 5);
  await tapText('Draw');
  await tapAt(at(7.5, 8.5));
  await tapText('Done');
  await tapText('Lay 5 road tiles');
  check('collected the first goal', s.town.goal == 1);
  await tapText('Build');
  await tapText('Home');
  await tapText('Build here');
  check('built a home', s.town.count(Kind.home) == 1);
  if (s.mode == Mode.place) await tapText('Cancel');
  final b = s.town.buildings.first;
  await tapAt(at(b.x + .5, b.y + .6));
  check('selected it by touch', s.selected == b);
  s.town.goods[Good.planks] = 100;
  s.town.coins = 5000;
  await wait(400);
  await tapText('Upgrade');
  check('upgraded it', b.level == 2);
  await tapAt(at(b.x + .5, b.y + 6));
  final from = s.scene.pan, mid = MediaQuery.sizeOf(s.context).center(Offset.zero);
  await drag([for (var n = 0; n < 14; n++) mid + Offset(-6.0 * n, -4.0 * n)]);
  check('map follows the finger', (s.scene.pan - from).distance > 40);
  await tapText('Trade');
  check('trade opens', find((w) => w is Text && w.data == 'Buy goods' || w is Text && w.data == 'Orders from the neighbours') != null);
  Navigator.of(s.context).pop();
  await wait(500);
  s.openReport();
  await wait(800);
  Navigator.of(s.context).pop();
  await wait(500);
  fps('touch test');
  print('TL done, $bad failed');
}

Future<void> city(CityState s, Store store) async {
  final mid = MediaQuery.sizeOf(s.context).center(Offset.zero);

  final bot = Bot(s.town);
  final clock = Stopwatch()..start();
  for (var n = 0; n < 900 && clock.elapsed.inSeconds < 8; n++) {
    for (var k = 0; k < 4 && bot.act(); k++) {}
    s.town.away(5);
    if (n % 20 == 0) await wait(1);
  }
  print('TL city: ${s.town.buildings.length} buildings, ${s.town.people.round()} people, ${s.town.roads.length} roads');
  s.scene.time = 10;
  await wait(1500);
  _times.clear();
  for (final (name, scale, clock) in const [('city, normal zoom', 8.0, 20.0), ('city, zoomed out', 3.6, 40.0), ('city, zoomed in', 18.0, 60.0), ('dusk, zoomed out', 3.6, 200.0), ('night, normal zoom', 8.0, 240.0)]) {
    s.scene
      ..scale = scale
      ..time = clock;
    s.look(10, 9);
    await wait(700);
    _times.clear();
    for (var n = 0; n < 3; n++) {
      await drag([for (var k = 0; k < 30; k++) mid + Offset(n.isEven ? -4.0 * k : 4.0 * k, 2.0 * k)]);
    }
    await wait(700);
    fps(name);
  }
  await store.save(s.town);
  final again = store.load();
  check('save and load agree on the phone', again.buildings.length == s.town.buildings.length && again.roads.length == s.town.roads.length);
  print('TL done, $bad failed');
}
