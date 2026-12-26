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
      final status =
          await MobileAds.instance.initialize().timeout(const Duration(seconds: 10));
      status.adapterStatuses.forEach((key, value) {
        debugPrint('AdMob adapter $key: ${value.state} (${value.description})');
      });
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

class _BannerBoxState extends State<BannerBox> with WidgetsBindingObserver {
  BannerAd? _ad;
  AdSize? _renderedSize;
  bool _loaded = false;
  bool _loading = false;
  int _attempts = 0;
  int? _lastWidth;
  Timer? _retryTimer;

  static const int _maxRetries = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If the banner failed earlier (e.g. opened offline), retry on resume.
    if (state == AppLifecycleState.resumed && !_loaded && !_loading && _lastWidth != null) {
      _attempts = 0;
      _loadBanner(_lastWidth!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.of(context).size.width.truncate();
    if (width <= 0) return;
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
        onAdLoaded: (loadedAd) async {
          _loading = false;
          _attempts = 0;
          final banner = loadedAd as BannerAd;
          AdSize? actualSize;
          try {
            actualSize = await banner.getPlatformAdSize();
          } catch (_) {}
          if (!mounted) {
            banner.dispose();
            return;
          }
          setState(() {
            _ad = banner;
            _renderedSize = actualSize ?? banner.size;
            _loaded = true;
          });
          debugPrint('Banner ad loaded (${(_renderedSize ?? banner.size).width}x${(_renderedSize ?? banner.size).height}).');
        },
        onAdFailedToLoad: (failedAd, error) {
          failedAd.dispose();
          _loading = false;
          debugPrint(
            'Banner ad failed to load (code=${error.code}, domain=${error.domain}): '
            '${error.message} | response=${error.responseInfo}',
          );
          if (mounted) {
            setState(() {
              _ad = null;
              _renderedSize = null;
              _loaded = false;
            });
            _scheduleRetry(width);
          }
        },
        onAdImpression: (_) => debugPrint('Banner ad impression.'),
        onAdClicked: (_) => debugPrint('Banner ad clicked.'),
      ),
    );
    _ad = ad;
    ad.load();
  }

  void _scheduleRetry(int width) {
    if (!mounted || _attempts >= _maxRetries) return;
    final delay = Duration(seconds: 15 * (_attempts + 1));
    _attempts++;
    debugPrint('Retrying banner ad in ${delay.inSeconds}s (attempt $_attempts/$_maxRetries).');
    _retryTimer = Timer(delay, () {
      if (mounted) _loadBanner(width);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _retryTimer?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    final size = _renderedSize ?? ad?.size;
    if (!bannerConfigured || !_loaded || ad == null || size == null) {
      return const SizedBox.shrink();
    }
    final dividerColor = Theme.of(context).dividerColor.withAlpha(80);
    return Container(
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).navigationBarTheme.backgroundColor,
        border: Border(
          top: BorderSide(color: dividerColor, width: 1),
          bottom: BorderSide(color: dividerColor, width: 1),
        ),
      ),
      child: SizedBox(
        width: size.width.toDouble(),
        height: size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
