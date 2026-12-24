# Townloom: Idle City Builder

A free, offline city builder for Android and iOS, made with Flutter. All art is drawn in code; there are no ads, purchases or data collection.

Website and privacy policy: https://sameer348.github.io/Townloom-Idle-City-Builder/

![Townloom](store/feature_graphic_1024x500.png)

## Layout

- `lib/game/` the simulation: buildings, economy, goals. No drawing, no storage.
- `lib/city/` isometric art, sprites, traffic and the map painter.
- `lib/ui/` the screens. `lib/legal.dart` holds the privacy policy and terms for both the app and the website.

## Commands

```bash
flutter test                                    # rules, screens, and a bot that finishes every goal
flutter test tool/art.dart                      # icons, banner and website pictures
flutter test tool/shots.dart                    # store screenshots
python3 tool/flatten.py                         # removes alpha, which the stores refuse
dart run tool/site.dart                         # website in docs/
flutter run --profile -t tool/demo.dart         # plays by itself on a phone and prints frame times
```

Release signing reads `android/key.properties`, which is not in git.
