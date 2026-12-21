import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'media.dart';
import 'store.dart';
import 'ui.dart';

class _Box {
  double x, y, vx, vy, rot, vrot;
  int type, value;
  _Box(this.x, this.y, this.vx, this.vy, this.rot, this.vrot, this.type, this.value);
}

class _Bullet {
  double x, y, vx, vy;
  bool rpg;
  double ang;
  _Bullet(this.x, this.y, this.vx, this.vy, this.rpg, this.ang);
}

class _Shard {
  double x, y, vx, vy, rot, vrot, s, life;
  Color c;
  _Shard(this.x, this.y, this.vx, this.vy, this.rot, this.vrot, this.s, this.life, this.c);
}

class _Part {
  double x, y, vx, vy, life, r;
  Color c;
  _Part(this.x, this.y, this.vx, this.vy, this.life, this.r, this.c);
}

class _Smoke {
  double x, y, vx, vy, life, r;
  _Smoke(this.x, this.y, this.vx, this.vy, this.life, this.r);
}

class _Wave {
  double x, y, r, life, max;
  Color c;
  _Wave(this.x, this.y, this.r, this.life, this.max, this.c);
}

class _Float {
  double x, y, life;
  String t;
  Color c;
  _Float(this.x, this.y, this.t, this.c, this.life);
}

class _Rp extends ChangeNotifier {
  void ping() => notifyListeners();
}

const _tut0 = 'حرّك المؤشر بإصبعك الأول، واضغط بإصبعك الثاني لإطلاق النار';
const _tut1 = 'هذا صندوق أحمر خطير! اتركه يسقط دون إطلاق';
const _tut2 = 'هذا صندوق السكوب الأزرق! أطلق عليه لتفجير كل شيء';

class GameScreen extends StatefulWidget {
  final bool hard, tut;
  final VoidCallback onExit;
  final void Function(String mode) onMusic;
  const GameScreen(
      {super.key, required this.hard, required this.tut, required this.onExit, required this.onMusic});
  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  final _rnd = Random();
  late final Ticker _tk;
  final _rp = _Rp();
  Duration _lastT = Duration.zero;

  double W = 0, H = 0;
  bool _sized = false;

  // settings cache
  int ctl = 1, side = 1;
  double sensK = 1;
  bool inv = false, crossOn = true, shakeOn = true, hapticsOn = true;
  bool get isRight => side == 2;

  // state
  List<_Box> boxes = [];
  List<_Bullet> bullets = [];
  List<_Shard> shards = [];
  List<_Part> parts = [];
  List<_Smoke> smokes = [];
  List<_Wave> waves = [];
  List<_Float> floats = [];

  bool over = false, paused = false, choosing = false, tDone = false;
  int lives = 3, score = 0, ammo = 8, combo = 0, gc = 0, crysRound = 0, hits = 0, shots = 0;
  int tPhase = 0, tHits = 0;
  double comboT = 0, clock = 0, spawnT = 0.5, shakeT = 0, flashT = 0, coinPopT = 0;
  double recoilT = 0, muzzleT = 0, tapT = 0, cd = 0, reloadT = 0, doneT = 0;
  double gunAngle = 0, ax = 0, ay = 0;
  bool weaponSpawned = false, fireHeld = false;
  Weapon curW = weapons[0];
  String banner = '';
  String _mode = 'game';
  bool newBest = false;
  int gainedCoins = 0, totalCoins = 0, bestNow = 0;
  final ValueNotifier<double> overT = ValueNotifier(0);

  int? _aimPtr, _firePtr;
  Offset _lastAim = Offset.zero;

  bool get tut => widget.tut;
  bool get hard => widget.hard;

  @override
  void initState() {
    super.initState();
    _tk = createTicker(_onTick)..start();
    _start();
  }

  @override
  void dispose() {
    _tk.dispose();
    _rp.dispose();
    overT.dispose();
    super.dispose();
  }

  void _start() {
    ctl = S.i('ctl', 1);
    side = S.i('side', 1);
    inv = S.b('inv', false);
    crossOn = S.b('crosshair');
    shakeOn = S.b('shake');
    hapticsOn = S.b('haptics');
    sensK = (0.85 + 0.35 * S.i('sens', 3)) * (inv ? -1 : 1);
    boxes = [];
    bullets = [];
    shards = [];
    parts = [];
    smokes = [];
    waves = [];
    floats = [];
    over = false;
    paused = false;
    choosing = false;
    tDone = false;
    lives = 3;
    score = 0;
    combo = 0;
    gc = 0;
    crysRound = 0;
    hits = 0;
    shots = 0;
    tPhase = 0;
    tHits = 0;
    comboT = 0;
    clock = 0;
    spawnT = tut ? 0.65 : 0.5;
    shakeT = 0;
    flashT = 0;
    coinPopT = 0;
    recoilT = 0;
    muzzleT = 0;
    tapT = 0;
    cd = 0;
    reloadT = 0;
    doneT = 0;
    weaponSpawned = false;
    fireHeld = false;
    curW = weapons[0];
    ammo = curW.mag;
    banner = tut ? _tut0 : '';
    newBest = false;
    overT.value = 0;
    _aimPtr = null;
    _firePtr = null;
    _mode = 'game';
    _aimReady = false;
    widget.onMusic('game');
  }

  bool _aimReady = false;

  // ------------------------------------------------------------ geometry
  double get bs => max(48.0, min(72.0, (H * (hard ? 0.13 : 0.165)).roundToDouble()));
  double get G => 640 * (hard ? 1.28 : 1.0) * (1 + min(score / 70, 0.65));
  double get floorY => H - 12;
  double get GX => W * (isRight ? 0.76 : 0.24);
  double get GY => H * 0.39;
  double get zl => isRight ? W * 0.06 : W * 0.36;
  double get zr => isRight ? W * 0.64 : W * 0.94;

