import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _gold = Color(0xFFD4AF37);
const _emerald = Color(0xFF0B5D4B);
const _kaabaLat = 21.4225;
const _kaabaLng = 39.8262;

double _rad(double d) => d * math.pi / 180;

double qiblaBearing(double lat, double lng) {
  final p1 = _rad(lat), p2 = _rad(_kaabaLat), dl = _rad(_kaabaLng - lng);
  final y = math.sin(dl) * math.cos(p2);
  final x = math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

double distanceKm(double lat, double lng) {
  final dp = _rad(_kaabaLat - lat), dl = _rad(_kaabaLng - lng);
  final a = math.pow(math.sin(dp / 2), 2) +
      math.cos(_rad(lat)) * math.cos(_rad(_kaabaLat)) * math.pow(math.sin(dl / 2), 2);
  return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  double? _lat, _lng;
  bool _aligned = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _lat = p.getDouble('lat');
      _lng = p.getDouble('lng');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_lat == null || _lng == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore, size: 72, color: _gold),
              const SizedBox(height: 16),
              const Text(
                'Open the Prayer tab once so the app knows your location, then tap Refresh.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ),
      );
    }
    final q = qiblaBearing(_lat!, _lng!);
    final km = distanceKm(_lat!, _lng!);
    final info = Text('Distance to Makkah: ${km.round()} km',
        style: const TextStyle(fontSize: 18));
    final stream = FlutterCompass.events;
    if (stream == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No compass sensor on this phone.\nQibla is ${q.round()}° from North.\nDistance to Makkah: ${km.round()} km',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return StreamBuilder<CompassEvent>(
      stream: stream,
      builder: (context, snap) {
        final h = snap.data?.heading;
        if (h == null) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Waiting for the compass ...\nMove your phone in a figure 8 to calibrate it.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final diff = ((q - h + 540) % 360) - 180;
        final aligned = diff.abs() < 3;
        if (aligned && !_aligned) HapticFeedback.mediumImpact();
        _aligned = aligned;
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: _rad(-h),
                      child: Container(
                        width: 280,
                        height: 280,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _gold, width: 3),
                        ),
                        child: const Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text('N',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: _rad(q - h),
                      child: Icon(Icons.navigation,
                          size: 130, color: aligned ? _gold : _emerald),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                aligned ? 'You are facing the Qibla' : 'Turn until the arrow points up',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: aligned ? _gold : null),
              ),
              const SizedBox(height: 8),
              Text('Qibla: ${q.round()}° from North'),
              const SizedBox(height: 8),
              info,
            ],
          ),
        );
      },
    );
  }
}
