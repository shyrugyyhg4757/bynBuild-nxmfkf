import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'media.dart';
import 'store.dart';

const cBg0 = Color(0xFF043F54);
const cPanel = Color(0xFF062838);
const cAmber = Color(0xFFF59E0B);
const cGold = Color(0xFFFACC15);
const cRed = Color(0xFFEF4444);
const cGreen = Color(0xFF22C55E);
const cCyan = Color(0xFF38BDF8);

String today() => DateTime.now().toIso8601String().substring(0, 10);

// ---------------------------------------------------------------- shapes
class PolyClipper extends CustomClipper<Path> {
  final List<List<double>> pts;
  const PolyClipper(this.pts);
  @override
  Path getClip(Size s) {
    final p = Path();
    for (int i = 0; i < pts.length; i++) {
      final x = pts[i][0] * s.width / 100, y = pts[i][1] * s.height / 100;
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> old) => false;
}

const hexPlayClip = PolyClipper([
  [14.0, 0.0], [86.0, 0.0], [100.0, 50.0], [86.0, 100.0], [14.0, 100.0], [0.0, 50.0]
]);
const hexFrameClip = PolyClipper([
  [25.0, 4.0], [75.0, 4.0], [98.0, 50.0], [75.0, 96.0], [25.0, 96.0], [2.0, 50.0]
]);
const numClip = PolyClipper([
  [16.0, 0.0], [84.0, 0.0], [100.0, 50.0], [84.0, 100.0], [16.0, 100.0], [0.0, 50.0]
]);
const shopXClip = PolyClipper([
  [16.0, 0.0], [100.0, 0.0], [100.0, 100.0], [0.0, 100.0], [0.0, 30.0]
]);

// ---------------------------------------------------------------- widgets
class Btn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final double? width;
  final double size;
  final EdgeInsets pad;
  const Btn(this.label, this.color, this.onTap,
      {super.key,
      this.width,
      this.size = 16,
      this.pad = const EdgeInsets.symmetric(horizontal: 24, vertical: 10)});
  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    return GestureDetector(
      onTap: off
          ? null
          : () {
              Sfx.click();
              onTap!();
            },
      child: Container(
        width: width,
        padding: pad,
        alignment: width != null ? Alignment.center : null,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: off ? const Color(0xFF1E3A4A) : null,
          gradient: off
              ? null
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                      Color.lerp(color, Colors.white, .18)!,
                      Color.lerp(color, Colors.black, .30)!
                    ]),
          border: Border.all(
              color: Colors.white.withOpacity(off ? .1 : .3), width: 1.5),
          boxShadow: off
              ? null
              : [
                  BoxShadow(
                      color: Colors.black.withOpacity(.5),
                      offset: const Offset(0, 4),
                      blurRadius: 0),
                  BoxShadow(
                      color: Colors.black.withOpacity(.4),
                      offset: const Offset(0, 6),
                      blurRadius: 14),
                ],
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: off ? const Color(0xFF7AA2B6) : Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: size)),
      ),
    );
  }
}

Widget coinIcon([double s = 24]) =>
    Image.asset('assets/img/coin.png', width: s, height: s);
Widget crystalIcon([double s = 24]) =>
    Image.asset('assets/img/crystal.png', width: s, height: s);

Widget badge(Widget icon, String text, {Color border = const Color(0x40FFFFFF), Color? tc, double fs = 16, EdgeInsets? pad}) {
  return Container(
    padding: pad ?? const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
        color: const Color(0xD9032330),
        border: Border.all(color: border, width: 1.5),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.35), blurRadius: 12, offset: const Offset(0, 4))
        ]),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      icon,
      const SizedBox(width: 8),
      Text(text,
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: fs, color: tc ?? Colors.white)),
    ]),
  );
}

