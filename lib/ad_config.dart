// ---------------------------------------------------------------
// AdMob settings (single source of truth for Dart & Android).
//
// useTestAds = true  -> Google's official TEST ads (safe while developing).
// useTestAds = false -> your REAL ads (for the release you publish).
// ---------------------------------------------------------------
const bool useTestAds = false;

// Android AdMob App IDs (also read by patch_android.py).
const _testAppId = 'ca-app-pub-3940256099942544~3347511713';
const _realAppId = 'ca-app-pub-8978471006489449~3471762441';

// Banner ad unit IDs (Android).
const _testBanner = 'ca-app-pub-3940256099942544/6300978111';
const _realBanner = 'ca-app-pub-8978471006489449/4471741088';

const String admobAppId = useTestAds ? _testAppId : _realAppId;
const String bannerUnitId = useTestAds ? _testBanner : _realBanner;

// Banners are skipped automatically until a real Banner ID is pasted in.
bool get bannerConfigured => !bannerUnitId.contains('REPLACE');
