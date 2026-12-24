import 'dart:math' as math;
import 'package:flutter/material.dart'hide Text;
import 'lang.dart';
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
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 320,
                height: 320,
                child: CustomPaint(
                  painter: _CompassPainter(heading: h, qibla: q, dark: dark, aligned: aligned),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                aligned ? 'You are facing the Qibla' : 'Turn until the arrow points to the Kaaba',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: aligned ? _gold : null),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Chip(label: Text('Qibla ${q.round()}°')),
                  const SizedBox(width: 10),
                  Chip(label: Text('${km.round()} km to Makkah')),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double heading, qibla;
  final bool dark, aligned;
  _CompassPainter({
    required this.heading,
    required this.qibla,
    required this.dark,
    required this.aligned,
  });

  void _text(Canvas c, String t, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
  }

  void _kaaba(Canvas canvas, double s) {
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s, height: s),
      const Radius.circular(5),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF111111));
    canvas.drawRect(
      Rect.fromLTWH(-s / 2, -s / 2 + s * 0.22, s, s * 0.14),
      Paint()..color = _gold,
    );
    canvas.drawRect(
      Rect.fromLTWH(-s * 0.08, s * 0.02, s * 0.16, s * 0.3),
      Paint()..color = _gold.withAlpha(210),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 16;
    final ink = dark ? Colors.white : const Color(0xFF0B2B24);

    // ring, face and centre disc
    canvas.drawCircle(
      c,
      r - 7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..color = aligned ? _gold : _emerald,
    );
    canvas.drawCircle(c, r - 14, Paint()..color = dark ? const Color(0xFF0A1F1A) : Colors.white);
    canvas.drawCircle(
      c,
      r * 0.5,
      Paint()..color = dark ? _emerald.withAlpha(110) : const Color(0xFFB2E5D1),
    );

    // rotating dial: ticks, letters, dashed line and Kaaba
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-_rad(heading));

    final tick = Paint()
      ..strokeWidth = 2
      ..color = ink;
    for (int a = 0; a < 360; a += 5) {
      final major = a % 30 == 0;
      final len = major ? 16.0 : 9.0;
      canvas.save();
      canvas.rotate(_rad(a.toDouble()));
      canvas.drawLine(Offset(0, -(r - 22)), Offset(0, -(r - 22 - len)), tick);
      canvas.restore();
    }
    const letters = [('N', 0.0), ('E', 90.0), ('S', 180.0), ('W', 270.0)];
    for (final l in letters) {
      canvas.save();
      canvas.rotate(_rad(l.$2));
      canvas.translate(0, -r * 0.72);
      _text(canvas, l.$1, l.$1 == 'N' ? Colors.red : ink, 26);
      canvas.restore();
    }

    canvas.save();
    canvas.rotate(_rad(qibla));
    final dash = Paint()
      ..strokeWidth = 3
      ..color = Colors.red;
    for (double d = 18; d < r - 34; d += 14) {
      canvas.drawLine(Offset(0, -d), Offset(0, -d - 7), dash);
    }
    canvas.translate(0, -(r - 7));
    _kaaba(canvas, 34);
    canvas.restore();

    canvas.restore();

    // fixed arrow: where the phone is pointing
    final arrow = Path()
      ..moveTo(c.dx, c.dy - r * 0.44)
      ..lineTo(c.dx + r * 0.14, c.dy + r * 0.14)
      ..lineTo(c.dx, c.dy + r * 0.05)
      ..lineTo(c.dx - r * 0.14, c.dy + r * 0.14)
      ..close();
    canvas.drawPath(arrow, Paint()..color = aligned ? _gold : const Color(0xFFE53935));
    canvas.drawCircle(c, 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _CompassPainter old) => true;
}
