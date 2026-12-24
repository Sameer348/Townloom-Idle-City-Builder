import 'dart:math';

enum Tab { town, utility, service, industry }

enum Good {
  logs('Logs', 2), planks('Planks', 5), stone('Stone', 6), oil('Oil', 7), fuel('Fuel', 16), steel('Steel', 45), furniture('Furniture', 40);

  const Good(this.label, this.value);
  final String label;
  final int value;
}

/// The ground a building must stand next to.
enum Near { forest, rock, oil, water }

typedef Goods = Map<Good, int>;

enum Kind {
  home('Home', 'A place for new residents to live', Tab.town, 40, max: 6),
  shop('Shop', 'Jobs and steady income', Tab.town, 60, max: 5),
  office('Office', 'Many jobs and strong income', Tab.town, 1500, max: 4, unlock: 120, goods: {Good.stone: 20}),
  wind('Wind turbine', 'Clean power from the breeze', Tab.utility, 80, power: 10, step: 1.12),
  tower('Water tower', 'Fresh water for the taps', Tab.utility, 60, water: 14, step: 1.12),
  gas('Power plant', 'Plenty of power, but smoky', Tab.utility, 700, power: 45, jobs: 8, unlock: 45, dirty: true, step: 1.15),
  pump('River pump', 'Draws a lot of water from the river', Tab.utility, 800, water: 60, power: -4, jobs: 4, unlock: 60, near: Near.water, step: 1.15),
  solar('Solar park', 'Quiet power without smoke', Tab.utility, 3200, power: 60, jobs: 2, unlock: 260, goods: {Good.steel: 5}, step: 1.12),
  nuclear('Nuclear plant', 'Power for a whole region', Tab.utility, 250000, power: 520, water: -30, jobs: 60, unlock: 800, size: 2, goods: {Good.steel: 120, Good.stone: 200}, step: 1.5),
  park('Park', 'Trees, benches and happier people', Tab.service, 90, unlock: 14, joy: 60, step: 1.15),
  school('School', 'Every town needs one after 40 residents', Tab.service, 350, unlock: 35, power: -3, water: -2, jobs: 8, serves: 220, step: 1.4),
  fire('Fire station', 'Keeps the town safe after 80 residents', Tab.service, 600, unlock: 70, power: -3, water: -3, jobs: 8, serves: 320, step: 1.4),
  police('Police station', 'Calm streets after 130 residents', Tab.service, 900, unlock: 110, power: -3, water: -2, jobs: 8, serves: 400, step: 1.4),
  clinic('Clinic', 'Care for everyone after 200 residents', Tab.service, 1600, unlock: 170, power: -5, water: -4, jobs: 14, serves: 500, step: 1.4),
  hall('Town hall', 'The heart of the town: more tax, more storage', Tab.service, 2500, unlock: 100, size: 2, power: -8, water: -4, jobs: 20, only: true, goods: {Good.planks: 60}),
  camp('Lumber camp', 'Base for your lumberjacks', Tab.industry, 120, near: Near.forest, jobs: 2, only: true),
  sawmill('Sawmill', 'Cuts logs into planks', Tab.industry, 180, power: -3, jobs: 6, uses: {Good.logs: 1}, makes: Good.planks, rate: .5),
  depot('Depot', 'Room to store more goods', Tab.industry, 250, jobs: 3, unlock: 14, step: 1.3),
  quarry('Quarry', 'Digs stone out of the hills', Tab.industry, 650, power: -5, jobs: 10, unlock: 60, near: Near.rock, makes: Good.stone, rate: .35, step: 1.4),
  rig('Oil pump', 'Brings up oil south of the river', Tab.industry, 3500, power: -8, jobs: 10, unlock: 220, near: Near.oil, makes: Good.oil, rate: .4, goods: {Good.planks: 60, Good.stone: 40}, step: 1.4),
  refinery('Refinery', 'Turns oil into fuel', Tab.industry, 6000, power: -12, water: -6, jobs: 16, unlock: 240, uses: {Good.oil: 1}, makes: Good.fuel, rate: .3, dirty: true, goods: {Good.stone: 80}, step: 1.5),
  foundry('Steel foundry', 'Melts stone with fuel into steel', Tab.industry, 9000, power: -20, water: -8, jobs: 24, unlock: 250, uses: {Good.stone: 2, Good.fuel: 1}, makes: Good.steel, rate: .15, dirty: true, goods: {Good.stone: 120}, step: 1.5),
  factory('Furniture factory', 'Makes chairs and tables from planks', Tab.industry, 5000, power: -10, jobs: 24, unlock: 300, uses: {Good.planks: 3}, makes: Good.furniture, rate: .18, goods: {Good.stone: 60}, step: 1.5);

