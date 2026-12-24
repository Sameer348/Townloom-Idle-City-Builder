import 'package:flutter/material.dart';
import '../legal.dart';
import 'widgets.dart';

class Settings extends StatelessWidget {
  const Settings({super.key, required this.onReset});
  final VoidCallback onReset;
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    return Sheet(title: 'Settings', child: ListenableBuilder(listenable: s, builder: (context, _) {
      Widget sw(String t, String note, bool v, ValueChanged<bool> set) => SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 6), activeTrackColor: leaf, title: Text(t, style: head(18)), subtitle: Text(note, style: body(14)), value: v, onChanged: set);
      Widget link(String t, VoidCallback f, [Color c = ink]) => ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 6), title: Text(t, style: head(18, c)), trailing: const Icon(Icons.chevron_right_rounded, color: inkSoft), onTap: f);
      return Material(type: MaterialType.transparency, child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        sw('Music', 'A tune for the day and one for the night', s.music, (v) => s.music = v),
        sw('Sound effects', 'Building, coins and goals', s.sfx, (v) => s.sfx = v),
        sw('Vibration', 'Small taps when you build', s.buzz, (v) => s.buzz = v),
        sw('Day and night', 'Turn off to keep the sun up', s.nights, (v) => s.nights = v),
        sw('Calm effects', 'No smoke, swaying or bouncing', s.calm, (v) => s.calm = v),
        const Divider(height: 28),
        link('Privacy policy', () => go<void>(context, const Legal('Privacy policy', privacyPolicy))),
        link('Terms of service', () => go<void>(context, const Legal('Terms of service', terms))),
        link('Open source licences', () => showLicensePage(context: context, applicationName: appTitle, applicationVersion: '1.0.0')),
        link('Start a new town', () async {
          final yes = await card<bool>(context, (c) => Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Start a new town?', style: head(24)),
            const SizedBox(height: 8),
            Text('This clears your whole town, your coins and your goals. It cannot be undone.', textAlign: TextAlign.center, style: body(16)),
            const SizedBox(height: 18),
            Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
              Btn('Keep my town', onTap: () => Navigator.pop(c, false)),
              Btn('Clear it', color: brick, onTap: () => Navigator.pop(c, true)),
            ]),
          ]));
          if ((yes ?? false) && context.mounted) {
            onReset();
            Navigator.pop(context);
          }
        }, brick),
      ]));
    }));
  }
}

class Legal extends StatelessWidget {
  const Legal(this.title, this.parts, {super.key});
  final String title;
  final List<(String, String)> parts;
  @override
  Widget build(BuildContext context) => Sheet(title: title, child: SelectionArea(child: ListView(padding: const EdgeInsets.fromLTRB(6, 0, 6, 32), children: [
    Text('Last updated $legalDate', style: body(14)),
    for (final (h, t) in parts) ...[const SizedBox(height: 18), Text(h, style: head(19)), const SizedBox(height: 4), Text(t, style: body(16, ink))],
  ])));
}
