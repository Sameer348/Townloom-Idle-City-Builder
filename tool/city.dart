// Pictures of a town built by the bot: flutter test tool/city.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:townloom/city/painter.dart';
import 'package:townloom/game/town.dart';
import 'bot.dart';

Town grown(int seconds) {
  final t = Town.load(null), bot = Bot(t);
  for (var s = 0; s < seconds; s += 5) {
    for (var n = 0; n < 4 && bot.act(); n++) {}
    t.away(5);
  }
  return t;
}

Scene scene(Town t, Size z, {double scale = 10, double x = 8, double y = 8, double clock = 20}) {
  final s = Scene(t)..scale = scale;
  for (var n = 0; n < 900; n++) {
    s.traffic.step(1 / 30);
  }
  s.time = clock;
  s.pan = z.center(Offset.zero) - Scene.middle(x, y) * scale;
  return s;
}

void main() => testWidgets('city', (t) async => t.runAsync(() async {
  for (final (name, secs, w, h, sc, x, y, clock) in const [('early', 60, 900.0, 1400.0, 20.0, 6.0, 8.0, 20.0), ('mid', 420, 1400.0, 1400.0, 14.0, 10.0, 8.0, 20.0), ('late', 9000, 1800.0, 1400.0, 9.0, 13.0, 13.0, 40.0), ('night', 1500, 1400.0, 1400.0, 14.0, 10.0, 8.0, 250.0)]) {
    final z = Size(w, h), r = ui.PictureRecorder(), c = Canvas(r);
    CityPainter(scene(grown(secs), z, scale: sc, x: x, y: y, clock: clock), ChangeNotifier()).paint(c, z);
    final img = await r.endRecording().toImage(w.round(), h.round());
    File('${Platform.environment['OUT'] ?? 'build'}/city_$name.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  }
}));