  double _sizeOf(_Box b) => b.type == 8 ? bs * 1.18 : bs;

  // ------------------------------------------------------------ pause/back
  void pauseGame() {
    if (over || choosing || paused) return;
    setState(() => paused = true);
  }

  bool handleBack() {
    if (choosing) return true;
    if (over) {
      widget.onExit();
      return true;
    }
    setState(() => paused = !paused);
    return true;
  }

  // ------------------------------------------------------------ helpers
  void buzz([bool strong = false]) {
    if (!hapticsOn) return;
    try {
      strong ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
    } catch (_) {}
  }

  void say(String s) => banner = s;

  void addFloat(double x, double y, String t, Color c) =>
      floats.add(_Float(x, y, t, c, 1.0));

  void addCoins(int n) {
    if (n <= 0) return;
    gc += n;
    coinPopT = 0.22;
  }

  // ------------------------------------------------------------ spawning
  int _pick() {
    final r = _rnd.nextDouble();
    final dc = 0.22 + min(score / 110, 0.18);
    if (r < 0.08) return 3;
    if (r < 0.14 && lives < 3) return 4;
    if (r < 0.22) return 5;
    if (r < 0.38 || (ammo <= 2 && r < 0.58)) return 7;
    if (r < 0.38 + dc) return 1;
    if (r < 0.68 + dc) return 2;
    return 0;
  }

  void _spawn(int type) {
    final sz = type == 8 ? bs * 1.18 : bs;
    double x = zl + sz / 2 + _rnd.nextDouble() * max(1.0, (zr - zl - sz));
    for (int a = 0; a < 8; a++) {
      final cx = zl + sz / 2 + _rnd.nextDouble() * max(1.0, (zr - zl - sz));
      bool ok = true;
      for (final o in boxes) {
        if (o.y > H * 0.5 && (o.x - cx).abs() < bs * 1.75) {
          ok = false;
          break;
        }
      }
      x = cx;
      if (ok) break;
    }
    final vx = (_rnd.nextBool() ? 1 : -1) * (28 + _rnd.nextDouble() * 75);
    final vy = -sqrt(2 * G * H * (0.56 + 0.14 * _rnd.nextDouble()));
    const vals = [10, 20, 30, 40, 50];
    boxes.add(_Box(x, floorY - sz / 2, vx, vy, (_rnd.nextDouble() - .5) * .2,
        (_rnd.nextDouble() - .5) * 1.0, type, type == 2 ? vals[_rnd.nextInt(5)] : 0));
  }

  // ------------------------------------------------------------ fx
  void _shatter(double x, double y, Color c1, Color c2) {
    for (int i = 0; i < 9; i++) {
      final a = i / 9 * 2 * pi + _rnd.nextDouble() * 0.4;
      final sp = 120 + _rnd.nextDouble() * 210;
      shards.add(_Shard(x, y, cos(a) * sp, sin(a) * sp - 95, _rnd.nextDouble() * 6,
          (_rnd.nextDouble() - .5) * 12, bs * 0.38, 0.65, i.isEven ? c1 : c2));
    }
    for (int i = 0; i < 14; i++) {
      final a = _rnd.nextDouble() * 2 * pi;
      final sp = 80 + _rnd.nextDouble() * 220;
      parts.add(_Part(x, y, cos(a) * sp, sin(a) * sp, 0.52, 2 + _rnd.nextDouble() * 3, c2));
    }
  }

  (Color, Color) _colsOf(int t) {
    switch (t) {
      case 1:
        return (const Color(0xFFF87171), const Color(0xFF991B1B));
      case 2:
        return (const Color(0xFFFDE047), const Color(0xFFCA8A04));
      case 3:
        return (const Color(0xFF94A3B8), const Color(0xFF38BDF8));
      case 4:
        return (const Color(0xFFF1F5F9), const Color(0xFF22C55E));
      case 5:
        return (const Color(0xFFA78BFA), const Color(0xFF4C1D95));
      case 7:
        return (const Color(0xFF84CC16), const Color(0xFFFACC15));
      case 8:
        return (const Color(0xFF38BDF8), const Color(0xFF0C4A6E));
      default:
        return (const Color(0xFFD9A05B), const Color(0xFF8B5A2B));
    }
  }

  void _shatterBox(_Box b) {
    final c = _colsOf(b.type);
    _shatter(b.x, b.y, c.$1, c.$2);
  }

  // ------------------------------------------------------------ rules
  void _lose() {
    buzz(true);
    Sfx.danger();
    shakeT = 0.4;
    if (tut) return;
    lives = max(0, lives - 1);
    if (lives <= 0) _endGame();
  }

  void _land(_Box b) {
    final t = b.type;
    if (t == 1) {
      if (tut && tPhase == 1) {
        say('أحسنت! تركت الصندوق الأحمر الخطير يسقط بأمان');
        tPhase = 2;
        spawnT = 0.7;
      }
      return;
    }
    if (t == 2 || t == 3 || t == 4 || t == 5 || t == 7 || t == 8) {
      if (tut && t == 3) spawnT = 0.7;
      return;
    }
    if (tut) {
      say('سقط الصندوق! في اللعبة الحقيقية تخسر محاولة من 3');
      shakeT = 0.2;
    } else {
      _lose();
    }
  }

