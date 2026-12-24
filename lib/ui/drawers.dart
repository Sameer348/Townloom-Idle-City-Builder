import 'package:flutter/material.dart' hide Tab;
import '../city/sprites.dart' show looks;
import '../game/goals.dart';
import '../game/kinds.dart';
import '../game/town.dart';
import 'widgets.dart';

class Bar extends StatelessWidget {
  const Bar(this.value, {super.key, this.color = leaf});
  final double value;
  final Color color;
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(5), child: Container(height: 9, color: const Color(0xFFDDE5EE), alignment: Alignment.centerLeft,
    child: AnimatedFractionallySizedBox(duration: const Duration(milliseconds: 220), curve: easeOut, widthFactor: value.clamp(0, 1).toDouble(), child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5))))));
}

class GoalCard extends StatelessWidget {
  const GoalCard(this.t, this.g, {super.key});
  final Town t;
  final Goal g;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Face(g.who, size: 96),
    const SizedBox(height: 8),
    Text(g.who.label, style: head(20)),
    Text(g.who.job, style: body(14)),
    const SizedBox(height: 12),
    Text(g.say, textAlign: TextAlign.center, style: body(17, ink)),
    const SizedBox(height: 14),
    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: mist, borderRadius: BorderRadius.circular(16)), child: Row(children: [
      Expanded(child: Text(g.title, style: head(17))),
      const Mini.coin(size: 22), const SizedBox(width: 5), Text(short(g.reward), style: head(17)),
    ])),
    const SizedBox(height: 16),
    Btn('Let\'s go', onTap: () => Navigator.pop(context, true)),
  ]);
}

class Welcome extends StatelessWidget {
  const Welcome(this.seconds, this.coins, this.goods, {super.key, required this.capped});
  final double seconds, coins;
  final Goods goods;
  final bool capped;
  @override
  Widget build(BuildContext context) {
    final h = seconds ~/ 3600, m = seconds % 3600 ~/ 60;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const Face(Who.juniper, size: 92),
      const SizedBox(height: 10),
      Text('Welcome back, Mayor', textAlign: TextAlign.center, style: head(24)),
      const SizedBox(height: 6),
      Text(capped ? 'The town worked for 8 hours, then waited for you.' : 'The town kept working for ${[if (h > 0) '$h h', if (m > 0) '$m min'].join(' ')}.', textAlign: TextAlign.center, style: body(16)),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Mini.coin(size: 36), const SizedBox(width: 8), Text('+${short(coins)}', style: head(30))]),
      if (goods.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Wrap(spacing: 14, runSpacing: 6, alignment: WrapAlignment.center, children: [
        for (final e in goods.entries) Semantics(label: '${e.value} ${e.key.label}', excludeSemantics: true, child: Row(mainAxisSize: MainAxisSize.min, children: [Mini(e.key, size: 26), const SizedBox(width: 4), Text('+${short(e.value)}', style: head(17))])),
      ])),
      const SizedBox(height: 18),
      Btn('Back to work', onTap: () => Navigator.pop(context)),
    ]);
  }
}

class BuildDrawer extends StatefulWidget {
  const BuildDrawer(this.t, {super.key, this.start});
  final Town t;

  /// The building a goal asks for: its tab opens first.
  final Kind? start;
  @override
  State<BuildDrawer> createState() => _BuildDrawerState();
}

class _BuildDrawerState extends State<BuildDrawer> {
  static const _tabs = [(Tab.town, 'Homes and shops'), (Tab.utility, 'Power and water'), (Tab.service, 'Services'), (Tab.industry, 'Industry')];
  late Tab tab = widget.start?.tab ?? Tab.town;

  @override
  Widget build(BuildContext context) {
    final kinds = Kind.values.where((k) => k.tab == tab).toList();
    return Column(children: [
      SizedBox(height: 50, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        for (final (t, name) in _tabs) Padding(padding: const EdgeInsets.only(right: 8), child: Press(label: name, selected: t == tab, onTap: () => setState(() => tab = t), child: Center(child: Container(
          height: 48, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: t == tab ? ink : mist, borderRadius: BorderRadius.circular(16)),
          child: Text(name, style: head(16, t == tab ? Colors.white : ink)))))),
      ])),
      Expanded(child: ListenableBuilder(listenable: widget.t, builder: (context, _) => ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 20 + MediaQuery.paddingOf(context).bottom), itemCount: kinds.length, separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _tile(kinds[i])))),
    ]);
  }

  Widget _tile(Kind k) {
    final t = widget.t, open = t.isOpen(k), built = k.only && t.count(k) > 0, price = t.price(k), can = open && !built && t.affords(price, k.goods), wanted = widget.start == k;
    return Press(
      label: '${k.label}. ${k.blurb}. ${facts(k, 1).map((f) => f.$3).join(', ')}. ${!open ? 'Opens at ${k.unlock} residents' : built ? 'Already built' : 'Costs ${costWords(price, k.goods)}'}',
      onTap: can ? () => Navigator.pop(context, k) : null,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 14, 10),
        decoration: BoxDecoration(color: mist, borderRadius: BorderRadius.circular(20), border: Border.all(color: wanted ? sun : mist, width: 3)),
        child: Row(children: [
          BuildingView(k, look: 13, size: 82, locked: !open),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k.label, style: head(18)),
            Text(k.blurb, style: body(14)),
            const SizedBox(height: 4),
            Facts(k, 1),
            const SizedBox(height: 6),
            if (!open) Row(children: [const Icon(Icons.lock_rounded, size: 17, color: inkSoft), const SizedBox(width: 4), Flexible(child: Text('Opens at ${k.unlock} residents', style: head(15, inkSoft)))])
            else if (built) Text('Already built', style: head(15, inkSoft))
            else Cost(price, k.goods, have: t.coins, stock: t.goods),
          ])),
        ])));
  }
}

