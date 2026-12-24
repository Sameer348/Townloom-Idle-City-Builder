// Builds the website from the in-game text: dart run tool/site.dart
import 'dart:io';
import 'package:townloom/legal.dart';

const url = 'https://sameer348.github.io/Townloom-Idle-City-Builder/';
const css = '''
@font-face{font-family:Fredoka;src:url(fonts/Fredoka-SemiBold.ttf);font-weight:600;font-display:swap}
@font-face{font-family:Jakarta;src:url(fonts/PlusJakartaSans-500.ttf);font-weight:500;font-display:swap}
*{box-sizing:border-box}html{-webkit-text-size-adjust:100%}
body{margin:0;background:#fff;color:#1e2a4a;font:500 17px/1.6 Jakarta,system-ui,sans-serif}
h1,h2,h3{font-family:Fredoka,system-ui,sans-serif;font-weight:600;line-height:1.1;text-wrap:balance;margin:0 0 12px}
a{color:#1f6f4b}img{display:block;max-width:100%;height:auto}.wrap{max-width:1100px;margin:auto;padding:0 22px}
nav{display:flex;align-items:center;gap:12px;padding:14px 0;font-family:Fredoka;font-size:20px}nav img{width:44px;border-radius:12px}nav span{flex:1}nav a{font-size:17px;color:#1e2a4a;padding:10px 6px}
.hero{background:#8cc96f url(img/day.png) center 62%/cover;min-height:min(86vh,760px);display:flex;flex-direction:column}
.hero nav{width:100%;background:#fff;padding:10px 22px}.hero .card{background:#fff;border-radius:26px;padding:28px 30px;max-width:460px;margin:auto auto 40px 5vw;box-shadow:0 10px 30px #1e2a4a44}
h1{font-size:clamp(42px,6vw,66px)}h1 small{display:block;font-size:.42em;color:#1f7f54;margin-top:8px}.note{font-size:15px;color:#52607f;margin:0}
section{padding:60px 0}h2{font-size:clamp(28px,4.2vw,42px)}p{max-width:62ch}
.time{position:relative;margin-top:26px;border-radius:22px;overflow:hidden}.time .night{position:absolute;inset:0;opacity:var(--n,0)}
.slide{display:flex;align-items:center;gap:14px;margin-top:16px;font-family:Fredoka}.slide input{flex:1;height:44px;accent-color:#1f7f54}
.grow{background:#edf2f7}.steps{display:flex;align-items:end;justify-content:space-between;gap:10px;flex-wrap:wrap;margin-top:20px}.steps figure{margin:0;text-align:center;font-family:Fredoka;width:120px}
.two{display:grid;grid-template-columns:1fr 1fr;gap:40px}.two h3{font-size:22px}
footer{background:#1e2a4a;color:#fff;padding:32px 0}footer a{color:#ffd77a;margin-right:20px}
.text{max-width:720px}.text h2{font-size:23px;margin:30px 0 4px}.text p{margin:.3em 0;overflow-wrap:anywhere}
@media(max-width:760px){.two{grid-template-columns:1fr}.hero .card{margin:auto 16px 22px}section{padding:42px 0}.steps figure{width:28%}}
''';

String page(String title, String about, String body, {String path = ''}) => '''
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>$title</title>
<meta name="description" content="$about"><meta property="og:title" content="$title"><meta property="og:description" content="$about"><meta property="og:image" content="${url}img/share.png"><meta name="twitter:card" content="summary_large_image">
<link rel="canonical" href="$url$path"><link rel="icon" href="img/icon.png"><link rel="stylesheet" href="site.css"></head>
<body>$body<footer><div class="wrap"><p>$appTitle. Free, offline and private.</p><a href="privacy.html">Privacy policy</a><a href="terms.html">Terms of service</a><a href="$supportUrl">Support</a></div></footer></body></html>
''';
const nav = '<nav><img src="img/icon.png" width="256" height="256" alt=""><span>Townloom</span><a href="./">Home</a><a href="privacy.html">Privacy</a></nav>';
String link(String t) => t.replaceAllMapped(RegExp(r'https://\S+'), (m) => '<a href="${m[0]}">${m[0]}</a>');
String legal(String title, List<(String, String)> parts) => '<div class="wrap">$nav</div><section style="padding-top:26px"><div class="wrap text"><h1 style="font-size:44px">$title</h1><p>Last updated $legalDate</p>${[for (final (h, t) in parts) '<h2>$h</h2><p>${link(t)}</p>'].join()}</div></section>';

void main() {
  const steps = [('home1', 'First home'), ('wind1', 'Power'), ('shop2', 'Shops'), ('sawmill1', 'Planks'), ('home3', 'Taller homes'), ('foundry1', 'Steel'), ('home6', 'A skyline')];
  final home = '''
<header class="hero">$nav<div class="card"><h1>Townloom<small>Idle City Builder</small></h1><p>Draw a road from the motorway, build the first homes, and grow a small meadow into a busy city.</p><p class="note">Coming to Google Play and the App Store. No ads, no purchases, no account.</p></div></header>
<section><div class="wrap"><h2>A town that keeps the time</h2><p>Cars stop at junctions, lorries roll in from the motorway and boats sail the river. When the sun sets, the windows light up.</p>
<div class="time"><img src="img/day.png" width="1600" height="900" alt="The city by day, with towers, wind turbines and a river"><img class="night" src="img/night.png" width="1600" height="900" alt=""></div>
<label class="slide">Day<input type="range" min="0" max="100" value="0" aria-label="From day to night" oninput="document.querySelector('.time').style.setProperty('--n',this.value/100)">Night</label></div></section>
<section class="grow"><div class="wrap"><h2>From one house to a skyline</h2><p>Every building has levels. Homes need planks, then stone, then steel, so your town makes them all.</p>
<div class="steps">${[for (final (f, n) in steps) '<figure><img loading="lazy" src="img/$f.png" width="300" height="360" alt="">$n</figure>'].join()}</div></div></section>
<section><div class="wrap two"><div><h3>Busy while you rest</h3><p>Lumberjacks, factories and shops keep working for up to 8 hours while you are away. Come back, collect, and plan the next street.</p></div><div><h3>Neighbours who pay well</h3><p>Fill orders for logs, planks and steel, and sell spare power to the towns nearby.</p></div>
<div><h3>Advisors with opinions</h3><p>Juniper plans, Watts watches the power, Marina guards the water, Oskar runs the forest and Priya makes the deals. They warn you before things run short.</p></div><div><h3>Free and private</h3><p>No ads and nothing to buy. Townloom collects no data and plays without internet. <a href="privacy.html">Read the privacy policy</a>.</p></div></div></section>''';
  Directory('docs/fonts').createSync(recursive: true);
  for (final f in ['Fredoka-SemiBold.ttf', 'PlusJakartaSans-500.ttf', 'OFL.txt']) {
    File('assets/fonts/$f').copySync('docs/fonts/$f');
  }
  File('docs/site.css').writeAsStringSync(css);
  File('docs/index.html').writeAsStringSync(page(appTitle, 'A free offline city building game. Lay roads, grow homes and shops, and run power, water and industry. No ads, no data collected.', home));
  File('docs/privacy.html').writeAsStringSync(page('Privacy policy | $appTitle', 'Townloom collects no data.', legal('Privacy policy', privacyPolicy), path: 'privacy.html'));
  File('docs/terms.html').writeAsStringSync(page('Terms of service | $appTitle', 'Terms for playing Townloom.', legal('Terms of service', terms), path: 'terms.html'));
  File('docs/.nojekyll').writeAsStringSync('');
}
