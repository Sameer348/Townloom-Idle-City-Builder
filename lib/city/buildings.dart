import 'dart:math';
import 'package:flutter/painting.dart';
import '../game/kinds.dart';
import '../game/town.dart' show hash;
import 'iso.dart';

const tile = 4.0;
const cream = Color(0xFFFFF3DC), white = Color(0xFFFBFAF5), slate = Color(0xFF5A6B8C), glass = Color(0xFF8FD0E8), wood = Color(0xFFB07A4B), stone = Color(0xFFB9BCC6), steelGrey = Color(0xFF93A0B4);
const lit = Color(0xFFFFD67A);
const walls = [Color(0xFFFFE2B8), Color(0xFFFFC9B0), Color(0xFFCFE6F5), Color(0xFFF7EFD9), Color(0xFFD8EBC4), Color(0xFFF6CFD9)];
const roofs = [Color(0xFFE4603F), Color(0xFF3F7FC1), Color(0xFFD9883A), Color(0xFF8A5BB0), Color(0xFF2F9C8C), Color(0xFFC94A5E)];

extension Build on Iso {
  /// A grid of windows on the left face (y) and the right face (x) of a block.
  void windows(double x, double y, double z, double w, double d, double h, {double cw = .75, double fh = 1.35, Color k = glass, int seed = 0, double wide = .5, double tall = .62}) {
    final rows = max(1, (h / fh).floor());
    void side(double len, bool left, void Function(double, double, double, void Function(Canvas)) plane) {
      final cols = max(1, (len / cw).floor()), step = len / cols, up = h / rows;
      plane(left ? x : x + w, y + d, z + h, (c) {
        for (var r = 0; r < rows; r++) {
          for (var n = 0; n < cols; n++) {
            final on = night && hash(n + r * 9, seed, left ? 1 : 2) % 5 < 3;
            final box = rr(step * (n + .5) - step * wide / 2, up * (r + .5) - up * tall / 2, step * wide, up * tall, .06);
            c.drawRRect(box.inflate(.05), Paint()..color = tint(const Color(0xFFFFFFFF)).withValues(alpha: .7));
            c.drawRRect(box, Paint()..color = on ? lit : tint(left ? k : dark(k, .22)));
            if (!on) c.drawRect(Rect.fromLTWH(box.left, box.top, box.width, box.height * .4), Paint()..color = tint(light(k, .55)).withValues(alpha: .55));
          }
        }
      });
    }
    side(w, true, face);
    side(d, false, end);
  }

  /// A pitched roof whose ridge runs along x.
  void gable(double x, double y, double z, double w, double d, double h, Color k, {Color wall = cream, double over = .22}) {
    final m = y + d / 2, x1 = x + w;
    poly([p(x - over, y - over, z - .1), p(x1 + over, y - over, z - .1), p(x1 + over, m, z + h), p(x - over, m, z + h)], dark(k, .25));
    poly([p(x1, y, z), p(x1, y + d, z), p(x1, m, z + h - .12)], dark(wall, .2));
    poly([p(x - over, y + d + over, z - .1), p(x1 + over, y + d + over, z - .1), p(x1 + over, m, z + h), p(x - over, m, z + h)], k, r: .05, fade: .12);
    for (var n = 1; n < 4; n++) {
      final f = n / 4;
      c.drawLine(Offset.lerp(p(x - over, m, z + h), p(x - over, y + d + over, z - .1), f)!, Offset.lerp(p(x1 + over, m, z + h), p(x1 + over, y + d + over, z - .1), f)!, line(dark(k, .14), .06));
    }
    rod(p(x1 + over, m, z + h), p(x1 + over, y + d + over, z - .1), .13, light(k, .35));
    rod(p(x1 + over, m, z + h), p(x1 + over, y - over, z - .1), .13, light(k, .15));
  }

  void hip(double x, double y, double z, double w, double d, double h, Color k, {double over = .2}) {
    final a = p(x + w / 2, y + d / 2, z + h), x0 = x - over, y0 = y - over, x1 = x + w + over, y1 = y + d + over;
    poly([p(x0, y0, z), p(x1, y0, z), p(x1, y1, z), p(x0, y1, z)], dark(k, .3));
    poly([p(x0, y0, z), p(x1, y0, z), a], dark(k, .2));
    poly([p(x0, y0, z), p(x0, y1, z), a], dark(k, .1));
    poly([p(x1, y0, z), p(x1, y1, z), a], dark(k, .24), r: .04);
    poly([p(x0, y1, z), p(x1, y1, z), a], k, r: .04, fade: .1);
    rod(a, p(x1, y1, z), .09, light(k, .35));
  }

  void door(double x, double y, double z, Color k, {double w = .7, double h = 1.15}) => face(x, y, z + h, (c) {
    c.drawRRect(rr(-.08, -.08, w + .16, h + .08, .08), fill(white));
    c.drawRRect(rr(0, 0, w, h, .06), fill(k));
    c.drawCircle(Offset(w * .8, h * .55), .06, fill(lit));
  });

  void awning(double x, double y, double z, double w, Color k, {double out = .75}) {
    final n = max(3, (w / .5).round());
    for (var i = 0; i < n; i++) {
      final a = x + w * i / n, b = x + w * (i + 1) / n, s = i.isEven ? k : white;
      poly([p(a, y, z), p(b, y, z), p(b, y + out, z - .45), p(a, y + out, z - .45)], s);
      poly([p(a, y + out, z - .45), p(b, y + out, z - .45), p(b, y + out, z - .68), p(a, y + out, z - .68)], dark(s, .12));
    }
  }

  void bush(double x, double y, double z, double r, [Color k = const Color(0xFF5DB04F)]) => ball(x, y, z + r * .8, r, k);

  void tree(double x, double y, double z, double s, int v) {
    shade(x, y, .75 * s, .2);
    cyl(x, y, z, .16 * s, 1.1 * s, .12 * s, const Color(0xFF8A5A3A));
    if (v.isEven) {
      final g = const [Color(0xFF3E9B57), Color(0xFF2F8A5B)][v ~/ 2 % 2];
      for (var n = 0; n < 3; n++) {
        cyl(x, y, z + (.8 + n * .95) * s, (1.05 - n * .24) * s, 1.45 * s, .05, light(g, n * .07), top: g);
      }
    } else {
      final g = const [Color(0xFF63B34C), Color(0xFF86BF45)][v ~/ 2 % 2];
      ball(x - .35 * s, y + .3 * s, z + 1.7 * s, .8 * s, dark(g, .1));
      ball(x + .35 * s, y - .2 * s, z + 1.9 * s, .8 * s, dark(g, .05));
      ball(x, y, z + 2.45 * s, .92 * s, light(g, .06));
    }
  }