  void _hitBox(_Box b) {
    boxes.remove(b);
    hits++;
    final x = b.x, y = b.y;
    _shatterBox(b);
    waves.add(_Wave(x, y, bs * 0.3, 0.4, bs * 1.3, Colors.white));
    switch (b.type) {
      case 1:
        Sfx.shatter(false);
        addFloat(x, y - 20, 'خطر!', cRed);
        _lose();
        if (tut) say('أصبت الصندوق الأحمر الخطير! اتركه يسقط دون إطلاق.');
        break;
      case 3:
        Sfx.shatter(true);
        shakeT = 0.55;
        flashT = 0.28;
        buzz(true);
        int others = 0, goldPay = 0, vaults = 0;
        for (final o in List<_Box>.of(boxes)) {
          others++;
          if (o.type == 2) goldPay += o.value;
          if (o.type == 5) vaults++;
          _shatterBox(o);
        }
        boxes.clear();
        score += 5 + 2 * others;
        addCoins(goldPay);
        final cg3 = 1 + _rnd.nextInt(2);
        crysRound += cg3 + vaults;
        combo += 3;
        comboT = 4.0;
        waves.add(_Wave(x, y, bs * 0.4, 0.5, max(W, H) * 0.6, cCyan));
        addFloat(x, y - 24,
            'انفجار!${goldPay > 0 ? '  +$goldPay\$' : ''}  +${cg3 + vaults} جوهرة', cGold);
        if (tut && tPhase == 2) {
          say('ممتاز! اختر الآن مكان السلاح');
          tDone = true;
          doneT = 1.5;
        }
        break;
      case 4:
        Sfx.shatter(false);
        if (lives < 3) {
          lives++;
          addFloat(x, y - 20, '+1 محاولة', cGreen);
        } else {
          addCoins(15);
          score += 3;
          addFloat(x, y - 20, '+15\$', cGold);
        }
        combo++;
        comboT = 3.2;
        break;
      case 5:
        Sfx.shatter(false);
        final cg5 = 1 + _rnd.nextInt(2);
        crysRound += cg5;
        score += 2;
        addFloat(x, y - 20, '+$cg5 جوهرة', const Color(0xFFC4B5FD));
        break;
      case 7:
        Sfx.shatter(false);
        ammo = curW.mag;
        reloadT = 0;
        score += 1;
        addFloat(x, y - 20, 'ذخيرة كاملة', const Color(0xFFBEF264));
        break;
      case 8:
        Sfx.shatter(false);
        curW = weaponOf(selectedWeaponId());
        ammo = curW.mag;
        reloadT = 0;
        score += 3;
        combo += 2;
        comboT = 3.2;
        addFloat(x, y - 20, 'حصلت على ${curW.name}!', cCyan);
        break;
      default:
        Sfx.shatter(false);
        if (b.type == 2) {
          score += 2;
          addCoins(b.value);
          addFloat(x, y - 20, '+${b.value}\$', cGold);
        } else {
          score += 1;
          addFloat(x, y - 20, '+1', Colors.white);
        }
        combo++;
        comboT = 3.2;
        if (tut && tPhase == 0) {
          tHits++;
          if (tHits >= 2) {
            tPhase = 1;
            spawnT = 0.7;
            say('ممتاز! الآن تجنب الصندوق الأحمر الخطير القادم');
          }
        }
    }
  }

  void _rpgBlast(double x, double y) {
    Sfx.shatter(true);
    shakeT = 0.6;
    flashT = 0.25;
    buzz(true);
    int n = 0, gold = 0;
    for (final o in List<_Box>.of(boxes)) {
      n++;
      if (o.type == 2) gold += o.value;
      _shatterBox(o);
    }
    boxes.clear();
    score += 2 * n;
    hits++;
    addCoins(gold);
    waves.add(_Wave(x, y, bs * 0.4, 0.5, max(W, H) * 0.55, const Color(0xFFF97316)));
    addFloat(x, y - 24, gold > 0 ? 'انفجار RPG! +$gold\$' : 'انفجار RPG!', const Color(0xFFFB923C));
  }

  // ------------------------------------------------------------ shooting
  void _shoot() {
    if (over || paused || choosing || tDone || ammo <= 0 || reloadT > 0 || cd > 0) return;
    final w = curW;
    final sp = w.id == 'sniper' ? 2400.0 : (w.id == 'rpg' ? 980.0 : 1650.0);
    final a = gunAngle;
    final tx = GX + cos(a) * 56, ty = GY + sin(a) * 56;
    final spreads = w.id == 'shotgun' ? const [-0.12, 0.0, 0.12] : const [0.0];
    for (final s in spreads) {
      final aa = a + s;
      bullets.add(_Bullet(tx, ty, cos(aa) * sp, sin(aa) * sp, w.id == 'rpg', aa));
    }
    for (int i = 0; i < 6; i++) {
      smokes.add(_Smoke(tx, ty, cos(a) * 40 + (_rnd.nextDouble() - .5) * 60,
          sin(a) * 40 + (_rnd.nextDouble() - .5) * 60 - 20, 0.8, 6 + _rnd.nextDouble() * 6));
    }
    for (int i = 0; i < 5; i++) {
      final aa = a + (_rnd.nextDouble() - .5) * 0.9;
      final v = 120 + _rnd.nextDouble() * 220;
      parts.add(_Part(tx, ty, cos(aa) * v, sin(aa) * v, 0.3, 1.5 + _rnd.nextDouble() * 1.5, Colors.white));
    }
    ammo--;
    shots++;
    cd = w.cd;
    recoilT = 0.09;
    muzzleT = 0.075;
    Sfx.shoot();
    if (ammo == 0) {
      if (!tut) {
        addFloat(GX, GY - 90, 'خلصت الطلقات! خسرت', cRed);
        Sfx.danger();
        lives = 0;
        _endGame();
      } else {
        reloadT = w.reload;
      }
    }
  }

