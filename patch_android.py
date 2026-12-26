import pathlib
import re
import sys

# AdMob App ID.
# True  -> Google's sample App ID (always valid, use while developing).
# False -> your real App ID (set this to False for the version you publish).
USE_TEST_APP_ID = True
TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713"
REAL_APP_ID = "ca-app-pub-8978471006489449~3471762441"
ADMOB_APP_ID = TEST_APP_ID if USE_TEST_APP_ID else REAL_APP_ID

perms = ["INTERNET", "ACCESS_FINE_LOCATION", "ACCESS_COARSE_LOCATION",
         "POST_NOTIFICATIONS", "USE_EXACT_ALARM", "SCHEDULE_EXACT_ALARM",
         "RECEIVE_BOOT_COMPLETED", "VIBRATE"]
m = pathlib.Path("android/app/src/main/AndroidManifest.xml")
t = m.read_text()
lines = "".join('    <uses-permission android:name="android.permission.%s"/>\n' % p for p in perms)
t = t.replace("<application", lines + "    <application", 1)
t = t.replace('android:label="islamic_app"', 'android:label="Nour"')
meta = ('\n        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" '
        'android:value="%s"/>' % ADMOB_APP_ID)
t = re.sub(r"(<application\b[^>]*>)", lambda x: x.group(1) + meta, t, count=1)
if "com.google.android.gms.ads.APPLICATION_ID" not in t:
    sys.exit("ERROR: AdMob meta-data was not added to the manifest")
m.write_text(t)
print(t)

app = pathlib.Path("android/app")
kts, groovy = app / "build.gradle.kts", app / "build.gradle"
if kts.exists():
    s = kts.read_text()
    s = s.replace("compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)
    s = s.replace("android {", "android {\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }", 1)
    s = s.replace("minSdk = flutter.minSdkVersion", "minSdk = maxOf(flutter.minSdkVersion, 24)")
    s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    kts.write_text(s)
elif groovy.exists():
    s = groovy.read_text()
    s = s.replace("compileOptions {", "compileOptions {\n        coreLibraryDesugaringEnabled true", 1)
    s = s.replace("android {", "android {\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }", 1)
    s = s.replace("minSdkVersion flutter.minSdkVersion", "minSdkVersion Math.max(flutter.minSdkVersion, 24)")
    s += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
    groovy.write_text(s)
print("patched")