Widget lvBadge(int lv) => Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF22C55E), Color(0xFF15803D)]),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: Colors.white.withOpacity(.35), width: 1.5),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(.35), blurRadius: 12, offset: const Offset(0, 4))
          ]),
      child: Text('$lv',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
    );

Widget xpBlock(String text, {Color tc = const Color(0xFFCBE8F2)}) {
  final xp = S.i('xp') % 200;
  return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
    Container(
      width: 160,
      height: 10,
      decoration: BoxDecoration(
          color: Colors.black.withOpacity(.35),
          border: Border.all(color: Colors.white.withOpacity(.22)),
          borderRadius: BorderRadius.circular(6)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: (xp / 200).clamp(0.0, 1.0),
            child: Container(
                decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF4ADE80)]))),
          ),
        ),
      ),
    ),
    const SizedBox(height: 4),
    Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
        margin: const EdgeInsets.only(left: 4),
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF10B981), Color(0xFF047857)]),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white.withOpacity(.35))),
        child: const Text('XP',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
      Text(text, style: TextStyle(color: tc, fontSize: 12, fontWeight: FontWeight.w800)),
    ]),
  ]);
}

class HexPlay extends StatelessWidget {
  final bool hard;
  final VoidCallback onTap;
  const HexPlay(this.hard, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) {
    final outer = hard
        ? const [Color(0xFFFCA5A5), Color(0xFFEF4444), Color(0xFF991B1B)]
        : const [Color(0xFFFDBA74), Color(0xFFF97316), Color(0xFFC2410C)];
    final inner = hard
        ? const [Color(0xFFF87171), Color(0xFFDC2626), Color(0xFF7F1D1D)]
        : const [Color(0xFFFB923C), Color(0xFFEA580C), Color(0xFF9A3412)];
    final w = hard ? 112.0 : 132.0, h = hard ? 44.0 : 50.0;
    final lc = hard ? const Color(0xCCF87171) : const Color(0xD9FB923C);
    Widget line(bool left) => Expanded(
          child: Container(
            height: 2,
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: left ? [Colors.transparent, lc] : [lc, Colors.transparent])),
          ),
        );
    return Row(children: [
      line(true),
      GestureDetector(
        onTap: () {
          Sfx.click();
          onTap();
        },
        child: Container(
          width: w,
          height: h,
          decoration: BoxDecoration(boxShadow: [
            BoxShadow(color: (hard ? cRed : const Color(0xFFF97316)).withOpacity(.45), blurRadius: 20)
          ]),
          child: Stack(alignment: Alignment.center, children: [
            ClipPath(
              clipper: hexPlayClip,
              child: Container(
                  width: w,
                  height: h,
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, .45, 1],
                          colors: outer))),
            ),
            Padding(
              padding: const EdgeInsets.all(3),
              child: ClipPath(
                clipper: hexPlayClip,
                child: Container(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0, .58, 1],
                            colors: inner))),
              ),
            ),
            const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
          ]),
        ),
      ),
      line(false),
    ]);
  }
}

// ---------------------------------------------------------------- dialogs
Future<void> showBox(BuildContext ctx, WidgetBuilder content) {
  return showDialog(
    context: ctx,
    barrierColor: const Color(0xD1021822),
    builder: (c) {
      final sz = MediaQuery.of(c).size;
      return Center(
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                minWidth: 310, maxWidth: min(sz.width * 0.92, 520), maxHeight: sz.height * 0.9),
            child: Container(
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF094D65), Color(0xFF042E3E)]),
                  border: Border.all(color: Colors.white.withOpacity(.25), width: 1.5),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(.6), blurRadius: 36, offset: const Offset(0, 16))
                  ]),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
                child: content(c),
              ),
            ),
          ),
        ),
      );
    },
  );
}

Widget dTitle(String t, {Color c = Colors.white}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(t, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c)),
    );
Widget dText(String t, {double fs = 14}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(t, style: TextStyle(fontSize: fs, color: const Color(0xFFCBE8F2), height: 1.5)),
    );
