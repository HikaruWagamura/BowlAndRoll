#!/usr/bin/env python3
"""Rebuild android/plugins/BowlStore.aar from native/android-store.

Needs a JDK, ANDROID_JAR (a platform android.jar) and BILLING_JAR (classes.jar
from com.android.billingclient:billing, the version named in BowlStore.gdap).
Godot and the billing library are compile-only and are not packed in.
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "native" / "android-store"
STUBS = ROOT / "native" / "android-push" / "stubs" / "org"


def main() -> int:
    android, billing = os.environ.get("ANDROID_JAR", ""), os.environ.get("BILLING_JAR", "")
    if not android or not billing:
        print("Set ANDROID_JAR and BILLING_JAR.", file=sys.stderr)
        return 1
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        stubs, classes = work / "stubs", work / "classes"
        javac = ["javac", "--release", "17"]
        subprocess.run([*javac, "-cp", android, "-d", str(stubs), *map(str, sorted(STUBS.rglob("*.java")))], check=True)
        subprocess.run(
            [*javac, "-Xlint:deprecation", "-cp", os.pathsep.join([android, str(stubs), billing]), "-d", str(classes), *map(str, sorted((SRC / "src").rglob("*.java")))],
            check=True,
        )
        jar = work / "classes.jar"
        subprocess.run(["jar", "cf", str(jar), "-C", str(classes), "com"], check=True)
        dest = ROOT / "android" / "plugins" / "BowlStore.aar"
        with zipfile.ZipFile(dest, "w") as out:
            out.write(jar, "classes.jar")
            out.write(SRC / "AndroidManifest.xml", "AndroidManifest.xml")
            out.write(SRC / "proguard.txt", "proguard.txt")
            out.writestr("R.txt", "")
        print(dest)
    return 0


if __name__ == "__main__":
    sys.exit(main())
