import 'dart:math';
import 'package:flutter/material.dart';
import '../audio.dart';
import '../city/buildings.dart';
import '../city/iso.dart';
import '../city/sprites.dart';
import '../game/goals.dart';
import '../game/kinds.dart';
import '../store.dart';

const ink = Color(0xFF1E2A4A), inkSoft = Color(0xFF52607F), paper = Color(0xFFFFFFFF), mist = Color(0xFFEDF2F7), leaf = Color(0xFF1F7F54), brick = Color(0xFFC23B2A), sun = Color(0xFFFFC23C), sky = Color(0xFF2B6CB0);
const easeOut = Cubic(.23, 1, .32, 1), easeDrawer = Cubic(.32, .72, 0, 1);

TextStyle head(double s, [Color c = ink]) => TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: s, color: c, height: 1.15);
TextStyle body([double s = 15, Color c = inkSoft]) => TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500, fontSize: s, color: c, height: 1.4);
const even = [FontFeature.tabularFigures()];

String short(num v) {
  if (v < 10000) return v.floor().toString();
  for (final (n, s) in const [(1e12, 'T'), (1e9, 'B'), (1e6, 'M'), (1e3, 'K')]) {
    if (v >= n) {
      final q = v / n, d = q < 100 ? 1 : 0, f = pow(10, d);
      return '${((q * f).floor() / f).toStringAsFixed(d)}$s';
    }
  }
  return '';
}

/// Shared by every screen.
class Game extends InheritedWidget {
  const Game({super.key, required this.store, required this.sound, required super.child});
  final Store store;
  final Sound sound;
  static Game of(BuildContext c) => c.getInheritedWidgetOfExactType<Game>()!;
  @override
  bool updateShouldNotify(Game oldWidget) => false;
}

Future<T?> go<T>(BuildContext c, Widget page) => Navigator.of(c).push(PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 240), reverseTransitionDuration: const Duration(milliseconds: 180),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (c, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: easeOut), child: child)));

/// A card in the middle of a dimmed screen.
Future<T?> card<T>(BuildContext c, WidgetBuilder build, {bool dismissible = true}) => showGeneralDialog<T>(
  context: c, barrierDismissible: dismissible, barrierLabel: 'Close', barrierColor: const Color(0x8C1E2A4A), transitionDuration: const Duration(milliseconds: 240),
  transitionBuilder: (c, a, _, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(CurvedAnimation(parent: a, curve: easeOut)), child: child)),
  pageBuilder: (c, _, _) => SafeArea(minimum: const EdgeInsets.all(20), child: Center(child: Material(type: MaterialType.transparency, child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 400), child: Paper(child: SingleChildScrollView(child: Builder(builder: build))))))));

/// A drawer from the bottom edge.
Future<T?> drawer<T>(BuildContext c, String title, Widget child) => showModalBottomSheet<T>(
  context: c, isScrollControlled: true, backgroundColor: paper, barrierColor: const Color(0x661E2A4A), useSafeArea: true, showDragHandle: false,
  constraints: BoxConstraints(maxWidth: 640, maxHeight: MediaQuery.sizeOf(c).height * .72), sheetAnimationStyle: const AnimationStyle(duration: Duration(milliseconds: 320), reverseDuration: Duration(milliseconds: 220), curve: easeDrawer),
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
  builder: (c) => Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(22, 14, 12, 6), child: Row(children: [
      Expanded(child: Semantics(header: true, child: Text(title, style: head(24)))),
      RoundIcon(Icons.close_rounded, 'Close', flat: true, onTap: () => Navigator.pop(c)),
    ])),
    Expanded(child: child),
  ]));

const shade = [BoxShadow(color: Color(0x331E2A4A), blurRadius: 12, offset: Offset(0, 4))];

class Paper extends StatelessWidget {
  const Paper({super.key, required this.child, this.padding = const EdgeInsets.all(22), this.radius = 24});
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  @override
  Widget build(BuildContext context) => Container(padding: padding, decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(radius), boxShadow: shade), child: child);
}

