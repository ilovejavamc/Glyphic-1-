import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core.dart';
import 'ui.dart';

class Genre {
  final String id, name;
  final List<Color> pal;
  const Genre(this.id, this.name, this.pal);
}

const genres = [
  Genre('electro', 'Электроника', [Color(0xFF4DE2FF), Color(0xFF7B61FF)]),
  Genre('hiphop', 'Хип-хоп', [Color(0xFFFFB020), Color(0xFFD71921)]),
  Genre('indie', 'Инди', [Color(0xFF7DFFB0), Color(0xFFE8F5EE)]),
  Genre('rock', 'Рок', [Color(0xFFD71921), Color(0xFFFF7A00)]),
  Genre('jazz', 'Джаз', [Color(0xFFFFD166), Color(0xFF8E5BFF)]),
  Genre('ambient', 'Эмбиент', [Color(0xFF8EC5FF), Color(0xFFE8D5FF)]),
  Genre('pop', 'Поп', [Color(0xFFFF5DA2), Color(0xFFFFC857)]),
  Genre('phonk', 'Фонк', [Color(0xFFB000FF), Color(0xFFD71921)]),
];

/// Выбранные рекомендации. Меняются удержанием точек.
final recs = ValueNotifier<Set<String>>({'electro', 'indie'});

void toggleGenre(String id) {
  final n = Set<String>.of(recs.value);
  if (!n.remove(id)) n.add(id);
  recs.value = n;
  HapticFeedback.mediumImpact();
}

Future<List<Track>> recommended([String? only]) async {
  final all = await searchAll('');
  final ids = only != null ? {only} : recs.value;
  final l = ids.isEmpty ? all : all.where((t) => ids.contains(t.genre)).toList();
  return l;
}

Color _smp(List<Color> l, double u) {
  final f = u * l.length, a = f.floor() % l.length, b = (a + 1) % l.length;
  return Color.lerp(l[a], l[b], f - f.floor())!;
}

List<Color> paletteFor(Set<String> ids) {
  final m = <Color>[for (final g in genres) if (ids.contains(g.id)) ...g.pal];
  final src = m.isEmpty ? const [Color(0xFFB8B8B4), Color(0xFF6E6E6A)] : m;
  return [for (var i = 0; i < 8; i++) _smp(src, i / 8)];
}

String _greeting() {
  final h = DateTime.now().hour;
  return h >= 5 && h < 12 ? 'Доброе утро' : h >= 12 && h < 18 ? 'Добрый день' : h >= 18 && h < 23 ? 'Добрый вечер' : 'Доброй ночи';
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext c) => ListView(padding: const EdgeInsets.only(bottom: 24), children: const [
        Header('Glyphic (1)', leading: LogoMark(size: 34)),
        RecHero(),
        SizedBox(height: 20),
        Section('Ваши жанры'),
        OrbRow(),
        SizedBox(height: 22),
        RecTracks(),
      ]);
}

class RecHero extends StatefulWidget {
  const RecHero({super.key});
  @override
  State<RecHero> createState() => _RecHeroState();
}

