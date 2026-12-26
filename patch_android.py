import pathlib
import re
import sys

# Read AdMob config from lib/ad_config.dart so Dart and Android never drift out of sync.
ad_cfg = pathlib.Path("lib/ad_config.dart").read_text()
m_use_test = re.search(r"const\s+bool\s+useTestAds\s*=\s*(true|false)\s*;", ad_cfg)
m_test_id = re.search(r"const\s+_testAppId\s*=\s*'([^']+)'\s*;", ad_cfg)
m_real_id = re.search(r"const\s+_realAppId\s*=\s*'([^']+)'\s*;", ad_cfg)

if not (m_use_test and m_test_id and m_real_id):
    sys.exit("ERROR: Could not parse AdMob settings from lib/ad_config.dart")

USE_TEST_APP_ID = m_use_test.group(1) == "true"
ADMOB_APP_ID = m_test_id.group(1) if USE_TEST_APP_ID else m_real_id.group(1)
if not re.fullmatch(r"ca-app-pub-\d+~\d+", ADMOB_APP_ID):
    sys.exit(f"ERROR: Invalid AdMob App ID: {ADMOB_APP_ID!r}")
print(f"Using AdMob App ID (test={USE_TEST_APP_ID}): {ADMOB_APP_ID}")

perms = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE",
    "com.google.android.gms.permission.AD_ID",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.USE_EXACT_ALARM",
    "android.permission.SCHEDULE_EXACT_ALARM",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.VIBRATE",
]
m = pathlib.Path("android/app/src/main/AndroidManifest.xml")
t = m.read_text()
lines = "".join(
    '    <uses-permission android:name="%s"/>\n' % p
    for p in perms
    if p not in t
)
t = re.sub(r"[ \t]*<application\b", lines + "    <application", t, count=1)
t = t.replace('android:label="islamic_app"', 'android:label="Nour"')
meta = (
    '\n        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" '
    'android:value="%s"/>' % ADMOB_APP_ID
)
t = re.sub(r"(<application\b[^>]*>)", lambda x: x.group(1) + meta, t, count=1)
if "com.google.android.gms.ads.APPLICATION_ID" not in t:
    sys.exit("ERROR: AdMob meta-data was not added to the manifest")
m.write_text(t)
print(t)

app = pathlib.Path("android/app")

# Fix release startup crash with google_mobile_ads 9.x + R8 full mode
# (https://github.com/googleads/googleads-mobile-flutter/issues/1532)
proguard_rules = (
    "# Prevent R8 from stripping WorkDatabase_Impl used via reflection by WorkManager\n"
    "# pulled transitively by Google Mobile Ads SDK (google_mobile_ads 9.x).\n"
    "-keep class androidx.work.impl.WorkDatabase_Impl { <init>(); }\n"
    "-keep class * extends androidx.room.RoomDatabase { <init>(); }\n"
)
(app / "proguard-rules.pro").write_text(proguard_rules)
print("Wrote android/app/proguard-rules.pro")

kts, groovy = app / "build.gradle.kts", app / "build.gradle"
if kts.exists():
    s = kts.read_text()
    s = s.replace(
        "compileOptions {",
        "compileOptions {\n        isCoreLibraryDesugaringEnabled = true",
        1,
    )
    s = s.replace(
        "android {",
        "android {\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }",
        1,
    )
    s = s.replace(
        "minSdk = flutter.minSdkVersion",
        "minSdk = maxOf(flutter.minSdkVersion, 24)",
    )
    if "proguard-rules.pro" not in s:
        s = re.sub(
            r"(buildTypes\s*\{[\s\S]*?(?:getByName\(\"release\"\)|release)\s*\{)",
            r'\1\n            proguardFiles(\n'
            r'                getDefaultProguardFile("proguard-android-optimize.txt"),\n'
            r'                "proguard-rules.pro",\n'
            r'            )',
            s,
            count=1,
        )
    s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    kts.write_text(s)
elif groovy.exists():
    s = groovy.read_text()
    s = s.replace(
        "compileOptions {",
        "compileOptions {\n        coreLibraryDesugaringEnabled true",
        1,
    )
    s = s.replace(
        "android {",
        "android {\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }",
        1,
    )
    s = s.replace(
        "minSdkVersion flutter.minSdkVersion",
        "minSdkVersion Math.max(flutter.minSdkVersion, 24)",
    )
    if "proguard-rules.pro" not in s:
        s = re.sub(
            r"(buildTypes\s*\{[\s\S]*?release\s*\{)",
            r"\1\n            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'",
            s,
            count=1,
        )
    s += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
    groovy.write_text(s)
print("patched")
