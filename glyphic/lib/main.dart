import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fonts.dart';
import 'home.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GoogleFonts.pendingFonts([GoogleFonts.pixelifySans(), GoogleFonts.jetBrainsMono()]);
  final prefs = await SharedPreferences.getInstance();
  themeMode.value = ThemeMode.values[prefs.getInt('theme') ?? 0];
  logoIdx.value = prefs.getInt('logo') ?? 0;
  fontTitle.value = prefs.getString('ft') ?? 'doto';
  fontBody.value = prefs.getString('fb') ?? 'jb';
  recs.value = (prefs.getStringList('recs') ?? ['electro', 'indie']).toSet();
  recs.addListener(() => prefs.setStringList('recs', recs.value.toList()));
  await restoreFonts();
  themeMode.addListener(() => prefs.setInt('theme', themeMode.value.index));
  logoIdx.addListener(() => prefs.setInt('logo', logoIdx.value));
  fontTitle.addListener(() => prefs.setString('ft', fontTitle.value));
  fontBody.addListener(() => prefs.setString('fb', fontBody.value));
  runApp(const GlyphicApp());
}

class GlyphicApp extends StatelessWidget {
  const GlyphicApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([themeMode, fontTitle, fontBody, fontRev]),
        builder: (_, __) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Glyphic (1)',
          themeMode: themeMode.value,
          themeAnimationDuration: const Duration(milliseconds: 400),
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          home: const Shell(),
        ),
      );
}
