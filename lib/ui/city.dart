import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/scheduler.dart';
import '../city/buildings.dart';
import '../city/iso.dart';
import '../city/painter.dart';
import '../city/sprites.dart';
import '../game/goals.dart';
import '../game/kinds.dart';
import '../game/town.dart';
import 'drawers.dart';
import 'settings.dart';
import 'widgets.dart';

enum Mode { look, road, erase, place }

class City extends StatefulWidget {
  const City({super.key});
  @override
  State<City> createState() => CityState();
}

class _Frames extends ChangeNotifier {
  void next() => notifyListeners();
}

class CityState extends State<City> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late Town town;
  late Scene scene;
  final _frames = _Frames();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  Mode mode = Mode.look;
  Size _size = Size.zero;
  bool _placed = false, _away = false;
  double _sinceSave = 0, _fromScale = 1;
  Offset _fling = Offset.zero, _down = Offset.zero, _hold = Offset.zero;
  int _fingers = 0;
  bool _dragGhost = false;
  String? _note;
  Who? _noteFrom;
  Timer? _noteTimer;
  bool _short = false;

  Building? get selected => scene.selected;
  Game get _game => Game.of(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final store = _game.store;
    town = store.load();
    scene = Scene(town);
    WidgetsBinding.instance.addPostFrameCallback((_) => _welcome(store.since));
    _ticker.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _noteTimer?.cancel();
    _ticker.dispose();
    _frames.dispose();
    scene.sprites.clear();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden && !_away) {
      _away = true;
      _ticker.stop();
      _game.store.save(town).ignore();
    } else if (state == AppLifecycleState.resumed && _away) {
      _away = false;
      _last = Duration.zero;
      scene.sprites.clear(); // the system may have dropped them
      _ticker.start();
      _welcome(_game.store.since);
    }
  }

  void _welcome(double seconds) {
    if (!mounted || seconds < 5) return;
    final r = town.away(seconds);
    if (seconds < 120 || town.buildings.isEmpty) return;
    _game.sound.play('coin');
    card<void>(context, (c) => Welcome(r.seconds, r.coins, r.goods, capped: seconds > awayLimit)).ignore();
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero ? 0.0 : min(.1, (now - _last).inMicroseconds / 1e6), store = _game.store;
    _last = now;
    town.tick(dt);
    scene
      ..calm = store.calm || MediaQuery.disableAnimationsOf(context)
      ..alwaysDay = !store.nights
      ..time += dt
      ..traffic.step(dt)
      ..floats.removeWhere((f) => scene.time - f.$3 > 1.5);
    if (_fling.distance > 4) {
      scene
        ..pan += _fling * dt
        ..clamp(_size);
      _fling *= exp(-dt * 5);
    }
    _game.sound.music(scene.night > .5 ? 'night' : 'day');
    _sinceSave += dt;
    if (_sinceSave > 10) {
      _sinceSave = 0;
      store.save(town).ignore();
    }
    _warn();
    _frames.next();
  }

  /// Watts and Marina speak up once each time the town runs short.
  void _warn() {
    final dark = town.powerUsed > town.powerMade && town.powerMade > 0, dry = town.waterUsed > town.waterMade && town.waterMade > 0;
    if ((dark || dry) && !_short) note(dark ? 'Power is running short. Build or upgrade a power source.' : 'The taps are running dry. We need more water.', from: dark ? Who.watts : Who.marina, bad: true);
    _short = dark || dry;
  }

  void note(String text, {Who? from, bool bad = false}) {
    if (bad) _game.sound.play('nope', .5);
    _noteTimer?.cancel();
    setState(() {
      _note = text;
      _noteFrom = from;
    });
    _noteTimer = Timer(Duration(milliseconds: 2200 + text.length * 45), () => mounted ? setState(() => _note = null) : null);
  }

  void _float(num x, num y, String text) => scene.floats.add((Scene.middle(x.toDouble(), y.toDouble()), text, scene.time));

  void enter(Mode m) => setState(() {
    mode = m;
    scene
      ..ghost = null
      ..selected = null
      ..sketch = const [];
  });

  void place(Kind k, {Building? moving}) {
    final (cx, cy) = scene.tileAt(_size.center(Offset.zero));
    final at = moving != null ? (moving.x, moving.y) : town.spot(k, cx, cy);
    if (at == null) return note(k.near == null ? 'There is no room left. Clear or move something first.' : 'There is no free spot beside the ${switch (k.near!) { Near.forest => 'forest', Near.rock => 'rocks', Near.oil => 'oil field', Near.water => 'river' }}.', bad: true);
    enter(Mode.place);
    setState(() => scene.ghost = Ghost(k, at.$1, at.$2, moving: moving));
    look(at.$1 + k.size / 2, at.$2 + k.size / 2);
  }

  /// Brings a tile to the middle of the free part of the screen.
  void look(double x, double y) {
    scene
      ..pan = _size.center(Offset(0, -_size.height * .06)) - Scene.middle(x, y) * scene.scale
      ..clamp(_size);
    _fling = Offset.zero;
  }

  void confirm() {
    final g = scene.ghost!, why = town.blocked(g.kind, g.x, g.y, moving: g.moving);
    if (why != null) return note(why, bad: true);
    if (g.moving != null) {
      town.move(g.moving!, g.x, g.y);
      _game.sound.play('build');
      return enter(Mode.look);
    }
    final price = town.price(g.kind);
    if (!town.build(g.kind, g.x, g.y)) return note('Not enough coins or goods yet.', bad: true);
    _game.sound
      ..play('build')
      ..buzz(strong: true);
    scene.born[town.buildings.last] = scene.time;
    _float(g.x + g.kind.size / 2, g.y + g.kind.size / 2, '-${short(price)}');
    if (!town.buildings.last.linked) note('It needs a road. Connect it to the motorway.', from: Who.juniper);
    // Homes and shops are usually built in rows, so offer the next one at once.
    if (g.kind.grows && town.affords(town.price(g.kind), g.kind.goods)) {
      final s = town.spot(g.kind, g.x, g.y);
      if (s != null) return setState(() => scene.ghost = Ghost(g.kind, s.$1, s.$2));
    }
    enter(Mode.look);
  }

  void upgrade(Building b) {
    if (!town.upgrade(b)) return note('Not enough coins or goods yet.', bad: true);
    _game.sound
      ..play('upgrade')
      ..buzz(strong: true);
    scene.born[b] = scene.time;
    _float(b.x + b.size / 2, b.y + b.size / 2, 'Level ${b.level}');
    setState(() {});
  }

  void select(Building b, {bool go = false}) {
    enter(Mode.look);
    setState(() => scene.selected = b);
    if (go) look(b.x + b.size / 2, b.y + b.size / 2);
  }

  Building? _hit(Offset p) {
    final w = scene.toWorld(p);
    Building? best;
    for (final b in town.buildings) {
      final base = Iso.at(b.x * tile, b.y * tile), n = b.size * tile, slim = b.kind == Kind.wind || b.kind == Kind.tower;
      final roof = base.dy - (slim ? 0 : Sprites.height(b.kind, b.level) - 1);
      final dx = (w.dx - base.dx).abs(), low = base.dy + n - dx * ky / kx;
      if (dx > n * kx * .95 || w.dy > low || w.dy < roof + dx * .3) continue;
      if (best == null || b.x + b.y + b.size > best.x + best.y + best.size) best = b;
    }
    return best;
  }

  void _tap(Offset p) {
    final (x, y) = scene.tileAt(p);
    switch (mode) {
      case Mode.place:
        final g = scene.ghost!;
        if (inside(x, y)) {
          setState(() => g
            ..x = min(x, side - g.kind.size)
            ..y = min(y, side - g.kind.size));
        }
      case Mode.road || Mode.erase:
        _commit([(x, y)]);
      case Mode.look:
        final b = _hit(p);
        setState(() => scene.selected = b);
        if (b != null) _game.sound.play('tap', .45);
    }
  }

  void _commit(List<(int, int)> path) {
    if (mode == Mode.erase) {
      var n = 0;
      for (final (x, y) in path) {
        if (inside(x, y) && town.roads.contains(cell(x, y))) {
          town.unpave(x, y);
          n++;
        }
      }
      if (n > 0) _game.sound.play('demolish', .5);
      return;
    }
    final want = path.where((c) => town.canRoad(c.$1, c.$2)).length, before = town.coins, n = town.pave(path);
    if (n > 0) {
      _game.sound
        ..play('road')
        ..buzz();
      _float(path.last.$1 + .5, path.last.$2 + .5, '-${short(before - town.coins)}');
      if (!path.any((c) => town.linked.contains(cell(c.$1, c.$2)))) return note('Connect this road to the motorway so it can be used.', from: Who.juniper);
    }
    if (n < want) note('Not enough coins for the whole road.', bad: true);
  }

  /// Adds the tiles between the last one and (x, y), or steps back when the finger returns.
  void _draw(Offset p) {
    final (x, y) = scene.tileAt(p);
    final path = [...scene.sketch];
    if (path.isEmpty) path.add(scene.tileAt(_down));
    final back = path.indexOf((x, y));
    if (back >= 0) {
      path.removeRange(back + 1, path.length);
    } else {
      while (path.last != (x, y) && path.length < 80) {
        final (a, b) = path.last;
        final dx = x - a, dy = y - b;
        path.add(dx.abs() >= dy.abs() ? (a + dx.sign, b) : (a, b + dy.sign));
      }
    }
    scene
      ..sketch = path
      ..erasing = mode == Mode.erase;
  }

  void _start(ScaleStartDetails d) {
    _fling = Offset.zero;
    _fromScale = scene.scale;
    _hold = scene.toWorld(d.localFocalPoint);
    if (d.pointerCount > 1) scene.sketch = const [];
    final g = scene.ghost;
    final (x, y) = scene.tileAt(_down);
    _dragGhost = mode == Mode.place && d.pointerCount == 1 && g != null && x >= g.x - 1 && x <= g.x + g.kind.size && y >= g.y - 1 && y <= g.y + g.kind.size;
  }

  void _update(ScaleUpdateDetails d) {
    if (d.pointerCount == 1 && (mode == Mode.road || mode == Mode.erase)) return _draw(d.localFocalPoint);
    if (d.pointerCount == 1 && _dragGhost) return _tap(d.localFocalPoint);
    scene
      ..scale = (_fromScale * d.scale).clamp(_least, 24)
      ..pan = d.localFocalPoint - _hold * scene.scale
      ..clamp(_size);
  }

  double get _least => max(3.2, _size.width / (side * tile * kx * 2) * .9);

  void _end(ScaleEndDetails d) {
    if (scene.sketch.isNotEmpty) {
      final path = scene.sketch;
      scene.sketch = const [];
      if (_fingers < 1) _commit(path);
      return;
    }
    if (!_dragGhost && d.pointerCount == 0 && !scene.calm) _fling = d.velocity.pixelsPerSecond;
    _dragGhost = false;
  }

  void _zoom(double k) => scene
    ..pan = _size.center(Offset.zero) - scene.toWorld(_size.center(Offset.zero)) * (scene.scale * k).clamp(_least, 24.0)
    ..scale = (scene.scale * k).clamp(_least, 24)
    ..clamp(_size);

  void openBuild([Kind? at]) => drawer<Kind>(context, 'Build', BuildDrawer(town, start: at)).then((k) {
    if (k != null && mounted) place(k);
  }).ignore();
  void openTrade() => drawer<void>(context, 'Trade', TradeDrawer(town)).ignore();
  void openReport() => drawer<Building>(context, 'Town report', ReportDrawer(town)).then((b) {
    if (b != null && mounted) select(b, go: true);
  }).ignore();

  void _goal() {
    final g = town.now;
    if (g == null) return;
    if (town.goalDone) {
      town.claim();
      _game.sound
        ..play('goal')
        ..buzz(strong: true);
      final (x, y) = scene.tileAt(_size.center(Offset.zero));
      _float(x, y, '+${short(g.reward)}');
      final next = town.now;
      next == null ? note('Every goal is done. The town is yours, Mayor.', from: Who.juniper) : note(next.say, from: next.who);
      return;
    }
    card<bool>(context, (c) => GoalCard(town, g)).then((go) {
      if (go != true || !mounted) return;
      if (g.kind != null) return openBuild(g.kind);
      if (town.goal == 0) return enter(Mode.road);
      if (g.who == Who.priya || g.title.startsWith('Sell')) return openTrade();
      final camp = town.of(Kind.camp).firstOrNull;
      if (g.who == Who.oskar && camp != null) return select(camp, go: true);
    }).ignore();
  }

  void _reset() {
    _game.store.reset().ignore();
    setState(() {
      scene.sprites.clear();
      town = Town.load(null);
      scene = Scene(town);
      mode = Mode.look;
      _placed = false;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: mode == Mode.look && selected == null,
    onPopInvokedWithResult: (did, _) => did ? null : enter(Mode.look),
    child: Scaffold(body: LayoutBuilder(builder: (context, box) {
      _size = box.biggest;
      if (!_placed) {
        _placed = true;
        scene.scale = max(_size.width / 52, 7.5);
        look(6, 8.5);
      }
      return Stack(children: [
        Positioned.fill(child: ListenableBuilder(listenable: town, builder: (_, child) => Semantics(
          label: 'Map of the town. ${town.people.floor()} residents, ${town.buildings.length} buildings. Open the report to reach each building.', child: child), child: Listener(
            onPointerDown: (e) {
              if (_fingers++ == 0) _down = e.localPosition;
            },
            onPointerUp: (_) => _fingers = max(0, _fingers - 1), onPointerCancel: (_) => _fingers = max(0, _fingers - 1),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque, onTapUp: (d) => _tap(d.localPosition), onScaleStart: _start, onScaleUpdate: _update, onScaleEnd: _end,
              child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: CityPainter(scene, _frames))))))),
        SafeArea(minimum: const EdgeInsets.all(12), child: ListenableBuilder(listenable: town, builder: (context, _) => Stack(children: [
          Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _Hud(town, onReport: openReport, onSettings: () => go<void>(context, Settings(onReset: _reset))),
            const SizedBox(height: 8),
            if (mode == Mode.look && town.now != null) _GoalChip(town, onTap: _goal),
            _Note(_note, _noteFrom),
          ]))),
          Align(alignment: Alignment.bottomCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (selected == null && mode != Mode.place) Align(alignment: Alignment.centerRight, child: Column(mainAxisSize: MainAxisSize.min, children: [
              RoundIcon(Icons.add_rounded, 'Zoom in', onTap: () => _zoom(1.35)),
              const SizedBox(height: 8),
              RoundIcon(Icons.remove_rounded, 'Zoom out', onTap: () => _zoom(1 / 1.35)),
            ])),
            const SizedBox(height: 10),
            AnimatedSwitcher(duration: const Duration(milliseconds: 220), reverseDuration: const Duration(milliseconds: 120), switchInCurve: easeOut, layoutBuilder: (now, _) => now ?? const SizedBox(),
              transitionBuilder: (child, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(a), child: child)),
              child: KeyedSubtree(key: ValueKey((mode == Mode.erase ? Mode.road : mode, selected)), child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight * .56), child: SingleChildScrollView(clipBehavior: Clip.none, child: _panel())))),
          ]))),
        ]))),
      ]);
    })));

  Widget _panel() {
    if (mode == Mode.road || mode == Mode.erase) {
      final erase = mode == Mode.erase;
      Widget tab(String t, IconData i, bool on, Mode m) => Expanded(child: Press(label: t, selected: on, onTap: () => setState(() => mode = m), child: Container(
        height: 48, decoration: BoxDecoration(color: on ? ink : mist, borderRadius: BorderRadius.circular(14)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(i, size: 20, color: on ? Colors.white : ink), const SizedBox(width: 6), Flexible(child: Text(t, style: head(16, on ? Colors.white : ink), maxLines: 1, overflow: TextOverflow.ellipsis))]))));
      return Paper(padding: const EdgeInsets.all(14), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(erase ? 'Drag along a road to remove it.' : 'Drag to draw a road: $roadCost coins a tile, $bridgeCost for a bridge. Move the map with two fingers.', textAlign: TextAlign.center, style: body(15)),
        const SizedBox(height: 12),
        Row(children: [
          tab('Draw', Icons.edit_rounded, !erase, Mode.road),
          const SizedBox(width: 8),
          tab('Remove', Icons.cleaning_services_rounded, erase, Mode.erase),
          const SizedBox(width: 8),
          Btn('Done', onTap: () => enter(Mode.look)),
        ]),
      ]));
    }
    final g = scene.ghost;
    if (mode == Mode.place && g != null) {
      final why = town.blocked(g.kind, g.x, g.y, moving: g.moving), linked = town.reaches(g.kind, g.x, g.y);
      return Paper(padding: const EdgeInsets.all(14), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          BuildingView(g.kind, level: g.moving?.level ?? 1, look: hash(g.x, g.y) % looks, size: 60),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(g.kind.label, style: head(20)),
            Text(why ?? (linked ? 'Tap the map to choose another spot.' : 'No road here yet. It will not work until one reaches it.'), style: body(14, why != null ? brick : inkSoft)),
            if (g.moving == null) Padding(padding: const EdgeInsets.only(top: 4), child: Cost(town.price(g.kind), g.kind.goods, have: town.coins, stock: town.goods)),
          ])),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Btn('Cancel', color: mist, onTap: () => enter(Mode.look))),
          const SizedBox(width: 10),
          Expanded(child: Btn(g.moving != null ? 'Move here' : 'Build here', onTap: why == null ? confirm : null)),
        ]),
      ]));
    }
    final b = selected;
    if (b != null && town.buildings.contains(b)) {
      return BuildingPanel(town, b,
        onClose: () => setState(() => scene.selected = null), onUpgrade: () => upgrade(b), onMove: () => place(b.kind, moving: b),
        onHire: () => town.hire() ? _game.sound.play('chop') : note('Not enough coins yet.', bad: true),
        onSharpen: () => town.sharpen() ? _game.sound.play('upgrade') : note('Not enough coins yet.', bad: true),
        onDemolish: () async {
          final yes = await card<bool>(context, (c) => Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Demolish this ${b.kind.label.toLowerCase()}?', textAlign: TextAlign.center, style: head(22)),
            const SizedBox(height: 8),
            Text('You get ${short(town.refund(b))} coins back. Its upgrades are lost.', textAlign: TextAlign.center, style: body(16)),
            const SizedBox(height: 18),
            Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [Btn('Keep it', onTap: () => Navigator.pop(c, false)), Btn('Demolish', color: brick, onTap: () => Navigator.pop(c, true))]),
          ]));
          if (yes != true || !mounted) return;
          town.demolish(b);
          _game.sound.play('demolish');
          setState(() => scene.selected = null);
        });
    }
    Widget item(String t, IconData i, Color k, VoidCallback f, {bool dot = false}) => Expanded(child: Press(label: t, onTap: f, child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 50, height: 44, decoration: BoxDecoration(color: k, borderRadius: BorderRadius.circular(15)), child: Stack(alignment: Alignment.center, children: [
        Icon(i, color: Colors.white, size: 27),
        if (dot) const Positioned(right: 3, top: 3, child: CircleAvatar(radius: 5.5, backgroundColor: Colors.white, child: CircleAvatar(radius: 4, backgroundColor: brick))),
      ])),
      const SizedBox(height: 4),
      Text(t, style: head(14)),
    ])));
    final ready = [0, 1, 2].any((n) => town.goods[town.orders[n].good]! >= town.orders[n].amount) && town.count(Kind.camp) > 0;
    return Paper(padding: const EdgeInsets.fromLTRB(8, 10, 8, 9), child: Row(children: [
      item('Roads', Icons.add_road_rounded, const Color(0xFF59607A), () => enter(Mode.road)),
      item('Build', Icons.home_work_rounded, const Color(0xFFD9542F), openBuild),
      item('Trade', Icons.local_shipping_rounded, sky, openTrade, dot: ready),
      item('Report', Icons.insights_rounded, const Color(0xFF7A5BB0), openReport),
    ]));
  }
}