class _RecHeroState extends State<RecHero> with TickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(hours: 1))..repeat();
  late final AnimationController f = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..value = 1;
  late final AnimationController hold = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  late List<Color> from = paletteFor(recs.value), to = from;

  @override
  void initState() {
    super.initState();
    recs.addListener(_changed);
  }

  void _changed() {
    final k = Curves.easeInOut.transform(f.value);
    from = [for (var i = 0; i < 8; i++) Color.lerp(from[i], to[i], k)!];
    to = paletteFor(recs.value);
    f.forward(from: 0);
  }

  @override
  void dispose() {
    recs.removeListener(_changed);
    a.dispose();
    f.dispose();
    hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: c.np.bg, borderRadius: BorderRadius.circular(28), border: Border.all(color: c.np.line)),
          child: Column(children: [
            GestureDetector(
              onTapDown: (_) => hold.forward(),
              onTapUp: (_) => hold.reverse(),
              onTapCancel: () => hold.reverse(),
              onLongPress: () {
                HapticFeedback.heavyImpact();
                hold.reverse();
                showTuning(c);
              },
              child: AnimatedBuilder(
                animation: Listenable.merge([a, f, hold]),
                builder: (_, __) => CustomPaint(
                  size: const Size(double.infinity, 160),
                  painter: _HeroP(a.value * 3600, Curves.easeInOut.transform(f.value), hold.value, from, to, c.np),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 12, 16),
              child: Row(children: [
                Expanded(
                  child: ValueListenableBuilder<Set<String>>(
                    valueListenable: recs,
                    builder: (c, r, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_greeting().toUpperCase(), style: lbl(c)),
                      const SizedBox(height: 6),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          r.isEmpty ? 'ВСЁ ПОДРЯД' : genres.where((g) => r.contains(g.id)).map((g) => g.name.toUpperCase()).join(' · '),
                          key: ValueKey(r.join()),
                          maxLines: 2,
                          style: dot(c, 20),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('УДЕРЖИВАЙТЕ ТОЧКИ — ИЗМЕНИТЬ', style: lbl(c)),
                    ]),
                  ),
                ),
                const SizedBox(width: 10),
                Press(
                  heavy: true,
                  onTap: () async {
                    final l = await recommended();
                    if (l.isNotEmpty) player.play(l, 0);
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: c.np.red, shape: BoxShape.circle),
                    child: const Center(child: DotIcon('play', size: 26, color: Colors.white)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      );
}

class _HeroP extends CustomPainter {
  final double t, k, press;
  final List<Color> from, to;
  final NP p;
  _HeroP(this.t, this.k, this.press, this.from, this.to, this.p);
  @override
  void paint(Canvas cv, Size s) {
    const cols = 36;
    final cell = s.width / cols, rows = (s.height / cell).floor(), oy = (s.height - rows * cell) / 2;
    final pal = [for (var i = 0; i < 8; i++) Color.lerp(from[i], to[i], k)!];
    final paint = Paint();
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final u = x / (cols - 1), v = y / (rows - 1);
        final c1 = .5 + .26 * math.sin(u * math.pi * 2.2 + t * .9), c2 = .5 + .18 * math.sin(u * math.pi * 3.4 - t * 1.3 + 1.7);
        var a = math.max((1 - (v - c1).abs() / .30).clamp(0.0, 1.0), (1 - (v - c2).abs() / .22).clamp(0.0, 1.0) * .8);
        final px = (x + .5) * cell, py = (y + .5) * cell + oy;
        if (press > 0) {
          final d = math.sqrt(math.pow(px - s.width / 2, 2) + math.pow(py - s.height / 2, 2)) / s.width;
          a = (a + math.sin(d * 18 - press * 9) * press * .35).clamp(0.0, 1.0);
        }
        final col = _smp(pal, (u * .9 + v * .4 + t * .1 + math.sin(u * 4 + t) * .06) % 1.0);
        final lit = a > .12;
        paint.color = lit ? col.withOpacity(.35 + .65 * a) : p.line;
        cv.drawCircle(Offset(px, py), cell * (lit ? .14 + .34 * a : .1), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HeroP o) => true;
}

/// Круглая точечная «планета» жанра. Включённая переливается, выключенная тусклая.
class GenreOrb extends StatefulWidget {
  final Genre g;
  final bool on;
  final VoidCallback? onTap, onLongPress;
  final double size;
  const GenreOrb(this.g, {super.key, required this.on, this.onTap, this.onLongPress, this.size = 64});
  @override
  State<GenreOrb> createState() => _GenreOrbState();
}

class _GenreOrbState extends State<GenreOrb> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(hours: 1))..repeat();
  bool down = false;
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => down = true),
        onTapUp: (_) => setState(() => down = false),
        onTapCancel: () => setState(() => down = false),
        onTap: widget.onTap,
        onLongPress: () {
          HapticFeedback.heavyImpact();
          widget.onLongPress?.call();
        },
        child: AnimatedScale(
          scale: down ? .88 : 1,
          duration: const Duration(milliseconds: 150),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedBuilder(
              animation: a,
              builder: (_, __) => CustomPaint(size: Size.square(widget.size), painter: _OrbP(a.value * 3600, widget.g, widget.on, c.np)),
            ),
            const SizedBox(height: 8),
            Text(widget.g.name.toUpperCase(), style: lbl(c, color: widget.on ? c.np.fg : null)),
          ]),
        ),
      );
}

