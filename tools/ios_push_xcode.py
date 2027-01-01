#!/usr/bin/env python3
"""Add Bowl & Roll's push source to a Godot iOS export.

Godot writes the Xcode project. This step compiles native/ios/BowlPush.m into
that app, turns on the push entitlement if the export missed it, and copies
GoogleService-Info.plist into the app when the store workflow has one.
"""

from __future__ import annotations

import plistlib
import shutil
import sys
import uuid
from pathlib import Path


def _ident() -> str:
    return uuid.uuid4().hex[:24].upper()


def _insert_before(text: str, marker: str, block: str) -> str:
    index = text.find(marker)
    if index < 0:
        raise SystemExit(f"Xcode project is missing {marker}")
    if block.strip() in text:
        return text
    return text[:index] + block + text[index:]


def _insert_in_phase(text: str, isa: str, file_line: str) -> str:
    needle = f"isa = {isa};"
    start = text.find(needle)
    if start < 0:
        raise SystemExit(f"Xcode project has no {isa}")
    files = text.find("files = (", start)
    if files < 0:
        raise SystemExit(f"{isa} has no files list")
    close = text.find(");", files)
    if close < 0:
        raise SystemExit(f"{isa} files list is not closed")
    if file_line.strip() in text[files:close]:
        return text
    return text[:close] + f"\t\t\t\t{file_line}\n" + text[close:]


def _insert_in_group(text: str, file_line: str) -> str:
    marker = "/* End PBXGroup section */"
    group = text.rfind("isa = PBXGroup;", 0, text.find(marker) if marker in text else len(text))
    if group < 0:
        raise SystemExit("Xcode project has no PBXGroup")
    children = text.find("children = (", group)
    close = text.find(");", children)
    if children < 0 or close < 0:
        raise SystemExit("PBXGroup has no children")
    if file_line.strip() in text[children:close]:
        return text
    return text[:close] + f"\t\t\t\t{file_line}\n" + text[close:]


def ensure_url_scheme(plist_path: Path) -> None:
    with plist_path.open("rb") as handle:
        payload = plistlib.load(handle)
    types = list(payload.get("CFBundleURLTypes") or [])
    schemes = []
    for item in types:
        schemes.extend(item.get("CFBundleURLSchemes") or [])
    if "bowlandroll" not in schemes:
        types.append(
            {
                "CFBundleURLName": "com.hikarutech.bowlandroll",
                "CFBundleURLSchemes": ["bowlandroll"],
            }
        )
        payload["CFBundleURLTypes"] = types
        with plist_path.open("wb") as handle:
            plistlib.dump(payload, handle)


