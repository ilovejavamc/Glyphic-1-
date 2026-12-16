import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core.dart';
import 'package:flutter_dynamic_icon_plus/flutter_dynamic_icon_plus.dart';
import 'fonts.dart';
import 'icons.dart';

final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
final searchCtl = TextEditingController();

class NP {
  final Color bg, fg, dim, line, red;
  const NP(this.bg, this.fg, this.dim, this.line, this.red);
  static const dark = NP(Color(0xFF000000), Color(0xFFF2F2F0), Color(0xFF7D7D7A), Color(0xFF2A2A2A), Color(0xFFD71921));
  static const light = NP(Color(0xFFF1F0EC), Color(0xFF0A0A0A), Color(0xFF85857F), Color(0xFFD6D5CF), Color(0xFFD71921));
}

extension NPx on BuildContext {
  NP get np => Theme.of(this).brightness == Brightness.dark ? NP.dark : NP.light;
}

// Шрифты берутся из настроек. Pixelify Sans подхватывает кириллицу, если в шрифте нет букв.
TextStyle _apply(String id, TextStyle b, bool title) {
  final fb = GoogleFonts.pixelifySans().fontFamily!;
  switch (id) {
    case 'roboto':
      return GoogleFonts.roboto(textStyle: b);
    case 'jb':
      return GoogleFonts.jetBrainsMono(textStyle: b);
    case 'ndot':
    case 'custom':
      final f = fontFamilies[id];
      if (f != null) return b.copyWith(fontFamily: f, fontFamilyFallback: [fb]);
  }
  return title ? GoogleFonts.doto(textStyle: b).copyWith(fontFamilyFallback: [fb]) : GoogleFonts.jetBrainsMono(textStyle: b);
}

TextStyle dot(BuildContext c, double s, {Color? color}) =>
    _apply(fontTitle.value, TextStyle(fontSize: s, fontWeight: FontWeight.w800, color: color ?? c.np.fg, height: 1.05, letterSpacing: s * .04), true);
TextStyle mono(BuildContext c, double s, {Color? color, double ls = 0}) =>
    _apply(fontBody.value, TextStyle(fontSize: s, color: color ?? c.np.fg, letterSpacing: ls), false);
TextStyle lbl(BuildContext c, {Color? color}) => mono(c, 11, color: color ?? c.np.dim, ls: 1.4);
String fmt(num s) => '${s ~/ 60}:${(s % 60).floor().toString().padLeft(2, '0')}';

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? NP.dark : NP.light;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    scaffoldBackgroundColor: p.bg,
    splashFactory: NoSplash.splashFactory,
    colorScheme: ColorScheme.fromSeed(seedColor: p.red, brightness: b).copyWith(surface: p.bg, primary: p.red),
    textTheme: GoogleFonts.jetBrainsMonoTextTheme(ThemeData(brightness: b).textTheme).apply(bodyColor: p.fg, displayColor: p.fg),
    extensions: [FontExt(fontTitle.value, fontBody.value, fontRev.value)],
  );
}

/// Точечная иконка. При смене рисунка точки перетекают в новый (play ⇄ pause, ♡ ⇄ ♥).
class DotIcon extends StatefulWidget {
  final String name;
  final double size;
  final Color? color;
  const DotIcon(this.name, {super.key, this.size = 24, this.color});
  @override
  State<DotIcon> createState() => _DotIconState();
}

class _DotIconState extends State<DotIcon> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))..value = 1;
  late String from = widget.name;
  @override
  void didUpdateWidget(DotIcon o) {
    super.didUpdateWidget(o);
    if (o.name != widget.name) {
      from = o.name;
      a.forward(from: 0);
    }
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AnimatedBuilder(
        animation: a,
        builder: (_, __) => CustomPaint(size: Size.square(widget.size), painter: _IconP(ic[from]!.split('/'), ic[widget.name]!.split('/'), a.value, widget.color ?? c.np.fg)),
      );
}