class BuildingPanel extends StatelessWidget {
  const BuildingPanel(this.t, this.b, {super.key, required this.onClose, required this.onUpgrade, required this.onMove, required this.onDemolish, required this.onHire, required this.onSharpen});
  final Town t;
  final Building b;
  final VoidCallback onClose, onUpgrade, onMove, onDemolish, onHire, onSharpen;

  String get _state {
    final k = b.kind;
    if (!b.linked) return 'Not working: no road to the motorway';
    if (k == Kind.camp) return '${t.jacks} of ${t.maxJacks} lumberjacks, ${t.jackRate.toStringAsFixed(2)} logs a second';
    if (k.makes != null) {
      if (t.goods[k.makes]! >= t.storage) return 'Waiting: the store is full of ${k.makes!.label.toLowerCase()}';
      final missing = k.uses.keys.where((g) => t.goods[g]! < 1).map((g) => g.label.toLowerCase());
      if (missing.isNotEmpty) return 'Waiting for ${missing.join(' and ')}';
      return '${(k.rateAt(b.level) * t.staffing * t.powerShare).toStringAsFixed(2)} ${k.makes!.label.toLowerCase()} a second';
    }
    return k.blurb;
  }

  @override
  Widget build(BuildContext context) {
    final k = b.kind, top = b.level >= k.max;
    return Paper(padding: const EdgeInsets.all(14), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        BuildingView(k, level: b.level, look: hash(b.x, b.y) % looks, size: 72),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${k.label}, level ${b.level}', style: head(20)),
          Text(_state, style: body(14, b.linked ? inkSoft : brick)),
          const SizedBox(height: 4),
          Facts(k, b.level),
        ])),
        RoundIcon(Icons.close_rounded, 'Close', flat: true, onTap: onClose),
      ]),
      if (k == Kind.camp) Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [
        Expanded(child: _buy('Hire', 'Hire a lumberjack', t.jacks < t.maxJacks ? t.hireCost : null, t.jacks < t.maxJacks ? '' : 'Camp full', onHire)),
        const SizedBox(width: 10),
        Expanded(child: _buy('Axes ${t.axes + 1}', 'Sharpen the axes to level ${t.axes + 1}', t.axes < Town.maxAxes ? t.axeCost : null, 'Best axes', onSharpen)),
      ])),
      const SizedBox(height: 12),
      if (!top) ...[
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: mist, borderRadius: BorderRadius.circular(16)), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k == Kind.camp ? 'Level ${b.level + 1}: room for 2 more' : 'Level ${b.level + 1}', style: head(15)),
            const SizedBox(height: 2),
            Facts(k, b.level + 1),
            const SizedBox(height: 6),
            Cost(k.upgrade(b.level).$1, k.upgrade(b.level).$2, have: t.coins, stock: t.goods),
          ])),
          const SizedBox(width: 10),
          Btn('Upgrade', say: 'Upgrade to level ${b.level + 1} for ${costWords(k.upgrade(b.level).$1, k.upgrade(b.level).$2)}', onTap: t.affords(k.upgrade(b.level).$1, k.upgrade(b.level).$2) ? onUpgrade : null),
        ])),
        const SizedBox(height: 10),
      ],
      Row(children: [
        Expanded(child: Btn('Move', color: mist, onTap: onMove)),
        const SizedBox(width: 10),
        Expanded(child: Btn('Demolish', color: mist, onTap: onDemolish)),
      ]),
    ]));
  }

  Widget _buy(String text, String say, int? cost, String full, VoidCallback f) => Btn(cost == null ? full : '$text: ${short(cost)}', say: cost == null ? full : '$say for ${short(cost)} coins', lead: cost == null ? null : const Mini.coin(size: 20), color: sun, onTap: cost != null && t.coins >= cost ? f : null);
}

