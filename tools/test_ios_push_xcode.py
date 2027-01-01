#!/usr/bin/env python3
"""The iOS export patch keeps push in the Xcode project."""

from __future__ import annotations

import plistlib
import subprocess
import sys
import tempfile
import textwrap
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import ios_push_xcode  # noqa: E402


PBX = textwrap.dedent(
    """\
    // !$*UTF8*$!
    {
    \tobjects = {
    /* Begin PBXBuildFile section */
    \t\tAAA111 /* main.m in Sources */ = {isa = PBXBuildFile; fileRef = BBB111 /* main.m */; };
    /* End PBXBuildFile section */
    /* Begin PBXFileReference section */
    \t\tBBB111 /* main.m */ = {isa = PBXFileReference; path = main.m; sourceTree = "<group>"; };
    \t\tCCC111 /* Info.plist */ = {isa = PBXFileReference; path = Info.plist; sourceTree = "<group>"; };
    /* End PBXFileReference section */
    /* Begin PBXFrameworksBuildPhase section */
    \t\tDDD111 /* Frameworks */ = {
    \t\t\tisa = PBXFrameworksBuildPhase;
    \t\t\tfiles = (
    \t\t\t);
    \t\t};
    /* End PBXFrameworksBuildPhase section */
    /* Begin PBXGroup section */
    \t\tEEE111 = {
    \t\t\tisa = PBXGroup;
    \t\t\tchildren = (
    \t\t\t\tBBB111 /* main.m */,
    \t\t\t);
    \t\t\tsourceTree = "<group>";
    \t\t};
    /* End PBXGroup section */
    /* Begin PBXSourcesBuildPhase section */
    \t\tFFF111 /* Sources */ = {
    \t\t\tisa = PBXSourcesBuildPhase;
    \t\t\tfiles = (
    \t\t\t\tAAA111 /* main.m in Sources */,
    \t\t\t);
    \t\t};
    /* End PBXSourcesBuildPhase section */
    \t};
    }
    """
)


class IOSPushProjectTests(unittest.TestCase):
    def test_patch_adds_push_source_entitlement_and_url(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            project = root / "BowlAndRoll.xcodeproj"
            project.mkdir()
            (project / "project.pbxproj").write_text(PBX, encoding="utf-8")
            with (root / "Info.plist").open("wb") as handle:
                plistlib.dump({"CFBundleIdentifier": "com.hikarutech.bowlandroll"}, handle)
            (root / "BowlAndRoll.entitlements").write_text(
                "<plist><dict>\n\t<key>application-identifier</key>\n\t<string>TEAM.com.hikarutech.bowlandroll</string>\n</dict></plist>\n",
                encoding="utf-8",
            )
            google = root / "GoogleService-Info.plist"
            with google.open("wb") as handle:
                plistlib.dump({"BUNDLE_ID": "com.example.other", "PROJECT_ID": "wrong"}, handle)
            with self.assertRaises(SystemExit):
                ios_push_xcode.patch_project(root, ROOT / "native" / "ios" / "BowlPush.m", google)
            with google.open("wb") as handle:
                plistlib.dump({"BUNDLE_ID": "com.hikarutech.bowlandroll", "PROJECT_ID": "bowl"}, handle)
            ios_push_xcode.patch_project(root, ROOT / "native" / "ios" / "BowlPush.m", google)
            ios_push_xcode.patch_project(root, ROOT / "native" / "ios" / "BowlPush.m", google)
            pbx = (project / "project.pbxproj").read_text(encoding="utf-8")
            self.assertEqual(pbx.count("BowlPush.m in Sources"), 2)
            self.assertEqual(pbx.count("BowlStore.m in Sources"), 2)
            self.assertEqual(pbx.count("StoreKit.framework in Frameworks"), 2)
            self.assertTrue((root / "BowlStore.m").is_file())
            self.assertIn("UserNotifications.framework", pbx)
            self.assertTrue((root / "BowlPush.m").is_file())
            self.assertTrue((root / "GoogleService-Info.plist").is_file())
            with (root / "Info.plist").open("rb") as handle:
                info = plistlib.load(handle)
            schemes = info["CFBundleURLTypes"][0]["CFBundleURLSchemes"]
            self.assertEqual(schemes, ["bowlandroll"])
            entitlements = (root / "BowlAndRoll.entitlements").read_text(encoding="utf-8")
            self.assertIn("aps-environment", entitlements)
            self.assertIn(">production<", entitlements)
            self.assertEqual(entitlements.count("aps-environment"), 1)

    def test_committed_android_plugin_contains_the_channel_and_service(self) -> None:
        archive = ROOT / "android" / "plugins" / "BowlPush.aar"
        self.assertTrue(archive.is_file(), "android/plugins/BowlPush.aar is missing. Run tools/build_android_push.py")
        import zipfile

        with zipfile.ZipFile(archive) as bundle:
            names = bundle.namelist()
            self.assertIn("classes.jar", names)
            self.assertIn("proguard.txt", names)
            manifest = bundle.read("AndroidManifest.xml")
            for text in ("BowlPush", "bowl_club", "bowlandroll", "POST_NOTIFICATIONS", "MESSAGING_EVENT"):
                self.assertIn(text.encode("utf-16le"), manifest)
            classes = zipfile.ZipFile(bundle.open("classes.jar"))
            class_names = classes.namelist()
            self.assertIn("com/hikarutech/bowlandroll/push/BowlPushPlugin.class", class_names)
            self.assertNotIn("org/godotengine/godot/plugin/GodotPlugin.class", class_names)


class ReleaseSurfaceTests(unittest.TestCase):
    def test_native_plugin_files_are_part_of_the_binary_surface(self) -> None:
        import bowl_release

        surface = bowl_release.surface_bytes(ROOT).decode("utf-8")
        self.assertIn("android/plugins/BowlPush.gdap", surface)
        self.assertIn("android/plugins/BowlPush.aar", surface)
        self.assertIn("native/ios/BowlPush.m", surface)
        self.assertIn('entitlements/push_notifications="Production"', surface)
        self.assertIn("android.permission.POST_NOTIFICATIONS", surface)


if __name__ == "__main__":
    unittest.main()