class _IconP extends CustomPainter {
  final List<String> a, b;
  final double t;
  final Color col;
  _IconP(this.a, this.b, this.t, this.col);
  bool _on(List<String> g, int x, int y) => y < g.length && x < g[y].length && g[y][x] == '#';
  @override
  void paint(Canvas cv, Size s) {
    final w = math.max(a[0].length, b[0].length), h = math.max(a.length, b.length);
    final cell = s.width / math.max(w, h), p = Paint()..color = col;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final tt = Curves.easeOutBack.transform((t * 1.5 - (x + y) / (w + h) * .5).clamp(0.0, 1.0));
        final f = (_on(a, x, y) ? 1.0 : 0.0) + ((_on(b, x, y) ? 1.0 : 0.0) - (_on(a, x, y) ? 1.0 : 0.0)) * tt;
        if (f > .02) cv.drawCircle(Offset((x + .5) * cell, (y + .5) * cell), cell * .4 * f, p);
      }
    }
  }

  @override
  bool shouldRepaint(_IconP o) => true;
}

/// Бегущая волна из точек, как на иконке приложения.
class DotWave extends StatefulWidget {
  final double w, h;
  final bool live;
  const DotWave({super.key, this.w = 48, this.h = 22, this.live = true});
  @override
  State<DotWave> createState() => _DotWaveState();
}

class _DotWaveState extends State<DotWave> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(hours: 1))..repeat();
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AnimatedBuilder(
        animation: a,
        builder: (_, __) => CustomPaint(size: Size(widget.w, widget.h), painter: _WaveP(widget.live ? a.value * 3600 : 0, c.np)),
      );
}

class _WaveP extends CustomPainter {
  final double t;
  final NP p;
  _WaveP(this.t, this.p);
  @override
  void paint(Canvas cv, Size s) {
    final n = (s.width / 5).floor();
    for (var k = 0; k < 3; k++) {
      for (var i = 0; i < n; i++) {
        final v = math.sin(i * .55 - t * 3 + k * 1.1);
        final r = s.height * .07 * (1 + .45 * v);
        final col = k == 1 ? p.red : p.fg.withOpacity(.45 + .35 * v.abs());
        cv.drawCircle(Offset((i + .5) * s.width / n, s.height / 2 + (k - 1) * s.height * .3 + v * s.height * .16), r, Paint()..color = col);
      }
    }
  }

  @override
  bool shouldRepaint(_WaveP o) => true;
}

/// Мини-эквалайзер 3x5 точек.
class DotEq extends StatefulWidget {
  final bool live;
  final Color? color;
  const DotEq({super.key, required this.live, this.color});
  @override
  State<DotEq> createState() => _DotEqState();
}

class _DotEqState extends State<DotEq> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(hours: 1))..repeat();
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AnimatedBuilder(
        animation: a,
        builder: (_, __) => CustomPaint(size: const Size(18, 20), painter: _EqP(widget.live ? a.value * 3600 : 0, widget.color ?? c.np.red, widget.live)),
      );
}

class _EqP extends CustomPainter {
  final double t;
  final Color col;
  final bool live;
  _EqP(this.t, this.col, this.live);
  @override
  void paint(Canvas cv, Size s) {
    for (var x = 0; x < 3; x++) {
      final hgt = live ? 1 + ((math.sin(t * (5 + x * 1.7) + x * 2) * .5 + .5) * 4).round() : 1;
      for (var y = 0; y < 5; y++) {
        if (y >= 5 - hgt) cv.drawCircle(Offset(3 + x * 6.0, 2 + y * 4.0), 1.8, Paint()..color = col);
      }
    }
  }

  @override
  bool shouldRepaint(_EqP o) => true;
}

class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool heavy;
  const Press({super.key, required this.child, this.onTap, this.heavy = false});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool d = false;
  @override
  Widget build(BuildContext c) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => d = true),
        onTapUp: (_) => setState(() => d = false),
        onTapCancel: () => setState(() => d = false),
        onTap: () {
          widget.heavy ? HapticFeedback.lightImpact() : HapticFeedback.selectionClick();
          widget.onTap?.call();
        },
        child: AnimatedScale(scale: d ? .92 : 1, duration: const Duration(milliseconds: 110), curve: Curves.easeOut, child: widget.child),
      );
}

class Rise extends StatelessWidget {
  final int i;
  final Widget child;
  const Rise(this.i, this.child, {super.key});
  @override
  Widget build(BuildContext c) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 360 + math.min(i, 10) * 50),
        curve: Curves.easeOutCubic,
        builder: (_, v, ch) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: ch)),
        child: child,
      );
}

class Tag extends StatelessWidget {
  final String t;
  final Color? color;
  const Tag(this.t, {super.key, this.color});
  @override
  Widget build(BuildContext c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(border: Border.all(color: color ?? c.np.line), borderRadius: BorderRadius.circular(99)),
        child: Text(t.toUpperCase(), style: mono(c, 10, color: color ?? c.np.dim, ls: 1)),
      );
}