Widget dRow(String a, String b) => Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.white.withOpacity(.1)))),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(a, style: const TextStyle(fontSize: 14)),
        Text(b, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
      ]),
    );
Widget dClose(BuildContext c) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Btn('إغلاق', const Color(0xFF334155), () => Navigator.pop(c),
            pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 6)),
      ),
    );

class Chip2 extends StatelessWidget {
  final String t;
  final bool on;
  final VoidCallback f;
  const Chip2(this.t, this.on, this.f, {super.key});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () {
          Sfx.click();
          f();
        },
        child: Container(
          margin: const EdgeInsets.only(left: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
              color: on ? cCyan.withOpacity(.32) : Colors.black.withOpacity(.25),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: on ? cCyan : Colors.white.withOpacity(.24))),
          child: Text(t, style: const TextStyle(fontSize: 12, color: Colors.white)),
        ),
      );
}

// ---------------------------------------------------------------- settings
class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});
  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  int tab = 0;

  Widget row(String label, Widget w) => Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
            color: Colors.black.withOpacity(.24),
            border: Border.all(color: Colors.white.withOpacity(.14)),
            borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
          w,
        ]),
      );

  Widget sw(String key, {bool d = true, VoidCallback? after}) => Switch(
        value: S.b(key, d),
        activeColor: cCyan,
        onChanged: (v) {
          S.setB(key, v);
          setState(() {});
          if (after != null) after();
        },
      );

  void confirmReset() {
    showBox(context, (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          dTitle('مسح التقدم'),
          dText('هل أنت متأكد من مسح كل التقدم والنقاط والعملات؟'),
          const SizedBox(height: 8),
          Center(
            child: Btn('نعم، امسح', cRed, () {
              S.clear();
              S.setI('ctl', 1);
              S.setI('side', 1);
              Navigator.pop(c);
              setState(() => tab = 0);
            }),
          ),
          dClose(c),
        ]));
  }

  Widget general() => Column(children: [
        row('صوت الطلق والانفجار', sw('sfx')),
        row('الموسيقى الحماسية', sw('bgm', after: () => Sfx.refreshMusic())),
        row('اهتزاز الجوال', sw('haptics')),
        row('اهتزاز الشاشة بالانفجار', sw('shake')),
        row('إظهار مؤشر التصويب', sw('crosshair')),
        row('الإصدار', const Text('1.0.0', textDirection: TextDirection.ltr)),
        const SizedBox(height: 6),
        Btn('مسح كل التقدم', cRed, confirmReset, size: 13),
      ]);

  Widget controls() {
    final ctl = S.i('ctl', 1), side = S.i('side', 1), sens = S.i('sens', 3);
    return Column(children: [
      row(
          'نمط التحكم',
          Row(mainAxisSize: MainAxisSize.min, children: [
            Chip2('أصبعين (تحريك + إطلاق)', ctl == 1, () => setState(() => S.setI('ctl', 1))),
            Chip2('لمس مباشر', ctl == 0, () => setState(() => S.setI('ctl', 0))),
          ])),
      row('تحكم معكوس', sw('inv', d: false)),
      row(
          'مكان السلاح',
          Row(mainAxisSize: MainAxisSize.min, children: [
            Chip2('يسار', side == 1, () => setState(() => S.setI('side', 1))),
            Chip2('يمين', side == 2, () => setState(() => S.setI('side', 2))),
          ])),
      row(
          'سرعة المؤشر',
          Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: 120,
              child: Slider(
                min: 1,
                max: 5,
                divisions: 4,
                activeColor: cCyan,
                value: sens.toDouble().clamp(1.0, 5.0),
                onChanged: (v) => setState(() => S.setI('sens', v.round())),
              ),
            ),
            Text('$sens', style: const TextStyle(fontWeight: FontWeight.w900)),
            Chip2('إعادة', false, () => setState(() => S.setI('sens', 3))),
          ])),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final sz = MediaQuery.of(context).size;
    Widget tabBtn(String t, int i) => Expanded(
          child: GestureDetector(
            onTap: () {
              Sfx.click();
              setState(() => tab = i);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: tab == i ? cCyan.withOpacity(.22) : Colors.black.withOpacity(.3),
                  border: Border(
                      top: BorderSide(color: tab == i ? cCyan : Colors.transparent, width: 2))),
              child: Text(t,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: tab == i ? Colors.white : const Color(0xFFA5D1E0))),
            ),
          ),
        );
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: min(540, sz.width * 0.94),
          constraints: BoxConstraints(maxHeight: sz.height * 0.92),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF094D65), Color(0xFF042E3E)]),
              border: Border.all(color: Colors.white.withOpacity(.25), width: 1.5),
              borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(alignment: Alignment.center, children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('الإعدادات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              ),
              Positioned(
                left: 12,
                child: GestureDetector(
                  onTap: () {
                    Sfx.click();
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.black.withOpacity(.35),
                        border: Border.all(color: Colors.white.withOpacity(.22)),
                        borderRadius: BorderRadius.circular(8)),
                    child: const Text('إغلاق', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ]),
            Divider(height: 1, color: Colors.white.withOpacity(.12)),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: tab == 0 ? general() : controls(),
              ),
            ),
            Row(children: [tabBtn('عام', 0), tabBtn('التحكم', 1)]),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- menu
class BgPainter extends CustomPainter {
  final Animation<double> t;
  BgPainter(this.t) : super(repaint: t);

  @override
  void paint(Canvas c, Size s) {
    final rect = Offset.zero & s;
    c.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, s.height), const [
            Color(0xFF075976),
            Color(0xFF033548),
            Color(0xFF02202C)
          ], const [0, .55, 1]));
    c.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(
              Offset(s.width * .5, s.height * .35),
              sqrt(s.width * s.width + s.height * s.height) * .45,
              [const Color(0x570EA5E9), const Color(0x000EA5E9)]));
    final gp = Paint()
      ..color = Colors.white.withOpacity(.065)
      ..strokeWidth = 1;
    for (double x = 0; x < s.width; x += 38) {
      c.drawLine(Offset(x, 0), Offset(x, s.height), gp);
    }
    for (double y = 0; y < s.height; y += 38) {
      c.drawLine(Offset(0, y), Offset(s.width, y), gp);
    }
    final sec = t.value * 3600;
    for (int i = 0; i < 6; i++) {
      final sz = 24.0 + (i % 3) * 14;
      final dur = 14 + i * 2.5;
      final u = ((sec + i * 3) / dur) % 1.0;
      final y = ui.lerpDouble(s.height * 1.1, -120, u)!;
      final op = u < .15 ? u / .15 * .7 : (u > .85 ? (1 - u) / .15 * .7 : .7);
      c.save();
      c.translate(s.width * (.10 + i * .15) + sz / 2, y + sz / 2);
      c.rotate(u * 160 * pi / 180);
      final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: sz, height: sz), const Radius.circular(9));
      c.drawRRect(r, Paint()..color = const Color(0xFF38BDF8).withOpacity(.06 * op / .7));
      c.drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = const Color(0xFF7DD3FC).withOpacity(.22 * op / .7));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant BgPainter o) => false;
}

