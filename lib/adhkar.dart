import 'dart:convert';
import 'package:flutter/material.dart'hide Text;
import 'lang.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const _gold = Color(0xFFD4AF37);
const _emerald = Color(0xFF0B5D4B);
const _salawat = 'صلى الله عليه وسلم';
const _api = 'https://api.islamic.app/v1/dhikr/';

const _cats = <(String, String, String, IconData)>[
  ('Morning Adhkar', 'أذكار الصباح', 'morning', Icons.wb_sunny),
  ('Evening Adhkar', 'أذكار المساء', 'evening', Icons.nights_stay),
  ('After-prayer Adhkar', 'أذكار بعد الصلاة', 'after-prayer', Icons.mosque),
  ('Before-sleep Adhkar', 'أذكار النوم', 'before-sleep', Icons.bedtime),
  ('When waking up', 'أذكار الاستيقاظ', 'waking-up', Icons.alarm),
  ('Prayer', 'أذكار الصلاة', 'prayer', Icons.self_improvement),
  ('Mosque', 'أذكار المسجد', 'mosque', Icons.place),
  ('Home', 'أذكار المنزل', 'home', Icons.home),
  ('Food and drink', 'أذكار الطعام', 'food', Icons.restaurant),
  ('Travel', 'أذكار السفر', 'travel', Icons.flight),
  ('Anxiety and distress', 'أذكار الهم والحزن', 'anxiety', Icons.healing),
  ('Protection', 'أذكار الحماية', 'protection', Icons.shield),
  ('Forgiveness', 'الاستغفار', 'forgiveness', Icons.favorite),
  ('Hajj and Umrah', 'الحج والعمرة', 'hajj', Icons.public),
];

String _field(Map d, String key) {
  final m = d[key];
  if (m is Map) {
    final v = m['en'] ?? m['ar'];
    if (v is String) return v.trim();
  }
  return '';
}

String _plain(Object? html) {
  if (html is! String) return '';
  var s = html.replaceAll(RegExp(r'<br\s*/?>|</p>|</div>|</li>', caseSensitive: false), '\n');
  s = s.replaceAll(RegExp(r'<[^>]*>'), '');
  s = s
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
  s = s.replaceAll(RegExp(r'\n\s*\n+'), '\n\n');
  return s.trim();
}

class AdhkarPage extends StatelessWidget {
  const AdhkarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final c in _cats)
          Card(
            child: ListTile(
              leading: Icon(c.$4, color: _gold, size: 32),
              title: Text(c.$1, style: const TextStyle(fontSize: 18)),
              trailing: Text(c.$2, style: const TextStyle(fontSize: 20, color: _gold)),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AdhkarListPage(title: c.$1, slug: c.$3)),
              ),
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.menu_book, color: _gold, size: 32),
            title: const Text('All chapters (132)', style: TextStyle(fontSize: 18)),
            subtitle: const Text('The complete Hisn al-Muslim'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChaptersPage()),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Morning and evening adhkar come from the same chapter of Hisn al-Muslim.',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class AdhkarListPage extends StatefulWidget {
  final String title, slug;
  const AdhkarListPage({super.key, required this.title, required this.slug});

  @override
  State<AdhkarListPage> createState() => _AdhkarListPageState();
}

