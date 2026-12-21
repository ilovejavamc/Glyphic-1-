import 'dart:async';
import 'package:flutter/foundation.dart';

enum Src { youtube, soundcloud, spotify, deezer, yandex, vk }

extension SrcX on Src {
  String get label => const {
        Src.youtube: 'YouTube',
        Src.soundcloud: 'SoundCloud',
        Src.spotify: 'Spotify',
        Src.deezer: 'Deezer',
        Src.yandex: 'Яндекс',
        Src.vk: 'VK',
      }[this]!;
}

class Track {
  final String id, title, artist;
  final Src src;
  final int seconds;
  final Uri? stream; // ссылка на аудио, когда источник её отдаёт
  final String genre;
  const Track({required this.id, required this.title, required this.artist, required this.src, required this.seconds, this.stream, this.genre = ''});
}

/// Контракт источника. Для каждого сервиса напишите свою реализацию
/// (через ваш бэкенд или официальный SDK) и подставьте в [sources].
abstract class MusicSource {
  Src get id;
  Future<List<Track>> search(String query);
}

const demoGenres = ['electro', 'hiphop', 'indie', 'rock', 'jazz', 'ambient', 'pop', 'phonk'];

/// Заглушка с вымышленными треками.
class DemoSource implements MusicSource {
  DemoSource(this.id);
  @override
  final Src id;
  static const _t = [
    ['Glass Hour', 'Mira Ono', 214],
    ['Low Tide Radio', 'Kell & Voss', 187],
    ['Neon Cassette', 'Hana Lund', 242],
    ['Static Bloom', 'Orbit Nine', 198],
  ];
  @override
  Future<List<Track>> search(String q) async {
    final k = Src.values.indexOf(id);
    final all = [
      for (var i = 0; i < _t.length; i++)
        Track(
          id: '${id.name}$i',
          title: _t[(i + k) % _t.length][0] as String,
          artist: _t[(i + k) % _t.length][1] as String,
          seconds: _t[(i + k) % _t.length][2] as int,
          genre: demoGenres[(i * 2 + k) % demoGenres.length],
          src: id,
        )
    ];
    final s = q.trim().toLowerCase();
    return s.isEmpty ? all : all.where((t) => '${t.title} ${t.artist}'.toLowerCase().contains(s)).toList();
  }
}

final enabled = ValueNotifier<Set<Src>>(Set.of(Src.values));
final Map<Src, MusicSource> sources = {for (final s in Src.values) s: DemoSource(s)};

Future<List<Track>> searchAll(String q) async {
  final r = await Future.wait([for (final s in enabled.value) sources[s]!.search(q)]);
  return r.expand((e) => e).toList();
}

final favorites = ValueNotifier<List<Track>>([]);
void toggleFav(Track t) {
  final l = List<Track>.of(favorites.value);
  l.any((x) => x.id == t.id) ? l.removeWhere((x) => x.id == t.id) : l.add(t);
  favorites.value = l;
}

class PlayerController extends ChangeNotifier {
  List<Track> queue = [];
  int index = -1;
  bool playing = false, shuffle = false;
  double pos = 0;

  PlayerController() {
    // Здесь подключается реальный плеер (например just_audio) по current.stream.
    Timer.periodic(const Duration(milliseconds: 250), (_) {
      final c = current;
      if (!playing || c == null) return;
      pos += .25;
      if (pos >= c.seconds) {
        next();
      } else {
        notifyListeners();
      }
    });
  }

  Track? get current => index >= 0 && index < queue.length ? queue[index] : null;

  void play(List<Track> q, int i) {
    queue = q;
    index = i;
    pos = 0;
    playing = true;
    notifyListeners();
  }

  void toggle() {
    if (current == null) return;
    playing = !playing;
    notifyListeners();
  }

  void next() {
    if (queue.isEmpty) return;
    index = shuffle ? (DateTime.now().millisecondsSinceEpoch % queue.length) : (index + 1) % queue.length;
    pos = 0;
    notifyListeners();
  }

  void prev() {
    if (pos > 3 || queue.isEmpty) {
      pos = 0;
    } else {
      index = (index - 1 + queue.length) % queue.length;
    }
    notifyListeners();
  }

  void seek(double s) {
    final c = current;
    if (c == null) return;
    pos = s.clamp(0, c.seconds.toDouble());
    notifyListeners();
  }

  void toggleShuffle() {
    shuffle = !shuffle;
    notifyListeners();
  }
}

final player = PlayerController();
