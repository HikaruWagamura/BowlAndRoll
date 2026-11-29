#!/usr/bin/env python3
"""Rebuild android/plugins/BowlPush.aar from native/android-push.

The store build uses the AAR already in the repo. Rebuild it when the Java
changes. This needs a JDK, an Android platform android.jar, and aapt2:

  ANDROID_JAR=/path/to/android.jar AAPT2=/path/to/aapt2 python3 tools/build_android_push.py

Firebase and the Godot engine are compile-only. They are not packed into the AAR.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "native" / "android-push"


def main() -> int:
    android_jar = os.environ.get("ANDROID_JAR", "")
    aapt2 = os.environ.get("AAPT2", "")
    if not android_jar or not aapt2:
        print("Set ANDROID_JAR and AAPT2. The committed android/plugins/BowlPush.aar stays as it is.", file=sys.stderr)
        return 1
    fcm = os.environ.get("FCM_JAR", "")
    common = os.environ.get("FIREBASE_COMMON_JAR", "")
    tasks = os.environ.get("PLAY_SERVICES_TASKS_JAR", "")
    missing = [name for name, value in (("FCM_JAR", fcm), ("FIREBASE_COMMON_JAR", common), ("PLAY_SERVICES_TASKS_JAR", tasks)) if not value]
    if missing:
        print("Also set " + ", ".join(missing) + " to the classes.jar inside each library.", file=sys.stderr)
        return 1
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        stubs = work / "stubs"
        classes = work / "classes"
        subprocess.run(
            ["javac", "--release", "17", "-cp", android_jar, "-d", str(stubs), *sorted((SRC / "stubs").rglob("*.java"))],
            check=True,
        )
        classpath = os.pathsep.join([android_jar, str(stubs), fcm, common, tasks])
        subprocess.run(
            ["javac", "--release", "17", "-cp", classpath, "-d", str(classes), *sorted((SRC / "src").rglob("*.java"))],
            check=True,
        )
        classes_jar = work / "classes.jar"
        subprocess.run(["jar", "cf", str(classes_jar), "-C", str(classes), "com"], check=True)
        apk = work / "base.apk"
        subprocess.run(
            [
                aapt2, "link", "-I", android_jar,
                "--manifest", str(SRC / "AndroidManifest.xml"),
                "-o", str(apk),
                "--min-sdk-version", "24",
                "--target-sdk-version", "35",
            ],
            check=True,
        )
        out_dir = work / "aar"
        out_dir.mkdir()
        shutil.copy(classes_jar, out_dir / "classes.jar")
        shutil.copy(SRC / "proguard.txt", out_dir / "proguard.txt")
        (out_dir / "R.txt").write_text("", encoding="utf-8")
        # Gradle merges this as text XML. aapt2's compiled manifest is binary
        # and fails with "Content is not allowed in prolog".
        shutil.copy(SRC / "AndroidManifest.xml", out_dir / "AndroidManifest.xml")
        dest = ROOT / "android" / "plugins" / "BowlPush.aar"
        dest.parent.mkdir(parents=True, exist_ok=True)
        if dest.exists():
            dest.unlink()
        with zipfile.ZipFile(dest, "w") as archive:
            for name in ("classes.jar", "AndroidManifest.xml", "proguard.txt", "R.txt"):
                archive.write(out_dir / name, name)
        print(dest)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except subprocess.CalledProcessError as exc:
        print(f"Command failed: {exc.cmd}", file=sys.stderr)
        sys.exit(exc.returncode or 1)