  void chimney(double x, double y, double z, double h, {double r = .42, Color k = const Color(0xFFD9D3CB)}) {
    cyl(x, y, z, r * 1.15, h, r * .8, k, open: true);
    cyl(x, y, z + h * .78, r * .9, h * .1, r * .86, const Color(0xFFE0533D), top: const Color(0xFFE0533D));
  }

  void bench(double x, double y, double z) {
    box(x, y, z + .3, 1.0, .35, .1, wood, r: .02);
    box(x, y - .1, z + .4, 1.0, .1, .38, wood, r: .02);
  }

  void lampPost(double x, double y, double z) {
    rod(p(x, y, z), p(x, y, z + 2.3), .11, const Color(0xFF4C5670));
    if (night) glow(p(x, y, z + 2.3), 1.7, lit, 1);
    c.drawCircle(p(x, y, z + 2.35), .24, Paint()..color = night ? lit : light(lit, .4));
  }

  void flag(double x, double y, double z, double h, Color k) {
    rod(p(x, y, z), p(x, y, z + h), .1, white);
    poly([p(x, y, z + h), p(x + 1.1, y, z + h - .3), p(x, y, z + h - .75)], k);
  }

  void sign(double x, double y, double z, double w, double h, Color k, void Function(Canvas) art) => face(x, y, z, (c) {
    c.drawRRect(rr(-.07, -.07, w + .14, h + .14, .14), fill(white));
    c.drawRRect(rr(0, 0, w, h, .1), Paint()..color = night ? k : tint(k));
    c.translate(w / 2, h / 2);
    art(c);
  });
}

Paint _w([Color k = white]) => Paint()..color = k;

/// Where smoke leaves a building, in units from its corner.
Offset3? smokeOf(Kind k, int lv) => switch (k) {
  Kind.gas => (1.0, 1.0, 7.4), Kind.foundry => (.9, .95, 7.0), Kind.refinery => (2.95, .8, 6.6), Kind.sawmill => (.7, .8, 3.9), Kind.factory => (.8, .8, 5.2),
  Kind.home when lv <= 2 => (2.9, 1.3, 4.0 + (lv - 1) * 1.3), Kind.nuclear => (2.2, 2.2, 7.6), _ => null };
typedef Offset3 = (double, double, double);

/// The hub of the wind turbine.
const hub = 9.6;

/// The part that moves: turbine blades or the beam of the oil pump. [turn] is in radians.
void drawMoving(Canvas c, Kind k, double turn, double night) {
  Color t(Color a) => Color.lerp(a, const Color(0xFF3F4C75), night * .8)!;
  if (k == Kind.wind) {
    final o = Iso.at(2, 2.6, hub), q = Paint()..color = t(white);
    for (var n = 0; n < 3; n++) {
      final r = turn + n * 2 * pi / 3, u = Offset(cos(r) * .9, sin(r)), v = Offset(-u.dy, u.dx);
      c.drawPath(Path()..addPolygon([o - v * .1, o + u * .8 + v * .26, o + u * 3.5 + v * .03, o + u * 3.5 - v * .05], true), q);
    }
    c.drawCircle(o, .26, q);
  } else if (k == Kind.rig) {
    final dip = sin(turn) * .45, a = Iso.at(.7, 2, 3.0 + dip), b = Iso.at(3.3, 2, 3.0 - dip);
    Paint l(Color k, double w) => Paint()..color = t(k)..strokeWidth = w..strokeCap = StrokeCap.round;
    c.drawLine(b, Iso.at(3.3, 2.6, 1.2), l(slate, .12));
    c.drawLine(a, Iso.at(.7, 2, .2), l(slate, .1));
    c.drawLine(a, b, l(const Color(0xFFFFC23C), .36));
    c.drawLine(a + const Offset(-.12, -.35), a + const Offset(-.12, .5), l(const Color(0xFFE4603F), .42));
  }
}

