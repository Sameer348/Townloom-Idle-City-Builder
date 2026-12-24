import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/painting.dart';

const kx = .866, ky = .5;

Color light(Color c, double k) => Color.lerp(c, const Color(0xFFFFFAF0), k)!;
Color dark(Color c, double k) => Color.lerp(c, const Color(0xFF2A1B3D), k)!;

/// A small isometric kit: every building is made from these few solids.
/// x runs down to the right, y down to the left, z up. One map tile is 4 units wide.
class Iso {
  Iso(this.c);
  final Canvas c;

  /// Night colours: everything turns blue except lit windows and lamps.
  bool night = false;

  static Offset at(double x, double y, [double z = 0]) => Offset((x - y) * kx, (x + y) * ky - z);
  Offset p(double x, double y, [double z = 0]) => at(x, y, z);
  Color tint(Color k) => night ? Color.from(alpha: k.a, red: k.r * .36 + .02, green: k.g * .42 + .04, blue: k.b * .62 + .12) : k;

  void poly(List<Offset> pts, Color k, {double r = 0, double fade = 0}) {
    final path = Path()..addPolygon(pts, true), paint = Paint()..color = tint(k);
    if (fade > 0) {
      final b = path.getBounds();
      paint.shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [tint(k), dark(tint(k), fade)]).createShader(b);
    }
    c.drawPath(path, paint);
    if (r > 0) c.drawPath(path, paint..style = PaintingStyle.stroke..strokeWidth = r * 2..strokeJoin = StrokeJoin.round);
  }

  /// A block with softly rounded edges.
  void box(double x, double y, double z, double w, double d, double h, Color k, {double r = .05, Color? top}) {
    final q = min(r, min(w, min(d, h)) / 2.2);
    final x0 = x + q, y0 = y + q, z0 = z + q, x1 = x + w - q, y1 = y + d - q, z1 = z + h - q;
    final front = dark(k, .04), side = dark(k, .2);
    poly([p(x1, y0, z0), p(x1, y1, z0), p(x1, y1, z1), p(x1, y0, z1)], side, r: q, fade: .1);
    poly([p(x0, y1, z0), p(x1, y1, z0), p(x1, y1, z1), p(x0, y1, z1)], front, r: q, fade: .1);
    poly([p(x0, y0, z1), p(x1, y0, z1), p(x1, y1, z1), p(x0, y1, z1)], top ?? light(k, .16), r: q);
    c.drawPath(Path()..addPolygon([p(x0, y1, z1), p(x1, y1, z1), p(x1, y0, z1)], false), Paint()
      ..color = light(tint(top ?? k), .55).withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .05
      ..strokeJoin = StrokeJoin.round);
  }

  static Rect ring(Offset o, double r) => Rect.fromCenter(center: o, width: r * 2.449, height: r * 1.414);

  /// A round solid; different radii make cones, pots and shades.
  void cyl(double x, double y, double z, double r0, double h, double r1, Color k, {Color? top, bool open = false}) {
    final a = ring(p(x, y, z), r0), b = ring(p(x, y, z + h), r1), t = tint(k);
    final body = Path()
      ..moveTo(a.left, a.center.dy)
      ..arcTo(a, pi, -pi, false)
      ..lineTo(b.right, b.center.dy)
      ..arcTo(b, 0, pi, false)
      ..close();
    c.drawPath(body, Paint()..shader = LinearGradient(colors: [dark(t, .06), light(t, .22), t, dark(t, .26)], stops: const [0, .28, .55, 1]).createShader(body.getBounds()));
    c.drawOval(b, Paint()..color = open ? dark(t, .35) : tint(top ?? light(k, .18)));
    if (open) c.drawOval(b.deflate(.04), Paint()..color = light(t, .15)..style = PaintingStyle.stroke..strokeWidth = .06);
  }

  void ball(double x, double y, double z, double r, Color k) {
    final o = p(x, y, z), t = tint(k), b = Rect.fromCircle(center: o, radius: r);
    c.drawCircle(o, r, Paint()..shader = RadialGradient(center: const Alignment(-.4, -.5), radius: 1.1, colors: [light(t, .4), t, dark(t, .3)], stops: const [0, .45, 1]).createShader(b));
  }

  void rod(Offset a, Offset b, double w, Color k) => c.drawLine(a, b, Paint()..color = tint(k)..strokeWidth = w..strokeCap = StrokeCap.round);

  void shadow(double x, double y, double w, double d, [double a = .28]) => c.drawPath(
    Path()..addPolygon([p(x - .1, y), p(x + w + .25, y), p(x + w + .25, y + d + .2), p(x - .1, y + d + .2)], true),
    Paint()..color = const Color(0xFF2A1B3D).withValues(alpha: a)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .16));
  void shade(double x, double y, double r, [double a = .26]) => c.drawOval(ring(p(x + .1, y + .05), r * 1.15), Paint()..color = const Color(0xFF2A1B3D).withValues(alpha: a)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .14));

  void glow(Offset o, double r, [Color k = const Color(0xFFFFD98A), double a = .6]) {
    c.drawCircle(o, r, Paint()..blendMode = BlendMode.plus..shader = RadialGradient(colors: [k.withValues(alpha: a * .6), k.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: r)));
  }

  void _plane(Offset o, Offset u, Offset v, void Function(Canvas) draw) {
    c.save();
    c.transform(Float64List.fromList([u.dx, u.dy, 0, 0, v.dx, v.dy, 0, 0, 0, 0, 1, 0, o.dx, o.dy, 0, 1]));
    draw(c);
    c.restore();
  }

  /// Draws flat on an upright face at depth [y]: local x runs along it, local y runs down from height [z].
  void face(double x, double y, double z, void Function(Canvas) draw) => _plane(p(x, y, z), p(1, 0) - p(0, 0), const Offset(0, 1), draw);

  /// Draws on the end face at [x]; local x runs away from the front.
  void end(double x, double y, double z, void Function(Canvas) draw) => _plane(p(x, y, z), p(0, 0) - p(0, 1), const Offset(0, 1), draw);

  /// Draws flat on a level surface.
  void flat(double x, double y, double z, void Function(Canvas) draw) => _plane(p(x, y, z), p(1, 0) - p(0, 0), p(0, 1) - p(0, 0), draw);

  Paint fill(Color k) => Paint()..color = tint(k);
  Paint line(Color k, double w) => Paint()..color = tint(k)..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
}

RRect rr(double x, double y, double w, double h, double r) => RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
