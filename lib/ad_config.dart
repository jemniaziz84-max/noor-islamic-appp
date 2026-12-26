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
// Create a "Bannière" ad unit in AdMob and paste its ID in _realBanner below.
const _testBanner = 'ca-app-pub-3940256099942544/6300978111';
const _realBanner = 'REPLACE_WITH_YOUR_BANNER_UNIT_ID';

const String admobAppId = useTestAds ? _testAppId : _realAppId;
const String bannerUnitId = useTestAds ? _testBanner : _realBanner;

// Banners are skipped automatically until a real Banner ID is pasted in.
bool get bannerConfigured => !bannerUnitId.contains('REPLACE');
