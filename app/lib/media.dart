import 'dart:math';
import 'dart:ui' as ui;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'store.dart';

/// Decoded images used by the game canvas.
class Imgs {
  static final Map<String, ui.Image> m = {};
  static const names = ['coin', 'crystal', 'pistol', 'smg', 'shotgun', 'rifle', 'sniper', 'rpg'];

  static Future<void> load() async {
    for (final n in names) {
      try {
        final d = await rootBundle.load('assets/img/$n.png');
        final c = await ui.instantiateImageCodec(d.buffer.asUint8List());
        final f = await c.getNextFrame();
        m[n] = f.image;
      } catch (_) {}
    }
  }
}

/// Sound effects and music (rendered from the original synth patterns).
class Sfx {
  static AudioPlayer? _bgm;
  static final List<AudioPlayer> _shootP = [];
  static int _si = 0;
  static AudioPool? _shoot0, _shatS, _shatB, _click, _danger;
  static bool ready = false;
  static String _mode = 'menu', _cur = '';
  static bool _suspended = false;

  static Future<void> init() async {
    try {
      for (int i = 0; i < 8; i++) {
        final sp = AudioPlayer();
        await sp.setReleaseMode(ReleaseMode.stop);
        _shootP.add(sp);
      }
      _shatS = await AudioPool.create(source: AssetSource('sfx/shatter_s.wav'), maxPlayers: 3);
      _shatB = await AudioPool.create(source: AssetSource('sfx/shatter_b.wav'), maxPlayers: 2);
      _click = await AudioPool.create(source: AssetSource('sfx/click.wav'), maxPlayers: 2);
      _danger = await AudioPool.create(source: AssetSource('sfx/danger.wav'), maxPlayers: 2);
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.loop);
      _bgm = p;
      ready = true;
    } catch (_) {}
  }

  static void _play(AudioPool? p, double v) {
    if (!S.b('sfx') || p == null) return;
    try {
      p.start(volume: v);
    } catch (_) {}
  }

  static const _shootN = ['105', '1075', '11'];
  static void shoot() {
    if (!S.b('sfx') || _shootP.isEmpty) return;
    final p = _shootP[_si];
    _si = (_si + 1) % _shootP.length;
    final n = _shootN[Random().nextInt(3)];
    () async {
      try {
        await p.stop();
        await p.play(AssetSource('sfx/shoot_$n.wav'), volume: 1.0);
      } catch (_) {}
    }();
  }
  static void shatter(bool big) => _play(big ? _shatB : _shatS, 1.0);
  static void click() => _play(_click, 1.0);
  static void danger() => _play(_danger, 1.0);

  static double _vol(String m) => m == 'menu' ? 0.45 : (m == 'hype' ? 0.55 : 0.38);

  /// mode: 'menu' | 'game' | 'hype'
  static Future<void> music(String mode) async {
    _mode = mode;
    final p = _bgm;
    if (!ready || p == null) return;
    try {
      if (!S.b('bgm')) {
        await p.stop();
        _cur = '';
        return;
      }
      if (_suspended) return;
      if (_cur == mode) {
        await p.setVolume(_vol(mode));
        return;
      }
      _cur = mode;
      await p.play(AssetSource('sfx/bgm_$mode.wav'), volume: _vol(mode));
    } catch (_) {}
  }

  static Future<void> refreshMusic() => music(_mode);

  static Future<void> suspend() async {
    _suspended = true;
    try {
      await _bgm?.pause();
    } catch (_) {}
  }

  static Future<void> resume() async {
    _suspended = false;
    try {
      if (S.b('bgm')) {
        if (_cur.isEmpty) {
          await music(_mode);
        } else {
          await _bgm?.resume();
        }
      }
    } catch (_) {}
  }
}