/// Draws a building standing on the tile whose far corner is (0, 0).
void drawBuilding(Iso i, Kind k, int lv, int v) {
  final z = k.size * tile, wall = walls[v % 6], roof = roofs[(v * 5 + v ~/ 6) % 6];
  void plot(Color a, [Color? rim]) => i.box(.12, .12, 0, z - .24, z - .24, .16, a, r: .07, top: a);
  const lawn = Color(0xFF9AD673), pave = Color(0xFFE7DFD0);
  const g = .16;
  switch (k) {
    case Kind.home:
      plot(lv < 4 ? lawn : pave);
      if (lv <= 3) {
        final w = const [2.3, 2.6, 2.9][lv - 1], h = const [1.7, 2.9, 4.2][lv - 1];
        i.bush(.55, 3.3, g, .3);
        i.shadow(.7, .6, w, 2.2);
        i.box(.7, .6, g, w, 2.2, h, wall);
        i.windows(.95, .6, g + (lv == 1 ? .3 : .25), w - .5, 2.2, h - .4, cw: .95, seed: v);
        i.poly([i.p(1.35, 2.8, g), i.p(2.15, 2.8, g), i.p(2.15, 4.2, g), i.p(1.35, 4.2, g)], pave);
        i.box(1.3, 2.8, g, .9, .12, 1.35, wall, r: .01);
        i.door(1.4, 2.92, g, roof);
        i.gable(.7, .6, g + h, w, 2.2, 1.35, roof, wall: wall);
        if (lv < 3) i.box(2.7, 1.1, g + h + .35, .42, .42, 1.25, const Color(0xFFC77B5E), r: .03);
        i.bush(2.9, 3.4, g, .36);
        i.bush(3.45, 3.2, g, .28, const Color(0xFFF08FA8));
        if (lv == 3) {
          for (var n = 0; n < 2; n++) {
            i.box(2.3, 2.8, g + 1.6 + n * 1.35, 1.1, .45, .12, white, r: .02);
          }
        }
      } else {
        final h = const [6.0, 8.6, 11.6][lv - 4], w = const [2.9, 2.9, 2.7][lv - 4], o = (4 - w) / 2;
        i.shadow(o, o, w, w);
        i.box(o - .15, o - .15, g, w + .3, w + .3, 1.3, dark(wall, .22));
        i.box(o, o, g + 1.3, w, w, h - 1.3, wall);
        i.windows(o, o, g + 1.5, w, w, h - 1.7, cw: .72, fh: 1.2, seed: v);
        i.door(o + .5, o + w + .15, g, roof, w: .8);
        i.awning(o + .25, o + w + .15, g + 1.62, 1.3, roof, out: .5);
        for (var f = 0; f < h - 3; f += 2) {
          i.box(o + w - 1.15, o + w, g + 2.45 + f, 1.0, .4, .13, white, r: .02);
          i.face(o + w - 1.15, o + w + .4, g + 2.95 + f, (c) => c.drawRect(const Rect.fromLTWH(0, 0, 1, .4), i.fill(glass.withValues(alpha: .6))));
        }
        if (lv == 6) {
          i.box(o + .35, o + .35, g + h, w - .7, w - .7, 1.3, light(wall, .2));
          i.windows(o + .35, o + .35, g + h + .15, w - .7, w - .7, 1.0, cw: .6, seed: v + 3);
          i.hip(o + .35, o + .35, g + h + 1.3, w - .7, w - .7, 1.3, roof);
        } else if (lv == 5) {
          i.box(o + .1, o + .1, g + h, w - .2, w - .2, .22, roof);
          i.bush(o + .7, o + 2.2, g + h + .2, .35);
          i.bush(o + 2.2, o + 2.3, g + h + .2, .3);
          i.box(o + .4, o + .4, g + h + .22, 1.1, 1.1, .8, white);
        } else {
          i.hip(o, o, g + h, w, w, 1.4, roof);
        }
        i.bush(.45, 3.55, g, .3);
        i.bush(3.55, 3.6, g, .32);
      }
    case Kind.shop:
      plot(pave);
      final h = const [1.9, 2.0, 3.3, 4.6, 6.2][lv - 1], w = lv == 1 ? 2.7 : 3.2, d = lv == 1 ? 2.1 : 2.6;
      i.shadow(.4, .4, w, d);
      i.box(.4, .4, g, w, d, h, wall);
      if (lv > 2) i.windows(.4, .4, g + 1.9, w, d, h - 2.0, cw: .8, fh: 1.3, seed: v);
      i.face(.6, .4 + d, g + 1.35, (c) {
        c.drawRRect(rr(0, 0, w - 1.2, 1.1, .08), i.fill(white));
        c.drawRRect(rr(.08, .08, w - 1.36, .9, .06), Paint()..color = i.night ? lit : i.tint(glass));
        for (var n = 0; n < 3; n++) {
          c.drawCircle(Offset(.35 + n * .45, .78), .16, i.fill(roofs[(v + n) % 6]));
        }
      });
      i.door(.4 + w - .52, .4 + d, g, roof, w: .45);
      i.end(.4 + w, .4 + d - .3, g + 1.45, (c) => c.drawRRect(rr(0, 0, d - .6, .95, .06), Paint()..color = i.night ? lit : i.tint(dark(glass, .2))));
      i.awning(.45, .4 + d, g + 1.85, w - .1, roof);
      i.box(.3, .3, g + h, w + .2, d + .2, .3, roof);
      if (lv > 1) {
        i.sign(.9, .4 + d + .1, g + h + .98, 1.9, .72, const Color(0xFF2B3A67), (c) {
          // A cup, a loaf or a fish.
          final q = v % 3;
          if (q == 0) {
            c.drawRRect(rr(-.28, -.2, .46, .42, .12), _w());
            c.drawCircle(const Offset(.24, 0), .12, Paint()..color = white..style = PaintingStyle.stroke..strokeWidth = .07);
          } else if (q == 1) {
            c.drawRRect(rr(-.5, -.16, 1, .36, .18), _w(const Color(0xFFF2B45E)));
          } else {
            c.drawOval(const Rect.fromLTWH(-.4, -.18, .65, .36), _w(const Color(0xFFFF9E7A)));
            c.drawPath(Path()..addPolygon(const [Offset(.18, 0), Offset(.48, -.2), Offset(.48, .2)], true), _w(const Color(0xFFFF9E7A)));
          }
        });
      }
      if (lv > 3) i.box(.8, .7, g + h + .3, 1, .9, .7, stone);
      i.box(3.0, 3.3, g, .5, .5, .4, wood, r: .03);
      i.bush(3.25, 3.55, g + .35, .28);
      i.cyl(1.0, 3.6, g, .08, .5, .08, slate);
      i.cyl(1.0, 3.6, g + .5, .36, .08, .36, roof);
    case Kind.office:
      plot(const Color(0xFFD5DCE6));
      final h = const [5.4, 8.2, 11.0, 14.0][lv - 1], c1 = const [Color(0xFF6FB7E0), Color(0xFF58A6C9), Color(0xFF7C8FE0), Color(0xFF49B3B0)][v % 4], o = lv > 2 ? .55 : .65, w = 4 - o * 2;
      i.shadow(o, o, w, w);
      i.box(o - .2, o - .2, g, w + .4, w + .4, .5, white);
      void block(double q, double z0, double bh) {
        i.box(q, q, z0, 4 - q * 2, 4 - q * 2, bh, c1);
        i.windows(q, q, z0 + .1, 4 - q * 2, 4 - q * 2, bh - .2, cw: .58, fh: .95, k: light(c1, .35), seed: v, wide: .78, tall: .7);
      }
      if (lv < 3) {
        block(o, g + .5, h);
      } else {
        block(o, g + .5, h * .6);
        block(o + .45, g + .5 + h * .6, h * .4);
      }
      final top = g + .5 + h, q = lv > 2 ? o + .45 : o;
      i.box(q - .08, q - .08, top, 4 - q * 2 + .16, 4 - q * 2 + .16, .25, white);
      if (lv.isEven) {
        i.rod(i.p(2, 2, top + .2), i.p(2, 2, top + 2.4), .14, slate);
        i.c.drawCircle(i.p(2, 2, top + 2.4), .17, _w(const Color(0xFFFF5A4D)));
      } else {
        i.box(1.3, 1.3, top + .25, 1.1, 1.0, .6, stone);
      }
      i.door(1.5, 4 - o + .2, g, const Color(0xFF2B3A67), w: .9, h: 1.25);
      i.bush(.45, 3.5, g, .28);
      i.bush(3.5, 3.55, g, .28);
    case Kind.wind:
      plot(lawn);
      i.shade(2, 2, .6);
      final m = 1 + (lv - 1) * .04;
      i.cyl(2, 2, g, .62, .3, .5, stone);
      i.cyl(2, 2, g + .3, .34 * m, hub - .6, .17 * m, white);
      if (lv > 1) i.cyl(2, 2, 5.0, .3, .35, .29, const Color(0xFFE4603F), top: const Color(0xFFE4603F));
      if (lv > 2) i.cyl(2, 2, 6.2, .27, .35, .26, const Color(0xFFE4603F), top: const Color(0xFFE4603F));
      i.box(1.75, 1.6, hub - .25, .5, .85, .5, white, r: .15);
      i.box(2.9, 2.9, g, .6, .6, .8, steelGrey);
      i.bush(.8, 3.2, g, .3);
    case Kind.tower:
      plot(lawn);
      i.shade(2, 2, 1.3);
      final r = 1.05 + lv * .15, h = 3.2 + lv * .5, k1 = const [Color(0xFF4FA6DB), Color(0xFF3F8FCF), Color(0xFF3578B5)][lv - 1];
      for (final (a, b) in const [(.95, .95), (3.05, .95), (.95, 3.05), (3.05, 3.05)]) {
        i.rod(i.p(a, b, g), i.p(2 + (a - 2) * .62, 2 + (b - 2) * .62, h), .2, steelGrey);
      }
      i.rod(i.p(1.1, 2.9, h * .3), i.p(2.7, 2.7, h * .75), .08, steelGrey);
      i.rod(i.p(2.9, 2.9, h * .3), i.p(1.4, 2.6, h * .75), .08, steelGrey);
      i.cyl(2, 2, g, .16, h, .16, slate);
      i.cyl(2, 2, h, r * .75, .5, r, dark(k1, .15));
      i.cyl(2, 2, h + .5, r, 1.7, r, k1);
      i.cyl(2, 2, h + 1.1, r + .02, .35, r + .02, white, top: white);
      i.cyl(2, 2, h + 1.45, r, .75, r, k1);
      i.cyl(2, 2, h + 2.2, r + .12, .9, .08, light(k1, .3));
    case Kind.gas:
      plot(const Color(0xFFCFCBC4));
      i.chimney(1.0, 1.0, g, 7.2, r: .55);
      if (lv > 1) i.chimney(2.4, .85, g, 6.4, r: .48);
      i.shadow(.5, 1.7, 3, 1.8);
      i.box(.5, 1.6, g, 3, 1.8, 2.1, const Color(0xFFD98B5F));
      i.windows(.5, 1.6, g + .5, 3, 1.8, 1.4, cw: 1, seed: v);
      i.box(.4, 1.5, g + 2.1, 3.2, 2, .25, slate);
      if (lv > 2) i.cyl(2.7, 2.4, g + 2.35, .6, 1.0, .6, steelGrey);
      i.sign(.8, 3.42, g + 1.9, .7, .8, const Color(0xFFFFC23C), (c) => c.drawPath(Path()..addPolygon(const [Offset(.1, -.32), Offset(-.2, .06), Offset(0, .06), Offset(-.08, .32), Offset(.2, -.06), Offset(0, -.06)], true), _w(const Color(0xFF2B3A67))));
    case Kind.pump:
      plot(pave);
      i.shadow(.5, .5, 1.9, 2);
      i.box(.5, .5, g, 1.9, 2, 1.8, const Color(0xFF7CC4DE));
      i.windows(.5, .5, g + .4, 1.9, 2, 1.2, cw: .9, k: white, seed: v);
      i.gable(.5, .5, g + 1.8, 1.9, 2, .9, const Color(0xFF2F6FA8), wall: const Color(0xFF7CC4DE));
      for (var n = 0; n < lv; n++) {
        i.cyl(3.2, .8 + n * 1.05, g, .42, 1.5, .42, const Color(0xFF3F8FCF));
        i.cyl(3.2, .8 + n * 1.05, g + 1.5, .5, .2, .5, white);
      }
      i.rod(i.p(.6, 3.4, g + .3), i.p(3.5, 3.4, g + .3), .42, const Color(0xFF3F8FCF));
      i.rod(i.p(.6, 3.4, g + .42), i.p(3.5, 3.4, g + .42), .1, light(const Color(0xFF3F8FCF), .5));
    case Kind.solar:
      plot(lawn);
      for (var a = 0; a < 2; a++) {
        for (var b = 0; b < 2; b++) {
          final x = .4 + b * 1.7, y = .5 + a * 1.75;
          i.rod(i.p(x + .75, y + .5, g), i.p(x + .75, y + .5, g + .8), .14, steelGrey);
          i.poly([i.p(x, y, g + 1.25), i.p(x + 1.5, y, g + 1.25), i.p(x + 1.5, y + 1.25, g + .5), i.p(x, y + 1.25, g + .5)], white, r: .06);
          final o = i.p(x, y, g + 1.25), u = i.p(x + 1.5, y, g + 1.25) - o, w = i.p(x, y + 1.25, g + .5) - o;
          for (var n = 0; n < 6; n++) {
            final c = o + u * (n % 3 / 3) + w * (n ~/ 3 / 2);
            i.poly([c + u * .02 + w * .03, c + u * .31 + w * .03, c + u * .31 + w * .47, c + u * .02 + w * .47], Color.lerp(const Color(0xFF274B8F), const Color(0xFF5C8FE0), n / 8 + lv * .1)!);
          }
        }
      }
    case Kind.nuclear:
      plot(const Color(0xFFD5DCE6));
      i.shade(2.3, 2.3, 2);
      void cooling(double x, double y, double s) {
        i.cyl(x, y, g, 1.75 * s, 4.2 * s, 1.1 * s, white);
        i.cyl(x, y, g + 4.2 * s, 1.1 * s, 3.0 * s, 1.35 * s, white, open: true);
        i.cyl(x, y, g + 5.9 * s, 1.25 * s, .5 * s, 1.29 * s, const Color(0xFFE4603F), open: true);
        i.cyl(x, y, g + 6.4 * s, 1.29 * s, .8 * s, 1.35 * s, white, open: true);
      }
      cooling(2.2, 2.2, 1);
      if (lv > 1) cooling(5.9, 1.9, .85);
      i.box(3.8, 4.0, g, 3.4, 3.0, 2.0, const Color(0xFFBFD3E6));
      i.windows(3.8, 4.0, g + .4, 3.4, 3.0, 1.4, cw: .9, seed: v);
      i.cyl(5.4, 5.4, g + 2, 1.2, .8, 1.2, const Color(0xFF6FB7E0));
      i.ball(5.4, 5.4, g + 2.8, 1.18, const Color(0xFF6FB7E0));
      i.box(.7, 5.2, g, 2.4, 1.9, 1.3, const Color(0xFFFFD36B));
      i.windows(.7, 5.2, g + .3, 2.4, 1.9, .9, seed: v + 1);
      if (lv > 2) i.chimney(3.3, 6.4, g, 4.4, r: .25);
    case Kind.park:
      plot(const Color(0xFF86CF62));
      i.flat(0, 0, g + .02, (c) {
        c.drawPath(Path()..moveTo(0, 2.6)..quadraticBezierTo(2.4, 2.6, 2.6, 4), i.line(pave, .55)..strokeCap = StrokeCap.butt);
        c.drawOval(const Rect.fromLTWH(1.7, .6, 1.9, 1.5), i.fill(white));
        c.drawOval(const Rect.fromLTWH(1.83, .73, 1.64, 1.24), i.fill(const Color(0xFF62B8E0)));
        c.drawOval(const Rect.fromLTWH(2.1, .9, .7, .4), i.fill(const Color(0xFFA8E0F2)));
      });
      i.tree(.9, .9, g, .95, 1);
      if (lv > 1) {
        i.cyl(2.65, 1.35, g, .3, .6, .16, stone);
        i.cyl(2.65, 1.35, g + .6, .5, .16, .55, stone);
      }
      i.bench(.7, 3.2, g);
      if (lv > 2) {
        i.cyl(3.1, 3.0, g, .7, .2, .7, white);
        for (final a in const [.6, 2.2, 3.8, 5.4]) {
          i.rod(i.p(3.1 + cos(a) * .6, 3.0 + sin(a) * .6, g + .2), i.p(3.1 + cos(a) * .6, 3.0 + sin(a) * .6, g + 1.5), .1, white);
        }
        i.cyl(3.1, 3.0, g + 1.5, .85, .7, .05, const Color(0xFFE4603F));
      } else {
        i.tree(3.3, 3.2, g, .75, 3);
      }
      for (var n = 0; n < 7; n++) {
        i.ball(.5 + hash(n, 3) % 9 * .16, 2.0 + n % 2 * .25, g + .12, .1, const [Color(0xFFFF7E9D), Color(0xFFFFD257), Color(0xFFFFFFFF)][n % 3]);
      }
    case Kind.school:
      plot(lawn);
      i.shadow(.4, .5, 3.2, 1.9);
      i.box(.4, .5, g, 3.2, 1.9, 2.0 + (lv - 1) * 1.3, const Color(0xFFF2A65A));
      final h = g + 2.0 + (lv - 1) * 1.3;
      i.windows(.4, .5, g + .35, 3.2, 1.9, h - .7, cw: .8, seed: v);
      i.gable(.4, .5, h, 3.2, 1.9, 1.0, const Color(0xFFB8453A), wall: const Color(0xFFF2A65A));
      i.box(1.5, 1.1, h + .5, .9, .9, 1.4, white);
      i.sign(1.62, 2.02, h + 1.75, .66, .62, const Color(0xFFFFFFFF), (c) {
        c.drawLine(Offset.zero, const Offset(0, -.22), i.line(const Color(0xFF2B3A67), .07));
        c.drawLine(Offset.zero, const Offset(.16, .08), i.line(const Color(0xFF2B3A67), .07));
      });
      i.hip(1.5, 1.1, h + 1.9, .9, .9, .9, const Color(0xFFB8453A), over: .12);
      i.box(1.35, 2.4, g, 1.1, .14, 1.45, white, r: .01);
      i.door(1.5, 2.54, g, const Color(0xFF3F7FC1), w: .8);
      i.flag(3.3, 3.2, g, 3.2, const Color(0xFF3F7FC1));
      i.bush(.6, 3.3, g, .3);
    case Kind.fire:
      plot(pave);
      final h = 2.4 + (lv - 1) * 1.1;
      i.shadow(.4, .5, 3.2, 2.3);
      i.box(.4, .5, g, 3.2, 2.3, h, const Color(0xFFE2503F));
      if (lv > 1) i.windows(.4, .5, g + 2.1, 3.2, 2.3, h - 2.2, seed: v);
      for (final x in const [.65, 2.05]) {
        i.face(x, 2.8, g + 1.75, (c) {
          c.drawRRect(rr(-.07, -.07, 1.34, 1.82, .08), i.fill(white));
          c.drawRect(const Rect.fromLTWH(0, 0, 1.2, 1.75), i.fill(const Color(0xFFD9DEE6)));
          for (var n = 1; n < 4; n++) {
            c.drawLine(Offset(0, n * .42), Offset(1.2, n * .42), i.line(const Color(0xFFA9B2C2), .06));
          }
        });
      }
      i.box(.3, .4, g + h, 3.4, 2.5, .28, white);
      i.box(.6, .7, g + h, 1.1, 1.1, 2.3, const Color(0xFFE2503F));
      i.windows(.6, .7, g + h + 1.0, 1.1, 1.1, 1.1, cw: .9, seed: v);
      i.hip(.6, .7, g + h + 2.3, 1.1, 1.1, .8, slate);
      i.box(2.1, 3.0, g + .15, 1.5, .7, .75, const Color(0xFFE2503F));
      i.box(3.1, 3.02, g + .5, .45, .66, .5, glass, r: .03);
      i.rod(i.p(2.15, 3.35, g + 1.05), i.p(3.2, 3.35, g + 1.05), .16, white);
    case Kind.police:
      plot(pave);
      final h = 2.6 + (lv - 1) * 1.3;
      i.shadow(.5, .5, 3, 2.4);
      i.box(.5, .5, g, 3, 2.4, h, const Color(0xFF6C8FD6));
      i.windows(.5, .5, g + .4, 3, 2.4, h - .6, cw: .8, seed: v);
      i.box(.4, .4, g + h, 3.2, 2.6, .3, const Color(0xFF2B3A67));
      i.box(1.4, 2.9, g, 1.2, .25, 1.6, white, r: .02);
      i.door(1.6, 3.15, g, const Color(0xFF2B3A67), w: .8);
      i.sign(1.55, 3.0, g + h + .95, .95, .85, const Color(0xFF2B3A67), (c) => c.drawPath(star(.33), _w(const Color(0xFFFFD257))));
      i.ball(1.0, 1.2, g + h + .5, .28, const Color(0xFF3E7BFF));
      if (lv > 1) i.rod(i.p(3, 1, g + h), i.p(3, 1, g + h + 2), .1, steelGrey);
    case Kind.clinic:
      plot(pave);
      final h = 3.2 + (lv - 1) * 1.4;
      i.shadow(.5, .5, 3, 2.5);
      i.box(.5, .5, g, 3, 2.5, h, white);
      i.windows(.5, .5, g + .5, 3, 2.5, h - .8, cw: .75, seed: v);
      i.box(.4, .4, g + h, 3.2, 2.7, .28, const Color(0xFF5CC4AE));
      i.box(1.3, 3.0, g + 1.45, 1.4, .7, .2, const Color(0xFF5CC4AE));
      i.door(1.55, 3.0, g, glass, w: .9);
      i.sign(1.4, 3.1, g + h + 1.35, 1.15, 1.15, const Color(0xFFFFFFFF), (c) {
        c.drawRRect(rr(-.13, -.4, .26, .8, .05), _w(const Color(0xFF2FA58C)));
        c.drawRRect(rr(-.4, -.13, .8, .26, .05), _w(const Color(0xFF2FA58C)));
      });
      i.bush(3.5, 3.5, g, .28);
    case Kind.hall:
      plot(pave);
      i.shadow(1, 1.2, 6, 4);
      i.box(.7, .9, g, 6.6, 4.6, .5, stone);
      i.box(1, 1.2, g + .5, 6, 4, 3.2 + (lv - 1) * .6, cream);
      final h = g + 3.7 + (lv - 1) * .6;
      i.windows(1, 1.2, g + 1, 6, 4, h - 1.4, cw: .95, fh: 1.6, seed: v);
      i.box(.85, 1.05, h, 6.3, 4.3, .35, white);
      i.hip(1.1, 1.3, h + .35, 5.8, 3.8, 1.3, const Color(0xFF2F9C8C));
      // The clock tower.
      i.box(3.1, 2.4, h + .6, 1.8, 1.8, 3.0, cream);
      for (final f in [i.face, i.end]) {
        f(f == i.face ? 3.1 : 4.9, 4.2, h + 3.4, (c) {
          c.drawCircle(const Offset(.9, .75), .62, i.fill(const Color(0xFF2B3A67)));
          c.drawCircle(const Offset(.9, .75), .5, Paint()..color = i.night ? lit : white);
          c.drawLine(const Offset(.9, .75), const Offset(.9, .4), i.line(const Color(0xFF2B3A67), .08));
          c.drawLine(const Offset(.9, .75), const Offset(1.15, .85), i.line(const Color(0xFF2B3A67), .08));
        });
      }
      i.box(2.95, 2.25, h + 3.6, 2.1, 2.1, .25, white);
      i.hip(3.1, 2.4, h + 3.85, 1.8, 1.8, 2.0, const Color(0xFF2F9C8C));
      i.flag(4, 3.3, h + 5.7, 1.5, const Color(0xFFE4603F));
      // Steps and columns.
      for (var n = 0; n < 3; n++) {
        i.box(2.6, 5.2, g, 2.8, 1.25 - n * .3, .2 + n * .18, white, r: .02);
      }
      for (var n = 0; n < 4; n++) {
        i.cyl(2.85 + n * .78, 5.5, g + .55, .17, 2.2, .15, white);
      }
      i.gable(2.5, 5.1, g + 2.75, 3, .7, .8, const Color(0xFF2F9C8C), over: .1);
      i.tree(1.1, 6.9, g, .7, 1);
      i.tree(6.8, 6.9, g, .7, 1);
      if (lv > 1) i.lampPost(2.2, 7.2, g);
      if (lv > 2) i.lampPost(5.8, 7.2, g);
    case Kind.camp:
      plot(const Color(0xFFCDB07E));
      i.shadow(.5, .5, 2.2, 1.9);
      i.box(.5, .5, g, 2.2, 1.9, 1.4 + lv * .25, const Color(0xFFA9713F));
      final h = g + 1.4 + lv * .25;
      for (var n = 1; n < 5; n++) {
        i.rod(i.p(.5, 2.42, g + n * .32), i.p(2.7, 2.42, g + n * .32), .05, const Color(0xFF7D4F2A));
      }
      i.box(1.0, 2.4, g, .9, .05, 1.2, const Color(0xFF7D4F2A), r: .01);
      i.door(1.1, 2.46, g, const Color(0xFF3E7C4F), h: 1.05);
      i.gable(.5, .5, h, 2.2, 1.9, 1.2, const Color(0xFF3E7C4F), wall: const Color(0xFFA9713F));
      _logs(i, 2.95, .7, g, 3 + lv);
      i.cyl(1.2, 3.35, g, .36, .5, .34, const Color(0xFF9A6A42), top: const Color(0xFFE8C48E));
      i.rod(i.p(1.2, 3.35, g + .5), i.p(1.75, 3.35, g + 1.15), .1, wood);
      i.box(1.05, 3.28, g + .5, .35, .12, .3, steelGrey, r: .02);
    case Kind.sawmill:
      plot(const Color(0xFFD8BE8E));
      i.cyl(.7, .8, g, .22, 3.6, .2, steelGrey, open: true);
      i.shadow(.4, 1, 3.1, 1.6);
      i.box(.4, 1, g, 3.1, 1.6, 1.8 + lv * .3, const Color(0xFFC98B52));
      final h = g + 1.8 + lv * .3;
      i.windows(.4, 1, g + .8, 1.5, 1.6, 1, cw: .75, seed: v);
      i.face(2.05, 2.6, g + 1.6, (c) => c.drawRect(const Rect.fromLTWH(0, 0, 1.2, 1.6), i.fill(const Color(0xFF5B3B22))));
      i.gable(.4, 1, h, 3.1, 1.6, 1.0, const Color(0xFFE09F3E), wall: const Color(0xFFC98B52));
      i.face(2.2, 2.75, g + 1.25, (c) {
        c.drawCircle(const Offset(.5, .5), .46, i.fill(const Color(0xFFDCE3EC)));
        c.drawCircle(const Offset(.5, .5), .14, i.fill(slate));
      });
      for (var n = 0; n < 2 + lv; n++) {
        i.box(.5, 3.0, g + n * .2, 1.6, .7, .17, light(const Color(0xFFE8C48E), n % 2 * .3), r: .02);
      }
      _logs(i, 2.6, 3.1, g, 3);
    case Kind.depot:
      plot(const Color(0xFFCFCBC4));
      final h = 1.9 + (lv - 1) * .7;
      i.shadow(.4, .4, 3.2, 2.4);
      i.box(.4, .4, g, 3.2, 2.4, h, const Color(0xFFE9C46A));
      i.gable(.4, .4, g + h, 3.2, 2.4, .8, const Color(0xFF4E7CA8), wall: const Color(0xFFE9C46A));
      for (final x in const [.7, 2.1]) {
        i.face(x, 2.8, g + 1.45, (c) {
          c.drawRect(const Rect.fromLTWH(0, 0, 1.15, 1.45), i.fill(const Color(0xFF4E7CA8)));
          for (var n = 1; n < 5; n++) {
            c.drawLine(Offset(0, n * .29), Offset(1.15, n * .29), i.line(const Color(0xFF3C628A), .05));
          }
        });
      }
      i.box(.6, 3.1, g, .6, .6, .6, wood, r: .03);
      i.box(1.35, 3.15, g, .5, .5, .5, light(wood, .2), r: .03);
      if (lv > 1) i.box(.75, 3.2, g + .6, .5, .45, .45, light(wood, .12), r: .03);
      if (lv > 2) i.box(2.4, 3.1, g, 1.2, .65, .75, const Color(0xFFE4603F));
    case Kind.quarry:
      plot(const Color(0xFFC9BEAD));
      for (final (x, y, r) in const [(.9, .8, .8), (1.9, .6, .65), (.6, 1.8, .6)]) {
        i.ball(x, y, g + r * .55, r, stone);
      }
      i.box(2.0, 1.4, g, 1.6, 1.4, 1.7 + lv * .3, const Color(0xFFE8A33D));
      i.windows(2.0, 1.4, g + .7, 1.6, 1.4, 1, cw: .8, seed: v);
      i.box(1.9, 1.3, g + 1.7 + lv * .3, 1.8, 1.6, .2, slate);
      i.rod(i.p(.6, 3.3, g + .3), i.p(2.6, 2.3, g + 2.2), .4, slate);
      i.rod(i.p(.6, 3.3, g + .42), i.p(2.6, 2.3, g + 2.32), .16, stone);
      i.cyl(.75, 3.2, g, .7, .7, .1, const Color(0xFFD3D2CE));
      if (lv > 1) i.cyl(3.1, 3.35, g, .55, .6, .08, const Color(0xFFD3D2CE));
    case Kind.rig:
      plot(const Color(0xFFC9BEAD));
      i.shade(2, 2, 1.2);
      i.box(.7, 1.6, g, 2.6, .8, .25, slate);
      i.rod(i.p(1.6, 1.7, g + .2), i.p(2, 2, g + 2.7), .2, const Color(0xFFE4603F));
      i.rod(i.p(2.4, 1.7, g + .2), i.p(2, 2, g + 2.7), .2, const Color(0xFFE4603F));
      i.rod(i.p(1.6, 2.4, g + .2), i.p(2, 2, g + 2.7), .2, dark(const Color(0xFFE4603F), .2));
      i.box(2.9, 2.6, g, .8, .9, 1.0, steelGrey);
      for (var n = 0; n < lv; n++) {
        i.cyl(.7 + n * .85, 3.4, g, .36, .85, .36, const [Color(0xFF3F7FC1), Color(0xFF2F9C8C), Color(0xFFE09F3E)][n]);
      }
    case Kind.refinery:
      plot(const Color(0xFFCFCBC4));
      i.cyl(2.95, .8, g, .4, 6.3, .34, steelGrey, open: true);
      i.cyl(1.9, .8, g, .34, 4.8, .3, white, open: true);
      for (var n = 1; n < 4; n++) {
        i.cyl(2.95, .8, g + n * 1.4, .55, .12, .55, const Color(0xFFFFC23C));
      }
      i.cyl(1.05, 2.0, g, .85, 1.9, .85, white);
      i.cyl(1.05, 2.0, g + 1.9, .88, .35, .1, const Color(0xFF2F9C8C));
      i.cyl(2.9, 2.6, g, .8, 1.4 + lv * .3, .8, const Color(0xFFF2EDE2));
      i.cyl(2.9, 2.6, g + .6, .82, .25, .82, const Color(0xFFE4603F));
      i.cyl(2.9, 2.6, g + .85, .8, .55 + lv * .3, .8, const Color(0xFFF2EDE2));
      i.rod(i.p(1.0, 3.4, g + .5), i.p(3.6, 3.6, g + .5), .22, const Color(0xFFFFC23C));
      if (lv > 1) i.ball(1.2, 3.3, g + .55, .55, const Color(0xFF6FB7E0));
    case Kind.foundry:
      plot(const Color(0xFFBDB6AF));
      i.chimney(.9, .95, g, 6.8, r: .5, k: const Color(0xFFC77B5E));
      i.chimney(2.2, .8, g, 5.6, r: .42, k: const Color(0xFFC77B5E));
      i.shadow(.4, 1.5, 3.2, 1.9);
      i.box(.4, 1.5, g, 3.2, 1.9, 2.3 + lv * .3, const Color(0xFF7D88A3));
      final h = g + 2.3 + lv * .3;
      for (var n = 0; n < 3; n++) {
        final x = .4 + n * 1.07;
        i.poly([i.p(x, 1.5, h), i.p(x + 1.07, 1.5, h), i.p(x + 1.07, 3.4, h), i.p(x, 3.4, h)], slate);
        i.poly([i.p(x, 3.4, h), i.p(x + 1.07, 3.4, h), i.p(x, 3.4, h + .8)], const Color(0xFF6D7893));
        i.poly([i.p(x, 1.5, h + .8), i.p(x, 3.4, h + .8), i.p(x + 1.07, 3.4, h), i.p(x + 1.07, 1.5, h)], light(slate, .1));
      }
      i.face(.75, 3.4, g + 1.5, (c) {
        c.drawRRect(rr(0, 0, 1.3, 1.5, .3), i.fill(const Color(0xFF3A3F55)));
        c.drawRRect(rr(.15, .3, 1.0, 1.2, .25), _w(const Color(0xFFFF8A3C)));
        c.drawRRect(rr(.35, .7, .6, .8, .2), _w(const Color(0xFFFFD86B)));
      });
      if (i.night) i.glow(i.p(1.4, 3.6, g + .8), 1.8, const Color(0xFFFF8A3C), 1);
      i.windows(2.2, 1.5, g + 1.0, 1.4, 1.9, 1, cw: .65, seed: v);
    case Kind.factory:
      plot(pave);
      i.cyl(.8, .8, g, .3, 5.0, .26, const Color(0xFFC77B5E), open: true);
      i.shadow(.4, .9, 3.2, 2.1);
      i.box(.4, .9, g, 3.2, 2.1, 2.2 + lv * .4, const Color(0xFF8CC6A6));
      final h = g + 2.2 + lv * .4;
      i.windows(.4, .9, g + 1.3, 3.2, 2.1, h - g - 1.5, cw: .8, seed: v);
      i.box(.3, .8, h, 3.4, 2.3, .25, white);
      i.sign(1.2, 3.1, h + .95, 1.3, .9, const Color(0xFFE4603F), (c) {
        // A chair.
        final q = Paint()..color = white..style = PaintingStyle.stroke..strokeWidth = .1..strokeCap = StrokeCap.round;
        c.drawPath(Path()..moveTo(-.2, -.32)..lineTo(-.2, .32)..moveTo(-.2, .02)..lineTo(.2, .02)..lineTo(.2, .32), q);
      });
      i.door(.8, 3.0, g, const Color(0xFFE4603F), w: .8, h: 1.1);
      for (var n = 0; n < 2; n++) {
        i.box(2.3 + n * .75, 3.3, g, .5, .4, .3, wood, r: .02);
        i.box(2.3 + n * .75, 3.3, g + .3, .5, .08, .4, wood, r: .02);
      }
  }
}

