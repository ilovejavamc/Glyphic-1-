import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const fontIds = ['doto', 'roboto', 'jb', 'ndot', 'custom'];
const fontNames = {'doto': 'Doto', 'roboto': 'Roboto', 'jb': 'JetBrains Mono', 'ndot': 'NDot', 'custom': 'Свой'};

final fontTitle = ValueNotifier<String>('doto'); // заголовки и названия треков
final fontBody = ValueNotifier<String>('jb'); // подписи и мелкий текст
final fontRev = ValueNotifier<int>(0);
final Map<String, String> fontFamilies = {}; // слот -> имя зарегистрированного семейства

Future<File> _file(String slot) async => File('${(await getApplicationDocumentsDirectory()).path}/font_$slot.bin');

Future<void> _register(String slot, Uint8List bytes) async {
  final fam = '${slot}_${DateTime.now().microsecondsSinceEpoch}';
  final l = FontLoader(fam)..addFont(Future.value(ByteData.sublistView(bytes)));
  await l.load();
  fontFamilies[slot] = fam;
  fontRev.value++;
}

Future<void> restoreFonts() async {
  for (final s in ['ndot', 'custom']) {
    try {
      final f = await _file(s);
      if (await f.exists()) await _register(s, await f.readAsBytes());
    } catch (_) {}
  }
}

/// Выбор файла .ttf/.otf, сохранение и подключение. true, если шрифт загружен.
Future<bool> importFont(String slot) async {
  try {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['ttf', 'otf'], withData: true);
    final bytes = r?.files.single.bytes;
    if (bytes == null) return false;
    await (await _file(slot)).writeAsBytes(bytes);
    await _register(slot, bytes);
    return true;
  } catch (_) {
    return false;
  }
}

/// Нужен, чтобы смена шрифта перерисовывала все виджеты, зависящие от темы.
class FontExt extends ThemeExtension<FontExt> {
  final String title, body;
  final int rev;
  const FontExt(this.title, this.body, this.rev);
  @override
  FontExt copyWith({String? title, String? body, int? rev}) => FontExt(title ?? this.title, body ?? this.body, rev ?? this.rev);
  @override
  FontExt lerp(ThemeExtension<FontExt>? o, double t) => t < .5 || o is! FontExt ? this : o;
  @override
  bool operator ==(Object o) => o is FontExt && o.title == title && o.body == body && o.rev == rev;
  @override
  int get hashCode => Object.hash(title, body, rev);
}
