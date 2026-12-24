// Synthesises every sound and tune in the game: dart run tool/audio.dart, then convert day and night to m4a with afconvert
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const rate = 32000;
final rng = Random(5);

void save(String path, List<double> s, {double peak = .8}) {
  final m = s.fold(1e-9, (double a, b) => max(a, b.abs())), d = ByteData(44 + s.length * 2);
  void tag(int o, String t) => [for (var i = 0; i < 4; i++) d.setUint8(o + i, t.codeUnitAt(i))];
  tag(0, 'RIFF'); d.setUint32(4, 36 + s.length * 2, Endian.little); tag(8, 'WAVE'); tag(12, 'fmt ');
  d.setUint32(16, 16, Endian.little); d.setUint16(20, 1, Endian.little); d.setUint16(22, 1, Endian.little);
  d.setUint32(24, rate, Endian.little); d.setUint32(28, rate * 2, Endian.little); d.setUint16(32, 2, Endian.little); d.setUint16(34, 16, Endian.little);
  tag(36, 'data'); d.setUint32(40, s.length * 2, Endian.little);
  for (var i = 0; i < s.length; i++) {
    d.setInt16(44 + i * 2, (s[i] / m * peak * 32767).round(), Endian.little);
  }
  File(path).writeAsBytesSync(d.buffer.asUint8List());
}

/// A tone sliding from [a] to [b] Hz, with optional noise.
List<double> tone(double sec, double a, double b, {double noise = 0, double bright = .3, double decay = 5}) {
  final n = (sec * rate).round();
  var ph = 0.0, lp = 0.0;
  return List.generate(n, (i) {
    final k = i / n;
    ph += 2 * pi * (a * pow(b / a, k)) / rate;
    lp += ((rng.nextDouble() * 2 - 1) - lp) * .35;
    return (sin(ph) + bright * sin(ph * 2) + bright * .4 * sin(ph * 3)) * (1 - noise) * exp(-decay * k) * min(1, i / 90) * min(1, (n - i) / 200) + lp * noise * exp(-decay * k) * min(1, i / 60);
  });
}

List<double> join(List<List<double>> parts, double gap) {
  final step = (gap * rate).round(), out = List.filled(step * (parts.length - 1) + parts.map((p) => p.length).reduce(max), 0.0);
  for (final (i, p) in parts.indexed) {
    for (var k = 0; k < p.length && i * step + k < out.length; k++) {
      out[i * step + k] += p[k];
    }
  }
  return out;
}

double hz(num n) => 440 * pow(2, (n - 69) / 12).toDouble();

class Tune {
  Tune(this.bpm, this.bars) : buf = Float64List((bars * 4 * 60 / bpm * rate).round());
  final double bpm;
  final int bars;
  final Float64List buf;

  void _add(double beat, double sec, double Function(double t, int i) f) {
    final at = (beat * 60 / bpm * rate).round(), n = (sec * rate).round();
    for (var i = 0; i < n; i++) {
      buf[(at + i) % buf.length] += f(i / rate, i); // tails wrap, so the loop has no seam
    }
  }

  void pluck(double beat, num note, double v) {
    final n = (rate / hz(note)).round(), ring = List.generate(n, (_) => rng.nextDouble() * 2 - 1);
    _add(beat, 1.6, (t, i) {
      final a = ring[i % n];
      ring[i % n] = (a + ring[(i + 1) % n]) * .4975;
      return a * v * min(1, (1.6 - t) * 5);
    });
  }

  void flute(double beat, num note, double beats, double v) {
    final len = beats * 60 / bpm, f = hz(note);
    _add(beat, len + .12, (t, i) {
      final env = min(1, t * 14) * (t > len ? max(0, 1 - (t - len) / .12) : 1), p = 2 * pi * f * t + .22 * sin(2 * pi * 5.2 * t) * min(1, t * 3);
      return (sin(p) + .28 * sin(2 * p) + .1 * sin(3 * p) + (rng.nextDouble() - .5) * .05) * env * v;
    });
  }

  void pad(double beat, num note, double beats, double v) {
    final len = beats * 60 / bpm, f = hz(note);
    _add(beat, len + .8, (t, i) {
      final env = min(1, t / .7) * (t > len ? max(0, 1 - (t - len) / .8) : 1);
      return (sin(2 * pi * f * t) + .6 * sin(2 * pi * f * 1.004 * t) + .25 * sin(4 * pi * f * t)) * env * v;
    });
  }

