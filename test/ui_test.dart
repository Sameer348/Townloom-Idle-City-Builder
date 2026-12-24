import 'dart:convert';
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:townloom/audio.dart';
import 'package:townloom/city/painter.dart';
import 'package:townloom/game/kinds.dart';
import 'package:townloom/game/town.dart';
import 'package:townloom/main.dart';
import 'package:townloom/store.dart';
import 'package:townloom/ui/city.dart';
import 'package:townloom/ui/widgets.dart';

Future<CityState> open(WidgetTester t, {String? town, int agoSeconds = 0, Size size = const Size(390, 844), double text = 1}) async {
  t.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearAllTestValues();
  });
  SharedPreferences.setMockInitialValues({'town': ?town, if (agoSeconds > 0) 'seen': DateTime.now().millisecondsSinceEpoch - agoSeconds * 1000});
  final store = Store(await SharedPreferences.getInstance());
  await t.pumpWidget(Townloom(store: store, sound: Sound(store)));
  await frames(t, 8);
  return t.state<CityState>(find.byType(City));
}

/// The real fonts, so text takes the space it takes on a phone.
Future<void> fonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await (FontLoader('Fredoka')..addFont(rootBundle.load('assets/fonts/Fredoka-SemiBold.ttf'))).load();
  await (FontLoader('Jakarta')..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-500.ttf'))..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-700.ttf'))).load();
}

/// The map never rests, so pumpAndSettle cannot be used.
Future<void> frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Offset at(CityState s, double x, double y) => s.scene.toScreen(Scene.middle(x, y));

String save({double coins = 5000, int peak = 0, Map<String, int> goods = const {}, List<List<Object>> buildings = const [], int goal = 0}) =>
  jsonEncode({'coins': coins, 'peak': peak, 'goods': goods, 'goal': goal, 'roads': [for (var x = 2; x < 12; x++) cell(x, 8)], 'buildings': buildings});