/// Anything pressable: shrinks at once under the finger.
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child, required this.label, this.selected});
  final VoidCallback? onTap;
  final Widget child;
  final String label;
  final bool? selected;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);
  void _tap() {
    Game.of(context).sound.play('tap', .45);
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: true, enabled: on, label: widget.label, selected: widget.selected, excludeSemantics: true, onTap: on ? _tap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _set(true) : null, onTapCancel: () => _set(false), onTapUp: (_) => _set(false), onTap: on ? _tap : null,
        child: AnimatedScale(scale: _down ? .96 : 1, duration: Duration(milliseconds: _down ? 80 : 160), curve: easeOut, child: widget.child)));
  }
}

class Btn extends StatelessWidget {
  const Btn(this.text, {super.key, required this.onTap, this.color = leaf, this.lead, this.say});
  final String text;
  final String? say;
  final Widget? lead;
  final VoidCallback? onTap;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final k = onTap == null ? const Color(0xFFDDE3EA) : color, on = onTap == null ? inkSoft : k.computeLuminance() > .4 ? ink : Colors.white;
    return Press(onTap: onTap, label: say ?? text, child: Container(
      constraints: const BoxConstraints(minHeight: 48), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: k, boxShadow: onTap == null ? null : [BoxShadow(color: Color.lerp(k, ink, .4)!, offset: const Offset(0, 3))]),
      child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        if (lead != null) ...[lead!, const SizedBox(width: 7)],
        Flexible(child: Text(text, textAlign: TextAlign.center, style: head(17, on))),
      ])));
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, this.label, {super.key, required this.onTap, this.flat = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool flat;
  @override
  Widget build(BuildContext context) => Press(label: label, onTap: onTap, child: Container(
    width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, color: flat ? mist : paper, boxShadow: flat ? null : shade),
    child: Icon(icon, color: ink, size: 24)));
}

/// A page with a back button and a title.
class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: paper, body: SafeArea(bottom: false, minimum: const EdgeInsets.symmetric(horizontal: 16), child: Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 720), child: Column(children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
        RoundIcon(Icons.arrow_back_rounded, 'Back', flat: true, onTap: () => Navigator.of(context).maybePop()),
        const SizedBox(width: 12),
        Expanded(child: Semantics(header: true, child: Text(title, style: head(26), maxLines: 1, overflow: TextOverflow.ellipsis))),
      ])),
      Expanded(child: child),
    ])))));
}

/// A building on its own, for cards and panels.
class BuildingView extends StatelessWidget {
  const BuildingView(this.kind, {super.key, this.level = 1, this.look = 13, this.size = 84, this.locked = false});
  final Kind kind;
  final int level, look;
  final double size;
  final bool locked;
  @override
  Widget build(BuildContext context) {
    final art = CustomPaint(size: Size.square(size), painter: _BuildingPaint(kind, level, look));
    return ExcludeSemantics(child: RepaintBoundary(child: locked ? Opacity(opacity: .4, child: art) : art));
  }
}

class _BuildingPaint extends CustomPainter {
  const _BuildingPaint(this.kind, this.level, this.look);
  final Kind kind;
  final int level, look;
  @override
  void paint(Canvas c, Size z) {
    final n = kind.size * tile, up = Sprites.height(kind, level) - .4, s = min(z.width / (n * kx * 2), z.height / (up + n));
    c.translate(z.width / 2, z.height - n * s);
    c.scale(s);
    drawBuilding(Iso(c), kind, level, look);
    drawMoving(c, kind, .5, 0);
  }

  @override
  bool shouldRepaint(_BuildingPaint o) => o.kind != kind || o.level != level || o.look != look;
}

/// Coins, goods and other small pictures.
class Mini extends StatelessWidget {
  const Mini(this.good, {super.key, this.size = 24});
  const Mini.coin({super.key, this.size = 24}) : good = null;
  final Good? good;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _MiniPaint(good)));
}

