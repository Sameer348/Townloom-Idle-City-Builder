// Pictures of the real screens, for checking the layout: flutter test tool/screens.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:townloom/game/kinds.dart';
import 'package:townloom/ui/city.dart';
import '../test/ui_test.dart' show open, frames, fonts;
import 'city.dart' show grown;

Future<void> icons() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  await (FontLoader('MaterialIcons')..addFont(Future.value(File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync().buffer.asByteData()))).load();
}

Future<ui.Image> grab(WidgetTester t, Size size, double ratio) async {
  late ui.Image img;
  await t.runAsync(() async => img = await (t.binding.renderViews.first.debugLayer! as OffsetLayer).toImage(Offset.zero & size * t.view.devicePixelRatio, pixelRatio: ratio / t.view.devicePixelRatio));
  return img;
}

void main() {
  const size = Size(390, 844);
  testWidgets('screens', (t) async {
    await t.runAsync(() async {
      await fonts();
      await icons();
    });
    var n = 0;
    Future<void> shot(String name) async {
      final img = await grab(t, size, 1.6);
      await t.runAsync(() async => File('${Platform.environment['OUT'] ?? 'build'}/s${++n}_$name.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()));
    }
    await open(t);
    await shot('start');
    await t.pumpWidget(const SizedBox());
    final CityState s = await open(t, town: grown(420).save(), size: size);
    await frames(t, 60);
    await shot('town');
    s.select(s.town.of(Kind.camp).first, go: true);
    await frames(t, 10);
    await shot('camp');
    s.place(Kind.home);
    await frames(t, 10);
    await shot('place');
    s.enter(Mode.road);
    s.note('Power is running short. Build or upgrade a power source.');
    await frames(t, 10);
    await shot('road');
    s.enter(Mode.look);
    for (final f in [s.openBuild, s.openTrade, s.openReport]) {
      f();
      await frames(t, 14);
      await shot('drawer');
      await t.tap(find.bySemanticsLabel('Close').last);
      await frames(t, 12);
    }
    await t.tap(find.text(s.town.now!.title));
    await frames(t, 10);
    await shot('goal');
  });
}