void _logs(Iso i, double x, double y, double z, int n) {
  var left = n, row = 0;
  while (left > 0 && row < 3) {
    for (var c = 0; c < 3 - row && left > 0; c++, left--) {
      final a = i.p(x + c * .32 + row * .16, y, z + .18 + row * .28), b = i.p(x + c * .32 + row * .16, y + 1.2, z + .18 + row * .28);
      i.rod(a, b, .3, const Color(0xFF9A6A42));
      i.c.drawCircle(b, .15, i.fill(const Color(0xFFE8C48E)));
      i.c.drawCircle(b, .07, i.fill(const Color(0xFFC9995D)));
    }
    row++;
  }
}

Path star(double r) => Path()..addPolygon([for (var n = 0; n < 10; n++) Offset(sin(n * pi / 5), -cos(n * pi / 5)) * (n.isEven ? r : r * .45)], true);

/// One tile of scenery: trees, rocks or an oil seep.
void drawScenery(Iso i, int what, int v) {
  switch (what) {
    case 0:
      i.tree(1.1, 1.3, 0, 1.0 + v % 3 * .1, v % 4);
      i.tree(2.9, 2.0, 0, 1.15 + v % 2 * .1, (v + 2) % 4);
      i.tree(1.6, 3.2, 0, .95, (v + 1) % 4);
    case 1:
      i.shade(2, 2, 1.7, .2);
      for (final (x, y, r) in [(1.2, 1.2, 1.15), (2.7, 1.5, 1.35 - v % 3 * .15), (1.7, 2.8, .95), (3.2, 3.1, .6)]) {
        final s = r * .8, h = r * (1.7 + v % 2 * .4), k = v.isEven ? stone : const Color(0xFFA9AEBB);
        i.poly([i.p(x - s, y + s, 0), i.p(x + s, y + s, 0), i.p(x + s * .45, y + s * .35, h), i.p(x - s * .4, y + s * .4, h * .9)], k, r: .1, fade: .1);
        i.poly([i.p(x + s, y - s, 0), i.p(x + s, y + s, 0), i.p(x + s * .45, y + s * .35, h), i.p(x + s * .4, y - s * .4, h * .92)], dark(k, .24), r: .1);
        i.poly([i.p(x - s * .4, y + s * .4, h * .9), i.p(x + s * .45, y + s * .35, h), i.p(x + s * .4, y - s * .4, h * .92), i.p(x - s * .4, y - s * .4, h * .85)], light(k, .45), r: .1);
      }
    case 2:
      i.flat(0, 0, 0, (c) {
        c.drawOval(const Rect.fromLTWH(.4, .6, 3.0, 2.6), i.fill(const Color(0xFFB59B6D)));
        c.drawOval(Rect.fromLTWH(.8, 1.0, 2.0 + v % 2 * .3, 1.6), i.fill(const Color(0xFF3A3548)));
        c.drawOval(const Rect.fromLTWH(1.1, 1.2, .8, .4), i.fill(const Color(0xFF7A6FA0)));
      });
      if (v % 3 == 0) i.ball(3.1, 3.0, .2, .3, stone);
    case 3:
      i.lampPost(3.72, 3.72, .1);
    case 4:
      i.tree(2 + (v % 3 - 1) * .7, 2 + (v % 5 - 2) * .4, 0, .95 + v % 3 * .12, v % 4);
  }
}