class _OrbP extends CustomPainter {
  final double t;
  final Genre g;
  final bool on;
  final NP p;
  _OrbP(this.t, this.g, this.on, this.p);
  @override
  void paint(Canvas cv, Size s) {
    const n = 9;
    final cell = s.width / n, paint = Paint();
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final dx = x - 4.0, dy = y - 4.0, r = math.sqrt(dx * dx + dy * dy);
        if (r > 4.4) continue;
        if (on) {
          final idx = (math.atan2(dy, dx) / (2 * math.pi) + .5 + t * .25 + r * .05) % 1.0;
          paint.color = Color.lerp(g.pal[0], g.pal[1], math.sin(idx * 2 * math.pi) * .5 + .5)!;
          cv.drawCircle(Offset((x + .5) * cell, (y + .5) * cell), cell * (.34 + .1 * math.sin(r * 1.2 - t * 3)), paint);
        } else {
          paint.color = p.dim.withOpacity(.55);
          cv.drawCircle(Offset((x + .5) * cell, (y + .5) * cell), cell * .17, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_OrbP o) => true;
}

class OrbRow extends StatelessWidget {
  const OrbRow({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>>(
        valueListenable: recs,
        builder: (c, r, _) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final g in genres.where((g) => r.contains(g.id)))
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: GenreOrb(g, on: true, onTap: () async {
                  final l = await recommended(g.id);
                  if (l.isNotEmpty) player.play(l, 0);
                }, onLongPress: () => toggleGenre(g.id)),
              ),
            GestureDetector(
              onTap: () => showTuning(c),
              onLongPress: () => showTuning(c),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.np.line)),
                child: Center(child: DotIcon('plus', size: 22, color: c.np.dim)),
              ),
            ),
          ]),
        ),
      );
}

void showTuning(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.np.bg,
    shape: RoundedRectangleBorder(borderRadius: const BorderRadius.vertical(top: Radius.circular(28)), side: BorderSide(color: context.np.line)),
    builder: (c) => Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 14),
        Container(width: 36, height: 4, decoration: BoxDecoration(color: c.np.line, borderRadius: BorderRadius.circular(9))),
        const Section('Рекомендации'),
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 18), child: Text('ТАП ИЛИ УДЕРЖАНИЕ — ВКЛЮЧИТЬ И ВЫКЛЮЧИТЬ ЖАНР. ТОЧКИ НА ГЛАВНОЙ ПЕРЕЛИВАЮТСЯ В ЕГО ЦВЕТАХ.', textAlign: TextAlign.center, style: lbl(c))),
        ValueListenableBuilder<Set<String>>(
          valueListenable: recs,
          builder: (c, r, _) => Wrap(
            spacing: 22,
            runSpacing: 20,
            alignment: WrapAlignment.center,
            children: [for (final g in genres) GenreOrb(g, on: r.contains(g.id), onTap: () => toggleGenre(g.id), onLongPress: () => toggleGenre(g.id))],
          ),
        ),
      ]),
    ),
  );
}

class RecTracks extends StatelessWidget {
  const RecTracks({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([recs, enabled]),
        builder: (c, _) => FutureBuilder<List<Track>>(
          future: recommended(),
          builder: (c, s) {
            if (!s.hasData) return const SizedBox(height: 120, child: Center(child: DotWave(w: 60, h: 28)));
            if (s.data!.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Empty('Для этих жанров\nпока нет треков'));
            return TrackList(s.data!, key: ValueKey(recs.value.join()), label: 'Подборка', embedded: true);
          },
        ),
      );
}