  void _endGame() {
    if (over) return;
    over = true;
    fireHeld = false;
    final key = hard ? 'bestH' : 'bestC';
    final before = S.i(key);
    newBest = score > before && score > 0;
    final c0 = S.i('coins');
    S.setI('coins', c0 + gc);
    S.setI('crystals', S.i('crystals') + crysRound);
    S.setI('xp', S.i('xp') + score * 8);
    S.setI('games', S.i('games') + 1);
    S.setI('hits', S.i('hits') + hits);
    S.setI('shots', S.i('shots') + shots);
    if (score > before) S.setI(key, score);
    gainedCoins = gc;
    totalCoins = c0 + gc;
    bestNow = max(before, score);
    overT.value = 0;
    widget.onMusic('menu');
    setState(() {});
  }

  // ------------------------------------------------------------ update
  void _onTick(Duration d) {
    double dt = ((d - _lastT).inMicroseconds / 1e6).clamp(0.0, 0.033).toDouble();
    _lastT = d;
    if (!_sized) return;
    _update(dt);
    _rp.ping();
  }

  void _fx(double dt) {
    for (final s in shards) {
      s.vy += 900 * dt;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.rot += s.vrot * dt;
      s.life -= dt;
    }
    shards.removeWhere((s) => s.life <= 0);
    for (final p in parts) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vx *= (1 - 2.2 * dt).clamp(0.0, 1.0);
      p.vy *= (1 - 2.2 * dt).clamp(0.0, 1.0);
      p.life -= dt;
    }
    parts.removeWhere((p) => p.life <= 0);
    for (final s in smokes) {
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.r += 22 * dt;
      s.life -= dt;
    }
    smokes.removeWhere((s) => s.life <= 0);
    for (final w in waves) {
      w.life -= dt;
      w.r += (w.max - w.r) * min(1.0, dt * 7);
    }
    waves.removeWhere((w) => w.life <= 0);
    for (final f in floats) {
      f.y -= 48 * dt;
      f.life -= dt;
    }
    floats.removeWhere((f) => f.life <= 0);
  }

  void _update(double dt) {
    if (over) {
      _fx(dt);
      if (overT.value < 1.6) overT.value += dt;
      shakeT = max(0, shakeT - dt);
      return;
    }
    if (paused || choosing) return;

    clock += dt;
    shakeT = max(0, shakeT - dt);
    flashT = max(0, flashT - dt);
    coinPopT = max(0, coinPopT - dt);
    recoilT = max(0, recoilT - dt);
    muzzleT = max(0, muzzleT - dt);
    tapT = max(0, tapT - dt);
    cd = max(0, cd - dt);
    if (reloadT > 0) {
      reloadT -= dt;
      if (reloadT <= 0) {
        reloadT = 0;
        ammo = curW.mag;
      }
    }
    if (comboT > 0) {
      comboT -= dt;
      if (comboT <= 0) combo = 0;
    }
    final m = combo >= 4 ? 'hype' : 'game';
    if (m != _mode) {
      _mode = m;
      widget.onMusic(m);
    }

    // aim
    final target = atan2(ay - GY, ax - GX);
    var df = target - gunAngle;
    while (df > pi) df -= 2 * pi;
    while (df < -pi) df += 2 * pi;
    gunAngle += df * 0.28;

    if (fireHeld) _shoot();

    if (tDone) {
      doneT -= dt;
      if (doneT <= 0 && !choosing) {
        choosing = true;
        setState(() {});
      }
    }

    // spawning
    if (!tDone) {
      if (tut) {
        if (boxes.isEmpty) {
          spawnT -= dt;
          if (spawnT <= 0) {
            final t = tPhase == 0 ? 0 : (tPhase == 1 ? 1 : 3);
            if (tPhase == 1) say(_tut1);
            if (tPhase == 2) say(_tut2);
            _spawn(t);
            spawnT = 0.65;
          }
        }
      } else {
        if (clock > 1.2 && selectedWeaponId() != 'pistol' && !weaponSpawned) {
          weaponSpawned = true;
          _spawn(8);
        }
        spawnT -= dt;
        final maxBoxes = 3 + min(score ~/ 16, 3);
        if (spawnT <= 0 && boxes.length < maxBoxes) {
          final r = _rnd.nextDouble();
          final n = r < 0.25 ? 3 : (r < 0.65 ? 2 : 1);
          for (int i = 0; i < n && boxes.length < maxBoxes; i++) {
            _spawn(_pick());
          }
          spawnT = max(0.45, 0.85 - min(score / 140, 0.35)) + _rnd.nextDouble() * 0.4;
        }
      }
    }

    // physics
    final g = G;
    for (final b in List<_Box>.of(boxes)) {
      b.vy += g * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.rot += b.vrot * dt;
      final half = _sizeOf(b) / 2;
      if (b.x - half < zl) {
        b.x = zl + half;
        b.vx = b.vx.abs();
      }
      if (b.x + half > zr) {
        b.x = zr - half;
        b.vx = -b.vx.abs();
      }
      if (b.y - half < 0) {
        b.y = half;
        b.vy = b.vy.abs() * 0.3;
      }
      if (b.y + half >= floorY) {
        boxes.remove(b);
        _land(b);
        if (over) break;
      }
    }

    // bullets
    for (final bl in List<_Bullet>.of(bullets)) {
      bool gone = false;
      for (int st = 0; st < 3 && !gone; st++) {
        bl.x += bl.vx * dt / 3;
        bl.y += bl.vy * dt / 3;
        for (final b in List<_Box>.of(boxes)) {
          final r = (b.type == 1 ? bs * 0.44 : bs * 0.56) * (b.type == 8 ? 1.18 : 1.0);
          if ((bl.x - b.x).abs() < r && (bl.y - b.y).abs() < r) {
            gone = true;
            if (bl.rpg) {
              _rpgBlast(b.x, b.y);
            } else {
              _hitBox(b);
            }
            break;
          }
        }
        if (over) {
          gone = true;
        }
      }
      if (bl.x < -60 || bl.x > W + 60 || bl.y < -60 || bl.y > H + 60) gone = true;
      if (gone) bullets.remove(bl);
    }
    _fx(dt);
  }

  // ------------------------------------------------------------ input
  void _clampAim() {
    ax = ax.clamp(zl, zr).toDouble();
    ay = ay.clamp(18.0, H - 22).toDouble();
  }

  void _down(PointerDownEvent e) {
    if (over || paused || choosing) return;
    if (ctl == 0) {
      ax = e.localPosition.dx;
      ay = e.localPosition.dy;
      _clampAim();
      tapT = 0.25;
      // face the tap instantly
      gunAngle = atan2(ay - GY, ax - GX);
      _shoot();
      return;
    }
    if (_aimPtr == null) {
      _aimPtr = e.pointer;
      _lastAim = e.localPosition;
    } else if (_firePtr == null) {
      _firePtr = e.pointer;
      fireHeld = true;
      _shoot();
    }
  }

  void _move(PointerMoveEvent e) {
    if (over || paused || choosing || ctl == 0) return;
    if (e.pointer == _aimPtr) {
      final d = e.localPosition - _lastAim;
      _lastAim = e.localPosition;
      ax += d.dx * sensK;
      ay += d.dy * sensK;
      _clampAim();
    }
  }

  void _up(PointerEvent e) {
    if (e.pointer == _aimPtr) _aimPtr = null;
    if (e.pointer == _firePtr) {
      _firePtr = null;
      fireHeld = false;
    }
  }

  // ------------------------------------------------------------ build
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, cs) {
      final nw = cs.maxWidth, nh = cs.maxHeight;
      if (nw != W || nh != H) {
        W = nw;
        H = nh;
        if (!_aimReady) {
          ax = (zl + zr) / 2;
          ay = H * 0.48;
          gunAngle = atan2(ay - GY, ax - GX);
          _aimReady = true;
        }
        _clampAim();
        _sized = true;
      }
      return Stack(children: [
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _up,
            child: CustomPaint(painter: _GamePainter(this, _rp), size: Size.infinite),
          ),
        ),
        Positioned(
          left: 12,
          bottom: 10,
          child: GestureDetector(
            onTap: () {
              Sfx.click();
              pauseGame();
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: const Color(0xB8032330),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cCyan.withOpacity(.45), width: 1.5)),
              child: const Icon(Icons.pause, color: cCyan, size: 26),
            ),
          ),
        ),
        if (tut && !choosing && !over)
          Positioned(
            top: 10,
            right: 12,
            child: Btn('تخطي التدريب', const Color(0xFF475569), () {
              S.setI('tut', 1);
              widget.onExit();
            }, size: 12, pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 6)),
          ),
        if (paused) _overlay(_pausePanel()),
        if (choosing) _overlay(_choosePanel()),
        if (over) _overlay(_overPanel(), dark: .72),
      ]);
    });
  }

  Widget _overlay(Widget child, {double dark = .62}) => Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: Container(color: Colors.black.withOpacity(dark), alignment: Alignment.center, child: child),
        ),
      );

  Widget _panel(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF094D65), Color(0xFF042E3E)]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(.25), width: 1.5)),
        child: child,
      );

  Widget _pausePanel() => _panel(Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('إيقاف مؤقت', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 16),
        Btn('متابعة', cGreen, () => setState(() => paused = false), width: 200),
        const SizedBox(height: 12),
        Btn(tut ? 'تخطي التدريب' : 'القائمة', cRed, () {
          if (tut) S.setI('tut', 1);
          widget.onExit();
        }, width: 200),
      ]));

  Widget _choosePanel() => _panel(Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('اختر مكان السلاح', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        const Text('الجهة خلف السلاح تبقى فارغة تماماً من الصناديق',
            style: TextStyle(color: Color(0xFFCBE8F2), fontSize: 13)),
        const SizedBox(height: 16),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Btn('يسار', const Color(0xFF0EA5E9), () => _pickSide(1), width: 130),
          const SizedBox(width: 14),
          Btn('يمين', cAmber, () => _pickSide(2), width: 130),
        ]),
      ]));

  void _pickSide(int v) {
    S.setI('side', v);
    S.setI('tut', 1);
    widget.onExit();
  }

  Widget _overPanel() {
    return ValueListenableBuilder<double>(
        valueListenable: overT,
        builder: (c, t, _) {
          final pop = Curves.easeOutBack.transform((t / 0.42).clamp(0.0, 1.0));
          final p1 = (t / 0.65).clamp(0.0, 1.0);
          final p2 = ((t - 0.65) / 0.65).clamp(0.0, 1.0);
          final lv = S.level;
          final xpNow = S.i('xp') % 200;
          Widget stat(Widget icon, String label, String val, Color vc) => Container(
                margin: const EdgeInsets.symmetric(vertical: 3),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(.28),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withOpacity(.14))),
                child: Row(children: [
                  icon,
                  const SizedBox(width: 8),
                  Expanded(child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                  Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: vc)),
                ]),
              );
          return Transform.scale(
            scale: 0.88 + 0.12 * pop,
            child: Opacity(
              opacity: (t / 0.2).clamp(0.0, 1.0),
              child: _panel(ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('GAME OVER',
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: cRed, letterSpacing: 1.5)),
                    const Text('انتهت المحاولات', style: TextStyle(color: Color(0xFFCBE8F2), fontSize: 13)),
                    const SizedBox(height: 10),
                    Row(children: [
                      lvBadge(lv),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('المستوى $lv', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                        const SizedBox(height: 4),
                        Container(
                          height: 10,
                          decoration: BoxDecoration(
                              color: Colors.black.withOpacity(.35), borderRadius: BorderRadius.circular(6)),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: FractionallySizedBox(
                                widthFactor: (xpNow / 200 * p1).clamp(0.0, 1.0),
                                child: Container(color: cGreen),
                              ),
                            ),
                          ),
                        ),
                      ])),
                      const SizedBox(width: 10),
                      ClipPath(
                        clipper: numClip,
                        child: Container(
                          width: 54,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0xFFA855F7), Color(0xFF581C87)])),
                          child: Text('${max(1, lv ~/ 2)}',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    stat(const Icon(Icons.flag, color: cCyan, size: 22), 'النقاط', '${(score * p1).round()}', Colors.white),
                    stat(coinIcon(22), 'العملات',
                        '+${(gainedCoins * p1).round()} (المجموع $totalCoins)', cGold),
                    stat(const Icon(Icons.emoji_events, color: cAmber, size: 22), 'أفضل نتيجة', '$bestNow', Colors.white),
                    Opacity(
                      opacity: p2,
                      child: stat(crystalIcon(22), 'الجواهر', '+${(crysRound * p2).round()}', const Color(0xFFC4B5FD)),
                    ),
                    if (newBest)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text('رقم قياسي جديد!',
                            style: TextStyle(color: cGold, fontWeight: FontWeight.w900, fontSize: 16)),
                      ),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Btn('إعادة', cGreen, () => setState(_start), width: 130),
                      const SizedBox(width: 14),
                      Btn('القائمة', const Color(0xFF475569), widget.onExit, width: 130),
                    ]),
                  ]),
                ),
              )),
            ),
          );
        });
  }
}