/// Cars along x (or y when [turn]); the centre of the car is at (0, 0).
void drawCar(Iso i, int look, bool turn, bool ahead) {
  const paints = [Color(0xFFE4503F), Color(0xFF3F7FC1), Color(0xFFFFC23C), Color(0xFFFBFAF5), Color(0xFF2F9C8C), Color(0xFFF08FA8)];
  void b(double x, double y, double z, double w, double d, double h, Color k, {double r = .05, Color? top}) => turn ? i.box(y, x, z, d, w, h, k, r: r, top: top) : i.box(x, y, z, w, d, h, k, r: r, top: top);
  final lorry = look >= paints.length, l = lorry ? 1.05 : .62, w = lorry ? .42 : .34;
  final front = ahead ? 1.0 : -1.0;
  i.c.drawPath(Path()..addPolygon([for (final (x, y) in [(-l, -w), (l, -w), (l, w), (-l, w)]) turn ? i.p(y + .1, x + .06) : i.p(x + .1, y + .06)], true), Paint()..color = const Color(0x402A1B3D));
  for (final x in [-l * .62, l * .62]) {
    b(x - .16, w - .12, 0, .32, .14, .3, const Color(0xFF2E3145), r: .1);
  }
  if (lorry) {
    final box = [const Color(0xFFFBFAF5), const Color(0xFFE09F3E)][look % 2];
    void cab() => b(front > 0 ? .5 : -1.05, -w, .16, .55, w * 2, .72, const Color(0xFFE4603F));
    void load() => b(front > 0 ? -1.05 : -.42, -w, .16, 1.47, w * 2, .95, box);
    for (final part in front > 0 ? [load, cab] : [cab, load]) {
      part();
    }
  } else {
    final k = paints[look];
    b(-l, -w, .13, l * 2, w * 2, .28, k, r: .08);
    b(-l * .55 - front * .08, -w * .85, .41, l * 1.1, w * 1.7, .25, i.night ? lit : glass, r: .08, top: light(k, .2));
  }
  for (final s in const [-.6, .6]) {
    final o = turn ? i.p(w * s, l * front, .3) : i.p(l * front, w * s, .3);
    if (front > 0) i.c.drawCircle(o, .07, Paint()..color = const Color(0xFFFFF6C8));
    if (i.night) i.glow(o, .8, const Color(0xFFFFF0B0), 1);
  }
}
