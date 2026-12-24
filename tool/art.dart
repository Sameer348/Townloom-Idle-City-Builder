// Draws the icon, banners and website pictures from the game's own art: flutter test tool/art.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:townloom/city/buildings.dart';
import 'package:townloom/city/iso.dart';
import 'package:townloom/city/painter.dart';
import 'package:townloom/game/kinds.dart';
import 'package:townloom/game/town.dart';
import 'package:townloom/ui/widgets.dart' show ink, leaf;
import '../test/ui_test.dart' show fonts;
import 'city.dart' show grown, scene;

Future<void> save(String path, double w, double h, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(w.round(), h.round());
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}

void back(Canvas c, double w, double h, Color a, Color b) => c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b]).createShader(Rect.fromLTWH(0, 0, w, h)));
void words(Canvas c, String t, double size, Color k, Offset at, double width, {TextAlign align = TextAlign.left}) =>
  (TextPainter(text: TextSpan(text: t, style: TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: size, height: 1.1, color: k)), textDirection: TextDirection.ltr, textAlign: align)..layout(minWidth: width, maxWidth: width)).paint(c, at);

/// A small block of the town: a tower and a shop behind a red-roofed home.
void iconHero(Canvas c, double s, double k) {
  c.save();
  c.translate(s / 2, s / 2);
  c.scale(s * k / 15.2);
  c.translate(0, 2.3);
  final i = Iso(c);
  void at(double x, double y, void Function() draw) {
    final o = Iso.at(x * tile, y * tile);
    c.save();
    c.translate(o.dx, o.dy);
    draw();
    c.restore();
  }
  i.box(-4.3, -4.3, -1.1, 8.6, 8.6, 1.1, const Color(0xFF8CC96F), r: .3);
  at(-1, -1, () => drawBuilding(i, Kind.home, 4, 26));
  at(0, -1, () => drawBuilding(i, Kind.shop, 1, 9));
  at(-1, 0, () => drawBuilding(i, Kind.park, 1, 0));
  at(0, 0, () => drawBuilding(i, Kind.home, 1, 0));
  c.restore();
}

void iconBack(Canvas c, double s) {
  back(c, s, s, const Color(0xFF3FA9E0), const Color(0xFFBDE9F4));
  c.drawCircle(Offset(s * .5, s * .5), s * .42, Paint()..color = const Color(0x40FFFFFF));
}

void town(Canvas c, Rect r, Town t, double scale, double x, double y, double clock) {
  c.save();
  c.clipRect(r);
  c.translate(r.left, r.top);
  CityPainter(scene(t, r.size, scale: scale, x: x, y: y, clock: clock), ChangeNotifier()).paint(c, r.size);
  c.restore();
}

void main() => testWidgets('art', (t) async => t.runAsync(() async {
  await fonts();
  const res = 'android/app/src/main/res', ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  void full(Canvas c, double s) {
    iconBack(c, s);
    iconHero(c, s, .9);
  }

  await save('store/icon_1024.png', 1024, 1024, (c) => full(c, 1024));
  await save('store/play_icon_512.png', 512, 512, (c) => full(c, 512));
  for (final f in Directory(ios).listSync().whereType<File>().where((f) => f.path.endsWith('.png'))) {
    final s = f.readAsBytesSync().buffer.asByteData().getUint32(16).toDouble();
    await save(f.path, s, s, (c) => full(c, s));
  }
  for (final (d, k) in const [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) {
    await save('$res/mipmap-$d/ic_launcher.png', 48 * k, 48 * k, (c) => full(c, 48 * k));
    await save('$res/mipmap-$d/ic_launcher_background.png', 108 * k, 108 * k, (c) => iconBack(c, 108 * k));
    await save('$res/mipmap-$d/ic_launcher_foreground.png', 108 * k, 108 * k, (c) => iconHero(c, 108 * k, .6));
  }
  File('$res/mipmap-anydpi-v26/ic_launcher.xml')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@mipmap/ic_launcher_background"/>\n    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n');

  final mid = grown(420), late = grown(3000);
  void banner(Canvas c, double w, double h) {
    town(c, Rect.fromLTWH(0, 0, w, h), mid, h / 62, 4.6, 11.2, 20);
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = const LinearGradient(colors: [Color(0xF2FFFFFF), Color(0xE6FFFFFF), Color(0x00FFFFFF)], stops: [0, .4, .62]).createShader(Rect.fromLTWH(0, 0, w, h)));
    words(c, 'Townloom', h * .2, ink, Offset(w * .05, h * .32), w * .5);
    words(c, 'Idle City Builder', h * .085, leaf, Offset(w * .055, h * .56), w * .5);
  }
  await save('store/feature_graphic_1024x500.png', 1024, 500, (c) => banner(c, 1024, 500));
  await save('docs/img/share.png', 1200, 630, (c) => banner(c, 1200, 630));
  await save('docs/img/icon.png', 256, 256, (c) => full(c, 256));
  for (final (name, city, clock) in [('day', late, 20.0), ('night', late, 250.0)]) {
    await save('docs/img/$name.png', 1600, 900, (c) => town(c, const Rect.fromLTWH(0, 0, 1600, 900), city, 13, 10.5, 9.5, clock));
  }
  for (final (k, l) in const [(Kind.home, 1), (Kind.home, 3), (Kind.home, 6), (Kind.shop, 2), (Kind.wind, 1), (Kind.hall, 1), (Kind.sawmill, 1), (Kind.foundry, 1)]) {
    await save('docs/img/${k.name}$l.png', 300, 360, (c) {
      final s = k.size == 2 ? 18.0 : 24.0 - (k == Kind.home ? l * 1.2 : 0);
      c.translate(150, 350 - k.size * tile * s);
      c.scale(s);
      drawBuilding(Iso(c), k, l, 0);
      drawMoving(c, k, .5, 0);
    });
  }
}));
