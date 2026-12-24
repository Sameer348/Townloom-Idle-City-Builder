import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import '../game/kinds.dart';
import '../game/town.dart';
import 'buildings.dart';
import 'iso.dart';
import 'sprites.dart';
import 'traffic.dart';

const grass = Color(0xFF8CC96F);
const dayLength = 300.0;

/// How dark it is, 0 to 1: a long day, then dusk, night and dawn.
double nightAt(double clock) {
  final f = clock / dayLength % 1;
  return f < .62 ? 0 : f < .7 ? (f - .62) / .08 : f < .92 ? 1 : 1 - (f - .92) / .08;
}

/// What the player is placing or removing right now.
class Ghost {
  Ghost(this.kind, this.x, this.y, {this.moving});
  final Kind kind;
  final Building? moving;
  int x, y;
}

/// Everything the map needs to draw one frame.
class Scene {
  Scene(this.town) : traffic = Traffic(town);
  final Town town;
  final Traffic traffic;
  final sprites = Sprites();
  double scale = 10, time = 0, dawn = 0;
  Offset pan = Offset.zero;
  bool calm = false, alwaysDay = false;
  Ghost? ghost;
  Building? selected;

  /// Road tiles under the finger, before they are laid.
  List<(int, int)> sketch = const [];
  bool erasing = false;
  final born = <Building, double>{};
  final floats = <(Offset, String, double)>[];

  double get night => alwaysDay ? 0 : nightAt(time + dawn);
  Offset toScreen(Offset world) => world * scale + pan;
  Offset toWorld(Offset screen) => (screen - pan) / scale;
  (int, int) tileAt(Offset screen) {
    final w = toWorld(screen), a = w.dx / kx, b = w.dy / ky;
    return (((a + b) / 2 / tile).floor(), ((b - a) / 2 / tile).floor());
  }

  static Offset middle(double x, double y) => Iso.at(x * tile, y * tile);

  void clamp(Size s) {
    const reach = side * tile * kx;
    final mid = toWorld(s.center(Offset.zero));
    final to = Offset(mid.dx.clamp(-reach * .8, reach * .8), mid.dy.clamp(side * tile * ky * .2, side * tile * ky * 1.8));
    pan += (mid - to) * scale;
  }
}

