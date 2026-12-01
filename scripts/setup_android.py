#!/usr/bin/env python3
"""Patches the freshly generated Flutter android/ project for Firebase.

Run after `flutter create --platforms=android ...` and after
android/app/google-services.json has been added. Handles both the Kotlin DSL
(.gradle.kts) and Groovy (.gradle) project layouts.
"""
import pathlib
import re
import sys

ANDROID = pathlib.Path("android")
GMS_VERSION = "4.4.2"


def find(*names):
    for n in names:
        p = ANDROID / n
        if p.exists():
            return p
    sys.exit(f"Could not find any of: {names}")


def add_to_plugins_block(path, line):
    """Append `line` at the end of the first plugins { } block (order matters:
    google-services must come after the Android application plugin)."""
    text = path.read_text()
    if "com.google.gms.google-services" in text:
        return
    start = text.find("plugins {")
    if start == -1:
        sys.exit(f"No plugins {{}} block found in {path}")
    end = text.find("\n}", start)
    path.write_text(text[:end] + "\n" + line + text[end:])


# 1) settings: declare the google-services plugin
settings = find("settings.gradle.kts", "settings.gradle")
if settings.suffix == ".kts":
    add_to_plugins_block(
        settings, f'    id("com.google.gms.google-services") version "{GMS_VERSION}" apply false'
    )
else:
    add_to_plugins_block(
        settings, f'    id "com.google.gms.google-services" version "{GMS_VERSION}" apply false'
    )

# 2) app module: apply the plugin + minSdk 23
app = find("app/build.gradle.kts", "app/build.gradle")
if app.suffix == ".kts":
    add_to_plugins_block(app, '    id("com.google.gms.google-services")')
else:
    add_to_plugins_block(app, '    id "com.google.gms.google-services"')

text = app.read_text()
text = re.sub(
    r"minSdk(Version)?\s*=?\s*flutter\.minSdkVersion",
    "minSdk = 23" if app.suffix == ".kts" else "minSdkVersion 23",
    text,
)
app.write_text(text)

# 3) manifest: internet permission + app name
manifest = ANDROID / "app/src/main/AndroidManifest.xml"
m = manifest.read_text()
if "android.permission.INTERNET" not in m:
    m = m.replace(
        "<application",
        '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
        1,
    )
m = re.sub(r'android:label="[^"]*"', 'android:label="Runaksta"', m, count=1)
manifest.write_text(m)

# 4) lint "vital" checks crash on some plugin sources (a lint bug) and are not needed for the APK
root = find("build.gradle.kts", "build.gradle")
r = root.read_text()
if "lintVital" not in r:
    if root.suffix == ".kts":
        r += """
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital") || name.startsWith("lintAnalyze")) {
            enabled = false
        }
    }
}
"""
    else:
        r += """
subprojects {
    tasks.configureEach { t ->
        if (t.name.startsWith("lintVital") || t.name.startsWith("lintAnalyze")) {
            t.enabled = false
        }
    }
}
"""
    root.write_text(r)

print("Android project patched for Firebase.")
