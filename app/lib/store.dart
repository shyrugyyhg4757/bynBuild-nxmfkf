import 'package:shared_preferences/shared_preferences.dart';

/// Persistent storage (same keys/logic as the original game).
class S {
  static SharedPreferences? _p;
  static final Map<String, Object> _m = {};

  static Future<void> init() async {
    try {
      _p = await SharedPreferences.getInstance();
    } catch (_) {}
  }

  static int i(String k, [int d = 0]) {
    final v = _m[k];
    if (v is int) return v;
    try {
      return _p?.getInt('bb_$k') ?? d;
    } catch (_) {
      return d;
    }
  }

  static void setI(String k, int v) {
    _m[k] = v;
    try {
      _p?.setInt('bb_$k', v);
    } catch (_) {}
  }

  static bool b(String k, [bool d = true]) => i(k, d ? 1 : 0) == 1;
  static void setB(String k, bool v) => setI(k, v ? 1 : 0);

  static String s(String k, [String d = '']) {
    final v = _m[k];
    if (v is String) return v;
    try {
      return _p?.getString('bb_$k') ?? d;
    } catch (_) {
      return d;
    }
  }

  static void setS(String k, String v) {
    _m[k] = v;
    try {
      _p?.setString('bb_$k', v);
    } catch (_) {}
  }

  static void clear() {
    _m.clear();
    try {
      _p?.clear();
    } catch (_) {}
  }

  static int get level => i('xp') ~/ 200 + 1;
}

class Weapon {
  final String id, name, rarity, tag;
  final int num, price, mag;
  final double cd, reload;
  const Weapon(this.id, this.num, this.name, this.rarity, this.price, this.mag,
      this.cd, this.reload, this.tag);
}

const weapons = <Weapon>[
  Weapon('pistol', 2, 'المسدس التكتيكي', 'أساسي', 0, 8, 0.13, 0.85, ''),
  Weapon('smg', 3, 'رشاش خفيف SMG', 'عادي', 600, 16, 0.08, 1.0, 'باور أب'),
  Weapon('shotgun', 4, 'شوزن تكتيكي', 'نادر', 950, 6, 0.28, 1.1, ''),
  Weapon('rifle', 5, 'بندقية هجومية', 'نادر', 1400, 14, 0.095, 1.05, 'قوي'),
  Weapon('sniper', 6, 'قناصة تكتيكية', 'أسطوري', 2000, 5, 0.34, 1.15, 'دقة عالية'),
  Weapon('rpg', 7, 'قاذف صواريخ RPG', 'خرافي', 3000, 3, 0.48, 1.35, 'تفجير'),
];

Weapon weaponOf(String id) =>
    weapons.firstWhere((w) => w.id == id, orElse: () => weapons[0]);
bool ownsWeapon(String id) => id == 'pistol' || S.i('own_$id') == 1;
String selectedWeaponId() => S.s('weapon', 'pistol');
