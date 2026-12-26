// ---------------------------------------------------------------
// AdMob settings.
//
// useTestAds = true  -> Google's official TEST ads (safe, use while developing).
// useTestAds = false -> your REAL ads (only for the release you publish).
// ---------------------------------------------------------------
const bool useTestAds = true;

// Google's official test ad units (Android).
const _testBanner = 'ca-app-pub-3940256099942544/6300978111';
const _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

// Your real ad units.
// Create a Banner ad unit in AdMob and paste its ID below.
const _realBanner = 'REPLACE_WITH_YOUR_BANNER_UNIT_ID';
const _realRewarded = 'ca-app-pub-8978471006489449/7107755122';

const String bannerUnitId = useTestAds ? _testBanner : _realBanner;
const String rewardedUnitId = useTestAds ? _testRewarded : _realRewarded;

// Banners are skipped automatically until a real banner ID is pasted in.
bool get bannerConfigured => !bannerUnitId.contains('REPLACE');
