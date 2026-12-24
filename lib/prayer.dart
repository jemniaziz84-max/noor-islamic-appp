import 'dart:async';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart'hide Text;
import 'lang.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const _gold = Color(0xFFD4AF37);
const _emerald = Color(0xFF0B5D4B);

final _plugin = FlutterLocalNotificationsPlugin();
bool _notifReady = false;

const _methods = {
  'Muslim World League': CalculationMethod.muslim_world_league,
  'Egyptian': CalculationMethod.egyptian,
  'Umm al-Qura (Makkah)': CalculationMethod.umm_al_qura,
  'Karachi': CalculationMethod.karachi,
  'North America': CalculationMethod.north_america,
};

String _two(int n) => n.toString().padLeft(2, '0');
String _hm(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';
String _hms(Duration d) =>
    '${_two(d.inHours)}:${_two(d.inMinutes % 60)}:${_two(d.inSeconds % 60)}';

class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key});

  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  Coordinates? _coords;
  String _method = 'Muslim World League';
  String _status = '';
  bool _loading = false;
  bool _adhanOn = false;
  bool _remindOn = false;
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadSaved();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final p = await SharedPreferences.getInstance();
    final lat = p.getDouble('lat');
    final lng = p.getDouble('lng');
    if (!mounted) return;
    setState(() {
      _method = p.getString('method') ?? _method;
      _adhanOn = p.getBool('adhanOn') ?? false;
      _remindOn = p.getBool('remindOn') ?? false;
      if (lat != null && lng != null) _coords = Coordinates(lat, lng);
    });
    if (lat == null) {
      _locate();
    } else {
      _reschedule();
    }
  }

  Future<void> _locate() async {
    setState(() {
      _loading = true;
      _status = 'Finding your location ...';
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw 'Please turn on location (GPS) and try again.';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        throw 'Location permission is needed for accurate prayer times.';
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 25),
        ),
      );
      final p = await SharedPreferences.getInstance();
      await p.setDouble('lat', pos.latitude);
      await p.setDouble('lng', pos.longitude);
      if (mounted) {
        setState(() {
          _coords = Coordinates(pos.latitude, pos.longitude);
          _status = '';
        });
        _reschedule();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = e is String ? e : 'Could not get your location. Try again.');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _initNotif() async {
    if (_notifReady) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ));
    final a = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await a?.requestNotificationsPermission();
    _notifReady = true;
  }

  NotificationDetails _details(bool adhan) => NotificationDetails(
        android: AndroidNotificationDetails(
          adhan ? 'adhan' : 'reminder',
          adhan ? 'Prayer time' : 'Prayer reminder',
          importance: Importance.max,
          priority: Priority.high,
        ),
      );

  Future<void> _toggle(String key, bool v) async {
    setState(() {
      if (key == 'adhanOn') {
        _adhanOn = v;
      } else {
        _remindOn = v;
      }
    });
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, v);
    await _reschedule();
  }

  Future<void> _testNotif() async {
    try {
      await _initNotif();
      await _plugin.show(0, 'Test', 'Notifications are working', _details(true));
    } catch (e) {
      if (mounted) setState(() => _status = 'Notification test failed.');
    }
  }

  Future<void> _plan(int id, bool adhan, String title, String body, DateTime when) async {
    if (!when.isAfter(DateTime.now())) return;
    final at = tz.TZDateTime.from(when, tz.UTC);
    try {
      await _plugin.zonedSchedule(id, title, body, at, _details(adhan),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle);
    } catch (_) {
      await _plugin.zonedSchedule(id, title, body, at, _details(adhan),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  Future<void> _reschedule() async {
    if (_coords == null) return;
    try {
      await _initNotif();
      await _plugin.cancelAll();
      if (!_adhanOn && !_remindOn) return;
      const names = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
      for (int d = 0; d < 5; d++) {
        final t = _calc(DateTime.now().add(Duration(days: d)));
        final times = [t.fajr, t.dhuhr, t.asr, t.maghrib, t.isha];
        for (int i = 0; i < 5; i++) {
          final id = d * 10 + i * 2 + 1;
          if (_adhanOn) {
            await _plan(id, true, 'Time for ${names[i]}', 'It is time to pray ${names[i]}', times[i]);
          }
          if (_remindOn) {
            await _plan(id + 1, false, '${names[i]} in 10 minutes', 'Get ready for ${names[i]}',
                times[i].subtract(const Duration(minutes: 10)));
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Could not schedule notifications.');
    }
  }

  PrayerTimes _calc(DateTime d) {
    final params = _methods[_method]!.getParameters();
    return PrayerTimes(_coords!, DateComponents.from(d), params);
  }

  @override
  Widget build(BuildContext context) {
    if (_coords == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.access_time, size: 72, color: _gold),
              const SizedBox(height: 16),
              const Text('Prayer times need your location (used only on your phone).',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              if (_loading) const CircularProgressIndicator(),
              if (!_loading)
                FilledButton.icon(
                  onPressed: _locate,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Find my location'),
                ),
              const SizedBox(height: 12),
              Text(_status, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    final today = _calc(_now);
    final list = <MapEntry<String, DateTime>>[
      MapEntry('Fajr', today.fajr),
      MapEntry('Dhuhr', today.dhuhr),
      MapEntry('Asr', today.asr),
      MapEntry('Maghrib', today.maghrib),
      MapEntry('Isha', today.isha),
    ];
    MapEntry<String, DateTime>? next;
    for (final e in list) {
      if (e.value.isAfter(_now)) {
        next = e;
        break;
      }
    }
    next ??= MapEntry('Fajr', _calc(_now.add(const Duration(days: 1))).fajr);
    final left = next.value.difference(_now);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: _emerald,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text('Next prayer', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(next.key,
                    style: const TextStyle(fontSize: 34, color: _gold, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(_hms(left),
                    style: const TextStyle(fontSize: 46, color: Colors.white, fontWeight: FontWeight.bold)),
                Text('at ${_hm(next.value)}', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final e in list)
          Card(
            color: e.key == next.key ? _gold.withAlpha(60) : null,
            child: ListTile(
              title: Text(e.key, style: const TextStyle(fontSize: 18)),
              trailing: Text(_hm(e.value),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text('Sunrise ${_hm(today.sunrise)}', textAlign: TextAlign.center),
        ),
        const SizedBox(height: 8),
        const Text('Calculation method (choose the one your local mosque follows)'),
        DropdownButton<String>(
          isExpanded: true,
          value: _method,
          items: [
            for (final m in _methods.keys) DropdownMenuItem(value: m, child: Text(m)),
          ],
          onChanged: (v) async {
            if (v == null) return;
            setState(() => _method = v);
            final p = await SharedPreferences.getInstance();
            await p.setString('method', v);
            _reschedule();
          },
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          title: const Text('Prayer time notification'),
          value: _adhanOn,
          onChanged: (v) => _toggle('adhanOn', v),
        ),
        SwitchListTile(
          title: const Text('Reminder 10 min before'),
          value: _remindOn,
          onChanged: (v) => _toggle('remindOn', v),
        ),
        OutlinedButton.icon(
          onPressed: _testNotif,
          icon: const Icon(Icons.notifications_active),
          label: const Text('Test notification'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _loading ? null : _locate,
          icon: const Icon(Icons.my_location),
          label: const Text('Update my location'),
        ),
        if (_status.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(_status, textAlign: TextAlign.center)),
      ],
    );
  }
}