Widget _title(String t) => Padding(padding: const EdgeInsets.only(top: 20, bottom: 8), child: Semantics(header: true, child: Text(t, style: head(19))));
Widget _box(Widget child) => Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: mist, borderRadius: BorderRadius.circular(18)), child: child);

class TradeDrawer extends StatelessWidget {
  const TradeDrawer(this.t, {super.key});
  final Town t;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: t, builder: (context, _) {
    final sound = Game.of(context).sound, known = Good.values.where((g) => t.goods[g]! > 0 || g == Good.logs || Kind.values.any((k) => k.makes == g && t.isOpen(k))).toList();
    return ListView(padding: EdgeInsets.fromLTRB(18, 0, 18, 24 + MediaQuery.paddingOf(context).bottom), children: [
      Text('Your store holds ${t.storage} of each. Depots add room.', style: body(15)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final g in known) Semantics(label: '${t.goods[g]!.floor()} ${g.label}', excludeSemantics: true, child: Container(padding: const EdgeInsets.fromLTRB(8, 7, 12, 7), decoration: BoxDecoration(color: mist, borderRadius: BorderRadius.circular(14)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Mini(g, size: 28), const SizedBox(width: 6), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(short(t.goods[g]!), style: head(16, t.goods[g]! >= t.storage ? const Color(0xFFB45F06) : ink)), Text(g.label, style: body(12))])]))),
      ]),
      _title('Orders from the neighbours'),
      for (var n = 0; n < 3; n++) _order(n, () {
        if (t.deliver(n)) sound.play('coin');
      }),
      _title('Sell spare power'),
      _box(Row(children: [
        const Icon(powerIcon, color: Color(0xFFD98E0A), size: 30),
        const SizedBox(width: 10),
        Expanded(child: Text(t.selling ? 'Selling ${t.sparePower} spare power for ${(t.sparePower * .15).toStringAsFixed(1)} coins a second.' : 'You have ${t.sparePower} spare. Selling it earns ${(t.sparePower * .15).toStringAsFixed(1)} coins a second.', style: body(15, ink))),
        Semantics(label: 'Sell spare power', child: Switch.adaptive(value: t.selling, activeTrackColor: leaf, onChanged: (_) => t.toggleSelling())),
      ])),
      _title('Buy goods'),
      Text('Handy when one thing is missing, but dearer than making it.', style: body(15)),
      const SizedBox(height: 10),
      for (final g in known.where((g) => g != Good.logs)) _box(Row(children: [
        Mini(g, size: 34),
        const SizedBox(width: 10),
        Expanded(child: Text('${Town.importSize} ${g.label.toLowerCase()}', style: head(17))),
        Btn(short(t.importPrice(g)), say: 'Buy ${Town.importSize} ${g.label} for ${t.importPrice(g)} coins', color: sun, lead: const Mini.coin(size: 20), onTap: t.canImport(g) && t.coins >= t.importPrice(g) ? () {
          if (t.import(g)) sound.play('coin');
        } : null),
      ])),
    ]);
  });

  Widget _order(int n, VoidCallback deliver) {
    final o = t.orders[n], have = t.goods[o.good]!, ok = have >= o.amount;
    return _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Mini(o.good, size: 40),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${neighbours[n]} wants ${o.amount} ${o.good.label.toLowerCase()}', style: head(17)),
          const SizedBox(height: 5),
          Row(children: [Expanded(child: Bar(have / o.amount)), const SizedBox(width: 8), Text('${short(have > o.amount ? o.amount : have)}/${o.amount}', style: head(14, inkSoft).copyWith(fontFeatures: even))]),
        ])),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: Btn('Deliver  +${short(o.pay)}', say: 'Deliver ${o.amount} ${o.good.label} to ${neighbours[n]} for ${o.pay} coins', lead: const Mini.coin(size: 20), onTap: ok ? deliver : null)),
        const SizedBox(width: 10),
        RoundIcon(Icons.refresh_rounded, 'Ask ${neighbours[n]} for another order', onTap: () => t.swapOrder(n)),
      ]),
    ]));
  }
}

class ReportDrawer extends StatelessWidget {
  const ReportDrawer(this.t, {super.key});
  final Town t;

