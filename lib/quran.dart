import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart'hide Text;
import 'lang.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _gold = Color(0xFFD4AF37);
const _emerald = Color(0xFF0B5D4B);
const _api = 'https://api.alquran.cloud/v1/quran/';
const _bismillah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

class Surah {
  final int number;
  final String ar, en;
  final List<List<String>> ayahs; // each: [arabic, french, english]
  Surah(this.number, this.ar, this.en, this.ayahs);
}

class QuranStore {
  static List<Surah>? surahs;

  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/quran.json');
  }

  static List<Surah> _parse(List data) => [
        for (final s in data)
          Surah(s['n'], s['ar'], s['en'],
              [for (final a in s['a']) List<String>.from(a)])
      ];

  static Future<bool> load() async {
    if (surahs != null) return true;
    final f = await _file();
    if (!await f.exists()) return false;
    surahs = _parse(jsonDecode(await f.readAsString()));
    return true;
  }

  static Future<void> download(void Function(String) status) async {
    final editions = ['quran-uthmani', 'fr.hamidullah', 'en.sahih'];
    final data = <List>[];
    for (final e in editions) {
      status('Downloading $e ...');
      final r = await http.get(Uri.parse('$_api$e'));
      if (r.statusCode != 200) throw Exception('Server error ${r.statusCode}');
      data.add(jsonDecode(utf8.decode(r.bodyBytes))['data']['surahs']);
    }
    status('Saving ...');
    String at(int e, int i, int j) {
      final list = data[e][i]['ayahs'] as List;
      return j < list.length ? list[j]['text'] as String : '';
    }

    final out = [];
    for (int i = 0; i < 114; i++) {
      final s = data[0][i];
      final n = (s['ayahs'] as List).length;
      final rows = [];
      for (int j = 0; j < n; j++) {
        var ar = at(0, i, j);
        // The API puts the Bismillah inside ayah 1; we show it as a header.
        if (j == 0 && i != 0 && i != 8 && ar.startsWith('بِسْمِ')) {
          ar = ar.split(' ').skip(4).join(' ');
        }
        rows.add([ar, at(1, i, j), at(2, i, j)]);
      }
      out.add({'n': s['number'], 'ar': s['name'], 'en': s['englishName'], 'a': rows});
    }
    await (await _file()).writeAsString(jsonEncode(out));
    surahs = _parse(out);
  }
}

class QuranPage extends StatefulWidget {
  const QuranPage({super.key});

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  bool _checked = false, _ready = false, _busy = false;
  String _status = '';
  int _lastS = 0, _lastA = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final ok = await QuranStore.load();
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _ready = ok;
      _checked = true;
      _lastS = p.getInt('lastS') ?? 0;
      _lastA = p.getInt('lastA') ?? 0;
    });
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _status = 'Starting ...';
    });
    try {
      await QuranStore.download((s) {
        if (mounted) setState(() => _status = s);
      });
      await _init();
    } catch (e) {
      if (mounted) setState(() => _status = 'Failed. Check your internet and try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _open(int number, [int ayah = 0]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahPage(surah: QuranStore.surahs![number - 1], startAyah: ayah),
      ),
    );
    _init();
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) return const Center(child: CircularProgressIndicator());
    if (!_ready) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book, size: 72, color: _gold),
              const SizedBox(height: 16),
              const Text(
                'Download the Quran once (Arabic + French + English).\nAfter that it works offline.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (_busy) const CircularProgressIndicator(),
              if (!_busy)
                FilledButton.icon(
                  onPressed: _download,
                  icon: const Icon(Icons.download),
                  label: const Text('Download'),
                ),
              const SizedBox(height: 12),
              Text(_status, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    final list = QuranStore.surahs!;
    return ListView.builder(
      itemCount: list.length + 2,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Card(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: ListTile(
              leading: const Icon(Icons.history, color: _gold),
              title: Text(_lastS > 0
                  ? 'Continue: ${list[_lastS - 1].en}, ayah ${_lastA + 1}'
                  : 'Reading progress'),
              subtitle: Text(_lastS > 0 ? 'Tap to resume' : 'Tap any ayah while reading to save your place'),
              onTap: _lastS > 0 ? () => _open(_lastS, _lastA) : null,
            ),
          );
        }
        if (i == 1) {
          return ListTile(
            leading: const Icon(Icons.bookmarks, color: _gold),
            title: const Text('Bookmarks'),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const BookmarksPage()));
              _init();
            },
          );
        }
        final s = list[i - 2];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: _emerald,
            child: Text('${s.number}', style: const TextStyle(color: Colors.white, fontSize: 13)),
          ),
          title: Text(s.en),
          subtitle: Text('${s.ayahs.length} ayahs'),
          trailing: Text(s.ar, style: const TextStyle(fontSize: 22, color: _gold)),
          onTap: () => _open(s.number),
        );
      },
    );
  }
}

