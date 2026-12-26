import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

bool _sdkReady = false;
Future<bool>? _initInFlight;

/// Ensures the Google Mobile Ads SDK is initialized before requesting ads.
Future<bool> _ensureInitialized() async {
  if (_sdkReady) return true;
  if (_initInFlight != null) return _initInFlight!;
  final future = () async {
    try {
      await MobileAds.instance.initialize().timeout(const Duration(seconds: 10));
      _sdkReady = true;
      return true;
    } catch (e) {
      debugPrint('AdMob init failed: $e');
      return false;
    } finally {
      _initInFlight = null;
    }
  }();
  _initInFlight = future;
  return future;
}

/// Starts AdMob SDK initialization in the background.
Future<void> initAds() async {
  await _ensureInitialized();
}

/// Always-visible banner shown above the bottom navigation bar.
/// Auto-refreshes according to your AdMob banner unit settings.
class BannerBox extends StatefulWidget {
  const BannerBox({super.key});

  @override
  State<BannerBox> createState() => _BannerBoxState();
}

class _BannerBoxState extends State<BannerBox> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _loading = false;
  int _attempts = 0;
  int? _lastWidth;
  Timer? _retryTimer;

  static const int _maxRetries = 4;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.of(context).size.width.truncate();
    if (_lastWidth == width && (_ad != null || _loading)) return;
    _lastWidth = width;
    if (_ad == null && !_loading) {
      _loadBanner(width);
    }
  }

  Future<void> _loadBanner(int width) async {
    if (!bannerConfigured || _loading || _ad != null) return;
    _retryTimer?.cancel();
    _loading = true;

    final ready = await _ensureInitialized();
    if (!mounted) {
      _loading = false;
      return;
    }
    if (!ready) {
      _loading = false;
      _scheduleRetry(width);
      return;
    }

    AdSize size = AdSize.banner;
    try {
      final adaptive =
          await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
      if (adaptive != null) size = adaptive;
    } catch (e) {
      debugPrint('Adaptive banner size failed, using AdSize.banner: $e');
    }
    if (!mounted) {
      _loading = false;
      return;
    }

    final ad = BannerAd(
      adUnitId: bannerUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          _loading = false;
          _attempts = 0;
          if (!mounted) {
            loadedAd.dispose();
            return;
          }
          setState(() {
            _ad = loadedAd as BannerAd;
            _loaded = true;
          });
        },
        onAdFailedToLoad: (failedAd, error) {
          failedAd.dispose();
          _loading = false;
          debugPrint('Banner ad failed to load (${error.code}): ${error.message}');
          if (mounted) {
            setState(() {
              _ad = null;
              _loaded = false;
            });
            _scheduleRetry(width);
          }
        },
      ),
    );
    _ad = ad;
    ad.load();
  }

  void _scheduleRetry(int width) {
    if (!mounted || _attempts >= _maxRetries) return;
    final delay = Duration(seconds: 15 * (_attempts + 1));
    _attempts++;
    _retryTimer = Timer(delay, () {
      if (mounted) _loadBanner(width);
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!bannerConfigured || !_loaded || ad == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      alignment: Alignment.center,
      color: Theme.of(context).navigationBarTheme.backgroundColor,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