class _Dots extends CustomPainter {
  final Color color;
  final double gap, r;
  final bool grid;
  _Dots(this.color, {this.gap = 14, this.r = .8, this.grid = true});
  @override
  void paint(Canvas cv, Size s) {
    final p = Paint()..color = color;
    for (double y = grid ? gap / 2 : 0.5; y < s.height; y += gap) {
      for (double x = gap / 2; x < s.width; x += gap) {
        cv.drawCircle(Offset(x, y), r, p);
      }
    }
  }

  @override
  bool shouldRepaint(_Dots o) => o.color != color;
}

class DotLine extends StatelessWidget {
  const DotLine({super.key});
  @override
  Widget build(BuildContext c) => SizedBox(height: 2, width: double.infinity, child: CustomPaint(painter: _Dots(c.np.line, gap: 6, r: .9, grid: false)));
}

class Header extends StatelessWidget {
  final String title;
  final String? sub;
  final Widget? leading;
  const Header(this.title, {super.key, this.sub, this.leading});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Flexible(child: Text(title.toUpperCase(), style: dot(c, 28), overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 12),
          const DotWave(w: 32, h: 20),
          const Spacer(),
          if (sub != null) Text(sub!.toUpperCase(), style: lbl(c)),
        ]),
      );
}

class Section extends StatelessWidget {
  final String t;
  const Section(this.t, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child: Row(children: [
          Text('// ${t.toUpperCase()}', style: lbl(c)),
          const SizedBox(width: 10),
          const Expanded(child: DotLine()),
        ]),
      );
}

String short(Src s) => const {Src.youtube: 'YT', Src.soundcloud: 'SC', Src.spotify: 'SP', Src.deezer: 'DZ', Src.yandex: 'YA', Src.vk: 'VK'}[s]!;

class TrackList extends StatelessWidget {
  final List<Track> tracks;
  final String label;
  const TrackList(this.tracks, {super.key, this.label = 'Треки'});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([player, favorites]),
        builder: (c, _) => ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: tracks.length + 1,
          itemBuilder: (c, k) {
            if (k == 0) return Section('$label · ${tracks.length}');
            final i = k - 1, t = tracks[i];
            final on = player.current?.id == t.id;
            final fav = favorites.value.any((x) => x.id == t.id);
            return Rise(
              i,
              Press(
                onTap: () => player.play(tracks, i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(children: [
                        SizedBox(
                          width: 30,
                          child: on ? DotEq(live: player.playing) : Text((i + 1).toString().padLeft(2, '0'), style: mono(c, 12, color: c.np.dim, ls: 1)),
                        ),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 250),
                              style: dot(c, 21, color: on ? c.np.red : c.np.fg),
                              child: Text(t.title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            const SizedBox(height: 4),
                            Text('${t.artist.toUpperCase()}  ·  ${fmt(t.seconds)}', style: mono(c, 11, color: c.np.dim, ls: 1)),
                          ]),
                        ),
                        Tag(short(t.src)),
                        const SizedBox(width: 6),
                        Press(
                          heavy: true,
                          onTap: () => toggleFav(t),
                          child: Padding(padding: const EdgeInsets.all(8), child: DotIcon(fav ? 'heart' : 'heartO', size: 20, color: fav ? c.np.red : c.np.dim)),
                        ),
                      ]),
                    ),
                    const DotLine(),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}

class Empty extends StatelessWidget {
  final String text;
  const Empty(this.text, {super.key});
  @override
  Widget build(BuildContext c) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const DotWave(w: 150, h: 70),
          const SizedBox(height: 20),
          Text(text.toUpperCase(), textAlign: TextAlign.center, style: lbl(c)),
        ]),
      );
}