class _MiniPaint extends CustomPainter {
  const _MiniPaint(this.good);
  final Good? good;
  @override
  void paint(Canvas c, Size z) {
    c.scale(z.width / 4);
    if (good == null) {
      c.drawCircle(const Offset(2, 2.12), 1.8, Paint()..color = const Color(0xFFC98414));
      c.drawCircle(const Offset(2, 1.95), 1.75, Paint()..color = sun);
      c.drawCircle(const Offset(2, 1.95), 1.3, Paint()..color = const Color(0xFFFFE08A));
      c.drawRRect(rr(1.55, 1.75, .9, 1.0, .08), Paint()..color = const Color(0xFFC98414)); // a tiny house
      c.drawPath(Path()..addPolygon(const [Offset(1.25, 1.85), Offset(2, 1.05), Offset(2.75, 1.85)], true), Paint()..color = const Color(0xFFC98414));
      return;
    }
    c.translate(2, 2.1);
    final i = Iso(c);
    switch (good!) {
      case Good.logs:
        for (final (x, h) in const [(-.55, 0.0), (.2, 0.0), (-.17, .62)]) {
          final a = i.p(x, -1.1, h), b = i.p(x, 1.1, h);
          i.rod(a, b, .72, const Color(0xFF9A6A42));
          c.drawCircle(b, .36, Paint()..color = const Color(0xFFE8C48E));
          c.drawCircle(b, .17, Paint()..color = const Color(0xFFC9995D));
        }
      case Good.planks:
        for (var n = 0; n < 3; n++) {
          i.box(-.75, -1.1, -.5 + n * .42, 1.5, 2.2, .34, light(const Color(0xFFE0B477), n * .12), r: .04);
        }
      case Good.stone:
        i.box(-1.2, -.6, -.7, 1.3, 1.3, .95, stone, r: .16);
        i.box(-.1, -.4, -.7, 1.15, 1.25, .75, light(stone, .25), r: .16);
        i.box(-.7, -.6, .2, 1.1, 1.0, .75, dark(stone, .08), r: .16);
      case Good.oil || Good.fuel:
        final k = good == Good.oil ? const Color(0xFF3A3F55) : const Color(0xFFE4503F);
        i.cyl(0, 0, -1.1, .95, 2.5, .95, k);
        i.cyl(0, 0, -.35, .98, .22, .98, light(k, .3));
        i.cyl(0, 0, .45, .98, .22, .98, light(k, .3));
        c.drawOval(Rect.fromCenter(center: i.p(.25, .25, 1.4), width: .5, height: .26), Paint()..color = dark(k, .4));
      case Good.steel:
        i.box(-1.0, -1.1, -.6, .75, 2.1, .6, steelGrey, r: .08);
        i.box(.1, -1.1, -.6, .75, 2.1, .6, steelGrey, r: .08);
        i.box(-.45, -1.1, .05, .75, 2.1, .6, light(steelGrey, .3), r: .08);
      case Good.furniture:
        const k = Color(0xFFD9883A);
        for (final (x, y) in const [(-.8, -.7), (.6, -.7), (-.8, .7), (.6, .7)]) {
          i.box(x, y, -1.0, .2, .2, .9, dark(k, .2), r: .03);
        }
        i.box(-.85, -.75, -.1, 1.7, 1.7, .28, k);
        i.box(-.85, -.75, .15, 1.7, .22, 1.4, k);
    }
  }

  @override
  bool shouldRepaint(_MiniPaint o) => o.good != good;
}

/// Head and shoulders of one of the advisors.
class Face extends StatelessWidget {
  const Face(this.who, {super.key, this.size = 56});
  final Who who;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _FacePaint(who)));
}