// ==================================================================== painter
void _txt(Canvas c, String s, Offset o, double size, Color col,
    {FontWeight w = FontWeight.w900, Color? stroke, double sw = 4, bool italic = false}) {
  if (stroke != null) {
    final tp = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontSize: size,
                fontWeight: w,
                fontStyle: italic ? FontStyle.italic : FontStyle.normal,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = sw
                  ..strokeJoin = StrokeJoin.round
                  ..color = stroke)),
        textDirection: TextDirection.rtl)
      ..layout();
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }
  final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              fontSize: size,
              fontWeight: w,
              color: col,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal)),
      textDirection: TextDirection.rtl)
    ..layout();
  tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
}

void _img(Canvas c, String name, Rect dst, [double op = 1]) {
  final im = Imgs.m[name];
  if (im == null) return;
  c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withOpacity(op));
}

class _GamePainter extends CustomPainter {
  final GameScreenState g;
  _GamePainter(this.g, Listenable l) : super(repaint: l);

  @override
  bool shouldRepaint(covariant _GamePainter o) => true;

  @override
  void paint(Canvas c, Size size) {
    final W = size.width, H = size.height;
    // background
    c.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.radial(Offset(W * .5, H * .45), max(W, H) * .8,
              const [Color(0xFF0C8BB0), Color(0xFF05546E), Color(0xFF023040)], const [0, .65, 1]));
    final gp = Paint()
      ..color = Colors.white.withOpacity(.08)
      ..strokeWidth = 1;
    for (double x = 0; x < W; x += 38) {
      c.drawLine(Offset(x, 0), Offset(x, H), gp);
    }
    for (double y = 0; y < H; y += 38) {
      c.drawLine(Offset(0, y), Offset(W, y), gp);
    }