class Results extends StatelessWidget {
  final String q;
  const Results(this.q, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<Src>>(
        valueListenable: enabled,
        builder: (c, _, __) => FutureBuilder<List<Track>>(
          future: searchAll(q),
          builder: (c, s) {
            if (!s.hasData) return const Center(child: DotWave(w: 60, h: 28));
            if (s.data!.isEmpty) return const Empty('Ничего не найдено');
            return TrackList(s.data!, label: q.isEmpty ? 'Для вас' : 'Результаты');
          },
        ),
      );
}

void showSources(BuildContext context) {
  HapticFeedback.selectionClick();
  showModalBottomSheet(
    context: context,
    backgroundColor: context.np.bg,
    shape: RoundedRectangleBorder(borderRadius: const BorderRadius.vertical(top: Radius.circular(28)), side: BorderSide(color: context.np.line)),
    builder: (c) => ValueListenableBuilder<Set<Src>>(
      valueListenable: enabled,
      builder: (c, v, _) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 14),
          Container(width: 36, height: 4, decoration: BoxDecoration(color: c.np.line, borderRadius: BorderRadius.circular(9))),
          const Section('Источники'),
          for (final e in Src.values.asMap().entries)
            Rise(
              e.key,
              Press(
                onTap: () {
                  final n = Set<Src>.of(v);
                  if (n.contains(e.value)) {
                    if (n.length > 1) n.remove(e.value);
                  } else {
                    n.add(e.value);
                  }
                  enabled.value = n;
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                  child: Row(children: [
                    SizedBox(width: 34, child: Text(short(e.value), style: lbl(c))),
                    Expanded(child: Text(e.value.label.toUpperCase(), style: dot(c, 20, color: v.contains(e.value) ? c.np.fg : c.np.dim))),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      width: v.contains(e.value) ? 14 : 8,
                      height: v.contains(e.value) ? 14 : 8,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: v.contains(e.value) ? c.np.red : c.np.line),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext c) => const Column(children: [Header('Glyphic (1)', leading: LogoMark(size: 34)), Expanded(child: Results(''))]);
}

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});
  @override
  Widget build(BuildContext c) => Column(children: [
        const Header('Медиатека'),
        Expanded(
          child: ValueListenableBuilder<List<Track>>(
            valueListenable: favorites,
            builder: (c, f, _) => f.isEmpty ? const Empty('Тапните по сердцу у трека,\nчтобы сохранить его') : TrackList(f, label: 'Избранное'),
          ),
        ),
      ]);
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchState();
}

class _SearchState extends State<SearchPage> {
  @override
  Widget build(BuildContext c) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 10, 6),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: searchCtl,
                onChanged: (_) => setState(() {}),
                cursorColor: c.np.red,
                style: mono(c, 14, ls: .5),
                decoration: InputDecoration(
                  hintText: 'ПОИСК',
                  hintStyle: lbl(c),
                  prefixIcon: Padding(padding: const EdgeInsets.all(13), child: DotIcon('search', size: 20, color: c.np.dim)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: c.np.line)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: c.np.red, width: 1.4)),
                ),
              ),
            ),
            Press(onTap: () => showSources(c), child: Padding(padding: const EdgeInsets.all(14), child: DotIcon('tune', size: 22))),
          ]),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: searchCtl.text.trim().isEmpty ? const Empty('Найдите музыку\nиз всех источников сразу') : Results(searchCtl.text),
          ),
        ),
      ]);
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext c) => ValueListenableBuilder<ThemeMode>(
        valueListenable: themeMode,
        builder: (c, m, _) => ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          const Header('Настройки'),
          const Section('Тема'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(spacing: 8, children: [
              for (final e in {ThemeMode.system: 'Система', ThemeMode.dark: 'Тёмная', ThemeMode.light: 'Светлая'}.entries)
                Press(
                  onTap: () => themeMode.value = e.key,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: m == e.key ? c.np.fg : Colors.transparent,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: m == e.key ? c.np.fg : c.np.line),
                    ),
                    child: Text(e.value.toUpperCase(), style: mono(c, 12, color: m == e.key ? c.np.bg : c.np.dim, ls: 1)),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 28),
          const Section('Шрифты'),
          const FontPicker(),
          const SizedBox(height: 14),
          const Section('Логотип'),
          const LogoPicker(),
          const SizedBox(height: 28),
          const Section('Источники'),
          Press(
            onTap: () => showSources(c),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(children: [
                Expanded(child: Text('${enabled.value.length} ИЗ 6 ВКЛЮЧЕНО', style: mono(c, 13, ls: 1))),
                DotIcon('tune', size: 20, color: c.np.dim),
              ]),
            ),
          ),
          const SizedBox(height: 40),
          const Center(child: DotWave(w: 120, h: 50)),
          const SizedBox(height: 12),
          Center(child: Text('GLYPHIC (1)  v0.4.0', style: lbl(c))),
        ]),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 2;
  static const names = ['home', 'lib', 'search', 'tune'];
  static const pages = [HomePage(), LibraryPage(), SearchPage(), SettingsPage()];
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _Dots(c.np.line.withOpacity(.6)))),
          SafeArea(
            bottom: false,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(a), child: w)),
              child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
            ),
          ),
        ]),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const MiniPlayer(),
            Container(
              height: 62,
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              decoration: BoxDecoration(color: c.np.bg, borderRadius: BorderRadius.circular(31), border: Border.all(color: c.np.line)),
              child: LayoutBuilder(
                builder: (c, box) => Stack(children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutBack,
                    left: tab * box.maxWidth / 4 + box.maxWidth / 8 - 3,
                    bottom: 7,
                    child: Container(width: 6, height: 6, decoration: BoxDecoration(color: c.np.red, shape: BoxShape.circle)),
                  ),
                  Row(children: [
                    for (var i = 0; i < 4; i++)
                      Expanded(
                        child: Press(
                          onTap: () => setState(() => tab = i),
                          child: Center(
                            child: AnimatedScale(
                              scale: tab == i ? 1.12 : 1,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutBack,
                              child: Padding(padding: const EdgeInsets.only(bottom: 6), child: DotIcon(names[i], size: 24, color: tab == i ? c.np.fg : c.np.dim)),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      );
}

void openPlayer(BuildContext c) => Navigator.of(c).push(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 450),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, __, ___) => const PlayerPage(),
      transitionsBuilder: (_, a, __, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic)),
        child: child,
      ),
    ));

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: player,
        builder: (c, _) {
          final t = player.current;
          return AnimatedSize(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .5), end: Offset.zero).animate(a), child: w)),
              child: t == null
                  ? const SizedBox(width: double.infinity)
                  : Press(
                      key: const ValueKey('mini'),
                      onTap: () => openPlayer(c),
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                        decoration: BoxDecoration(color: c.np.fg, borderRadius: BorderRadius.circular(22)),
                        child: Row(children: [
                          DotEq(live: player.playing, color: c.np.red),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: Align(
                                key: ValueKey(t.id),
                                alignment: Alignment.centerLeft,
                                child: Text(t.title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: dot(c, 19, color: c.np.bg)),
                              ),
                            ),
                          ),
                          Press(
                            heavy: true,
                            onTap: player.toggle,
                            child: Padding(padding: const EdgeInsets.all(14), child: DotIcon(player.playing ? 'pause' : 'play', size: 20, color: c.np.bg)),
                          ),
                        ]),
                      ),
                    ),
            ),
          );
        },
      );
}