/// Fixed parts of the land, recorded once.
final ui.Picture _land = _record((c) {
  final i = Iso(c);
  Path quads(Iterable<(int, int)> cells) {
    final p = Path();
    for (final (x, y) in cells) {
      p.addPolygon([_c(x, y), _c(x + 1, y), _c(x + 1, y + 1), _c(x, y + 1)], true);
    }
    return p;
  }
  final all = [for (var y = 0; y < side; y++) for (var x = 0; x < side; x++) (x, y)];
  c.drawPath(quads(all.where((t) => (t.$1 + t.$2).isEven)), Paint()..color = const Color(0xFF93CF76));
  // Soft patches and tufts, so the meadow is not flat.
  for (var n = 0; n < 70; n++) {
    final x = hash(n, 1) % 460 / 10 - 10, y = hash(n, 2) % 460 / 10 - 10;
    c.drawOval(Iso.ring(Iso.at(x * tile, y * tile), 2.0 + hash(n, 3) % 5), Paint()..color = (n.isEven ? const Color(0xFFA2D982) : const Color(0xFF7FBF66)).withValues(alpha: .28));
  }
  for (var n = 0; n < 190; n++) {
    final o = Iso.at(hash(n, 4) % 1040 / 10, hash(n, 5) % 1040 / 10);
    if (n % 5 == 0) {
      c.drawCircle(o, .16, Paint()..color = const [white, Color(0xFFFFE07A), Color(0xFFFFB3C6)][n % 3]);
    } else {
      final q = Paint()..color = const Color(0xFF6FB257)..style = PaintingStyle.stroke..strokeWidth = .12..strokeCap = StrokeCap.round;
      c.drawPath(Path()..moveTo(o.dx - .25, o.dy - .35)..lineTo(o.dx, o.dy)..lineTo(o.dx + .08, o.dy - .5)..moveTo(o.dx, o.dy)..lineTo(o.dx + .32, o.dy - .3), q);
    }
  }
  for (final (g, k) in const [(Ground.forest, Color(0xFF6FAF55)), (Ground.rock, Color(0xFFB7BFA0)), (Ground.oil, Color(0xFFC4B283))]) {
    final p = quads(all.where((t) => ground[cell(t.$1, t.$2)] == g));
    c.drawPath(p, Paint()..color = k..style = PaintingStyle.stroke..strokeWidth = 1.4..strokeJoin = StrokeJoin.round);
    c.drawPath(p, Paint()..color = k);
  }
  final river = quads([for (var x = -34; x < side + 34; x++) for (var r = 0; r < 2; r++) (x, riverRow(x) + r)]);
  c.drawPath(river, Paint()..color = const Color(0xFFE9D8A6)..style = PaintingStyle.stroke..strokeWidth = 1.1..strokeJoin = StrokeJoin.round);
  c.drawPath(river, Paint()..color = const Color(0xFF55B4DE));
  c.save();
  c.clipPath(river);
  c.drawPath(river.shift(const Offset(0, 1.1)), Paint()..color = const Color(0xFF6CC4E8));
  c.restore();
  // The motorway.
  void strip(double x0, double x1, Color k) => c.drawPath(Path()..addPolygon([_c(x0, -40), _c(x1, -40), _c(x1, side + 40), _c(x0, side + 40)], true), Paint()..color = k);
  strip(-.12, 2.12, const Color(0xFFD9D3C7));
  strip(0, 2, const Color(0xFF59607A));
  strip(.06, .1, white);
  strip(1.9, 1.94, white);
  strip(.95, .98, const Color(0xFFFFD257));
  strip(1.02, 1.05, const Color(0xFFFFD257));
  final dash = Paint()..color = white.withValues(alpha: .8)..strokeWidth = .16;
  for (var y = -40.0; y < side + 40; y += .7) {
    for (final x in const [.52, 1.48]) {
      c.drawLine(_c(x, y), _c(x, y + .3), dash);
    }
  }
  // Sides of the motorway bridge.
  final r = riverRow(1);
  for (final x in const [-.1, 2.1]) {
    i.box(x * tile - .12, (r - .4) * tile, 0, .24, 2.8 * tile, .7, white);
  }
});
Offset _c(num x, num y) => Iso.at(x * tile, y * tile);
ui.Picture _record(void Function(Canvas) draw) {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  return r.endRecording();
}

/// Trees outside the map, so the town sits in a landscape.
final List<(int, int, int, int)> _around = [
  for (var y = -14; y < side + 14; y++)
    for (var x = -14; x < side + 14; x++)
      if (!inside(x, y) && x != 0 && x != 1 && (y - riverRow(x)).abs() > 2 && hash(x, y, 9) % 10 < (x > side || y < -1 ? 6 : 2)) (x, y, 0, hash(x, y))];

class CityPainter extends CustomPainter {
  CityPainter(this.s, Listenable frames) : super(repaint: frames);
  final Scene s;
  static final _q = Paint()..filterQuality = FilterQuality.medium;
  late Rect _view, _near;
  late Canvas _c0;

  void _sprite(double x, double y, Sprite a, [double alpha = 1, double pop = 1]) {
    final o = Iso.at(x * tile, y * tile), r = a.box.shift(o);
    if (!r.overlaps(_view) || alpha <= 0) return;
    final src = Rect.fromLTWH(0, 0, a.image.width.toDouble(), a.image.height.toDouble());
    final dst = pop == 1 ? r : Rect.fromLTRB(o.dx + a.box.left * (.8 + .2 * pop), o.dy + a.box.bottom - a.box.height * pop, o.dx + a.box.right * (.8 + .2 * pop), o.dy + a.box.bottom);
    _c0.drawImageRect(a.image, src, dst, alpha >= 1 ? _q : (Paint()..filterQuality = FilterQuality.medium..color = Color.fromRGBO(0, 0, 0, alpha)));
  }

  /// Day picture with the night one laid over it.
  void _both(double x, double y, Sprite? Function(bool) get, double n, [double alpha = 1, double pop = 1]) {
    if (!_near.contains(_at(x, y))) return;
    final dark = n > 0 ? get(true) : null;
    if (n < 1 || dark == null) _sprite(x, y, get(false)!, alpha, pop);
    if (dark != null) _sprite(x, y, dark, n * alpha, pop);
  }