class BookmarksPage extends StatefulWidget {
  const BookmarksPage({super.key});

  @override
  State<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends State<BookmarksPage> {
  List<String> _bm = [];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _bm = p.getStringList('bm') ?? []);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: _bm.isEmpty
          ? const Center(child: Text('No bookmarks yet'))
          : ListView(
              children: [
                for (final key in _bm)
                  Builder(builder: (context) {
                    final parts = key.split(':');
                    final s = QuranStore.surahs![int.parse(parts[0]) - 1];
                    final a = int.parse(parts[1]);
                    return ListTile(
                      leading: const Icon(Icons.bookmark, color: _gold),
                      title: Text('${s.en}, ayah ${a + 1}'),
                      subtitle: Text(s.ayahs[a][0], maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => SurahPage(surah: s, startAyah: a)),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}

class SurahPage extends StatefulWidget {
  final Surah surah;
  final int startAyah;
  const SurahPage({super.key, required this.surah, this.startAyah = 0});

  @override
  State<SurahPage> createState() => _SurahPageState();
}

class _SurahPageState extends State<SurahPage> {
  final _player = AudioPlayer();
  bool _playing = false;
  String _lang = 'fr';
  Set<String> _bm = {};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _bm = (p.getStringList('bm') ?? []).toSet();
        _lang = p.getString('lang') ?? 'fr';
      });
    });
    _player.playerStateStream.listen((s) {
      if (mounted) {
        setState(() => _playing = s.playing && s.processingState != ProcessingState.completed);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    try {
      if (_playing) {
        await _player.pause();
        return;
      }
      if (_player.audioSource == null) {
        await _player.setUrl(
            'https://cdn.islamic.network/quran/audio-surah/128/ar.alafasy/${widget.surah.number}.mp3');
      }
      await _player.play();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Audio needs an internet connection')),
        );
      }
    }
  }

  Future<void> _toggleBookmark(int i) async {
    final key = '${widget.surah.number}:$i';
    setState(() => _bm.contains(key) ? _bm.remove(key) : _bm.add(key));
    final p = await SharedPreferences.getInstance();
    await p.setStringList('bm', _bm.toList());
  }

  Future<void> _markRead(int i) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('lastS', widget.surah.number);
    await p.setInt('lastA', i);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved your place: ayah ${i + 1}'), duration: const Duration(seconds: 1)),
      );
    }
  }

  Future<void> _setLang(String l) async {
    setState(() => _lang = l);
    final p = await SharedPreferences.getInstance();
    await p.setString('lang', l);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.surah;
    final hasHeader = s.number != 1 && s.number != 9;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.en),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.translate),
            onSelected: _setLang,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'none', child: Text('Arabic only')),
              PopupMenuItem(value: 'fr', child: Text('Français')),
              PopupMenuItem(value: 'en', child: Text('English')),
            ],
          ),
          IconButton(
            icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle),
            onPressed: _toggleAudio,
          ),
        ],
      ),
      body: ScrollablePositionedList.builder(
        initialScrollIndex: widget.startAyah > 0 ? widget.startAyah + 1 : 0,
        itemCount: s.ayahs.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Text(s.ar, style: const TextStyle(fontSize: 34, color: _gold)),
                  if (hasHeader)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(_bismillah, style: TextStyle(fontSize: 24)),
                    ),
                ],
              ),
            );
          }
          final idx = i - 1;
          final a = s.ayahs[idx];
          final saved = _bm.contains('${s.number}:$idx');
          return Card(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: InkWell(
              onTap: () => _markRead(idx),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: _emerald,
                          child: Text('${idx + 1}', style: const TextStyle(fontSize: 12, color: Colors.white)),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border, color: _gold),
                          onPressed: () => _toggleBookmark(idx),
                        ),
                      ],
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        a[0],
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontSize: 26, height: 2),
                      ),
                    ),
                    if (_lang != 'none') ...[
                      const SizedBox(height: 8),
                      Text(_lang == 'fr' ? a[1] : a[2], style: const TextStyle(fontSize: 15, height: 1.5)),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
