import pathlib

# Your real AdMob App ID (this one is always the real one).
ADMOB_APP_ID = "ca-app-pub-8978471006489449~3471762441"

perms = ["INTERNET", "ACCESS_FINE_LOCATION", "ACCESS_COARSE_LOCATION",
         "POST_NOTIFICATIONS", "USE_EXACT_ALARM", "SCHEDULE_EXACT_ALARM",
         "RECEIVE_BOOT_COMPLETED", "VIBRATE"]
m = pathlib.Path("android/app/src/main/AndroidManifest.xml")
t = m.read_text()
lines = "".join('    <uses-permission android:name="android.permission.%s"/>\n' % p for p in perms)
t = t.replace("<application", lines + "    <application", 1)
t = t.replace('android:label="islamic_app"', 'android:label="Nour"')
meta = ('<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" '
        'android:value="%s"/>\n        ' % ADMOB_APP_ID)
t = t.replace("<activity", meta + "<activity", 1)
m.write_text(t)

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