  void _roads(Canvas c, Iso i) {
    final t = s.town, walk = Path(), tar = Path(), paint = Path(), zebra = Path();
    void quad(Path p, double x0, double y0, double x1, double y1) => p.addPolygon([_at(x0, y0), _at(x1, y0), _at(x1, y1), _at(x0, y1)], true);
    for (final r in t.roads) {
      final x = r % side, y = r ~/ side, fx = x.toDouble(), fy = y.toDouble();
      if (!Rect.fromCenter(center: _at(x + .5, y + .5), width: 9, height: 7).overlaps(_view)) continue;
      final on = [for (final (dx, dy) in ways) t.roads.contains(cell(x + dx, y + dy)) && inside(x + dx, y + dy) || x + dx == 1];
      if (ground[r] == Ground.water) quad(walk, fx, fy, fx + 1, fy + 1.0);
      quad(walk, fx, fy, fx + 1, fy + 1);
      const a = .19, b = 1 - a;
      quad(tar, fx + a, fy + a, fx + b, fy + b);
      if (on[0]) quad(tar, fx + b, fy + a, fx + 1, fy + b);
      if (on[1]) quad(tar, fx + a, fy + b, fx + b, fy + 1);
      if (on[2]) quad(tar, fx, fy + a, fx + a, fy + b);
      if (on[3]) quad(tar, fx + a, fy, fx + b, fy + a);
      final links = on.where((o) => o).length;
      if (links < 3) {
        final alongX = on[0] || on[2], alongY = on[1] || on[3];
        if (alongX && !alongY) {
          for (final d in const [.1, .6]) {
            quad(paint, fx + d, fy + .48, fx + d + .28, fy + .52);
          }
        } else if (alongY && !alongX) {
          for (final d in const [.1, .6]) {
            quad(paint, fx + .48, fy + d, fx + .52, fy + d + .28);
          }
        }
      } else {
        for (var k = 0; k < 4; k++) {
          if (!on[k]) continue;
          for (var n = 0; n < 5; n++) {
            final u = a + .05 + n * .12;
            switch (k) {
              case 0: quad(zebra, fx + b + .02, fy + u, fx + .98, fy + u + .06);
              case 1: quad(zebra, fx + u, fy + b + .02, fx + u + .06, fy + .98);
              case 2: quad(zebra, fx + .02, fy + u, fx + a - .02, fy + u + .06);
              case 3: quad(zebra, fx + u, fy + .02, fx + u + .06, fy + a - .02);
            }
          }
        }
      }
    }
    c.drawPath(walk.shift(const Offset(0, .16)), Paint()..color = const Color(0x552A1B3D));
    c.drawPath(walk, Paint()..color = const Color(0xFFE9E2D4));
    c.drawPath(tar, Paint()..color = const Color(0xFF666E88));
    c.drawPath(paint, Paint()..color = white);
    c.drawPath(zebra, Paint()..color = white);
  }

  static Offset _at(num x, num y) => Iso.at(x * tile, y * tile);

  void _tileMark(Canvas c, int x, int y, int n, Color k) {
    final p = Path()..addPolygon([_at(x, y), _at(x + n, y), _at(x + n, y + n), _at(x, y + n)], true);
    c.drawPath(p, Paint()..color = k.withValues(alpha: .4));
    c.drawPath(p, Paint()..color = k..style = PaintingStyle.stroke..strokeWidth = .22..strokeJoin = StrokeJoin.round);
  }

