import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_config.dart';
import 'lang.dart' show arabicUi;

String _t(String en, String ar) => arabicUi.value ? ar : en;

/// Until when banner ads are hidden (set by watching a rewarded video).
final ValueNotifier<DateTime?> adFreeUntil = ValueNotifier<DateTime?>(null);

bool get adFree {
  final d = adFreeUntil.value;
  return d != null && d.isAfter(DateTime.now());
}

Future<void> initAds() async {
  try {
    await MobileAds.instance.initialize().timeout(const Duration(seconds: 4));
  } catch (_) {}
  try {
    final p = await SharedPreferences.getInstance();
    final ms = p.getInt('adFreeUntil');
    if (ms != null) adFreeUntil.value = DateTime.fromMillisecondsSinceEpoch(ms);
  } catch (_) {}
}

Future<void> _grant(Duration d) async {
  final until = DateTime.now().add(d);
  adFreeUntil.value = until;
  final p = await SharedPreferences.getInstance();
  await p.setInt('adFreeUntil', until.millisecondsSinceEpoch);
}

/// Banner shown above the bottom navigation bar. Shows nothing when
/// there is no ad, no internet, or the user watched a rewarded video.
class BannerBox extends StatefulWidget {
  const BannerBox({super.key});

  @override
  State<BannerBox> createState() => _BannerBoxState();
}

class _BannerBoxState extends State<BannerBox> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    adFreeUntil.addListener(_changed);
    _maybeLoad();
  }

  void _changed() {
    if (adFree) {
      _ad?.dispose();
      _ad = null;
      _loaded = false;
    } else {
      _maybeLoad();
    }
    if (mounted) setState(() {});
  }

  void _maybeLoad() {
    if (_ad != null || adFree || !bannerConfigured) return;
    final ad = BannerAd(
      adUnitId: bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) {
            setState(() {
              _ad = null;
              _loaded = false;
            });
          }
        },
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    adFreeUntil.removeListener(_changed);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (adFree || !_loaded || ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}

/// Asks the user, then plays a rewarded video. Reward: banners hidden for 24 hours.
Future<void> showRewardedDialog(BuildContext context) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(_t('Remove banner ads', 'إزالة إعلانات البانر')),
      content: Text(_t(
        'Watch a short video to hide banner ads for 24 hours. This helps support the app.',
        'شاهد فيديو قصيراً لإخفاء إعلانات البانر لمدة 24 ساعة. هذا يدعم التطبيق.',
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
  if (go != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(SnackBar(
    content: Text(_t('Loading video ...', 'جارٍ تحميل الفيديو ...')),
    duration: const Duration(seconds: 2),
  ));
  RewardedAd.load(
    adUnitId: rewardedUnitId,
    request: const AdRequest(),
    rewardedAdLoadCallback: RewardedAdLoadCallback(
      onAdLoaded: (ad) {
        ad.fullScreenContentCallback = FullScreenContentCallback(
          onAdDismissedFullScreenContent: (a) => a.dispose(),
          onAdFailedToShowFullScreenContent: (a, e) => a.dispose(),
        );
        ad.show(onUserEarnedReward: (view, reward) {
          _grant(const Duration(hours: 24));
          messenger.showSnackBar(SnackBar(
            content: Text(_t('Thank you! Banner ads are hidden for 24 hours.',
                'شكراً لك! تم إخفاء إعلانات البانر لمدة 24 ساعة.')),
          ));
        });
      },
      onAdFailedToLoad: (error) {
        messenger.showSnackBar(SnackBar(
          content: Text(_t('No video available now. Try again later.',
              'لا يوجد فيديو متاح الآن. حاول لاحقاً.')),
        ));
      },
    ),
  );
}