class _FacePaint extends CustomPainter {
  const _FacePaint(this.who);
  final Who who;
  @override
  void paint(Canvas c, Size z) {
    c.scale(z.width / 100);
    Paint f(Color k) => Paint()..color = k;
    Paint l(Color k, double w) => Paint()..color = k..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round;
    final (bg, skin, hair, coat) = switch (who) {
      Who.juniper => (const Color(0xFFCDEBD8), const Color(0xFFF2C6A0), const Color(0xFFB5502F), const Color(0xFF1F7F54)),
      Who.watts => (const Color(0xFFFFE7A8), const Color(0xFF8A5A3C), const Color(0xFF2A211E), const Color(0xFFE09F3E)),
      Who.marina => (const Color(0xFFC6E6F7), const Color(0xFFE3A983), const Color(0xFF2B3A67), const Color(0xFF2B7DB8)),
      Who.oskar => (const Color(0xFFDCE8C4), const Color(0xFFF0BE98), const Color(0xFF9A5A2A), const Color(0xFFC23B2A)),
      Who.priya => (const Color(0xFFF3D5E6), const Color(0xFFB9794F), const Color(0xFF241A26), const Color(0xFF8A3F8F)),
    };
    c.clipPath(Path()..addOval(const Rect.fromLTWH(0, 0, 100, 100)));
    c.drawRect(const Rect.fromLTWH(0, 0, 100, 100), f(bg));
    if (who == Who.priya) c.drawRRect(rr(24, 20, 52, 66, 24), f(hair));
    if (who == Who.juniper) {
      c.drawCircle(const Offset(27, 46), 13, f(hair));
      c.drawCircle(const Offset(73, 46), 13, f(hair));
    }
    c.drawRRect(rr(16, 76, 68, 50, 24), f(coat));
    if (who == Who.oskar) {
      for (var n = 0; n < 4; n++) {
        c.drawLine(Offset(26.0 + n * 16, 76), Offset(26.0 + n * 16, 100), l(const Color(0x55241A26), 4));
      }
      c.drawLine(const Offset(16, 90), const Offset(84, 90), l(const Color(0x55241A26), 4));
    }
    c.drawRRect(rr(42, 62, 16, 22, 8), f(Color.lerp(skin, ink, .12)!));
    c.drawOval(const Rect.fromLTWH(28, 24, 44, 50), f(skin));
    // Hair or hat.
    switch (who) {
      case Who.juniper:
        c.drawPath(Path()..moveTo(27, 48)..quadraticBezierTo(26, 18, 50, 18)..quadraticBezierTo(74, 18, 73, 48)..quadraticBezierTo(66, 32, 48, 34)..quadraticBezierTo(32, 36, 27, 48), f(hair));
        c.drawCircle(const Offset(41, 51), 7.5, l(ink, 2.4));
        c.drawCircle(const Offset(59, 51), 7.5, l(ink, 2.4));
        c.drawLine(const Offset(48.5, 51), const Offset(51.5, 51), l(ink, 2.4));
      case Who.watts:
        c.drawPath(Path()..moveTo(25, 40)..quadraticBezierTo(26, 12, 50, 12)..quadraticBezierTo(74, 12, 75, 40)..close(), f(sun));
        c.drawRRect(rr(20, 37, 60, 7, 3.5), f(const Color(0xFFE5A31C)));
        c.drawPath(Path()..addPolygon(const [Offset(52, 17), Offset(44, 28), Offset(50, 28), Offset(47, 36), Offset(57, 25), Offset(51, 25)], true), f(ink));
        c.drawPath(Path()..moveTo(39, 63)..quadraticBezierTo(50, 56, 61, 63), l(hair, 5));
      case Who.marina:
        c.drawPath(Path()..moveTo(26, 62)..quadraticBezierTo(20, 16, 50, 16)..quadraticBezierTo(80, 16, 74, 62)..quadraticBezierTo(70, 40, 58, 32)..quadraticBezierTo(38, 42, 30, 42)..close(), f(hair));
        c.drawCircle(const Offset(29, 64), 2.6, f(sun));
        c.drawCircle(const Offset(71, 64), 2.6, f(sun));
      case Who.oskar:
        c.drawPath(Path()..moveTo(27, 52)..quadraticBezierTo(28, 84, 50, 84)..quadraticBezierTo(72, 84, 73, 52)..quadraticBezierTo(66, 62, 50, 60)..quadraticBezierTo(34, 62, 27, 52), f(hair));
        c.drawPath(Path()..moveTo(26, 40)..quadraticBezierTo(26, 14, 50, 14)..quadraticBezierTo(74, 14, 74, 40)..close(), f(const Color(0xFF2F6F5E)));
        c.drawRRect(rr(23, 34, 54, 10, 5), f(const Color(0xFF3F8F7A)));
      case Who.priya:
        c.drawPath(Path()..moveTo(27, 50)..quadraticBezierTo(27, 18, 50, 18)..quadraticBezierTo(73, 18, 73, 50)..quadraticBezierTo(68, 34, 50, 28)..quadraticBezierTo(32, 34, 27, 50), f(hair));
        c.drawPath(Path()..moveTo(30, 100)..quadraticBezierTo(50, 72, 74, 86), l(sun, 6));
    }
    for (final x in const [41.0, 59.0]) {
      c.drawCircle(Offset(x, 51), 2.8, f(ink));
    }
    c.drawCircle(const Offset(35, 59), 4, f(const Color(0x33E4503F)));
    c.drawCircle(const Offset(65, 59), 4, f(const Color(0x33E4503F)));
    c.drawPath(Path()..moveTo(43, who == Who.watts ? 67 : 62)..quadraticBezierTo(50, who == Who.watts ? 71 : 69, 57, who == Who.watts ? 67 : 62), l(who == Who.oskar ? const Color(0xFFFFE2D0) : const Color(0xFF7A2F28), 2.6));
  }