class Menu extends StatefulWidget {
  final void Function(bool hard) onPlay;
  final VoidCallback onTut, onShop;
  const Menu({super.key, required this.onPlay, required this.onTut, required this.onShop});
  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> with SingleTickerProviderStateMixin {
  late final AnimationController bg =
      AnimationController(vsync: this, duration: const Duration(seconds: 3600))..repeat();

  @override
  void dispose() {
    bg.dispose();
    super.dispose();
  }

  void daily() {
    showBox(context, (c) => StatefulBuilder(builder: (c2, st) {
          final got = S.s('daily') == today();
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            dTitle('المكافأة اليومية'),
            dText(got ? 'استلمت مكافأة اليوم، عد غداً!' : 'استلم 100 عملة ذهبية مجاناً'),
            const SizedBox(height: 6),
            Center(
              child: Btn(
                  got ? 'تم الاستلام' : 'استلم',
                  cGreen,
                  got
                      ? null
                      : () {
                          S.setI('coins', S.i('coins') + 100);
                          S.setS('daily', today());
                          st(() {});
                        }),
            ),
            dClose(c2),
          ]);
        })).then((_) {
      if (mounted) setState(() {});
    });
  }

  void stats() {
    final sh = S.i('shots'), h = S.i('hits');
    showBox(context, (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          dTitle('الإحصائيات'),
          dRow('المستوى', '${S.level}'),
          dRow('جواهر الكريستال', '${S.i('crystals')}'),
          dRow('عدد الألعاب', '${S.i('games')}'),
          dRow('أعلى نقاط كلاسيك', '${S.i('bestC')}'),
          dRow('أعلى نقاط هاردكور', '${S.i('bestH')}'),
          dRow('إجمالي الإصابات', '$h'),
          dRow('إجمالي الطلقات', '$sh'),
          dRow('الدقة', '${sh > 0 ? h * 100 ~/ sh : 0}%'),
          dClose(c),
        ]));
  }

  void settings() {
    showDialog(
        context: context,
        barrierColor: const Color(0xD1021822),
        builder: (_) => const SettingsDialog()).then((_) {
      if (mounted) setState(() {});
    });
  }

  Widget nav(IconData ic, String t, Color col, VoidCallback f, bool compact, {String? pill}) {
    final top = Color.lerp(Color.lerp(col, Colors.white, .12), col, .0)!;
    final bot = Color.lerp(col, const Color(0xFF02202C), .45)!;
    return GestureDetector(
      onTap: () {
        Sfx.click();
        f();
      },
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
        Container(
          constraints: BoxConstraints(minWidth: compact ? 76 : 94),
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12, vertical: compact ? 5 : 8),
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bot]),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Color.lerp(col, Colors.white, .3)!, width: 1.5),
              boxShadow: [
                BoxShadow(
                    color: Color.lerp(col, Colors.black, .65)!,
                    offset: const Offset(0, 3.5),
                    blurRadius: 0),
                BoxShadow(
                    color: Colors.black.withOpacity(.4),
                    offset: const Offset(0, 5),
                    blurRadius: 14),
              ]),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(ic, color: Colors.white, size: 20),
            const SizedBox(height: 4),
            Text(t,
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: compact ? 11 : 13)),
          ]),
        ),
        if (pill != null)
          Positioned(
            top: -8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                  color: cAmber,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: const Color(0xFFFEF08A))),
              child: Text(pill,
                  style: const TextStyle(
                      color: Color(0xFF1E1B18), fontSize: 9, fontWeight: FontWeight.w900)),
            ),
          ),
      ]),
    );
  }

  Widget card(String title, bool hard, double w, bool compact) {
    final lv = S.level;
    final col = hard ? cRed : cGreen;
    return Container(
      width: w,
      padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 18, vertical: compact ? 9 : 16),
      decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xEB06384B), Color(0xF2031E2A)]),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: col.withOpacity(.75), width: 1.5),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(.5), blurRadius: 30, offset: const Offset(0, 12))
          ]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('أعلى نقاط: ${S.i(hard ? 'bestH' : 'bestC')}',
            style: const TextStyle(color: Color(0xFFCBE8F2), fontSize: 13, fontWeight: FontWeight.w700)),
        SizedBox(height: compact ? 8 : 12),
        if (hard && lv < 3)
          Btn('يفتح بالمستوى 3', cGreen, null, width: double.infinity)
        else
          HexPlay(hard, () => widget.onPlay(hard)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sz = MediaQuery.of(context).size;
    final compact = sz.height < 430;
    final cw = (sz.width * .30).clamp(195.0, 255.0);
    return Stack(children: [
      Positioned.fill(child: CustomPaint(painter: BgPainter(bg))),
      Positioned(
        left: 14,
        bottom: 10,
        child: Text('v1.0.0',
            textDirection: TextDirection.ltr,
            style: TextStyle(color: const Color(0xFFCBE8F2).withOpacity(.75), fontSize: 12, fontWeight: FontWeight.w800)),
      ),
      SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 6, 14, 8),
        child: Column(children: [
          Row(children: [
            lvBadge(S.level),
            const SizedBox(width: 10),
            xpBlock('المستوى ${S.level} • ${S.i('xp') % 200}/200 اكس بي'),
            const Spacer(),
            badge(crystalIcon(), '${S.i('crystals')}', border: const Color(0x8CA78BFA)),
            const SizedBox(width: 10),
            badge(coinIcon(), '${S.i('coins')}', tc: cGold),
          ]),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Aetheria Dev',
                      style: TextStyle(
                          fontSize: compact ? 24 : (sz.width * .052).clamp(32.0, 48.0),
                          fontWeight: FontWeight.w900,
                          letterSpacing: .8,
                          shadows: [
                            Shadow(color: Colors.black.withOpacity(.55), blurRadius: 18, offset: const Offset(0, 4)),
                            Shadow(color: cCyan.withOpacity(.3), blurRadius: 24),
                          ])),
                  SizedBox(height: compact ? 6 : 12),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    card('كلاسيك', false, cw, compact),
                    const SizedBox(width: 18),
                    card('هاردكور', true, cw, compact),
                  ]),
                ]),
              ),
            ),
          ),
          Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 10, children: [
            nav(Icons.settings, 'الإعدادات', const Color(0xFF0EA5E9), settings, compact),
            nav(Icons.bar_chart, 'الإحصائيات', const Color(0xFFA855F7), stats, compact),
            nav(Icons.card_giftcard, 'يومية', const Color(0xFFF59E0B), daily, compact),
            nav(Icons.help_outline, 'التدريب', const Color(0xFF22C55E), widget.onTut, compact),
            nav(Icons.gps_fixed, 'الأسلحة', const Color(0xFFF97316), widget.onShop, compact),
            nav(Icons.storefront, 'متجر الأسلحة', const Color(0xFFEC4899), widget.onShop, compact,
                pill: 'قيد التطوير'),
          ]),
        ]),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- shop
