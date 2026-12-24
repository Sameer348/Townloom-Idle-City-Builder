import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import '../game/kinds.dart';
import 'buildings.dart';
import 'iso.dart';

/// Pictures are drawn once with the vector kit, then reused, so a big town still runs smoothly.
class Sprite {
  Sprite(this.image, this.box);
  final ui.Image image;

  /// Where the picture sits, in units from the tile's far corner.
  final Rect box;
}

const _px = 30.0;

/// Different colourings of homes, shops and offices.
const looks = 18;

class Sprites {
  final _made = <Object, Sprite>{};

  /// Night pictures that may still be made in this frame. Spreading them out keeps dusk smooth.
  int spare = 0;

  /// Null only for a night picture that has to wait for a later frame.
  Sprite? _get(Object key, Rect box, bool night, void Function(Iso) draw) {
    final had = _made[key];
    if (had != null || night && spare-- <= 0) return had;
    return _made[key] = _make(box, night, draw);
  }

  Sprite _make(Rect box, bool night, void Function(Iso) draw) {
    final r = ui.PictureRecorder(), c = Canvas(r)..scale(_px)..translate(-box.left, -box.top);
    draw(Iso(c)..night = night);
    final pic = r.endRecording(), img = pic.toImageSync((box.width * _px).ceil(), (box.height * _px).ceil());
    pic.dispose();
    return Sprite(img, box);
  }

  /// How far the art reaches above the tile's far corner.
  static double height(Kind k, int lv) => switch (k) {
    Kind.home => const [3.4, 4.2, 5.4, 6.6, 9.4, 13.0][lv - 1], Kind.office => const [6.5, 10.4, 11.8, 16.0][lv - 1], Kind.shop => const [3.0, 3.2, 4.4, 5.8, 7.4][lv - 1],
    Kind.wind => 9, Kind.tower => 5.0 + lv * .7, Kind.hall => 11, Kind.gas || Kind.refinery || Kind.foundry || Kind.nuclear => 7.8, Kind.factory => 6,
    Kind.school || Kind.police || Kind.clinic || Kind.fire => 3.6 + lv * 1.4, Kind.solar => 2, _ => 4.2 };

  Sprite? building(Kind k, int lv, int v, bool night) {
    final look = k.grows ? v % looks : 0, n = k.size * tile;
    return _get((k, lv, look, night), Rect.fromLTRB(-n * kx - .6, -height(k, lv), n * kx + .6, n + .6), night, (i) => drawBuilding(i, k, lv, look));
  }

  /// See [drawScenery].
  Sprite? scenery(int what, int v, bool night) => _get((what, v % 12, night), const Rect.fromLTRB(-4.4, -4.5, 4.4, 4.8), night, (i) => drawScenery(i, what, v % 12));
  Sprite? car(int look, bool turn, bool ahead, bool night) => _get((look, turn, ahead, night, 'car'), const Rect.fromLTRB(-2, -2, 2, 1.8), night, (i) => drawCar(i, look, turn, ahead));

  /// Needed when the system may have dropped the pictures, for example after a long time in the background.
  void clear() {
    for (final s in _made.values) {
      s.image.dispose();
    }
    _made.clear();
  }
}