  @override
  void paint(Canvas c, Size z) {
    final t = s.town, n = s.night, time = s.time;
    _c0 = c;
    c.drawRect(Offset.zero & z, Paint()..color = grass);
    c.save();
    c.translate(s.pan.dx, s.pan.dy);
    c.scale(s.scale);
    _view = Rect.fromPoints(s.toWorld(Offset.zero), s.toWorld(z.bottomRight(Offset.zero)));
    final i = Iso(c);
    c.drawPicture(_land);
    // Glints drift down the river.
    final glint = Paint()..color = const Color(0x66FFFFFF)..strokeWidth = .16..strokeCap = StrokeCap.round;
    for (var k = 0; k < 60; k++) {
      final x = (k * 1.37 + time * .12) % 60 - 16, y = riverRow(x.floor()) + .25 + hash(k, 11) % 150 / 100;
      final o = _at(x, y);
      if (_view.contains(o)) c.drawLine(o, _at(x + .22 + .1 * sin(time + k), y), glint);
    }
    for (var k = 0; k < 2; k++) {
      final x = k == 0 ? (time * .22) % 70 - 22 : 48 - (time * .17 + 30) % 70;
      _boat(c, x, riverRow(x.floor()) + (k == 0 ? 1.45 : .5), k, n);
    }
    _roads(c, i);
    if (n > 0) c.drawRect(_view, Paint()..color = const Color(0xFF123061).withValues(alpha: .56 * n));

    // Everything that stands up, from back to front.
    final list = <(double, void Function())>[];
    s.sprites.spare = 5;
    _near = Rect.fromLTRB(_view.left - 9, _view.top - 10, _view.right + 9, _view.bottom + 18);
    for (final (x, y, w, v) in _around) {
      if (!_near.contains(_at(x, y))) continue;
      list.add((x + y + 1.0, () => _both(x.toDouble(), y.toDouble(), (d) => s.sprites.scenery(w, v, d), n)));
    }
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        if (!_near.contains(_at(x, y))) continue;
        final g = ground[cell(x, y)], v = hash(x, y);
        if (g == Ground.water) {
          if (t.roads.contains(cell(x, y))) list.add((x + y + 1.0, () => _rails(i, x, y, n)));
          continue;
        }
        final what = switch (g) { Ground.forest => 0, Ground.rock => 1, Ground.oil => 2, Ground.grass when t.roads.contains(cell(x, y)) && v % 2 == 0 && t.at(x + 1, y) == null => 3, Ground.grass when t.at(x, y) == null && !t.roads.contains(cell(x, y)) && v % 23 == 0 => 4, _ => -1 };
        if (what < 0) continue;
        list.add((what == 2 ? x + y + .05 : x + y + 1.0, () => _both(x.toDouble(), y.toDouble(), (d) => s.sprites.scenery(what, v, d), n)));
      }
    }
    for (final b in t.buildings) {
      if (b == s.ghost?.moving) continue;
      list.add((b.x + b.y + b.size.toDouble(), () => _building(c, i, b, n)));
    }
    for (final m in s.traffic.cars) {
      final (dx, dy) = ways[m.dir];
      list.add((m.px + m.py, () => _both(m.px, m.py, (d) => s.sprites.car(m.look, dy != 0, dx + dy > 0, d), n, m.fade)));
    }
    for (var k = 0; k < 12; k++) {
      // Lanes run both ways; the outer pair is the slow one.
      final south = k.isEven, slow = k % 4 < 2, speed = slow ? 1.5 : 2.1, at = (k * 6.1 + time * speed) % 74 - 24;
      final y = south ? at : side - at, x = south ? (slow ? .27 : .76) : (slow ? 1.73 : 1.24);
      list.add((x + y, () => _both(x, y, (d) => s.sprites.car(slow && k % 3 == 0 ? 6 + k % 2 : k % 6, true, south, d), n)));
    }
    for (final m in s.traffic.walkers) {
      list.add((m.px + m.py, () => _person(c, i, m.px, m.py, m.look, time * 9 + m.look, n, m.fade)));
    }
    final camp = t.of(Kind.camp).firstOrNull;
    if (camp != null && camp.linked) {
      var left = t.jacks;
      for (var r = 1; r < 5 && left > 0; r++) {
        for (var y = camp.y - r; y <= camp.y + r; y++) {
          for (var x = camp.x - r; x <= camp.x + r && left > 0; x++) {
            if (!inside(x, y) || ground[cell(x, y)] != Ground.forest || hash(x, y) % 3 > 1) continue;
            left--;
            final n0 = left;
            list.add((x + y + 1.98, () => _jack(c, i, x + .82, y + .95, time * 3 + n0 * 1.7, n)));
          }
        }
      }
    }
    list.sort((a, b) => a.$1.compareTo(b.$1));
    for (final e in list) {
      e.$2();
    }

    for (final (x, y) in s.sketch) {
      _tileMark(c, x, y, 1, s.erasing ? const Color(0xFFE4503F) : t.canRoad(x, y) ? white : const Color(0x00FFFFFF));
    }
    final g = s.ghost;
    if (g != null) {
      final ok = t.blocked(g.kind, g.x, g.y, moving: g.moving) == null;
      _tileMark(c, g.x, g.y, g.kind.size, !ok ? const Color(0xFFE4503F) : t.reaches(g.kind, g.x, g.y) ? white : const Color(0xFFFFC23C));
      _both(g.x.toDouble(), g.y.toDouble(), (d) => s.sprites.building(g.kind, g.moving?.level ?? 1, hash(g.x, g.y), d), n, ok ? .92 : .5);
    }
    final sel = s.selected;
    if (sel != null && t.buildings.contains(sel)) {
      c.drawPath(Path()..addPolygon([_at(sel.x, sel.y), _at(sel.x + sel.size, sel.y), _at(sel.x + sel.size, sel.y + sel.size), _at(sel.x, sel.y + sel.size)], true), Paint()..color = white..style = PaintingStyle.stroke..strokeWidth = .28..strokeJoin = StrokeJoin.round);
    }
    c.restore();

    for (final (at, text, from) in s.floats) {
      final a = (time - from) / 1.4;
      if (a < 0 || a > 1) continue;
      final o = s.toScreen(at), e = 1 - pow(1 - a, 3).toDouble();
      final tp = TextPainter(textDirection: TextDirection.ltr, text: TextSpan(text: text, style: TextStyle(fontFamily: 'Fredoka', fontSize: 19, color: white.withValues(alpha: min(1, (1 - a) * 3)), shadows: const [Shadow(color: Color(0xCC1E2A4A), blurRadius: 4)])))..layout();
      tp.paint(c, o - Offset(tp.width / 2, 30 + (s.calm ? 0 : e * 34)));
      tp.dispose();
    }
  }

  void _building(Canvas c, Iso i, Building b, double n) {
    final from = s.born[b], a = from == null || s.calm ? 1.0 : ((s.time - from) / .45).clamp(0.0, 1.0);
    // Rises and settles.
    final pop = a >= 1 ? 1.0 : .55 + .45 * const Cubic(.3, 1.5, .5, 1).transform(a);
    _both(b.x.toDouble(), b.y.toDouble(), (d) => s.sprites.building(b.kind, b.level, hash(b.x, b.y), d), n, 1, pop);
    final base = _at(b.x, b.y), t = s.time;
    if (!_view.inflate(16).contains(base)) return;
    if (b.kind == Kind.wind || b.kind == Kind.rig) {
      c.save();
      c.translate(base.dx, base.dy);
      drawMoving(c, b.kind, b.linked && !s.calm ? t * 1.6 + b.x : b.x.toDouble(), n);
      c.restore();
    }
    final smoke = b.linked && !s.calm ? smokeOf(b.kind, b.level) : null;
    if (smoke != null) {
      final o = base + Iso.at(smoke.$1, smoke.$2, smoke.$3), big = b.kind == Kind.home ? .55 : b.kind == Kind.nuclear ? 2.2 : 1.0;
      for (var q = 0; q < 5; q++) {
        final f = (t * .22 + q / 5 + b.x * .13) % 1;
        c.drawCircle(o + Offset(f * 1.6 * big + sin(t + q) * .15, -f * 3.4 * big), (.25 + f * .65) * big, Paint()..color = Color.lerp(white, const Color(0xFF6E7A9C), n * .8)!.withValues(alpha: .55 * (1 - f) * min(1, f * 6)));
      }
    }
    if (!b.linked) {
      // A sign: this building has no road yet.
      final o = _at(b.x + b.size / 2, b.y + b.size / 2) + Offset(0, -4.6 - (s.calm ? 0 : .3 * sin(t * 3)));
      c.drawPath(Path()..addPolygon([o + const Offset(-.4, .9), o + const Offset(.4, .9), o + const Offset(0, 1.7)], true), Paint()..color = white);
      c.drawCircle(o, 1.15, Paint()..color = white);
      c.drawCircle(o, .95, Paint()..color = const Color(0xFFE4503F));
      c.drawRRect(rr(o.dx - .14, o.dy - .6, .28, .75, .14), Paint()..color = white);
      c.drawCircle(o + const Offset(0, .45), .17, Paint()..color = white);
    }
  }

  static const _coats = [Color(0xFFE4503F), Color(0xFF3F7FC1), Color(0xFFFFC23C), Color(0xFF8A5BB0), Color(0xFF2F9C8C), Color(0xFFF08FA8)];
  static const _skins = [Color(0xFFF2C6A0), Color(0xFFC98D62), Color(0xFF8A5A3C)];

  void _person(Canvas c, Iso i, double x, double y, int look, double step, double n, [double alpha = 1]) {
    final o = _at(x, y) - Offset(0, s.calm ? 0 : .05 * sin(step).abs());
    if (!_view.contains(o)) return;
    Color k(Color a) => (n > 0 ? Color.lerp(a, const Color(0xFF26365F), n * .55)! : a).withValues(alpha: alpha);
    c.drawOval(Rect.fromCenter(center: _at(x, y), width: .55, height: .28), Paint()..color = Color.fromRGBO(42, 27, 61, .25 * alpha));
    c.drawRRect(rr(o.dx - .17, o.dy - .78, .34, .74, .16), Paint()..color = k(_coats[look % 6]));
    c.drawCircle(o + const Offset(0, -.92), .19, Paint()..color = k(_skins[look % 3]));
    c.drawArc(Rect.fromCircle(center: o + const Offset(0, -.95), radius: .2), pi, pi, true, Paint()..color = k(const Color(0xFF4A3428)));
  }

  void _jack(Canvas c, Iso i, double x, double y, double t, double n) {
    _person(c, i, x, y, 0, 0, n);
    final o = _at(x, y) + const Offset(.1, -.5), swing = s.calm ? -.6 : -1.5 + 1.3 * pow(sin(t).abs(), 3);
    final u = Offset(cos(swing), sin(swing));
    c.drawLine(o, o + u * .85, Paint()..color = wood..strokeWidth = .1);
    c.drawLine(o + u * .85, o + u * .85 + Offset(-u.dy, u.dx) * .3, Paint()..color = const Color(0xFFDCE3EC)..strokeWidth = .24);
  }

  void _boat(Canvas c, double x, double y, int k, double n) {
    final o = _at(x, y) + Offset(0, s.calm ? 0 : .08 * sin(s.time * 2 + k));
    if (!_view.inflate(4).contains(o)) return;
    final u = Offset(kx, ky) * (k == 0 ? 1 : -1);
    final hull = Path()..addPolygon([o - u * 1.3 + const Offset(0, -.5), o + u * 1.7 + const Offset(0, -.6), o + u * 1.1 + const Offset(0, .25), o - u * 1.1 + const Offset(0, .25)], true);
    c.drawPath(hull, Paint()..color = k == 0 ? const Color(0xFFE4603F) : const Color(0xFF2B3A67));
    c.drawLine(o - u * 1.3 + const Offset(0, -.5), o + u * 1.7 + const Offset(0, -.6), Paint()..color = white..strokeWidth = .18);
    c.drawLine(o + const Offset(0, -.5), o + const Offset(0, -3.6), Paint()..color = wood..strokeWidth = .13);
    c.drawPath(Path()..addPolygon([o + const Offset(.05, -3.5), o + const Offset(.05, -.9), o + u * 1.4 + const Offset(0, -.9)], true), Paint()..color = white);
    c.drawPath(Path()..addPolygon([o + const Offset(-.05, -3.2), o + const Offset(-.05, -.9), o - u * 1.0 + const Offset(0, -.9)], true), Paint()..color = const Color(0xFFFFE2B8));
  }

  void _rails(Iso i, int x, int y, double n) {
    final t = s.town, k = Color.lerp(white, const Color(0xFF5C6A8C), n * .8)!;
    bool road(int a, int b) => inside(a, b) && t.roads.contains(cell(a, b));
    void rail(Offset a, Offset b) {
      for (final f in const [0.0, .5, 1.0]) {
        final o = Offset.lerp(a, b, f)!;
        i.rod(o, o - const Offset(0, .7), .16, k);
      }
      i.rod(a - const Offset(0, .7), b - const Offset(0, .7), .16, k);
    }
    if (!road(x, y - 1)) rail(_at(x, y + .04), _at(x + 1, y + .04));
    if (!road(x - 1, y) && x > 2) rail(_at(x + .04, y), _at(x + .04, y + 1));
    if (!road(x + 1, y)) rail(_at(x + .96, y), _at(x + .96, y + 1));
    if (!road(x, y + 1)) rail(_at(x, y + .96), _at(x + 1, y + .96));
  }

  @override
  bool shouldRepaint(CityPainter old) => old.s != s;
}