  /// What would help most, in the words of the person in charge.
  List<(Who, String)> get _advice {
    final idle = t.buildings.where((b) => !b.linked).length;
    return [
      if (t.powerUsed > t.powerMade) (Who.watts, 'We need ${t.powerUsed - t.powerMade} more power. Lights are off and shops earn less.')
      else if (t.powerMade > 0 && t.powerUsed > t.powerMade * .9) (Who.watts, 'Power is nearly used up. Build another source before you grow.'),
      if (t.waterUsed > t.waterMade) (Who.marina, 'We need ${t.waterUsed - t.waterMade} more water. Nobody likes a dry shower.')
      else if (t.waterMade > 0 && t.waterUsed > t.waterMade * .9) (Who.marina, 'Water is nearly used up. One more tower would help.'),
      if (idle > 0) (Who.juniper, '$idle ${idle == 1 ? 'building has' : 'buildings have'} no road to the motorway.'),
      for (final (k, from) in Town.needs) if (t.people >= from && t.served(k) < t.people) (Who.juniper, '${k.label}: serves ${t.served(k)} of ${t.people.floor()} residents. Build or upgrade one.'),
      if (t.smog > .1) (Who.juniper, 'Smoke reaches ${(t.smog * 100).round()}% of our homes. Keep them 4 tiles away from chimneys.'),
      if (t.people > 20 && t.parkJoy < t.people * .5) (Who.juniper, 'People would love another park.'),
      if (t.homes > t.jobs + 8) (Who.juniper, 'There are empty homes because jobs are missing. Add shops or offices.')
      else if (t.homes < t.jobs) (Who.juniper, 'Shops are looking for staff. Build more homes.'),
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: t, builder: (context, _) {
    final tips = _advice, groups = {for (final k in Kind.values) if (t.count(k) > 0) k: t.of(k).toList()..sort((a, b) => a.level - b.level)};
    Widget row(IconData i, Color c, String name, String v, [double? bar, Color? k]) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      Icon(i, color: c, size: 24), const SizedBox(width: 10), Expanded(child: Text(name, style: body(16, ink))),
      if (bar != null) ...[SizedBox(width: 90, child: Bar(bar, color: k ?? leaf)), const SizedBox(width: 10)],
      Text(v, style: head(16).copyWith(fontFeatures: even)),
    ]));
    Color level(int used, int made) => used > made ? brick : used > made * .9 ? const Color(0xFFD98E0A) : leaf;
    double part(num a, num b) => b == 0 ? (a == 0 ? 0 : 1) : a / b;
    return ListView(padding: EdgeInsets.fromLTRB(18, 0, 18, 24 + MediaQuery.paddingOf(context).bottom), children: [
      _box(Column(children: [
        row(Icons.monetization_on_rounded, const Color(0xFFB07310), 'Income a second', t.income.toStringAsFixed(1)),
        row(peopleIcon, leaf, 'Residents', '${t.people.floor()}/${t.homes}', part(t.people, t.homes)),
        row(jobsIcon, const Color(0xFF7A5BB0), 'Jobs filled', '${t.people < t.jobs ? t.people.floor() : t.jobs}/${t.jobs}', part(t.people, t.jobs)),
        row(powerIcon, const Color(0xFFD98E0A), 'Power used', '${t.powerUsed}/${t.powerMade}', part(t.powerUsed, t.powerMade), level(t.powerUsed, t.powerMade)),
        row(waterIcon, sky, 'Water used', '${t.waterUsed}/${t.waterMade}', part(t.waterUsed, t.waterMade), level(t.waterUsed, t.waterMade)),
        row(joyIcon, const Color(0xFFC2557F), 'Happiness', '${t.joy.round()}%', t.joy / 100, t.joy < 35 ? brick : leaf),
      ])),
      _title('Advice'),
      if (tips.isEmpty) Text('All is well. A fine time to grow.', style: body(16)),
      for (final (w, s) in tips) Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [Face(w, size: 44), const SizedBox(width: 10), Expanded(child: Text(s, style: body(15, ink)))])),
      _title('Buildings'),
      if (groups.isEmpty) Text('Nothing built yet.', style: body(16)),
      for (final MapEntry(key: k, value: list) in groups.entries) for (final b in _pick(list)) Padding(padding: const EdgeInsets.only(bottom: 8), child: Press(
        label: '${k.label}, level ${b.level}${list.length > 1 ? ', ${list.where((o) => o.level == b.level).length} of these' : ''}. Show on the map', onTap: () => Navigator.pop(context, b),
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: mist, borderRadius: BorderRadius.circular(16)), child: Row(children: [
          BuildingView(k, level: b.level, look: hash(b.x, b.y) % looks, size: 48),
          const SizedBox(width: 12),
          Expanded(child: Text('${k.label}, level ${b.level}', style: head(16))),
          if (list.where((o) => o.level == b.level).length > 1) Text('×${list.where((o) => o.level == b.level).length}', style: head(16, inkSoft)),
          const Icon(Icons.chevron_right_rounded, color: inkSoft),
        ])))),
    ]);
  });

  /// One building for each level.
  Iterable<Building> _pick(List<Building> list) => {for (final b in list) b.level: b}.values;
}
