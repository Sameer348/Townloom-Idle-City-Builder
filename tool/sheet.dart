// Draws every building at every level on one sheet, for checking the art: flutter test tool/sheet.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:townloom/city/buildings.dart';
import 'package:townloom/city/iso.dart';
import 'package:townloom/game/kinds.dart';

void main() => testWidgets('sheet', (t) async => t.runAsync(() async {
  for (final night in [false, true]) {
    final r = ui.PictureRecorder(), c = Canvas(r);
    c.drawColor(night ? const Color(0xFF3B5A52) : const Color(0xFF8CC96F), BlendMode.src);
    c.scale(20);
    var x = 5.0, y = 17.0;
    void put(double w, void Function(Iso) f) {
      if (x + w > 96) (x, y) = (5, y + 17);
      c.save();
      c.translate(x + (w - 8) / 2, y);
      f(Iso(c)..night = night);
      c.restore();
      x += w;
    }
    for (final k in Kind.values) {
      for (var l = 1; l <= k.max; l++) {
        put(k.size * 8, (i) => drawBuilding(i, k, l, k.index * 5 + l * 7));
      }
    }
    for (var n = 0; n < 5; n++) {
      put(8, (i) => drawScenery(i, n, n + 1));
    }
    for (var n = 0; n < 8; n++) {
      put(4, (i) => drawCar(i, n, n.isEven, n % 3 == 0));
    }
    final img = await r.endRecording().toImage(1920, 2800);
    File('${Platform.environment['OUT'] ?? 'build'}/sheet_${night ? 'night' : 'day'}.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  }
}));