  void bass(double beat, num note, double v) => _add(beat, .55, (t, i) => (sin(2 * pi * hz(note) * t) + .35 * sin(4 * pi * hz(note) * t)) * exp(-5 * t) * min(1, t * 200) * v);
  void drum(double beat, double f, double v) => _add(beat, .3, (t, i) => sin(2 * pi * f * (t + .02 * (1 - exp(-40 * t)))) * exp(-14 * t) * v);
  void shake(double beat, double v) => _add(beat, .07, (t, i) => (rng.nextDouble() * 2 - 1) * exp(-60 * t) * v);
}

/// Each tune: tempo, home note, scale, chord roots by bar, a rhythm for the lead, density of the plucks.
Tune compose(double bpm, int home, List<int> scale, List<int> roots, int seed, {double drums = 1, bool calm = false}) {
  final t = Tune(bpm, 16), r = Random(seed);
  int deg(int d) => home + scale[d % scale.length] + 12 * (d / scale.length).floor();
  const rhythms = [[1.0, .5, .5, 1.0, 1.0], [1.5, .5, 1.0, 1.0], [.5, .5, 1.0, .5, .5, 1.0], [2.0, 1.0, 1.0], [1.0, 1.0, 2.0]];
  // Two short phrases, answered and varied: A A' B A'.
  List<(double, int)> phrase() {
    var d = 5 + r.nextInt(3);
    return [for (var b = 0; b < 4; b++) for (final len in rhythms[b == 3 ? 4 : r.nextInt(calm ? 5 : 4)]) (len, d = (d + const [-2, -1, -1, 1, 1, 2][r.nextInt(6)]).clamp(3, 10))];
  }
  final a = phrase(), b = phrase();
  for (final (part, ph) in [a, a, b, a].indexed) {
    var beat = part * 16.0;
    for (final (i, (len, d)) in ph.indexed) {
      final note = part.isOdd && i > ph.length - 4 ? d - 1 : d;
      if (part != 0 || !calm) t.flute(beat, deg(note) + 12, len * .92, .2);
      beat += len;
    }
  }
  for (var bar = 0; bar < 16; bar++) {
    final root = roots[bar % roots.length], at = bar * 4.0;
    for (final d in const [0, 2, 4]) {
      t.pad(at, deg(root + d), 4, .055);
    }
    for (var e = 0; e < 8; e++) {
      if (calm && e.isOdd && bar.isEven) continue;
      t.pluck(at + e * .5, deg(root + const [0, 2, 4, 5, 4, 2, 5, 4][e]) + 12, e == 0 ? .3 : .2);
    }
    for (final e in calm ? const [0.0, 2.0] : const [0.0, 1.5, 2.0, 3.5]) {
      t.bass(at + e, deg(root) - 12, .38);
    }
    if (drums == 0) continue;
    for (final e in const [0.0, 2.0, 2.5]) {
      t.drum(at + e, 72, .5 * drums);
    }
    for (final e in const [1.0, 3.0]) {
      t.drum(at + e, 165, .26 * drums);
    }
    for (var e = 0; e < 8; e++) {
      t.shake(at + e * .5, (e.isOdd ? .1 : .05) * drums);
    }
  }
  return t;
}

void main() {
  const o = 'assets/audio';
  final sfx = <String, List<double>>{
    'tap': tone(.07, 620, 520, bright: .2, decay: 6),
    'nope': join([tone(.1, 260, 230, bright: .4), tone(.14, 210, 180, bright: .4)], .09),
    'build': join([tone(.12, 210, 110, noise: .6, decay: 8), tone(.12, 230, 120, noise: .6, decay: 8), for (final n in [76, 81]) tone(.4, hz(n), hz(n), bright: .3)], .1),
    'road': tone(.24, 190, 110, noise: .8, bright: .3, decay: 6),
    'coin': join([tone(.18, hz(88), hz(88), bright: .5, decay: 6), tone(.4, hz(93), hz(93), bright: .5, decay: 6)], .07),
    'upgrade': join([for (final n in [69, 73, 76, 81]) tone(.5, hz(n), hz(n), bright: .35, decay: 5)], .07),
    'goal': join([for (final n in [67, 72, 76, 79, 84]) tone(.9, hz(n), hz(n), bright: .4, decay: 4)], .11),
    'demolish': join([tone(.3, 170, 60, noise: .75, decay: 5), tone(.25, 130, 50, noise: .8, decay: 6)], .12),
    'chop': tone(.12, 420, 160, noise: .5, bright: .4, decay: 10),
  };
  Directory(o).createSync(recursive: true);
  sfx.forEach((k, v) => save('$o/$k.wav', v, peak: k == 'tap' ? .45 : .75));
  const major = [0, 2, 4, 5, 7, 9, 11];
  save('$o/day.wav', compose(92, 62, major, [0, 3, 4, 5], 33, drums: .4).buf);
  save('$o/night.wav', compose(76, 57, major, [0, 5, 3, 4], 14, drums: 0, calm: true).buf);
}
