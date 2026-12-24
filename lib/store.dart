import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game/town.dart';

/// Settings and the saved town. Everything stays on this device.
class Store extends ChangeNotifier {
  Store(this._p);
  final SharedPreferences _p;

  Town load() => Town.load(_text('town'));
  String? _text(String k) => _p.get(k) is String ? _p.getString(k) : null;

  /// Seconds since the town was last saved.
  double get since => _p.get('seen') is int ? (DateTime.now().millisecondsSinceEpoch - _p.getInt('seen')!) / 1000 : 0;

  /// Both writes are queued at once, so a reset that follows always wins.
  Future<void> save(Town t) => Future.wait([_p.setInt('seen', DateTime.now().millisecondsSinceEpoch), _p.setString('town', t.save())]);

  Future<void> reset() async {
    await _p.remove('town');
    await _p.remove('seen');
  }

  bool _b(String k, bool d) => _p.get(k) is bool ? _p.getBool(k)! : d;
  void _set(String k, bool v) {
    _p.setBool(k, v).ignore();
    notifyListeners();
  }

  bool get sfx => _b('sfx', true);
  set sfx(bool v) => _set('sfx', v);
  bool get music => _b('music', true);
  set music(bool v) => _set('music', v);
  bool get buzz => _b('buzz', true);
  set buzz(bool v) => _set('buzz', v);

  /// No smoke, swaying or bouncing.
  bool get calm => _b('calm', false);
  set calm(bool v) => _set('calm', v);
  bool get nights => _b('nights', true);
  set nights(bool v) => _set('nights', v);
}