class DotDisc extends StatefulWidget {
  const DotDisc({super.key});
  @override
  State<DotDisc> createState() => _DotDiscState();
}

class _DotDiscState extends State<DotDisc> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(hours: 1))..repeat();
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AspectRatio(
        aspectRatio: 1,
        child: AnimatedBuilder(
          animation: a,
          builder: (_, __) {
            final t = player.current;
            return CustomPaint(painter: _Disc(a.value * 3600, player.playing, (t?.id.hashCode ?? 0).abs() % 100, t == null ? 0 : player.pos / t.seconds, c.np));
          },
        ),
      );
}

class _Disc extends CustomPainter {
  final double t, prog;
  final bool playing;
  final int seed;
  final NP p;
  _Disc(this.t, this.playing, this.seed, this.prog, this.p);
  @override
  void paint(Canvas cv, Size s) {
    const n = 27;
    final cell = s.width / n, h = (seed * 37) % 10, paint = Paint();
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final dx = x - (n - 1) / 2, dy = y - (n - 1) / 2, r = math.sqrt(dx * dx + dy * dy);
        if (r > 13.4) continue;
        final edge = r > 12.2;
        var a = 0.0;
        if (playing && !edge) {
          final w = math.sin(r * .9 - t * 4 + h) * .5 + .5, b = math.max(0.0, math.sin(t * 2.2 + h)) * .5;
          a = math.max(0.0, w * (1 - r / 14) + b * (1 - r / 9));
        }
        if (edge) {
          final ang = (math.atan2(dx, -dy) / (2 * math.pi) + 1) % 1;
          final done = ang <= prog;
          paint.color = done ? p.red : p.fg.withOpacity(.35);
          cv.drawCircle(Offset((x + .5) * cell, (y + .5) * cell), cell * (done ? .24 : .15), paint);
        } else {
          final lit = a > .15;
          paint.color = (a > .62 ? p.red : lit ? p.fg : p.line).withOpacity(lit ? math.min(1.0, .45 + a) : 1.0);
          cv.drawCircle(Offset((x + .5) * cell, (y + .5) * cell), cell * (.12 + a * .3), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Disc o) => true;
}

class DotBar extends StatelessWidget {
  const DotBar({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: player,
        builder: (c, _) {
          final t = player.current!;
          final f = (player.pos / t.seconds * 40).floor();
          return LayoutBuilder(
            builder: (c, box) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => player.seek(d.localPosition.dx / box.maxWidth * t.seconds),
              onHorizontalDragUpdate: (d) => player.seek(d.localPosition.dx / box.maxWidth * t.seconds),
              child: SizedBox(
                height: 32,
                child: Row(children: [
                  for (var i = 0; i < 40; i++)
                    Expanded(
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: i == f ? 22 : 12,
                          margin: const EdgeInsets.symmetric(horizontal: 1.3),
                          decoration: BoxDecoration(color: i < f ? c.np.fg : i == f ? c.np.red : c.np.line, borderRadius: BorderRadius.circular(3)),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          );
        },
      );
}

class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});
  Widget _btn(BuildContext c, String i, VoidCallback f, {double size = 56, bool red = false, bool on = false}) => Press(
        heavy: red,
        onTap: f,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: red ? c.np.red : null, border: Border.all(color: red || on ? c.np.red : c.np.line)),
          child: Center(child: DotIcon(i, size: red ? 30 : 22, color: red ? Colors.white : on ? c.np.red : c.np.fg)),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([player, favorites]),
        builder: (c, _) {
          final t = player.current;
          if (t == null) return const Scaffold();
          final fav = favorites.value.any((x) => x.id == t.id);
          final nxt = player.queue.length > 1 ? player.queue[(player.index + 1) % player.queue.length] : null;
          return Scaffold(
            body: Stack(children: [
              Positioned.fill(child: CustomPaint(painter: _Dots(c.np.line.withOpacity(.6)))),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 18),
                  child: Column(children: [
                    Row(children: [
                      Press(onTap: () => Navigator.pop(c), child: Padding(padding: const EdgeInsets.all(12), child: DotIcon('down', size: 20, color: c.np.dim))),
                      const Spacer(),
                      Text('СЕЙЧАС ИГРАЕТ', style: lbl(c)),
                      const SizedBox(width: 8),
                      DotWave(w: 30, h: 14, live: player.playing),
                      const Spacer(),
                      Text('${(player.index + 1).toString().padLeft(2, '0')}/${player.queue.length.toString().padLeft(2, '0')}', style: lbl(c)),
                    ]),
                    Expanded(
                      child: Center(
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey(t.id),
                          tween: Tween(begin: .85, end: 1),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutBack,
                          builder: (_, v, ch) => Transform.scale(scale: v, child: ch),
                          child: const DotDisc(),
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(a), child: w)),
                      child: Align(
                        key: ValueKey(t.id),
                        alignment: Alignment.centerLeft,
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(t.title.toUpperCase(), maxLines: 2, overflow: TextOverflow.ellipsis, style: dot(c, 36)),
                              const SizedBox(height: 10),
                              Row(children: [Text(t.artist.toUpperCase(), style: mono(c, 12, color: c.np.dim, ls: 1)), const SizedBox(width: 10), Tag(t.src.label)]),
                            ]),
                          ),
                          Press(heavy: true, onTap: () => toggleFav(t), child: Padding(padding: const EdgeInsets.all(10), child: DotIcon(fav ? 'heart' : 'heartO', size: 26, color: fav ? c.np.red : c.np.dim))),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const DotBar(),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(fmt(player.pos), style: lbl(c)),
                      Text('-${fmt(t.seconds - player.pos)}', style: lbl(c)),
                    ]),
                    const SizedBox(height: 16),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      _btn(c, 'shuffle', player.toggleShuffle, on: player.shuffle),
                      _btn(c, 'prev', player.prev),
                      _btn(c, player.playing ? 'pause' : 'play', player.toggle, size: 78, red: true),
                      _btn(c, 'next', player.next),
                      _btn(c, 'contrast', () => themeMode.value = c.np == NP.dark ? ThemeMode.light : ThemeMode.dark),
                    ]),
                    const SizedBox(height: 16),
                    if (nxt != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(border: Border.all(color: c.np.line), borderRadius: BorderRadius.circular(99)),
                        child: Text('ДАЛЕЕ  →  ${nxt.title.toUpperCase()}', maxLines: 1, overflow: TextOverflow.ellipsis, style: lbl(c)),
                      ),
                  ]),
                ),
              ),
            ]),
          );
        },
      );
}