    c.save();
    if (g.shakeT > 0 && g.shakeOn) {
      final k = min(1.0, g.shakeT) * 9;
      c.translate((g._rnd.nextDouble() - .5) * k, (g._rnd.nextDouble() - .5) * k);
    }

    c.drawLine(Offset(0, g.floorY), Offset(W, g.floorY),
        Paint()..color = Colors.white.withOpacity(.14)..strokeWidth = 2);

    _coinDisplay(c, W, H);

    for (final s in g.smokes) {
      c.drawCircle(Offset(s.x, s.y), s.r,
          Paint()..color = const Color(0xFFE2E8F0).withOpacity((s.life * 0.9).clamp(0.0, 1.0) * 0.5));
    }
    for (final w in g.waves) {
      c.drawCircle(
          Offset(w.x, w.y),
          w.r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5
            ..color = w.c.withOpacity((w.life / 0.4).clamp(0.0, 1.0)));
    }

    for (final b in g.boxes) {
      _crate(c, b);
    }

    for (final s in g.shards) {
      c.save();
      c.translate(s.x, s.y);
      c.rotate(s.rot);
      c.drawRect(Rect.fromCenter(center: Offset.zero, width: s.s, height: s.s * 0.6),
          Paint()..color = s.c.withOpacity((s.life * 1.6).clamp(0.0, 1.0)));
      c.restore();
    }

