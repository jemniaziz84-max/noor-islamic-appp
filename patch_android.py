import pathlib

perms = ["INTERNET", "ACCESS_FINE_LOCATION", "ACCESS_COARSE_LOCATION",
         "POST_NOTIFICATIONS", "USE_EXACT_ALARM", "SCHEDULE_EXACT_ALARM",
         "RECEIVE_BOOT_COMPLETED", "VIBRATE"]
m = pathlib.Path("android/app/src/main/AndroidManifest.xml")
t = m.read_text()
lines = "".join('    <uses-permission android:name="android.permission.%s"/>\n' % p for p in perms)
m.write_text(t.replace("<application", lines + "    <application", 1).replace('android:label="islamic_app"', 'android:label="Nour"'))

app = pathlib.Path("android/app")
kts, groovy = app / "build.gradle.kts", app / "build.gradle"
if kts.exists():
    s = kts.read_text()
    s = s.replace("compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)
    s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    kts.write_text(s)
elif groovy.exists():
    s = groovy.read_text()
    s = s.replace("compileOptions {", "compileOptions {\n        coreLibraryDesugaringEnabled true", 1)
    s += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
    groovy.write_text(s)
print("patched")