class _Hud extends StatelessWidget {
  const _Hud(this.t, {required this.onReport, required this.onSettings});
  final Town t;
  final VoidCallback onReport, onSettings;
  @override
  Widget build(BuildContext context) {
    Widget chip(IconData i, Color k, String v, double share) {
      // Amber when nearly used up, red when short.
      final c = share > 1 ? brick : share > .9 ? const Color(0xFFB45F06) : ink;
      return Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 18, color: share > 1 ? brick : k), const SizedBox(width: 3), Text(v, style: head(14.5, c).copyWith(fontFeatures: even))]);
    }
    double use(int a, int b) => a == 0 ? 0 : b == 0 ? 2 : a / b;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Press(onTap: onReport, label: '${short(t.coins)} coins, earning ${t.income.toStringAsFixed(1)} a second. ${t.people.floor()} of ${t.homes} residents. Power ${t.powerUsed} of ${t.powerMade}. Water ${t.waterUsed} of ${t.waterMade}. Happiness ${t.joy.round()} percent. Open the report',
        child: Paper(radius: 20, padding: const EdgeInsets.fromLTRB(12, 8, 14, 9), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Mini.coin(size: 28),
            const SizedBox(width: 7),
            Text(short(t.coins), style: head(22).copyWith(fontFeatures: even)),
            const SizedBox(width: 8),
            Expanded(child: Text('+${t.income < 100 ? t.income.toStringAsFixed(1) : short(t.income)}/s', maxLines: 1, overflow: TextOverflow.ellipsis, style: head(15, leaf).copyWith(fontFeatures: even))),
            chip(t.joy < 45 ? Icons.sentiment_dissatisfied_rounded : joyIcon, const Color(0xFFC2557F), '${t.joy.round()}%', t.joy < 35 ? 2 : t.joy < 45 ? .95 : 0),
          ]),
          const SizedBox(height: 5),
          Wrap(spacing: 13, runSpacing: 4, children: [
            chip(peopleIcon, leaf, '${t.people.floor()}/${t.homes}', 0),
            chip(powerIcon, const Color(0xFFD98E0A), '${t.powerUsed}/${t.powerMade}', use(t.powerUsed, t.powerMade)),
            chip(waterIcon, sky, '${t.waterUsed}/${t.waterMade}', use(t.waterUsed, t.waterMade)),
          ]),
        ])))),
      const SizedBox(width: 8),
      RoundIcon(Icons.settings_rounded, 'Settings', onTap: onSettings),
    ]);
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip(this.t, {required this.onTap});
  final Town t;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final g = t.now!, done = t.goalDone, have = min(g.have(t), g.need);
    return Align(alignment: Alignment.centerLeft, child: Press(label: done ? 'Goal done: ${g.title}. Collect ${g.reward} coins' : 'Goal: ${g.title}. $have of ${g.need}', onTap: onTap, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 330), child: AnimatedContainer(
      duration: const Duration(milliseconds: 220), curve: easeOut, padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
      decoration: BoxDecoration(color: done ? sun : paper, borderRadius: BorderRadius.circular(30), boxShadow: shade),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Face(g.who, size: 46),
        const SizedBox(width: 10),
        Flexible(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(g.title, style: head(16)),
          const SizedBox(height: 3),
          if (done) Row(mainAxisSize: MainAxisSize.min, children: [Text('Collect ', style: head(15)), const Mini.coin(size: 18), Text(' ${short(g.reward)}', style: head(15))])
          else Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 130), child: Bar(have / g.need))),
            const SizedBox(width: 8),
            Text('$have/${g.need}', style: head(13, inkSoft).copyWith(fontFeatures: even)),
          ]),
        ])),
      ])))));
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, this.from);
  final String? text;
  final Who? from;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 260), reverseDuration: const Duration(milliseconds: 160), switchInCurve: easeOut,
    transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, -.15), end: Offset.zero).animate(a), child: c)),
    child: text == null ? const SizedBox(width: double.infinity) : Padding(key: ValueKey(text), padding: const EdgeInsets.only(top: 8), child: Semantics(liveRegion: true, child: Container(
      padding: EdgeInsets.fromLTRB(from == null ? 18 : 8, 8, 18, 8), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(22), boxShadow: shade),
      child: Row(children: [
        if (from != null) ...[Face(from!, size: 44), const SizedBox(width: 10)],
        Expanded(child: Text(text!, style: body(15, Colors.white))),
      ])))));
}
