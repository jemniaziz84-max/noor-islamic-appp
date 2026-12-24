import 'dart:convert';
import 'package:flutter/material.dart';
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
];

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