  const Kind(this.label, this.blurb, this.tab, this.cost, {
    this.unlock = 0, this.max = 3, this.size = 1, this.power = 0, this.water = 0, this.jobs = 0, this.joy = 0, this.serves = 0, this.step = 1.09,
    this.near, this.uses = const {}, this.makes, this.rate = 0, this.goods = const {}, this.dirty = false, this.only = false});
  final String label, blurb;
  final Tab tab;

  /// Peak population needed before it can be built.
  final int cost, unlock, max, size, power, water, jobs, joy, serves;

  /// Each further copy costs this much more.
  final double step, rate;
  final Near? near;
  final Goods uses, goods;
  final Good? makes;
  final bool dirty;

  /// Only one per town.
  final bool only;

  bool get grows => this == home || this == shop || this == office;
  static double _lift(int lv) => const [1.0, 1.8, 3.0][min(lv, 3) - 1];

  int homes(int lv) => this == home ? const [4, 8, 14, 24, 40, 64][lv - 1] : 0;
  int jobsAt(int lv) => switch (this) { shop => const [4, 8, 14, 22, 34][lv - 1], office => const [12, 24, 40, 64][lv - 1], _ => (jobs * _lift(lv)).round() };

  /// Coins a second with a full staff.
  double income(int lv) => switch (this) { shop => const [1.6, 3.6, 7.0, 13.0, 22.0][lv - 1], office => const [7.0, 16.0, 30.0, 55.0][lv - 1], _ => 0 };

  /// Above zero makes, below zero uses.
  int powerAt(int lv) => switch (this) { home => -const [1, 2, 3, 5, 8, 12][lv - 1], shop => -const [1, 2, 4, 7, 11][lv - 1], office => -const [5, 9, 15, 24][lv - 1], _ => (power * _lift(lv)).round() };
  int waterAt(int lv) => switch (this) { home => -const [1, 2, 3, 5, 7, 10][lv - 1], shop => -const [1, 1, 2, 4, 6][lv - 1], office => -const [2, 4, 7, 12][lv - 1], _ => (water * _lift(lv)).round() };
  int joyAt(int lv) => (joy * _lift(lv)).round();
  int servesAt(int lv) => (serves * _lift(lv)).round();
  /// Extra room for each kind of goods.
  int storeAt(int lv) => switch (this) { depot => const [150, 300, 500][lv - 1], hall => 200 * lv, _ => 0 };
  double rateAt(int lv) => rate * _lift(lv);

  /// Coins and goods to go from [lv] to the next level.
  (int, Goods) upgrade(int lv) => switch (this) {
    home => (const [110, 420, 1800, 9000, 40000][lv - 1], const <Goods>[{Good.planks: 8}, {Good.planks: 25}, {Good.planks: 50, Good.stone: 25}, {Good.planks: 90, Good.stone: 60, Good.steel: 10}, {Good.planks: 150, Good.stone: 100, Good.steel: 25, Good.furniture: 30}][lv - 1]),
    shop => (const [190, 750, 3500, 18000][lv - 1], const <Goods>[{Good.planks: 10}, {Good.planks: 30, Good.stone: 15}, {Good.planks: 60, Good.stone: 45, Good.furniture: 8}, {Good.planks: 110, Good.stone: 90, Good.steel: 20, Good.furniture: 20}][lv - 1]),
    office => (const [4000, 16000, 60000][lv - 1], const <Goods>[{Good.stone: 45, Good.planks: 40}, {Good.stone: 90, Good.steel: 18, Good.furniture: 15}, {Good.stone: 160, Good.steel: 45, Good.furniture: 40}][lv - 1]),
    _ => ((cost * (lv == 1 ? 1.8 : 4.5)).round(), {Good.planks: min(150, (12 + cost / 60).round() * lv), if (lv > 1) Good.stone: min(150, (10 + cost / 60).round())}),
  };
}
