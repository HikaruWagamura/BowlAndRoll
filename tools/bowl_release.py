#!/usr/bin/env python3
"""Release checks for Bowl & Roll.

The phone app decides whether to apply an over-the-air pack by reading
min_apk in ota.json and comparing it with VERSION_CODE in scripts/ota.gd.
This tool is the publisher side of that same rule. It refuses to describe
a pack as compatible when the binary surface (loader, permissions, engine,
native plugins) no longer matches the build players already have.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
from pathlib import Path

SIDELOAD_PACKAGE = "com.hikarutech.flickdisc"
STORE_PACKAGE = "com.hikarutech.bowlandroll"
IOS_BUNDLE = "com.hikarutech.bowlandroll"
PUBLIC_BASE = "https://bowl-roll-club.fly.dev"
COMPAT_PATH = Path("ota/binary_compat.json")

ANDROID_SURFACE_KEYS = (
    "gradle_build/use_gradle_build",
    "gradle_build/min_sdk",
    "gradle_build/target_sdk",
    "architectures/armeabi-v7a",
    "architectures/arm64-v8a",
    "architectures/x86",
    "architectures/x86_64",
    "permissions/custom_permissions",
    "permissions/internet",
)

NATIVE_SUFFIXES = (".gdap", ".gdextension", ".gdip", ".so", ".aar")
SOURCE_SUFFIXES = {".java", ".m", ".gdap", ".aar"}
SKIP_DIRS = {".git", ".godot", "dist", "build", "android", "node_modules"}


def repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def _read(path: Path) -> str:
    return path.read_text(encoding="utf-8").replace("\r\n", "\n")


def parse_cfg(text: str) -> dict[str, list[str]]:
    sections: dict[str, list[str]] = {}
    current: str | None = None
    for line in text.splitlines():
        stripped = line.strip()
        match = re.fullmatch(r"\[(.+)]", stripped)
        if match:
            current = match.group(1)
            sections[current] = []
            continue
        if current is not None:
            sections[current].append(line)
    return sections


def _section_value(lines: list[str], key: str) -> str | None:
    prefix = key + "="
    for line in lines:
        if line.startswith(prefix):
            return line[len(prefix):]
    return None


def _unquote(value: str | None) -> str:
    if value is None:
        return ""
    value = value.strip()
    if len(value) >= 2 and value[0] == '"' and value[-1] == '"':
        return value[1:-1].replace('\\"', '"').replace("\\\\", "\\")
    return value


def load_presets(root: Path) -> list[dict]:
    sections = parse_cfg(_read(root / "export_presets.cfg"))
    presets = []
    index = 0
    while f"preset.{index}" in sections:
        header = sections[f"preset.{index}"]
        options = sections.get(f"preset.{index}.options", [])
        name = _unquote(_section_value(header, "name"))
        presets.append(
            {
                "index": index,
                "name": name,
                "platform": _unquote(_section_value(header, "platform")),
                "header": header,
                "options": options,
                "script_export_mode": _section_value(header, "script_export_mode"),
                "encrypt_pck": _section_value(header, "encrypt_pck"),
                "exclude_filter": _unquote(_section_value(header, "exclude_filter")),
            }
        )
        index += 1
    return presets


def preset_named(presets: list[dict], name: str) -> dict:
    found = [item for item in presets if item["name"] == name]
    if len(found) != 1:
        raise ReleaseError(f"Expected one export preset named {name!r}, found {len(found)}.")
    return found[0]


def option(preset: dict, key: str) -> str:
    return _section_value(preset["options"], key) or ""


def read_binary_version(root: Path) -> tuple[str, int]:
    text = _read(root / "scripts" / "ota.gd")
    name_match = re.search(r'const VERSION_NAME := "([^"]+)"', text)
    code_match = re.search(r"const VERSION_CODE := (\d+)", text)
    if not name_match or not code_match:
        raise ReleaseError("scripts/ota.gd is missing VERSION_NAME or VERSION_CODE.")
    return name_match.group(1), int(code_match.group(1))


def read_project_version(root: Path) -> str:
    match = re.search(r'config/version="([^"]+)"', _read(root / "project.godot"))
    if not match:
        raise ReleaseError("project.godot is missing config/version.")
    return match.group(1)


def _project_surface(text: str) -> str:
    features = re.search(r"^config/features=.*$", text, re.M)
    autoload = re.search(r"^\[autoload\]\n(.*?)(?=^\[|\Z)", text, re.M | re.S)
    renderer = re.findall(r"^renderer/rendering_method(?:\.mobile)?=.*$", text, re.M)
    parts = [
        features.group(0) if features else "",
        autoload.group(1).strip() if autoload else "",
        "\n".join(renderer),
    ]
    return "\n".join(parts).strip() + "\n"


def _native_files(root: Path) -> list[str]:
    found: list[str] = []

    def take(full: Path) -> None:
        relative = full.relative_to(root).as_posix()
        if "club/node_modules" in relative or relative.startswith("native/android-push/stubs/"):
            return
        if relative not in found:
            found.append(relative)

    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [name for name in dirnames if name not in SKIP_DIRS]
        for filename in filenames:
            if filename.endswith(NATIVE_SUFFIXES) or filename == "AndroidManifest.xml":
                take(Path(dirpath) / filename)
    plugins = root / "android" / "plugins"
    if plugins.is_dir():
        for dirpath, dirnames, filenames in os.walk(plugins):
            for filename in filenames:
                full = Path(dirpath) / filename
                if filename.endswith(NATIVE_SUFFIXES) or filename == "AndroidManifest.xml":
                    take(full)
    native = root / "native"
    if native.is_dir():
        for dirpath, dirnames, filenames in os.walk(native):
            dirnames[:] = [name for name in dirnames if name not in SKIP_DIRS and name != "stubs"]
            for filename in filenames:
                if Path(filename).suffix in SOURCE_SUFFIXES or filename == "AndroidManifest.xml":
                    take(Path(dirpath) / filename)
    return sorted(found)


def surface_bytes(root: Path) -> bytes:
    presets = load_presets(root)
    chunks: list[str] = []
    chunks.append("boot.gd\n" + _read(root / "scripts" / "boot.gd"))
    chunks.append("ota.gd\n" + _read(root / "scripts" / "ota.gd"))
    chunks.append("project\n" + _project_surface(_read(root / "project.godot")))
    for name in ("Android APK", "Android AAB"):
        item = preset_named(presets, name)
        lines = [
            f"preset {name}",
            f"script_export_mode={item['script_export_mode']}",
            f"encrypt_pck={item['encrypt_pck']}",
        ]
        for key in ANDROID_SURFACE_KEYS:
            lines.append(f"{key}={option(item, key)}")
        chunks.append("\n".join(lines))
    ios = preset_named(presets, "iOS")
    chunks.append(
        "ios push\n"
        + f"entitlements/push_notifications={option(ios, 'entitlements/push_notifications')}\n"
        + f"bundle={option(ios, 'application/bundle_identifier')}"
    )
    native = _native_files(root)
    chunks.append("native\n" + "\n".join(native))
    return ("\n---\n".join(chunks) + "\n").encode("utf-8")


def fingerprint(root: Path) -> str:
    return hashlib.sha256(surface_bytes(root)).hexdigest()


def load_compat(root: Path) -> dict:
    path = root / COMPAT_PATH
    if not path.is_file():
        raise ReleaseError(
            "ota/binary_compat.json is missing. From the project root run: python3 tools/bowl_release.py stamp"
        )
    data = json.loads(_read(path))
    if not isinstance(data, dict):
        raise ReleaseError("ota/binary_compat.json must be a JSON object.")
    return data


def _version_problems(root: Path, presets: list[dict], name: str, code: int) -> list[str]:
    problems: list[str] = []
    project_version = read_project_version(root)
    if project_version != name:
        problems.append(
            f"project.godot config/version is {project_version}, scripts/ota.gd says {name}."
        )
    for preset_name in ("Android APK", "Android AAB", "OTA Pack"):
        item = preset_named(presets, preset_name)
        preset_name_value = _unquote(option(item, "version/name"))
        preset_code = _unquote(option(item, "version/code"))
        if preset_name_value != name or preset_code != str(code):
            problems.append(
                f"{preset_name} version is {preset_name_value} ({preset_code}), expected {name} ({code})."
            )
    ios = preset_named(presets, "iOS")
    short_version = _unquote(option(ios, "application/short_version"))
    ios_version = _unquote(option(ios, "application/version"))
    if short_version != name or ios_version != name:
        problems.append(f"iOS preset version is {short_version} / {ios_version}, expected {name}.")
    return problems


def check_repo(root: Path) -> dict:
    """Return the compat record when this tree matches a binary players can run."""
    presets = load_presets(root)
    name, code = read_binary_version(root)
    problems = _version_problems(root, presets, name, code)

    apk = preset_named(presets, "Android APK")
    aab = preset_named(presets, "Android AAB")
    ota = preset_named(presets, "OTA Pack")
    ios = preset_named(presets, "iOS")

    if _unquote(option(apk, "package/unique_name")) != SIDELOAD_PACKAGE:
        problems.append(f"Android APK package must stay {SIDELOAD_PACKAGE} for existing sideload installs.")
    if _unquote(option(aab, "package/unique_name")) != STORE_PACKAGE:
        problems.append(f"Android AAB package must be {STORE_PACKAGE}.")
    if _unquote(option(ios, "application/bundle_identifier")) != IOS_BUNDLE:
        problems.append(f"iOS bundle identifier must be {IOS_BUNDLE}.")
    if option(ios, "application/export_method_release") not in {"0", None}:
        if option(ios, "application/export_method_release") != "0":
            problems.append("iOS release export method must be 0 (App Store), which is what TestFlight uses.")
    if ota["script_export_mode"] != apk["script_export_mode"]:
        problems.append("OTA Pack script_export_mode must match the Android APK preset.")
    if ota["encrypt_pck"] != "false" or apk["encrypt_pck"] != "false":
        problems.append("Pack encryption is off in the installed game. Leave encrypt_pck=false.")
    exclude = ota["exclude_filter"]
    for required in ("scripts/boot.gd", "scripts/ota.gd"):
        if required not in exclude.split(","):
            problems.append(f"OTA Pack exclude_filter must contain {required} so a pack cannot replace the loader.")
    if ota["platform"] != "Android":
        problems.append("OTA Pack must use the Android exporter so phone textures match the installed game.")

    cfg_text = _read(root / "export_presets.cfg")
    if "flickdisc-test" in cfg_text or "flickdisc-release.keystore" in cfg_text:
        problems.append("Remove the old keystore path and password from export_presets.cfg.")
    for item in (apk, aab):
        if _unquote(option(item, "keystore/release")) or _unquote(option(item, "keystore/release_password")):
            problems.append(f"{item['name']} still has a release keystore in the project file. Store builds read the secrets at build time.")

    keystore = root / "keystore" / "flickdisc-release.keystore"
    if keystore.exists():
        problems.append("Delete keystore/flickdisc-release.keystore. It was public and must not ship in the tree.")

    current = fingerprint(root)
    compat = {}
    compat_path = root / COMPAT_PATH
    if compat_path.is_file():
        compat = load_compat(root)
        recorded = str(compat.get("fingerprint", ""))
        if recorded != current:
            problems.append(
                "The binary surface changed (loader, permissions, engine, or native plugins) "
                "but ota/binary_compat.json still describes the previous game. "
                "Bump VERSION_CODE in scripts/ota.gd and the store presets, then run: "
                "python3 tools/bowl_release.py stamp"
            )
        if int(compat.get("version_code", -1)) != code or compat.get("version") != name:
            problems.append(
                f"ota/binary_compat.json says {compat.get('version')} ({compat.get('version_code')}), "
                f"scripts/ota.gd says {name} ({code}). Run stamp after the versions match."
            )
    else:
        problems.append("ota/binary_compat.json is missing. Run: python3 tools/bowl_release.py stamp")

    if problems:
        raise ReleaseError("\n".join(problems))
    return {
        "version": name,
        "version_code": code,
        "fingerprint": current,
        "sideload_package": SIDELOAD_PACKAGE,
        "store_package": STORE_PACKAGE,
        "ios_bundle": IOS_BUNDLE,
    }


def stamp(root: Path) -> dict:
    presets = load_presets(root)
    name, code = read_binary_version(root)
    problems = _version_problems(root, presets, name, code)
    if problems:
        raise ReleaseError("\n".join(problems))
    current = fingerprint(root)
    path = root / COMPAT_PATH
    if path.is_file():
        previous = json.loads(_read(path))
        previous_code = int(previous.get("version_code", 0))
        previous_fingerprint = str(previous.get("fingerprint", ""))
        if previous_fingerprint != current and code <= previous_code:
            raise ReleaseError(
                "This commit changes something that cannot ride inside an over-the-air pack "
                f"(fingerprint no longer matches version {previous_code}). "
                "Raise VERSION_CODE in scripts/ota.gd, project.godot, and every export preset, "
                "ship that binary from the store workflows, then run stamp again. "
                "Installed copies will ignore packs whose min_apk is higher than their own version."
            )
    record = {
        "version": name,
        "version_code": code,
        "fingerprint": current,
        "sideload_package": SIDELOAD_PACKAGE,
        "store_package": STORE_PACKAGE,
        "ios_bundle": IOS_BUNDLE,
    }
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
    return record


def client_decision(
    binary_code: int,
    manifest: dict,
    applied_code: int = 0,
) -> str:
    """Mirror scripts/ota.gd _apply_manifest. Do not loosen this.

    Returns one of: bad_list, need_binary, up_to_date, download.
    """
    remote_code = int(manifest.get("version_code", 0) or 0)
    if "min_apk" in manifest and manifest.get("min_apk") is not None:
        min_apk = int(manifest.get("min_apk"))
    else:
        min_apk = binary_code
    current = max(binary_code, int(applied_code))
    if remote_code <= 0:
        return "bad_list"
    if min_apk > binary_code:
        return "need_binary"
    if remote_code <= current:
        return "up_to_date"
    url = str(manifest.get("pck_url", "")).strip()
    if url == "":
        return "up_to_date"
    return "download"


def validate_pack_version(
    version: str,
    version_code: int,
    binary_code: int,
    sha256: str,
    notes: str,
    live_code: int | None = None,
) -> str:
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise ReleaseError("Version must look like 1.5.53.")
    if version_code <= binary_code:
        raise ReleaseError(
            f"Pack version code {version_code} must be higher than the installed binary ({binary_code}). "
        )
    if live_code is not None and version_code <= live_code:
        raise ReleaseError(
            f"The live club is already on version code {live_code}. Publish {live_code + 1} or higher."
        )
    if not re.fullmatch(r"[0-9a-f]{64}", sha256):
        raise ReleaseError("Pack sha256 must be 64 hex characters. Refusing a manifest the game cannot check.")
    cleaned = " ".join(notes.replace("\n", " ").split())
    if not cleaned:
        cleaned = "Game update"
    if len(cleaned) > 240:
        raise ReleaseError("Notes must be 240 characters or fewer.")
    return cleaned


def build_manifest(
    root: Path,
    version: str,
    version_code: int,
    sha256: str,
    notes: str,
    live_code: int | None = None,
) -> dict:
    compat = check_repo(root)
    cleaned = validate_pack_version(
        version, version_code, int(compat["version_code"]), sha256, notes, live_code
    )
    filename = f"BowlAndRoll-{version}.pck"
    return {
        "version": version,
        "version_code": version_code,
        "min_apk": int(compat["version_code"]),
        "pck_url": f"{PUBLIC_BASE}/packs/{filename}",
        "pck_sha256": sha256,
        "notes": cleaned,
        "binary_fingerprint": compat["fingerprint"],
        "binary_version": compat["version"],
        "binary_version_code": int(compat["version_code"]),
    }


def write_manifest(path: Path, manifest: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


def list_pck(path: Path) -> list[str]:
    data = path.read_bytes()
    if data[:4] != b"GDPC":
        raise ReleaseError(f"{path} is not a Godot pack.")
    version = struct.unpack_from("<I", data, 4)[0]
    if version == 3:
        _flags, _file_base, dir_offset = struct.unpack_from("<IQQ", data, 20)
        offset = dir_offset
    elif version == 2:
        offset = 20 + 4 + 8 + 64
    else:
        raise ReleaseError(f"Unsupported Godot pack version {version}.")
    count = struct.unpack_from("<I", data, offset)[0]
    offset += 4
    names: list[str] = []
    for _ in range(count):
        length = struct.unpack_from("<I", data, offset)[0]
        offset += 4
        raw = data[offset:offset + length]
        offset += length
        offset += 8 + 8 + 16 + 4
        names.append(raw.split(b"\x00", 1)[0].decode("utf-8", "replace"))
    return names


def assert_pack(path: Path) -> None:
    names = list_pck(path)
    blocked = [
        name
        for name in names
        if "boot.gd" in name or "ota.gd" in name or "keystore" in name or name.endswith(".md")
    ]
    if blocked:
        raise ReleaseError(
            "This pack contains files that must stay in the installed app:\n" + "\n".join(blocked)
        )
    if not any(name.endswith("main.gdc") or name.endswith("main.gd.remap") or name.endswith("main.gd") for name in names):
        raise ReleaseError("This pack does not contain the game script scripts/main.gd. The export did not include the project.")
    ogg_stems = {
        Path(name).name.split(".ogg")[0]
        for name in names
        if ".ogg" in Path(name).name.replace("\\", "/")
    }
    if len(ogg_stems) < 300:
        raise ReleaseError(
            f"This pack has {len(ogg_stems)} announcer ogg files, need 300. "
            "The phone would stay silent."
        )
    if not any("announcer_bank.gdc" in name or "announcer_bank.gd" in name for name in names):
        raise ReleaseError("This pack is missing scripts/announcer_bank.gd, so the 300-clip list cannot load.")
    scott = [
        name
        for name in names
        if "showtime.wav" in name or "you_win.wav" in name or name.endswith("/great.wav.import")
    ]
    if scott:
        raise ReleaseError("This pack still contains Scott commentary files:\n" + "\n".join(scott))


def export_pack(root: Path, godot: str, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists():
        dest.unlink()
    subprocess.run([godot, "--headless", "--path", str(root), "--import", "--quit"], check=True)
    subprocess.run(
        [godot, "--headless", "--path", str(root), "--export-pack", "OTA Pack", str(dest)],
        check=True,
    )
    if not dest.is_file() or dest.stat().st_size < 1000:
        raise ReleaseError(f"Godot did not write a pack at {dest}.")
    assert_pack(dest)


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def check_firebase_config(path: Path, expected_project: str = "", package: str = STORE_PACKAGE) -> list[str]:
    """Problems in a google-services.json. An empty list and a missing file means the secret is not set yet."""
    if not path.is_file():
        return []
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        return [f"{path} is not JSON ({exc})."]
    if not isinstance(data, dict):
        return [f"{path} must be a JSON object."]
    info = data.get("project_info") if isinstance(data.get("project_info"), dict) else {}
    project_id = str(info.get("project_id") or data.get("project_id") or "")
    problems: list[str] = []
    if expected_project and project_id and project_id != expected_project:
        problems.append(
            f"FIREBASE_PROJECT_ID is {expected_project}, but {path.name} says {project_id}."
        )
    clients = data.get("client")
    packages: list[str] = []
    if isinstance(clients, list):
        for client in clients:
            if not isinstance(client, dict):
                continue
            client_info = client.get("client_info") if isinstance(client.get("client_info"), dict) else {}
            android = client_info.get("android_client_info") if isinstance(client_info.get("android_client_info"), dict) else {}
            name = str(android.get("package_name") or "")
            if name:
                packages.append(name)
    if packages and package not in packages:
        problems.append(
            f"{path.name} has no Android client for {package}. It has: {', '.join(packages)}."
        )
    if not project_id:
        problems.append(f"{path.name} is missing project_id.")
    return problems


def patch_ios(root: Path, team_id: str, profile_name: str, profile_uuid: str) -> None:
    path = root / "export_presets.cfg"
    text = _read(path)
    replacements = {
        "application/app_store_team_id": team_id,
        "application/provisioning_profile_specifier_release": profile_name,
        "application/provisioning_profile_uuid_release": profile_uuid,
    }
    for key, value in replacements.items():
        pattern = re.compile(rf'^{re.escape(key)}="[^"]*"$', re.M)
        if not pattern.search(text):
            raise ReleaseError(f"iOS preset is missing {key}.")
        text = pattern.sub(f'{key}="{value}"', text, count=1)
    path.write_text(text, encoding="utf-8")


def prepare_upload_keystore() -> Path:
    """Rewrite the upload key so the store password and key password match.

    Godot's Android Gradle build uses one password for both. The two GitHub
    secrets are allowed to differ; this writes a temporary keystore Godot can sign.
    """
    encoded = os.environ.get("ANDROID_KEYSTORE_BASE64", "")
    store_password = os.environ.get("ANDROID_KEYSTORE_PASSWORD", "")
    alias = os.environ.get("ANDROID_KEY_ALIAS", "")
    key_password = os.environ.get("ANDROID_KEY_PASSWORD", "")
    missing = [
        name
        for name, value in (
            ("ANDROID_KEYSTORE_BASE64", encoded),
            ("ANDROID_KEYSTORE_PASSWORD", store_password),
            ("ANDROID_KEY_ALIAS", alias),
            ("ANDROID_KEY_PASSWORD", key_password),
        )
        if not value
    ]
    if missing:
        raise ReleaseError(
            "Store signing needs these GitHub secrets: " + ", ".join(missing) + "."
        )
    import base64

    source = Path("/tmp/bowl-upload-source.keystore")
    dest = Path("/tmp/bowl-upload.keystore")
    source.write_bytes(base64.b64decode(encoded))
    if dest.exists():
        dest.unlink()
    keytool = shutil.which("keytool")
    if not keytool:
        raise ReleaseError("keytool is not on PATH. The Android export image needs a JDK.")
    result = subprocess.run(
        [
            keytool,
            "-importkeystore",
            "-srckeystore",
            str(source),
            "-srcstorepass",
            store_password,
            "-srcalias",
            alias,
            "-srckeypass",
            key_password,
            "-destkeystore",
            str(dest),
            "-deststorepass",
            store_password,
            "-destalias",
            alias,
            "-destkeypass",
            store_password,
            "-noprompt",
        ],
        capture_output=True,
        text=True,
    )
    source.unlink(missing_ok=True)
    if result.returncode != 0 or not dest.is_file():
        raise ReleaseError(
            "Could not read the upload keystore. Check ANDROID_KEYSTORE_BASE64, "
            "ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, and ANDROID_KEY_PASSWORD. "
            "Godot signs with one password, so this step copies the key into a temporary keystore."
        )
    print(dest)
    return dest


class ReleaseError(Exception):
    pass


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Bowl & Roll release and OTA checks")
    parser.add_argument("--root", type=Path, default=None)
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("fingerprint")
    sub.add_parser("check")
    sub.add_parser("stamp")

    manifest = sub.add_parser("manifest")
    manifest.add_argument("--version", required=True)
    manifest.add_argument("--code", required=True, type=int)
    manifest.add_argument("--sha", required=True)
    manifest.add_argument("--notes", default="Game update")
    manifest.add_argument("--live-code", type=int, default=None)
    manifest.add_argument("--out", type=Path, action="append", default=[])

    listed = sub.add_parser("list-pack")
    listed.add_argument("pack", type=Path)
    checked = sub.add_parser("assert-pack")
    checked.add_argument("pack", type=Path)

    exported = sub.add_parser("export-pack")
    exported.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    exported.add_argument("--dest", type=Path, required=True)

    firebase = sub.add_parser("check-firebase")
    firebase.add_argument("--file", type=Path, default=Path("native/firebase/google-services.json"))
    firebase.add_argument("--project", default="")
    sub.add_parser("prepare-keystore")
    ios_patch = sub.add_parser("patch-ios")
    ios_patch.add_argument("--team-id", required=True)
    ios_patch.add_argument("--profile-name", required=True)
    ios_patch.add_argument("--profile-uuid", required=True)

    decision = sub.add_parser("client-decision")
    decision.add_argument("--binary-code", required=True, type=int)
    decision.add_argument("--manifest", type=Path, required=True)
    decision.add_argument("--applied-code", type=int, default=0)

    args = parser.parse_args(argv)
    root = (args.root or repo_root()).resolve()
    try:
        if args.command == "fingerprint":
            print(fingerprint(root))
        elif args.command == "check":
            record = check_repo(root)
            print(json.dumps(record, indent=2))
        elif args.command == "stamp":
            record = stamp(root)
            print(json.dumps(record, indent=2))
        elif args.command == "manifest":
            payload = build_manifest(root, args.version, args.code, args.sha, args.notes, args.live_code)
            text = json.dumps(payload, indent=2)
            print(text)
            for dest in args.out:
                write_manifest(dest, payload)
        elif args.command == "list-pack":
            for name in list_pck(args.pack):
                print(name)
        elif args.command == "assert-pack":
            assert_pack(args.pack)
            print(f"ok {args.pack}")
        elif args.command == "export-pack":
            export_pack(root, args.godot, args.dest)
            print(args.dest)
        elif args.command == "check-firebase":
            target = args.file if args.file.is_absolute() else root / args.file
            problems = check_firebase_config(target, args.project)
            if problems:
                raise ReleaseError("\n".join(problems))
            if target.is_file():
                print(f"Firebase Android config ok ({target})")
            else:
                print(
                    "GOOGLE_SERVICES_JSON is not set. The store build still exports. "
                    "Phone notifications stay off until that secret exists."
                )
        elif args.command == "prepare-keystore":
            prepare_upload_keystore()
        elif args.command == "patch-ios":
            patch_ios(root, args.team_id, args.profile_name, args.profile_uuid)
            print("patched iOS signing")
        elif args.command == "client-decision":
            payload = json.loads(args.manifest.read_text(encoding="utf-8"))
            print(client_decision(args.binary_code, payload, args.applied_code))
    except ReleaseError as exc:
        print(str(exc), file=sys.stderr)
        return 1
    except subprocess.CalledProcessError as exc:
        print(f"Command failed: {exc.cmd}", file=sys.stderr)
        return exc.returncode or 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