class _AdhkarListPageState extends State<AdhkarListPage> {
  List<Map<String, dynamic>>? _duas;
  List<int> _counts = [];
  bool _loading = true;
  bool _showTr = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final p = await SharedPreferences.getInstance();
    _showTr = p.getBool('adhkarTr') ?? true;
    final key = 'adhkar_${widget.slug}';
    try {
      var raw = p.getString(key);
      if (raw == null) {
        final r = await http.get(Uri.parse('$_api${widget.slug}'));
        if (r.statusCode != 200) throw Exception('server');
        raw = utf8.decode(r.bodyBytes);
        final check = jsonDecode(raw)['data']['duas'] as List;
        if (check.isEmpty) throw Exception('empty');
        await p.setString(key, raw);
      }
      final list = (jsonDecode(raw)['data']['duas'] as List).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _duas = list;
        _counts = List.filled(list.length, 0);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load. Check your internet and try again.';
      });
    }
  }

  Future<void> _toggleTr() async {
    setState(() => _showTr = !_showTr);
    final p = await SharedPreferences.getInstance();
    await p.setBool('adhkarTr', _showTr);
  }

  void _tap(int i, int target) {
    if (_counts[i] >= target) return;
    HapticFeedback.lightImpact();
    setState(() => _counts[i]++);
    if (_counts[i] == target) HapticFeedback.heavyImpact();
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_duas == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    } else {
      body = ListView.builder(
        itemCount: _duas!.length,
        itemBuilder: (context, i) {
          final d = _duas![i];
          final ar = (d['ar'] as Map?)?['text'] as String? ?? '';
          final en = (d['en'] as Map?)?['text'] as String? ?? '';
          final rc = d['repeatCount'];
          final target = rc is num ? rc.toInt() : 1;
          final done = _counts[i] >= target;
          final source = _field(d, 'source');
          final virtue = _field(d, 'virtue');
          final details = _plain((d['en'] as Map?)?['body']);
          return Card(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: _emerald,
                    child: Text('${i + 1}', style: const TextStyle(fontSize: 12, color: Colors.white)),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      ar,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontSize: 24, height: 2),
                    ),
                  ),
                  if (_showTr && en.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(en, style: const TextStyle(fontSize: 15, height: 1.5)),
                  ],
                  if (source.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Source: $source', style: const TextStyle(color: _gold)),
                  ],
                  if (virtue.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Reward: $virtue', style: const TextStyle(fontSize: 15, height: 1.5)),
                  ],
                  if (details.isNotEmpty)
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Source & details'),
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: SelectableText(details,
                                style: const TextStyle(fontSize: 14, height: 1.5)),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  const SizedBox(
                    width: double.infinity,
                    child: Text(
                      _salawat,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: 22, color: _gold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: done ? null : () => _tap(i, target),
                        child: Text(done ? 'Done' : 'Count  ${_counts[i]} / $target'),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: () => setState(() => _counts[i] = 0),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: Icon(_showTr ? Icons.translate : Icons.translate_outlined),
            onPressed: _toggleTr,
          ),
        ],
      ),
      body: body,
    );
  }
}

class ChaptersPage extends StatefulWidget {
  const ChaptersPage({super.key});

  @override
  State<ChaptersPage> createState() => _ChaptersPageState();
}

class _ChaptersPageState extends State<ChaptersPage> {
  List<dynamic>? _cats;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final p = await SharedPreferences.getInstance();
      var raw = p.getString('adhkar_index');
      if (raw == null) {
        final r = await http.get(Uri.parse('https://api.islamic.app/v1/dhikr'));
        if (r.statusCode != 200) throw Exception('server');
        raw = utf8.decode(r.bodyBytes);
        jsonDecode(raw)['data']['categories'] as List;
        await p.setString('adhkar_index', raw);
      }
      final list = jsonDecode(raw)['data']['categories'] as List;
      if (!mounted) return;
      setState(() {
        _cats = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load. Check your internet and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_cats == null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    } else {
      body = ListView.builder(
        itemCount: _cats!.length,
        itemBuilder: (context, i) {
          final c = _cats![i] as Map;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: _emerald,
              child: Text('${c['number']}',
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ),
            title: Text('${c['en']}'),
            subtitle: Text('${c['ar']}  ·  ${c['count']}'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdhkarListPage(title: '${c['en']}', slug: '${c['number']}'),
              ),
            ),
          );
        },
      );
    }
    return Scaffold(appBar: AppBar(title: const Text('All chapters')), body: body);
  }
}
