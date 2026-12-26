import 'ads.dart';
import 'adhkar.dart';
import 'qibla.dart';
import 'prayer.dart';
import 'quran.dart';
import 'package:flutter/material.dart' hide Text;
import 'lang.dart';
import 'package:flutter/services.dart';

const emerald = Color(0xFF0B5D4B);
const gold = Color(0xFFD4AF37);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadLang();
  await initAds();
  runApp(const IslamicApp());
}

class IslamicApp extends StatefulWidget {
  const IslamicApp({super.key});

  @override
  State<IslamicApp> createState() => _IslamicAppState();
}

class _IslamicAppState extends State<IslamicApp> {
  ThemeMode _mode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    arabicUi.addListener(_onLang);
  }

  void _onLang() => setState(() {});

  @override
  void dispose() {
    arabicUi.removeListener(_onLang);
    super.dispose();
  }

  void _toggleTheme() {
    setState(() {
      _mode = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nour',
      debugShowCheckedModeBanner: false,
      themeMode: _mode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      builder: (context, child) => Directionality(
        textDirection: arabicUi.value ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: HomeShell(onToggleTheme: _toggleTheme),
    );
  }
}

ThemeData _buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: emerald,
    brightness: brightness,
  ).copyWith(
    primary: dark ? gold : emerald,
    secondary: gold,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? Colors.black : const Color(0xFFF7F5EE),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF063D32) : emerald,
      foregroundColor: dark ? gold : Colors.white,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF0A1F1A) : Colors.white,
      indicatorColor: gold.withAlpha(70),
    ),
  );
}

class HomeShell extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const HomeShell({super.key, required this.onToggleTheme});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    arabicUi.addListener(_r);
  }

  void _r() => setState(() {});

  @override
  void dispose() {
    arabicUi.removeListener(_r);
    super.dispose();
  }

  static const _titles = ['Prayer Times', 'Quran', 'Qibla', 'Adhkar', 'Tasbih'];

  final List<Widget> _pages = const [
    PrayerPage(),
    QuranPage(),
    QiblaPage(),
    AdhkarPage(),
    TasbihPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
          TextButton(
            onPressed: toggleLang,
            style: TextButton.styleFrom(foregroundColor: isDark ? gold : Colors.white),
            child: Text(arabicUi.value ? 'English' : 'عربي'),
          ),
          IconButton(
            icon: const Icon(Icons.volunteer_activism),
            tooltip: arabicUi.value ? 'إزالة الإعلانات' : 'Remove ads',
            onPressed: () => showRewardedDialog(context),
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          for (final pg in _pages)
            KeyedSubtree(key: ValueKey(arabicUi.value), child: pg),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BannerBox(),
          NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(icon: Icon(Icons.access_time), label: tr('Prayer')),
          NavigationDestination(icon: Icon(Icons.menu_book), label: tr('Quran')),
          NavigationDestination(icon: Icon(Icons.explore), label: tr('Qibla')),
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: tr('Adhkar')),
          NavigationDestination(icon: Icon(Icons.touch_app), label: tr('Tasbih')),
        ],
      ),
        ],
      ),
    );
  }
}

class ComingSoon extends StatelessWidget {
  final IconData icon;
  final String title;
  const ComingSoon({super.key, required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 72, color: gold),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('Coming in the next step'),
        ],
      ),
    );
  }
}

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  final List<String> _dhikrs = [
    'سُبْحَانَ اللّٰه',
    'الْحَمْدُ لِلّٰه',
    'اللّٰهُ أَكْبَر',
  ];
  int _selected = 0;
  int _count = 0;
  int _target = 33;

  void _tap() {
    HapticFeedback.mediumImpact();
    setState(() => _count++);
    if (_count == _target) HapticFeedback.heavyImpact();
  }

  void _reset() => setState(() => _count = 0);

  Future<void> _addCustom() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom dhikr'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: tr('Type your dhikr')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (text != null && text.isNotEmpty) {
      setState(() {
        _dhikrs.add(text);
        _selected = _dhikrs.length - 1;
        _count = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _target == 0 ? 0.0 : (_count / _target).clamp(0.0, 1.0);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (int i = 0; i < _dhikrs.length; i++)
              ChoiceChip(
                label: Text(_dhikrs[i], style: const TextStyle(fontSize: 18)),
                selected: i == _selected,
                onSelected: (_) => setState(() {
                  _selected = i;
                  _count = 0;
                }),
              ),
          ],
        ),
        const SizedBox(height: 28),
        Center(
          child: SizedBox(
            width: 250,
            height: 250,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 250,
                  height: 250,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 8,
                    color: gold,
                  ),
                ),
                Material(
                  color: emerald,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _tap,
                    child: SizedBox(
                      width: 210,
                      height: 210,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$_count',
                              style: const TextStyle(
                                fontSize: 64,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              '/ $_target',
                              style: const TextStyle(color: gold, fontSize: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        Center(
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 33, label: Text('33')),
              ButtonSegment(value: 99, label: Text('99')),
              ButtonSegment(value: 100, label: Text('100')),
            ],
            selected: {_target},
            onSelectionChanged: (s) => setState(() => _target = s.first),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.refresh),
              label: const Text('Reset'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _addCustom,
              icon: const Icon(Icons.add),
              label: const Text('Custom dhikr'),
            ),
          ],
        ),
      ],
    );
  }
}
