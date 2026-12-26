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

// Rewarded video ad unit IDs (Android).
const _testRewarded = 'ca-app-pub-3940256099942544/5224354917';
const _realRewarded = 'ca-app-pub-8978471006489449/7107755122';

const String admobAppId = useTestAds ? _testAppId : _realAppId;
const String rewardedUnitId = useTestAds ? _testRewarded : _realRewarded;