  @override
  bool shouldRepaint(_FacePaint o) => o.who != who;
}

/// A small icon with a number.
class Fact extends StatelessWidget {
  const Fact(this.icon, this.text, {super.key, this.color = inkSoft, this.size = 14});
  final IconData icon;
  final String text;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: size + 3, color: color), const SizedBox(width: 2), Text(text, style: body(size, ink))]);
}

const powerIcon = Icons.bolt_rounded, waterIcon = Icons.water_drop_rounded, peopleIcon = Icons.people_alt_rounded, jobsIcon = Icons.work_rounded, joyIcon = Icons.sentiment_satisfied_alt_rounded;
String signed(num v) => v > 0 ? '+${short(v)}' : '-${short(v.abs())}';

/// What a building does at [lv], as icons with numbers and as words for screen readers.
List<(IconData, String, String, Color)> facts(Kind k, int lv) => [
  if (k.homes(lv) > 0) (peopleIcon, '${k.homes(lv)}', 'room for ${k.homes(lv)} residents', leaf),
  if (k.income(lv) > 0) (Icons.monetization_on_rounded, '+${k.income(lv)}/s', 'up to ${k.income(lv)} coins a second', const Color(0xFFB07310)),
  if (k.jobsAt(lv) > 0) (jobsIcon, '${k.jobsAt(lv)}', '${k.jobsAt(lv)} jobs', const Color(0xFF7A5BB0)),
  if (k.makes != null) (Icons.precision_manufacturing_rounded, '+${k.rateAt(lv).toStringAsFixed(2)}/s', 'makes ${k.rateAt(lv).toStringAsFixed(2)} ${k.makes!.label.toLowerCase()} a second', const Color(0xFF8A5A2A)),
  if (k.storeAt(lv) > 0) (Icons.inventory_2_rounded, '+${k.storeAt(lv)}', 'room for ${k.storeAt(lv)} more of each kind of goods', const Color(0xFF8A5A2A)),
  if (k.powerAt(lv) != 0) (powerIcon, signed(k.powerAt(lv)), '${k.powerAt(lv) > 0 ? 'makes' : 'uses'} ${k.powerAt(lv).abs()} power', const Color(0xFFC77F0A)),
  if (k.waterAt(lv) != 0) (waterIcon, signed(k.waterAt(lv)), '${k.waterAt(lv) > 0 ? 'gives' : 'uses'} ${k.waterAt(lv).abs()} water', sky),
  if (k.joyAt(lv) > 0) (joyIcon, '+${k.joyAt(lv)}', 'cheers up ${k.joyAt(lv)} residents', leaf),
  if (k.servesAt(lv) > 0) (Icons.shield_rounded, '${k.servesAt(lv)}', 'serves ${k.servesAt(lv)} residents', leaf),
];

class Facts extends StatelessWidget {
  const Facts(this.kind, this.level, {super.key, this.size = 14});
  final Kind kind;
  final int level;
  final double size;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 9, runSpacing: 2, children: [for (final (i, t, _, c) in facts(kind, level)) Fact(i, t, color: c, size: size)]);
}

/// A price: coins and goods, red where there is not enough.
class Cost extends StatelessWidget {
  const Cost(this.coins, this.goods, {super.key, required this.have, required this.stock, this.size = 16});
  final int coins;
  final Goods goods;
  final Map<Good, double> stock;
  final double have, size;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
    for (final (g, n, ok) in [(null, coins, have >= coins), for (final e in goods.entries) (e.key, e.value, stock[e.key]! >= e.value)])
      Row(mainAxisSize: MainAxisSize.min, children: [Mini(g, size: size + 4), const SizedBox(width: 4), Text(short(n), style: head(size, ok ? ink : brick))]),
  ]);
}
String costWords(int coins, Goods goods) => ['${short(coins)} coins', for (final e in goods.entries) '${e.value} ${e.key.label.toLowerCase()}'].join(', ');
