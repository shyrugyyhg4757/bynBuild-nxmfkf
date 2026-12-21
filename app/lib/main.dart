import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game.dart';
import 'media.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aetheria Dev',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: cBg0,
      ),
      builder: (c, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const Root(),
    );
  }
}

enum Scr { load, menu, shop, game }

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> with WidgetsBindingObserver {
  Scr scr = Scr.load;
  bool gHard = false, gTut = false;
  int gameId = 0;
  final gameKey = GlobalKey<GameScreenState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      Sfx.resume();
    } else {
      gameKey.currentState?.pauseGame();
      Sfx.suspend();
    }
  }

  void toMenu() {
    Sfx.music('menu');
    setState(() => scr = Scr.menu);
  }

  void startGame(bool hard, bool tut) {
    Sfx.music('game');
    setState(() {
      gHard = hard;
      gTut = tut;
      gameId++;
      scr = Scr.game;
    });
  }

  void onLoaded() {
    if (S.i('tut') == 0) {
      startGame(false, true);
    } else {
      toMenu();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    switch (scr) {
      case Scr.load:
        body = LoadingScreen(onDone: onLoaded);
        break;
      case Scr.menu:
        body = Menu(
          onPlay: (h) => startGame(h, false),
          onTut: () => startGame(false, true),
          onShop: () => setState(() => scr = Scr.shop),
        );
        break;
      case Scr.shop:
        body = ShopScreen(onClose: () => setState(() => scr = Scr.menu));
        break;
      case Scr.game:
        body = GameScreen(
          key: gameKey,
          hard: gHard,
          tut: gTut,
          onExit: toMenu,
          onMusic: (m) => Sfx.music(m),
        );
        break;
    }
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        switch (scr) {
          case Scr.load:
            break;
          case Scr.menu:
            SystemNavigator.pop();
            break;
          case Scr.shop:
            setState(() => scr = Scr.menu);
            break;
          case Scr.game:
            gameKey.currentState?.handleBack();
            break;
        }
      },
      child: Scaffold(body: body),
    );
  }
}

// ---------------------------------------------------------------- loading
class LoadingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const LoadingScreen({super.key, required this.onDone});
  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController ac =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 4500));
  bool ready = false, fired = false;

  @override
  void initState() {
    super.initState();
    _init();
    ac.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    ac.forward();
  }

  Future<void> _init() async {
    await S.init();
    await Imgs.load();
    await Sfx.init();
    ready = true;
    if (mounted) setState(() {});
    _finish();
  }

  Future<void> _finish() async {
    if (fired || !ready || !ac.isCompleted) return;
    fired = true;
    await Future.delayed(const Duration(milliseconds: 350));
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    ac.dispose();
    super.dispose();
  }

  double ease(double p) => (p < .5 ? 2 * p * p : 1 - pow(-2 * p + 2, 2) / 2).toDouble();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          gradient: RadialGradient(
              center: Alignment(0, 0), radius: 1.0, colors: [Color(0xFF0C83A8), Color(0xFF033547)])),
      child: Stack(children: [
        Center(
          child: AnimatedBuilder(
            animation: ac,
            builder: (c, _) {
              final p = ease(ac.value);
              final pct = (p * 100).floor();
              final msg = pct < 35
                  ? 'جاري تجهيز اللعبة...'
                  : (pct < 75 ? 'جاري تحميل الساحة والأصوات...' : 'أوشكت على البدء...');
              return Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Aetheria Dev',
                    style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 4))])),
                const SizedBox(height: 18),
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CustomPaint(
                    painter: _RingPainter(p),
                    child: Center(
                      child: Container(
                        width: 90,
                        height: 90,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: Color(0xFF043B4E), shape: BoxShape.circle),
                        child: Text('$pct%',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(msg, style: const TextStyle(color: Color(0xFFCBE8F2), fontSize: 14, fontWeight: FontWeight.w700)),
              ]);
            },
          ),
        ),
        Positioned(
          left: 16,
          bottom: 12,
          child: Text('v1.0.0',
              textDirection: TextDirection.ltr,
              style: TextStyle(color: const Color(0xFFCBE8F2).withOpacity(.75), fontSize: 12, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double p;
  _RingPainter(this.p);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromCircle(center: s.center(Offset.zero), radius: s.width / 2 - 6);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..color = Colors.white.withOpacity(.15);
    c.drawArc(r, 0, 2 * pi, false, base);
    c.drawArc(
        r,
        -pi / 2,
        2 * pi * p,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..color = cCyan);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.p != p;
}