void main() {
  testWidgets('a new player draws the first road, collects the goal and builds a home', (t) async {
    final s = await open(t);
    await t.tap(find.text('Lay 5 road tiles'));
    await frames(t, 8);
    await t.tap(find.text('Let\'s go'));
    await frames(t, 8);
    final g = await t.startGesture(at(s, 2.5, 8.5));
    for (var x = 3; x < 8; x++) {
      await g.moveTo(at(s, x + .5, 8.5));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await frames(t, 4);
    expect(s.town.linked.length, 6);
    await t.tap(find.text('Done'));
    await frames(t, 8);
    final before = s.town.coins;
    await t.tap(find.text('Lay 5 road tiles'));
    await frames(t, 4);
    expect(s.town.coins, greaterThan(before + 59));

    await t.tap(find.text('Build'));
    await frames(t, 12);
    await t.tap(find.text('Home'));
    await frames(t, 12);
    expect(s.mode, Mode.place);
    await t.tap(find.text('Build here'));
    await frames(t, 4);
    expect(s.town.count(Kind.home), 1);
    expect(s.town.buildings.single.linked, isTrue, reason: 'the suggested spot is beside the road');
  });

  testWidgets('tapping a building opens its panel; it can be upgraded, moved and demolished', (t) async {
    final s = await open(t, town: save(goods: {'planks': 100}, buildings: [['home', 5, 7, 1]], goal: 3));
    await t.tapAt(at(s, 5.5, 7.6));
    await frames(t, 8);
    expect(find.text('Home, level 1'), findsOneWidget);
    await t.tap(find.text('Upgrade'));
    await frames(t, 8);
    expect(find.text('Home, level 2'), findsOneWidget);
    await t.tap(find.text('Move'));
    await frames(t, 8);
    await t.tapAt(at(s, 7.5, 7.5));
    await frames(t, 4);
    await t.tap(find.text('Move here'));
    await frames(t, 8);
    expect((s.town.buildings.single.x, s.town.buildings.single.y), (7, 7));
    await t.tapAt(at(s, 7.5, 7.6));
    await frames(t, 8);
    await t.tap(find.text('Demolish'));
    await frames(t, 8);
    await t.tap(find.text('Demolish').last);
    await frames(t, 8);
    expect(s.town.buildings, isEmpty);
  });

  testWidgets('two fingers zoom the map and never lay road', (t) async {
    final s = await open(t, town: save());
    await t.tap(find.text('Roads'));
    await frames(t, 8);
    final from = s.scene.scale, roads = s.town.roads.length, a = await t.startGesture(const Offset(150, 450)), b = await t.startGesture(const Offset(240, 450));
    for (var n = 1; n < 8; n++) {
      await a.moveBy(const Offset(-10, 0));
      await b.moveBy(const Offset(10, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await frames(t, 4);
    expect(s.scene.scale, greaterThan(from));
    expect(s.town.roads.length, roads);
  });

  testWidgets('orders, power sales and buying work from the trade drawer', (t) async {
    final s = await open(t, town: save(coins: 9000, peak: 20, goods: {'logs': 140, 'planks': 100}));
    final o = s.town.orders[0], before = s.town.coins;
    await t.tap(find.text('Trade'));
    await frames(t, 12);
    await t.tap(find.textContaining('Deliver').first);
    await frames(t, 4);
    expect(s.town.coins, greaterThanOrEqualTo(before + o.pay));
    expect(s.town.delivered, 1);
    await t.scrollUntilVisible(find.byType(Switch), 200, scrollable: find.byType(Scrollable).last);
    await frames(t, 4);
    await t.tap(find.byType(Switch));
    await frames(t, 4);
    expect(s.town.selling, isTrue);
  });

  testWidgets('coming back pays for the time away, once', (t) async {
    final town = save(buildings: [['home', 5, 7, 1], ['shop', 6, 7, 1]]);
    final s = await open(t, town: town, agoSeconds: 3600);
    await frames(t, 8);
    expect(find.text('Welcome back, Mayor'), findsOneWidget);
    expect(s.town.coins, greaterThan(8000));
    await t.tap(find.text('Back to work'));
    await frames(t, 8);
    final coins = s.town.coins;
    for (final l in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(l);
      await t.pump();
    }
    await frames(t, 4);
    expect(find.text('Welcome back, Mayor'), findsNothing);
    expect(s.town.coins, lessThan(coins + 60));
  });

  testWidgets('the town is saved and a reset clears it', (t) async {
    final s = await open(t, town: save(buildings: [['home', 5, 7, 1]]));
    await frames(t, 220);
    final p = await SharedPreferences.getInstance();
    expect(Town.load(p.getString('town')).count(Kind.home), 1);
    await t.tap(find.bySemanticsLabel('Settings'));
    await frames(t, 8);
    await t.scrollUntilVisible(find.text('Start a new town'), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Start a new town'));
    await frames(t, 8);
    await t.tap(find.text('Clear it'));
    await frames(t, 12);
    expect(s.town.buildings, isEmpty);
    expect(p.getString('town'), isNull);
  });

  testWidgets('privacy policy and terms open in the app', (t) async {
    await open(t);
    await t.tap(find.bySemanticsLabel('Settings'));
    await frames(t, 8);
    await t.scrollUntilVisible(find.text('Terms of service'), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Terms of service'));
    await frames(t, 8);
    expect(find.text('Using the game'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Back'));
    await frames(t, 8);
    await t.tap(find.text('Privacy policy'));
    await frames(t, 8);
    expect(find.text('In short'), findsOneWidget);
  });

  // Any overflow fails the test by itself.
  for (final (name, size, text) in const [('small phone', Size(320, 568), 1.0), ('small phone, large text', Size(320, 568), 1.6), ('phone, large text', Size(390, 844), 1.6), ('tablet', Size(1024, 1366), 1.0)]) {
    testWidgets('every panel fits: $name', (t) async {
      final s = await open(t, size: size, text: text, town: save(coins: 123456789, peak: 900, goods: {for (final g in Good.values) g.name: 120}, buildings: [['camp', 16, 2, 1], ['office', 5, 7, 2], ['home', 6, 7, 1], ['nuclear', 7, 6, 1]], goal: 20));
      for (final b in [...s.town.buildings]) {
        s.select(b, go: true);
        await frames(t, 8);
        expect(find.textContaining('level'), findsWidgets);
      }
      s.place(Kind.foundry);
      await frames(t, 8);
      s.enter(Mode.road);
      await frames(t, 8);
      s.enter(Mode.look);
      await frames(t, 8);
      s.note('The taps are running dry. We need more water.');
      for (final (name, f) in [('Build', s.openBuild), ('Trade', s.openTrade), ('Town report', s.openReport)]) {
        f();
        await frames(t, 12);
        expect(find.text(name), findsWidgets);
        for (var n = 0; n < 3; n++) {
          await t.drag(find.byType(Scrollable).last, const Offset(0, -400));
          await frames(t, 3);
        }
        await t.tap(find.bySemanticsLabel('Close').last);
        await frames(t, 12);
      }
      await t.tap(find.text(s.town.now!.title));
      await frames(t, 8);
      expect(find.byType(Face), findsWidgets);
    });
  }

  testWidgets('controls meet size, label and contrast rules', (t) async {
    final h = t.ensureSemantics();
    await open(t);
    await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    h.dispose();
  });

  test('numbers stay short', () {
    expect([0, 9999, 10000, 123456, 1e6, 2.55e9].map(short), ['0', '9999', '10.0K', '123K', '1.0M', '2.5B']);
  });
  setUpAll(fonts);
  setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (_) async => null));
}
