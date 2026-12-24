// Store screenshots: the real screens, framed and captioned. flutter test tool/shots.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:townloom/game/kinds.dart';
import 'package:townloom/game/town.dart';
import 'package:townloom/ui/city.dart';
import 'package:townloom/ui/widgets.dart' show ink;
import '../test/ui_test.dart' show open, frames, fonts;
import 'art.dart' show words, back, save;
import 'city.dart' show grown;
import 'screens.dart' show icons, grab;

// Folder, picture size, and the width of the screen inside it in points.
const sets = [('play_phone', 1080.0, 1920.0, 390.0), ('play_tablet_7', 1200.0, 1920.0, 600.0), ('play_tablet_10', 1600.0, 2560.0, 800.0), ('ios_6_9', 1320.0, 2868.0, 440.0), ('ipad_13', 2064.0, 2752.0, 1024.0)];
const skies = [(Color(0xFF9ADCF2), Color(0xFFE4F7E0)), (Color(0xFFFFE3A6), Color(0xFFFFF6E0)), (Color(0xFFC9D6FF), Color(0xFFF1ECFF)), (Color(0xFFFFCDB8), Color(0xFFFFF1E4))];

void main() {
  final mid = grown(420).save(), late = grown(3000).save(), early = grown(60).save();
  for (final (dir, w, h, logical) in sets) {
    testWidgets(dir, (t) async {
      await t.runAsync(() async {
        await fonts();
        await icons();
      });
      final top = h * .15, edge = w * .055, frame = Rect.fromLTRB(edge, top, w - edge, h - edge * .7), ratio = frame.width / logical, size = Size(logical, frame.height / ratio);
      var n = 0;
      Future<void> shot(String town, String caption, double x, double y, {double zoom = 1, double clock = 20, void Function(CityState s)? then}) async {
        await t.pumpWidget(const SizedBox());
        final s = await open(t, town: town, size: size);
        for (var k = 0; k < 900; k++) {
          s.scene.traffic.step(1 / 30);
        }
        s.scene
          ..time = clock
          ..scale *= zoom;
        s.look(x, y);
        then?.call(s);
        await frames(t, 16);
        final img = await grab(t, size, ratio);
        final (a, b) = skies[n % skies.length];
        await t.runAsync(() => save('store/screenshots/$dir/${++n}.png', w, h, (c) {
          back(c, w, h, a, b);
          words(c, caption, h * .039, ink, Offset(w * .05, h * .034), w * .9, align: TextAlign.center);
          final r = RRect.fromRectAndRadius(frame, Radius.circular(w * .055));
          c.drawRRect(r.shift(Offset(0, h * .006)), Paint()..color = const Color(0x401E2A4A)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .018));
          c.drawRRect(r.inflate(w * .012), Paint()..color = ink);
          c.clipRRect(r);
          c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), frame, Paint()..filterQuality = FilterQuality.high);
        }));
      }

      await shot(mid, 'Build a town\nthat feels alive', 7, 8.5);
      await shot(early, 'Start with one road\nand a few homes', 5.5, 8.5, zoom: 1.5);
      await shot(late, 'Grow it into\na real city', 10, 9.5, zoom: .8, clock: 40);
      await shot(late, 'Watch the lights\ncome on at night', 8, 9, zoom: 1.1, clock: 250);
      await shot(mid, 'Homes, shops, power,\nservices and industry', 8, 8, then: (s) => s.openBuild(Kind.wind));
      await shot(mid, 'Hire lumberjacks\nand sharpen their axes', 16, 5, zoom: 1.3, then: (s) => s.select(s.town.of(Kind.camp).first, go: true));
      await shot(late, 'Trade with\nyour neighbours', 8, 8, then: (s) => s.openTrade());
      await shot(Town.load(mid).save(), 'Friendly advisors\nshow the way', 9, 8, then: (s) => s.openReport());
    });
  }
}