    for (final b in g.bullets) {
      if (b.rpg) {
        c.save();
        c.translate(b.x, b.y);
        c.rotate(b.ang);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -4, 22, 8), const Radius.circular(4)),
            Paint()..color = const Color(0xFFFACC15).withOpacity(.85));
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -6, 26, 12), const Radius.circular(6)),
            Paint()..color = cRed);
        c.restore();
      } else {
        c.drawCircle(Offset(b.x, b.y), 11,
            Paint()..color = const Color(0xFFF97316).withOpacity(.35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
        c.drawCircle(Offset(b.x, b.y), 5, Paint()..color = const Color(0xFFFEF08A));
      }
    }

    for (final p in g.parts) {
      c.drawCircle(Offset(p.x, p.y), p.r, Paint()..color = p.c.withOpacity((p.life * 2.5).clamp(0.0, 1.0)));
    }

    _gun(c);

    for (final f in g.floats) {
      _txt(c, f.t, Offset(f.x, f.y), 22, f.c.withOpacity((f.life * 1.4).clamp(0.0, 1.0)),
          stroke: const Color(0xFF021822).withOpacity((f.life * 1.4).clamp(0.0, 1.0) * .85));
    }

    // aim
    if (g.ctl == 1 && g.crossOn) {
      final o = Offset(g.ax, g.ay);
      c.drawCircle(o, 10, Paint()..color = Colors.white.withOpacity(.22));
      c.drawCircle(o, 5.5, Paint()..color = Colors.white);
      c.drawCircle(o, 3.2, Paint()..color = cGold);
    } else if (g.ctl == 0 && g.tapT > 0) {
      c.drawCircle(
          Offset(g.ax, g.ay),
          10 + (0.25 - g.tapT) * 80,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = Colors.white.withOpacity((g.tapT / 0.25).clamp(0.0, 1.0)));
    }

    if (g.flashT > 0) {
      c.drawRect(Offset.zero & size,
          Paint()..color = const Color(0xFF7DD3FC).withOpacity((g.flashT * 1.4).clamp(0.0, 1.0)));
    }
    c.restore();

    _hud(c, W, H);
  }

  void _coinDisplay(Canvas c, double W, double H) {
    final sc = 1 + g.coinPopT * .65;
    c.save();
    c.translate(W * .5, H * .52);
    c.scale(sc, sc);
    _txt(c, 'المصاري', Offset(0, -H * .14), (H * .055).roundToDouble(), const Color(0xFFFACC15).withOpacity(.30));
    _txt(c, '${g.gc}', Offset.zero, (H * .27).roundToDouble(),
        g.coinPopT > 0 ? const Color(0xFFFEF08A).withOpacity(.62) : const Color(0xFFFACC15).withOpacity(.34),
        italic: true);
    c.restore();
  }

  void _hud(Canvas c, double W, double H) {
    if (g.combo >= 2 && !g.tut) {
      final hype = g.combo >= 4;
      final col = hype ? const Color(0xFFF97316) : cGold;
      final r = RRect.fromRectAndRadius(const Rect.fromLTWH(14, 12, 110, 32), const Radius.circular(10));
      c.drawRRect(r, Paint()..color = const Color(0xD9032330));
      c.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = col);
      _txt(c, 'كومبو x${g.combo}', const Offset(69, 28), 15, col);
    }
    if (g.tut) {
      final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(W / 2, 26), width: 120, height: 30), const Radius.circular(10));
      c.drawRRect(r, Paint()..color = const Color(0xD9032330));
      c.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = cGreen);
      _txt(c, 'وضع التدريب', Offset(W / 2, 26), 14, cGreen);
    } else {
      for (int i = 0; i < 3; i++) {
        final lost = i >= g.lives;
        final o = Offset(W / 2 + (i - 1) * 34, 26);
        _txt(c, 'X', o, 26, lost ? cRed : Colors.white,
            stroke: lost ? const Color(0x66000000) : const Color(0x55000000), sw: 3);
      }
    }
    if (g.tut && g.banner.isNotEmpty) {
      final tp = TextPainter(
          text: TextSpan(
              text: g.banner,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          maxLines: 2)
        ..layout(maxWidth: W * 0.7);
      final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(W / 2, 52 + 8 + tp.height / 2), width: tp.width + 36, height: tp.height + 18),
          const Radius.circular(12));
      c.drawRRect(rect, Paint()..color = const Color(0xEB032330));
      c.drawRRect(rect, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = cCyan.withOpacity(.6));
      tp.paint(c, Offset(W / 2 - tp.width / 2, 52 + 8 + 9 - 0.0));
    }
  }

  // ---------------------------------------------------------------- gun
  void _gun(Canvas c) {
    final w = g.curW;
    final rec = g.recoilT * 10;
    final flip = (g.isRight ? 1 : -1) * rec * 0.14;
    final kick = rec * 8;
    c.save();
    c.translate(g.GX, g.GY);
    c.rotate(g.gunAngle + flip);
    if (g.isRight) c.scale(1, -1);
    final pistol = w.id == 'pistol';
    final dw = pistol ? 104.0 : 138.0, dh = pistol ? 70.0 : 66.0;
    _img(c, w.id, Rect.fromLTWH(-42 - kick, -dh / 2, dw, dh));
    if (g.muzzleT > 0) {
      final p = Path()
        ..moveTo(62 - kick, -14)
        ..lineTo(94 - kick, -24)
        ..lineTo(80 - kick, -12)
        ..lineTo(100 - kick, -6)
        ..lineTo(78 - kick, 0)
        ..lineTo(88 - kick, 12)
        ..lineTo(62 - kick, -4)
        ..close();
      c.drawPath(p, Paint()..color = const Color(0xFFF97316).withOpacity(.7)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      c.drawPath(p, Paint()..color = const Color(0xFFFEF08A));
    }
    c.restore();

    // cartridges (same layout as the original)
    final m = w.mag;
    const bGap = 13.0;
    final totalBW = m * bGap;
    final startBX = g.GX - totalBW / 2;
    final by = g.GY - 76;
    final panel = RRect.fromRectAndRadius(
        Rect.fromLTWH(startBX - 8, by - 5, totalBW + 16, 30), const Radius.circular(9));
    c.drawRRect(panel, Paint()..color = const Color(0xB8031E2A));
    c.drawRRect(panel, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = Colors.white.withOpacity(.25));
    for (int i = 0; i < m; i++) {
      final full = i < g.ammo && g.reloadT <= 0;
      final bx = startBX + i * bGap + 6;
      final tip = Path()
        ..moveTo(bx - 3.5, by + 7)
        ..quadraticBezierTo(bx, by - 2, bx + 3.5, by + 7)
        ..close();
      c.drawPath(tip, Paint()..color = full ? const Color(0xFFF59E0B) : const Color(0x38949FB8));
      c.drawRect(Rect.fromLTWH(bx - 3.5, by + 7, 7, 10.5),
          Paint()..color = full ? const Color(0xFFFDE047) : const Color(0x2E94A3B8));
      c.drawRect(Rect.fromLTWH(bx - 4.5, by + 17.5, 9, 2.2),
          Paint()..color = full ? const Color(0xFFB45309) : const Color(0x38647488));
    }
  }

  // ---------------------------------------------------------------- crates
  static const _rr = Radius.circular(11);

  void _crate(Canvas c, _Box b) {
    final sz = g._sizeOf(b);
    final h = sz / 2;
    c.save();
    c.translate(b.x, b.y);
    c.rotate(b.rot);

    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-h + 4, -h + 6, sz, sz), _rr),
        Paint()..color = Colors.black.withOpacity(.28));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-h, -h, sz, sz), _rr), Paint()..color = Colors.white);

    List<Color> cols;
    switch (b.type) {
      case 1:
        cols = const [Color(0xFFF87171), Color(0xFFB91C1C)];
        break;
      case 2:
        cols = const [Color(0xFFFDE047), Color(0xFFCA8A04)];
        break;
      case 3:
        cols = const [Color(0xFF94A3B8), Color(0xFF334155)];
        break;
      case 4:
        cols = const [Color(0xFFF8FAFC), Color(0xFFCBD5E1)];
        break;
      case 5:
        cols = const [Color(0xFF7C3AED), Color(0xFF3B0764)];
        break;
      case 7:
        cols = const [Color(0xFF65A30D), Color(0xFF365314)];
        break;
      case 8:
        cols = const [Color(0xFF0EA5E9), Color(0xFF0C4A6E)];
        break;
      default:
        cols = const [Color(0xFFD9A05B), Color(0xFFA8692B)];
    }
    final inner = RRect.fromRectAndRadius(Rect.fromLTWH(-h + 3, -h + 3, sz - 6, sz - 6), const Radius.circular(8));
    c.drawRRect(
        inner,
        Paint()..shader = ui.Gradient.linear(Offset(0, -h), Offset(0, h), cols));
    final dark = Color.lerp(cols[1], Colors.black, .35)!.withOpacity(.7);
    final fr = RRect.fromRectAndRadius(
        Rect.fromLTWH(-h + 8, -h + 8, sz - 16, sz - 16), const Radius.circular(4));
    c.drawRRect(fr, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = dark);
    if (b.type == 0) {
      final pl = Paint()..color = dark..strokeWidth = 2.5;
      c.drawLine(Offset(-h + 8, -h / 3), Offset(h - 8, -h / 3), pl);
      c.drawLine(Offset(-h + 8, h / 3), Offset(h - 8, h / 3), pl);
    }
    final bolt = Paint()..color = dark;
    for (final sx in [-1.0, 1.0]) {
      for (final sy in [-1.0, 1.0]) {
        c.drawCircle(Offset(sx * (h - 8), sy * (h - 8)), 2.6, bolt);
      }
    }

    switch (b.type) {
      case 1:
        final tri = Path()
          ..moveTo(0, -h * .56)
          ..lineTo(h * .56, h * .42)
          ..lineTo(-h * .56, h * .42)
          ..close();
        c.drawPath(tri, Paint()..color = const Color(0xFFFACC15));
        c.drawPath(tri, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..strokeJoin = StrokeJoin.round..color = const Color(0xFF7F1D1D));
        _txt(c, '!', Offset(0, h * .1), sz * .36, const Color(0xFF450A0A));
        break;
      case 2:
        c.drawCircle(Offset.zero, h * .52, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFF854D0E));
        _txt(c, '\$${b.value}', Offset.zero, sz * .27, const Color(0xFF713F12));
        break;
      case 3:
        final rc = Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = cCyan;
        c.drawCircle(Offset.zero, h * .42, rc);
        c.drawCircle(Offset.zero, h * .12, Paint()..color = cCyan);
        c.drawLine(Offset(-h * .62, 0), Offset(-h * .26, 0), rc);
        c.drawLine(Offset(h * .26, 0), Offset(h * .62, 0), rc);
        c.drawLine(Offset(0, -h * .62), Offset(0, -h * .26), rc);
        c.drawLine(Offset(0, h * .26), Offset(0, h * .62), rc);
        break;
      case 4:
        final gp = Paint()..color = cGreen;
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: h * .78, height: h * .26), const Radius.circular(3)), gp);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: h * .26, height: h * .78), const Radius.circular(3)), gp);
        break;
      case 5:
        _img(c, 'crystal', Rect.fromCenter(center: Offset.zero, width: sz * .52, height: sz * .52));
        break;
      case 7:
        for (int i = -1; i <= 1; i++) {
          final x = i * h * .34;
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 4.5, -h * .22, 9, h * .52), const Radius.circular(2)),
              Paint()..color = const Color(0xFFFDE047));
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 4.5, -h * .46, 9, h * .26), const Radius.circular(4)),
              Paint()..color = cAmber);
          c.drawRect(Rect.fromLTWH(x - 5.5, h * .3, 11, 3), Paint()..color = const Color(0xFFB45309));
        }
        break;
      case 8:
        _img(c, g.curW.id == 'pistol' ? selectedOrPistol() : selectedOrPistol(),
            Rect.fromCenter(center: Offset.zero, width: sz * .74, height: sz * .46));
        break;
    }
    c.restore();
  }

  String selectedOrPistol() => weaponOf(selectedWeaponId()).id;
}