def ensure_push_entitlement(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    if "aps-environment" in text:
        if ">production<" not in text and ">development<" not in text:
            raise SystemExit(f"{path} has aps-environment without production or development")
        return
    if "</dict>" not in text:
        raise SystemExit(f"{path} is not an entitlements plist")
    addition = "\t<key>aps-environment</key>\n\t<string>production</string>\n"
    path.write_text(text.replace("</dict>", addition + "</dict>", 1), encoding="utf-8")


def check_google_plist(source: Path) -> None:
    with source.open("rb") as handle:
        payload = plistlib.load(handle)
    bundle = str(payload.get("BUNDLE_ID") or "")
    if bundle and bundle != "com.hikarutech.bowlandroll":
        raise SystemExit(
            "GoogleService-Info.plist BUNDLE_ID is "
            f"{bundle}. The store app is com.hikarutech.bowlandroll."
        )


def add_store(project: Path, pbx_path: Path) -> None:
    """Compile native/ios/BowlStore.m, the gold pack payments, into the app."""
    source = Path(__file__).resolve().parent.parent / "native" / "ios" / "BowlStore.m"
    shutil.copyfile(source, project.parent / "BowlStore.m")
    text = pbx_path.read_text(encoding="utf-8")
    if "BowlStore.m" in text:
        return
    file_ref, build_file, kit_ref, kit_build = _ident(), _ident(), _ident(), _ident()
    text = _insert_before(
        text,
        "/* End PBXBuildFile section */",
        f"\t\t{build_file} /* BowlStore.m in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref} /* BowlStore.m */; settings = {{COMPILER_FLAGS = \"-fobjc-arc\"; }}; }};\n"
        f"\t\t{kit_build} /* StoreKit.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {kit_ref} /* StoreKit.framework */; }};\n",
    )
    text = _insert_before(
        text,
        "/* End PBXFileReference section */",
        f"\t\t{file_ref} /* BowlStore.m */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.c.objc; path = BowlStore.m; sourceTree = \"<group>\"; }};\n"
        f"\t\t{kit_ref} /* StoreKit.framework */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = StoreKit.framework; path = System/Library/Frameworks/StoreKit.framework; sourceTree = SDKROOT; }};\n",
    )
    text = _insert_in_phase(text, "PBXSourcesBuildPhase", f"{build_file} /* BowlStore.m in Sources */,")
    text = _insert_in_phase(text, "PBXFrameworksBuildPhase", f"{kit_build} /* StoreKit.framework in Frameworks */,")
    text = _insert_in_group(text, f"{file_ref} /* BowlStore.m */,")
    text = _insert_in_group(text, f"{kit_ref} /* StoreKit.framework */,")
    pbx_path.write_text(text, encoding="utf-8")


def patch_project(export_dir: Path, source_m: Path, google_plist: Path | None = None) -> None:
    projects = sorted(export_dir.rglob("*.xcodeproj"))
    if not projects:
        raise SystemExit(f"No Xcode project under {export_dir}")
    project = projects[0]
    pbx_path = project / "project.pbxproj"
    text = pbx_path.read_text(encoding="utf-8")
    destination = project.parent / "BowlPush.m"
    shutil.copyfile(source_m, destination)

    if "BowlPush.m" not in text:
        file_ref = _ident()
        build_file = _ident()
        framework_ref = _ident()
        framework_build = _ident()
        text = _insert_before(
            text,
            "/* End PBXBuildFile section */",
            (
                f"\t\t{build_file} /* BowlPush.m in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref} /* BowlPush.m */; }};\n"
                f"\t\t{framework_build} /* UserNotifications.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {framework_ref} /* UserNotifications.framework */; }};\n"
            ),
        )
        text = _insert_before(
            text,
            "/* End PBXFileReference section */",
            (
                f"\t\t{file_ref} /* BowlPush.m */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.c.objc; path = BowlPush.m; sourceTree = \"<group>\"; }};\n"
                f"\t\t{framework_ref} /* UserNotifications.framework */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = UserNotifications.framework; path = System/Library/Frameworks/UserNotifications.framework; sourceTree = SDKROOT; }};\n"
            ),
        )
        text = _insert_in_phase(text, "PBXSourcesBuildPhase", f"{build_file} /* BowlPush.m in Sources */,")
        text = _insert_in_phase(
            text,
            "PBXFrameworksBuildPhase",
            f"{framework_build} /* UserNotifications.framework in Frameworks */,",
        )
        text = _insert_in_group(text, f"{file_ref} /* BowlPush.m */,")
        text = _insert_in_group(text, f"{framework_ref} /* UserNotifications.framework */,")
        pbx_path.write_text(text, encoding="utf-8")

    add_store(project, pbx_path)

    plists = [path for path in export_dir.rglob("Info.plist") if "BowlPush" not in path.name and path.is_file()]
    if not plists:
        raise SystemExit(f"No Info.plist under {export_dir}")
    ensure_url_scheme(plists[0])

    entitlements = list(export_dir.rglob("*.entitlements"))
    if not entitlements:
        raise SystemExit(f"No entitlements file under {export_dir}. The iOS preset must set push notifications to Production.")
    ensure_push_entitlement(entitlements[0])

    if google_plist is not None and google_plist.is_file():
        check_google_plist(google_plist)
        destination_plist = project.parent / "GoogleService-Info.plist"
        if google_plist.resolve() != destination_plist.resolve():
            shutil.copyfile(google_plist, destination_plist)


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print("usage: ios_push_xcode.py EXPORT_DIR", file=sys.stderr)
        return 2
    root = Path(__file__).resolve().parent.parent
    export_dir = Path(argv[1])
    google = root / "native" / "firebase" / "GoogleService-Info.plist"
    patch_project(export_dir, root / "native" / "ios" / "BowlPush.m", google if google.is_file() else None)
    print(f"push sources added in {export_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
