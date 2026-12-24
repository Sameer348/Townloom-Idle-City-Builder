import 'kinds.dart';
import 'town.dart';

/// The people who help the mayor.
enum Who {
  juniper('Juniper', 'Town planner'), watts('Watts', 'Electrician'), marina('Marina', 'Water chief'), oskar('Oskar', 'Head lumberjack'), priya('Priya', 'Trader');

  const Who(this.label, this.job);
  final String label, job;
}

class Goal {
  const Goal(this.who, this.title, this.say, this.need, this.reward, this.have, {this.kind});
  final Who who;
  final String title, say;
  final int need, reward;
  final int Function(Town t) have;

  /// What to open in the build list; null when the goal is not about building.
  final Kind? kind;
}

Goal _build(Who w, Kind k, int n, String title, String say, int reward) => Goal(w, title, say, n, reward, (t) => t.of(k).where((b) => b.linked).length, kind: k);
Goal _people(int n, String title, String say, int reward) => Goal(Who.juniper, title, say, n, reward, (t) => t.peak);
Goal _level(Kind k, int lv, int n, String title, String say, int reward) => Goal(Who.juniper, title, say, n, reward, (t) => t.of(k).where((b) => b.level >= lv).length);
Goal _far(Who w, String title, String say, int need, int reward, int Function(Town) have) => Goal(w, title, say, need, reward, have);

final goals = [
  Goal(Who.juniper, 'Lay 5 road tiles', 'Welcome, Mayor! Start at the motorway and draw a road into the meadow.', 5, 60, (t) => t.linked.length),
  _build(Who.juniper, Kind.home, 2, 'Build 2 homes', 'The first families are on their way. Put two homes beside the road.', 90),
  _build(Who.watts, Kind.wind, 1, 'Build a wind turbine', 'Watts here. Nice homes, but the kettles are cold. One turbine will do it.', 80),
  _build(Who.marina, Kind.tower, 1, 'Build a water tower', 'And no water in the taps yet! Give me a tower and I will sort it out.', 80),
  _build(Who.juniper, Kind.shop, 1, 'Open a shop', 'People need jobs. A shop pays wages and pays you too.', 120),
  _people(12, 'Reach 12 residents', 'More homes and a second shop will bring more people in.', 150),
  _build(Who.oskar, Kind.camp, 1, 'Set up a lumber camp', 'Oskar, at your service. Run a road to the forest and build me a camp beside the trees.', 140),
  _far(Who.oskar, 'Hire a second lumberjack', 'I cannot swing two axes at once. Tap the camp and hire some help.', 2, 120, (t) => t.jacks),
  _build(Who.oskar, Kind.sawmill, 1, 'Build a sawmill', 'Logs are good. Planks are better. A sawmill cuts them for us.', 200),
  _level(Kind.home, 2, 2, 'Upgrade 2 homes', 'Tap a home to upgrade it. Bigger homes hold more people.', 220),
  _build(Who.juniper, Kind.park, 1, 'Plant a park', 'Happy people work better and pay more tax. Let us give them some green.', 200),
  _far(Who.priya, 'Deliver an order', 'Priya, trader. Our neighbours pay well for logs and planks. Look under Trade.', 1, 250, (t) => t.delivered),
  _people(40, 'Reach 40 residents', 'We are nearly a proper village now.', 350),
  _build(Who.juniper, Kind.school, 1, 'Build a school', 'There are children in town, and they have started to form opinions.', 450),
  _level(Kind.shop, 2, 2, 'Upgrade 2 shops', 'Bigger shops hire more people and earn more.', 400),
  _build(Who.oskar, Kind.quarry, 1, 'Open the quarry', 'There is good stone in the hills to the east. Taller houses will need it.', 700),
  _build(Who.juniper, Kind.fire, 1, 'Build a fire station', 'Someone tried to toast marshmallows indoors. We need a fire crew.', 700),
  _people(100, 'Reach 100 residents', 'At one hundred residents you may open a town hall!', 1000),
  _build(Who.juniper, Kind.hall, 1, 'Open the town hall', 'Pick a fine spot, Mayor. This is your office.', 1800),
  _build(Who.juniper, Kind.police, 1, 'Build a police station', 'Three bicycles and one garden gnome are missing. People ask for police.', 1200),
  _build(Who.juniper, Kind.office, 1, 'Build an office', 'Clever companies want to move here. Give them a desk.', 2200),
  _people(200, 'Reach 200 residents', 'Look at those streets! Keep the homes growing.', 2500),
  _build(Who.juniper, Kind.clinic, 1, 'Build a clinic', 'Two hundred people, and one of them always has a cold.', 2000),
  _build(Who.watts, Kind.rig, 1, 'Pump oil across the river', 'There is oil south of the river. You will need a bridge to reach it.', 4000),
  _build(Who.watts, Kind.refinery, 1, 'Build a refinery', 'Raw oil is no use to the foundry. Refine it, but keep it away from homes.', 5000),
  _build(Who.oskar, Kind.foundry, 1, 'Build a steel foundry', 'Stone and fuel make steel, and steel makes towers.', 7000),
  _build(Who.oskar, Kind.factory, 1, 'Build a furniture factory', 'All those planks, and nobody has a decent chair.', 6000),
  _far(Who.priya, 'Deliver 12 orders', 'The neighbours are talking about you. Keep the lorries rolling.', 12, 6000, (t) => t.delivered),
  _build(Who.watts, Kind.solar, 2, 'Build 2 solar parks', 'Power without the smoke. My lungs thank you.', 8000),
  _people(500, 'Reach 500 residents', 'Half a thousand! I had to buy a bigger map.', 12000),
  _level(Kind.home, 5, 3, 'Raise 3 homes to level 5', 'Time for a skyline.', 15000),
  _far(Who.watts, 'Sell power to the neighbours', 'We make more than we use. Turn on power sales under Trade.', 1, 8000, (t) => t.selling && t.sparePower > 0 ? 1 : 0),
  _people(1000, 'Reach 1000 residents', 'One thousand people call this place home.', 40000),
  _build(Who.watts, Kind.nuclear, 1, 'Build a nuclear plant', 'The big one. I have ironed my shirt for this.', 60000),
  _level(Kind.home, 6, 5, 'Raise 5 homes to level 6', 'The tallest homes in the region.', 80000),
  _people(2000, 'Reach 2000 residents', 'You did it, Mayor. From one road to a real city.', 200000),
];
