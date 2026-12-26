import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'lang.dart' show arabicUi;

String _t(String en, String ar) => arabicUi.value ? ar : en;

bool _sdkReady = false;
Future<bool>? _initInFlight;

RewardedAd? _cachedAd;
bool _loadingAd = false;
bool _showingAd = false;
bool _waitingToShow = false;
int _loadAttempts = 0;
Timer? _retryTimer;

const int _maxAutoRetries = 3;

/// Ensures the Google Mobile Ads SDK is initialized before loading ads.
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

/// Initializes AdMob and preloads a rewarded video in the background.
Future<void> initAds() async {
  final ok = await _ensureInitialized();
  if (ok) _preloadRewarded();
}

void _preloadRewarded() {
  if (_cachedAd != null || _loadingAd || _showingAd) return;
  _retryTimer?.cancel();
  _loadingAd = true;
  RewardedAd.load(
    adUnitId: rewardedUnitId,
    request: const AdRequest(),
    rewardedAdLoadCallback: RewardedAdLoadCallback(
      onAdLoaded: (ad) {
        _loadingAd = false;
        _loadAttempts = 0;
        _cachedAd = ad;
        debugPrint('Rewarded ad preloaded.');
      },
      onAdFailedToLoad: (error) {
        _loadingAd = false;
        _cachedAd = null;
        debugPrint('Rewarded ad preload failed (${error.code}): ${error.message}');
        if (_loadAttempts < _maxAutoRetries) {
          final delay = Duration(seconds: 15 * (_loadAttempts + 1));
          _loadAttempts++;
          _retryTimer = Timer(delay, _preloadRewarded);
        }
      },
    ),
  );
}

void _presentRewarded(RewardedAd ad, ScaffoldMessengerState messenger) {
  _showingAd = true;
  bool earned = false;
  ad.fullScreenContentCallback = FullScreenContentCallback(
    onAdDismissedFullScreenContent: (a) {
      a.dispose();
      _showingAd = false;
      _loadAttempts = 0;
      _preloadRewarded();
      if (earned) {
        messenger.showSnackBar(SnackBar(
          content: Text(_t(
            'Thank you for supporting Nour!',
            'شكراً لك على دعمك لتطبيق نور!',
          )),
        ));
      }
    },
    onAdFailedToShowFullScreenContent: (a, error) {
      debugPrint('Rewarded ad failed to show (${error.code}): ${error.message}');
      a.dispose();
      _showingAd = false;
      _preloadRewarded();
      messenger.showSnackBar(SnackBar(
        content: Text(_t(
          'Could not play the video. Please try again later.',
          'تعذّر تشغيل الفيديو. يرجى المحاولة لاحقاً.',
        )),
      ));
    },
  );
  ad.show(onUserEarnedReward: (_, __) {
    earned = true;
  });
}

/// Asks the user, then plays a rewarded video to support Nour.
Future<void> showRewardedDialog(BuildContext context) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(_t('Support Nour', 'دعم تطبيق نور')),
      content: Text(_t(
        'Watch a short video to support Nour and help keep the app free.',
        'شاهد فيديو قصيراً لدعم تطبيق نور وإبقائه مجانياً.',
      )),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(_t('Cancel', 'إلغاء')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(_t('Watch video', 'مشاهدة الفيديو')),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted || _showingAd || _waitingToShow) return;

  final messenger = ScaffoldMessenger.of(context);

  // If a preloaded ad is ready, show it right away.
  final ready = _cachedAd;
  if (ready != null) {
    _cachedAd = null;
    _presentRewarded(ready, messenger);
    return;
  }

  _waitingToShow = true;
  try {
    messenger.showSnackBar(SnackBar(
      content: Text(_t('Loading video ...', 'جارٍ تحميل الفيديو ...')),
      duration: const Duration(seconds: 3),
    ));

    final ok = await _ensureInitialized();
    if (!ok) {
      messenger.showSnackBar(SnackBar(
        content: Text(_t(
          'Could not connect to ads. Check your internet and try again.',
          'تعذّر الاتصال بالإعلانات. تحقق من الإنترنت وحاول مجدداً.',
        )),
      ));
      return;
    }

    if (_loadingAd) {
      // Wait briefly if a background preload is already running.
      for (int i = 0; i < 16 && _loadingAd; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      if (_showingAd) return;
      final preloaded = _cachedAd;
      if (preloaded != null) {
        _cachedAd = null;
        _presentRewarded(preloaded, messenger);
        return;
      }
      if (_loadingAd) {
        messenger.showSnackBar(SnackBar(
          content: Text(_t(
            'No video available now. Try again later.',
            'لا يوجد فيديو متاح الآن. حاول لاحقاً.',
          )),
        ));
        return;
      }
    }

    _loadingAd = true;
    RewardedAd.load(
      adUnitId: rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingAd = false;
          _loadAttempts = 0;
          _presentRewarded(ad, messenger);
        },
        onAdFailedToLoad: (error) {
          _loadingAd = false;
          debugPrint('Rewarded ad failed to load (${error.code}): ${error.message}');
          messenger.showSnackBar(SnackBar(
            content: Text(_t(
              'No video available now. Try again later.',
              'لا يوجد فيديو متاح الآن. حاول لاحقاً.',
            )),
          ));
        },
      ),
    );
  } finally {
    _waitingToShow = false;
  }
}