class ShopScreen extends StatefulWidget {
  final VoidCallback onClose;
  const ShopScreen({super.key, required this.onClose});
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  void buyOrEquip(Weapon w) {
    if (ownsWeapon(w.id)) {
      S.setS('weapon', w.id);
      setState(() {});
      return;
    }
    final my = S.i('coins');
    if (my >= w.price) {
      S.setI('coins', my - w.price);
      S.setI('own_${w.id}', 1);
      S.setS('weapon', w.id);
      Sfx.shatter(false);
      setState(() {});
      showBox(context, (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            dTitle('تم الشراء!', c: const Color(0xFF4ADE80)),
            dText('حصلت على ${w.name} وتم تجهيزه بنجاح.', fs: 15),
            dClose(c),
          ]));
    } else {
      showBox(context, (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            dTitle('رصيد غير كافٍ'),
            dText('تحتاج ${w.price} عملة ذهبية لشراء ${w.name}.\nرصيدك الحالي: $my عملة', fs: 15),
            dClose(c),
          ]));
    }
  }

  Widget hexNode(Widget child, {required List<Color> frame, required List<Color> inner, Color? glow}) {
    return Stack(alignment: Alignment.center, children: [
      if (glow != null)
        Container(
          width: 96,
          height: 84,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              boxShadow: [BoxShadow(color: glow, blurRadius: 26, spreadRadius: 2)]),
        ),
      ClipPath(
        clipper: hexFrameClip,
        child: Container(
          width: 126,
          height: 114,
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: frame)),
        ),
      ),
      ClipPath(
        clipper: hexFrameClip,
        child: Container(
          width: 116,
          height: 104,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              gradient: RadialGradient(center: const Alignment(0, -.1), radius: .8, colors: inner)),
          child: child,
        ),
      ),
    ]);
  }

  Widget pricePill(String t, List<Color> g, Color border, double fs, {Widget? icon}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: g),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: border, width: 2),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(.5), blurRadius: 12, offset: const Offset(0, 4))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[icon, const SizedBox(width: 6)],
          Text(t, style: TextStyle(fontWeight: FontWeight.w900, fontSize: fs, color: Colors.white)),
        ]),
      );

  Widget numHex(int n) => ClipPath(
        clipper: numClip,
        child: Container(
          constraints: const BoxConstraints(minWidth: 52),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          alignment: Alignment.center,
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF065F46), Color(0xFF022C22)])),
          child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
        ),
      );

  Widget node(
      {required String tag,
      required String rarity,
      Color rarityColor = const Color(0xFF86EFAC),
      required String name,
      required Widget hex,
      required Widget price,
      required int num,
      VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              Sfx.click();
              onTap();
            },
      child: SizedBox(
        width: 148,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            constraints: const BoxConstraints(minHeight: 18),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: tag.isEmpty
                ? null
                : BoxDecoration(
                    gradient: LinearGradient(colors: [
                    Colors.transparent,
                    cRed.withOpacity(.9),
                    Colors.transparent
                  ])),
            child: Text(tag,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFFEF08A))),
          ),
          const SizedBox(height: 8),
          Text(rarity, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: rarityColor)),
          const SizedBox(height: 4),
          Text(name,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 2))])),
          const SizedBox(height: 8),
          Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
            hex,
            Positioned(bottom: -12, child: price),
          ]),
          const SizedBox(height: 22),
          numHex(num),
        ]),
      ),
    );
  }

  Widget arrow() => const Padding(
        padding: EdgeInsets.only(bottom: 14),
        child: Text('‹',
            style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFFE2E8F0),
                shadows: [Shadow(color: Color(0xCC38BDF8), blurRadius: 12)])),
      );

  @override
  Widget build(BuildContext context) {
    final eq = selectedWeaponId();
    int maxOwned = 0;
    for (int i = 0; i < weapons.length; i++) {
      if (ownsWeapon(weapons[i].id)) maxOwned = i + 1;
    }
    final linePct = ((maxOwned + 1) / (weapons.length + 2)).clamp(0.0, 1.0);

    final nodes = <Widget>[];
    nodes.add(node(
      tag: '',
      rarity: 'البداية',
      name: 'جوهرتك',
      num: 1,
      hex: hexNode(Image.asset('assets/img/crystal.png', width: 58, height: 58),
          frame: const [Color(0xFF34D399), Color(0xFF065F46)],
          inner: const [Color(0xFF115E59), Color(0xFF062C3B)],
          glow: const Color(0x7334D399)),
      price: pricePill('جوهرتك', const [Color(0xFF22C55E), Color(0xFF15803D)], const Color(0xFFBBF7D0), 13),
      onTap: () => showBox(context, (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            dTitle('جوهرتك'),
            dText('رصيد الجواهر الحالي: ${S.i('crystals')} جوهرة', fs: 14),
            dClose(c),
          ])),
    ));
    for (final w in weapons) {
      final owned = ownsWeapon(w.id), isEq = eq == w.id;
      nodes.add(arrow());
      nodes.add(node(
        tag: w.tag,
        rarity: w.rarity,
        name: w.name,
        num: w.num,
        onTap: () => buyOrEquip(w),
        hex: hexNode(
            Image.asset('assets/img/${w.id}.png', width: 98, height: 62, fit: BoxFit.contain),
            frame: isEq
                ? const [Color(0xFF4ADE80), Color(0xFF16A34A)]
                : (owned
                    ? const [Color(0xFF34D399), Color(0xFF065F46)]
                    : const [Color(0xFF64748B), Color(0xFF1E293B)]),
            inner: owned
                ? const [Color(0xFF115E59), Color(0xFF062C3B)]
                : const [Color(0xFF1E293B), Color(0xFF0F172A)],
            glow: isEq ? const Color(0x884ADE80) : null),
        price: isEq
            ? pricePill('مجهّز', const [Color(0xFF22C55E), Color(0xFF15803D)], const Color(0xFFBBF7D0), 13)
            : (owned
                ? pricePill('اختر', const [Color(0xFF22C55E), Color(0xFF15803D)], const Color(0xFFBBF7D0), 13)
                : pricePill('${w.price}', const [Color(0xFFF97316), Color(0xFFC2410C)], const Color(0xFFFDE047), 15,
                    icon: coinIcon(16))),
      ));
    }
    nodes.add(arrow());
    nodes.add(node(
      tag: '',
      rarity: 'قريباً',
      rarityColor: const Color(0xFF94A3B8),
      name: 'قيد التطوير',
      num: 8,
      hex: hexNode(const Icon(Icons.lock_outline, size: 42, color: Color(0xFF94A3B8)),
          frame: const [Color(0xFF64748B), Color(0xFF1E293B)],
          inner: const [Color(0xFF1E293B), Color(0xFF0F172A)]),
      price: pricePill('قيد التطوير', const [Color(0xFF475569), Color(0xFF1E293B)], const Color(0xFF94A3B8), 12),
      onTap: () => showBox(context, (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            dTitle('قيد التطوير'),
            dText('أسلحة جديدة قادمة قريباً في التحديث القادم!'),
            dClose(c),
          ])),
    ));

    return Container(
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, .55, 1],
              colors: [Color(0xFF0E2B5C), Color(0xFF091E42), Color(0xFF051129)])),
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _ShopGrid())),
        SafeArea(
          minimum: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Column(children: [
            Row(children: [
              lvBadge(S.level),
              const SizedBox(width: 10),
              xpBlock('المستوى ${S.level} • ${S.i('xp') % 200}/200', tc: const Color(0xFFE2E8F0)),
              const SizedBox(width: 10),
              badge(coinIcon(), '${S.i('coins')}', tc: cGold),
              const SizedBox(width: 10),
              badge(crystalIcon(), '${S.i('crystals')}', border: const Color(0x8CA78BFA)),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  Sfx.click();
                  widget.onClose();
                },
                child: ClipPath(
                  clipper: shopXClip,
                  child: Container(
                    width: 52,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFEF4444), Color(0xFF991B1B)])),
                    child: const Text('×',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ),
              ),
            ]),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < nodes.length; i++) ...[
                            if (i > 0) const SizedBox(width: 12),
                            nodes[i],
                          ]
                        ]),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(50, 0, 50, 14),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    border: Border.all(color: Colors.white.withOpacity(.12)),
                    borderRadius: BorderRadius.circular(6)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: linePct,
                      child: Container(
                          decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                  colors: [Color(0xFF4ADE80), Color(0xFF22C55E), Color(0xFF16A34A)]),
                              boxShadow: [
                            BoxShadow(color: const Color(0xFF4ADE80).withOpacity(.9), blurRadius: 14)
                          ])),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _ShopGrid extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = const Color(0xFF94C5FF).withOpacity(.08)
      ..strokeWidth = 1;
    for (double x = 0; x < s.width; x += 32) {
      c.drawLine(Offset(x, 0), Offset(x, s.height), p);
    }
    for (double y = 0; y < s.height; y += 32) {
      c.drawLine(Offset(0, y), Offset(s.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}
