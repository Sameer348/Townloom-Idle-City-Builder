import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'store.dart';

const sounds = ['tap', 'nope', 'build', 'road', 'coin', 'upgrade', 'goal', 'demolish', 'chop'];

/// All sound and vibration. Best effort: a device without audio still works.
class Sound {
  Sound(this.store) {
    store.addListener(_refresh);
  }
  final Store store;
  final _pools = <String, AudioPool>{};
  AudioPlayer? _music;
  String? _want, _track;
  bool _away = false;

  Future<void> init() async {
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(respectSilence: true, focus: AudioContextConfigFocus.mixWithOthers).build());
      _music = AudioPlayer();
      await _music!.setReleaseMode(ReleaseMode.loop);
      _refresh();
      for (final n in sounds) {
        _pools[n] = await AudioPool.createFromAsset(path: 'audio/$n.wav', maxPlayers: 2);
      }
    } on Object {
      _music = null; // no audio hardware
    }
  }

  void play(String name, [double volume = .7]) {
    if (store.sfx && !_away) _pools[name]?.start(volume: volume).ignore();
  }

  void buzz({bool strong = false}) {
    if (store.buzz) (strong ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact()).ignore();
  }

  void music(String track) {
    _want = track;
    _refresh();
  }

  /// Quiet while the game is in the background.
  void away(bool v) {
    _away = v;
    _refresh();
  }

  Future<void> _refresh() async {
    final now = store.music && !_away ? _want : null;
    if (now == _track || _music == null) return;
    _track = now;
    try {
      await _music!.stop();
      if (now != null && now == _track) await _music!.play(AssetSource('audio/$now.m4a'), volume: .45);
    } on Object {
      // Music is optional.
    }
  }
}