// Логотипы: имя файла, подпись, имя альтернативной иконки iOS (null = основная).
const logos = [
  ('dark', 'Тёмный', null),
  ('light', 'Светлый', 'AppIcon-Light'),
  ('wave', 'Волна', 'AppIcon-Wave'),
];
final logoIdx = ValueNotifier<int>(0);

Future<void> setLogo(int i) async {
  logoIdx.value = i;
  try {
    await FlutterDynamicIconPlus.setAlternateIconName(iconName: logos[i].$3, showAlert: false);
  } catch (_) {}
}

class LogoMark extends StatelessWidget {
  final int? i;
  final double size;
  const LogoMark({super.key, this.i, this.size = 32});
  Widget _img(int k) => ClipRRect(
        key: ValueKey(k),
        borderRadius: BorderRadius.circular(size * .23),
        child: Image.asset('assets/logo/${logos[k].$1}.png', width: size, height: size, cacheWidth: (size * 3).round(), fit: BoxFit.cover),
      );
  @override
  Widget build(BuildContext c) => i != null
      ? _img(i!)
      : ValueListenableBuilder<int>(
          valueListenable: logoIdx,
          builder: (c, k, _) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (w, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: w)),
            child: _img(k),
          ),
        );
}

class LogoPicker extends StatelessWidget {
  const LogoPicker({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: logoIdx,
        builder: (c, s, _) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            for (var i = 0; i < logos.length; i++)
              Expanded(
                child: Press(
                  heavy: true,
                  onTap: () => setLogo(i),
                  child: Column(children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutBack,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: s == i ? c.np.red : c.np.line, width: s == i ? 2 : 1),
                      ),
                      child: AnimatedScale(scale: s == i ? 1 : .9, duration: const Duration(milliseconds: 280), curve: Curves.easeOutBack, child: LogoMark(i: i, size: 78)),
                    ),
                    const SizedBox(height: 8),
                    Text(logos[i].$2.toUpperCase(), style: lbl(c, color: s == i ? c.np.fg : null)),
                  ]),
                ),
              ),
          ]),
        ),
      );
}

class FontPicker extends StatelessWidget {
  const FontPicker({super.key});
  bool _needsFile(String id) => (id == 'ndot' || id == 'custom') && fontFamilies[id] == null;

  Widget _row(BuildContext c, String name, ValueNotifier<String> n) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name.toUpperCase(), style: lbl(c)),
          const SizedBox(height: 8),
          ValueListenableBuilder<String>(
            valueListenable: n,
            builder: (c, sel, _) => Wrap(spacing: 8, runSpacing: 8, children: [
              for (final id in fontIds)
                Press(
                  onTap: () async {
                    if (_needsFile(id) && !await importFont(id)) return;
                    n.value = id;
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: sel == id ? c.np.fg : Colors.transparent,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: sel == id ? c.np.fg : c.np.line),
                    ),
                    child: Text('${fontNames[id]!.toUpperCase()}${_needsFile(id) ? '  ↑' : ''}', style: mono(c, 11, color: sel == id ? c.np.bg : c.np.dim, ls: 1)),
                  ),
                ),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext c) => ListenableBuilder(
        listenable: Listenable.merge([fontRev, fontTitle, fontBody]),
        builder: (c, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row(c, 'Заголовки и названия', fontTitle),
          _row(c, 'Текст и подписи', fontBody),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in const ['ndot', 'custom'])
                Press(
                  onTap: () => importFont(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(border: Border.all(color: c.np.red), borderRadius: BorderRadius.circular(99)),
                    child: Text(s == 'ndot' ? '↑ ФАЙЛ NDOT' : '↑ СВОЙ ШРИФТ', style: mono(c, 11, color: c.np.red, ls: 1)),
                  ),
                ),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 0), child: Text('NDOT И СВОЙ ШРИФТ ЗАГРУЖАЮТСЯ ИЗ ФАЙЛА .TTF / .OTF', style: lbl(c))),
        ]),
      );
}
