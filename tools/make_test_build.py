#!/usr/bin/env python3
"""Turn a throwaway checkout into the private test app. Never commit the result.

The test app has its own package and name, so it sits beside the real one. It
cannot download a live pack and cannot reach the live club, so nothing done in
it touches real players. The league shows sample bowlers.
"""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def swap(path, old, new):
    file = ROOT / path
    text = file.read_text()
    if text.count(old) != 1:
        raise SystemExit(f"{path}: expected one of {old!r}, found {text.count(old)}")
    file.write_text(text.replace(old, new))


swap("scripts/ota.gd", "func _skip_network() -> bool:\n", "func _skip_network() -> bool:\n\tif true:\n\t\treturn true\n")
swap("scripts/live_net.gd", "wss://bowl-roll-club.fly.dev/ws", "ws://127.0.0.1:8080/ws")
swap("scripts/flickdisc_menu.gd", "https://bowl-roll-club.fly.dev/health", "http://127.0.0.1:9/health")
swap("scripts/premium/ranked_data.gd", "var league := {}", "var league := sample()")

presets = ROOT / "export_presets.cfg"
text = presets.read_text()
start = text.index("[preset.0.options]")
end = text.index("[preset.1]")
part = text[start:end]
for key, value in {
    "gradle_build/use_gradle_build": "false",
    "gradle_build/min_sdk": '""',
    "gradle_build/target_sdk": '""',
    "gradle_build/compress_native_libraries": "false",
    "package/unique_name": '"com.hikarutech.bowlandroll.test"',
    "package/name": '"Bowl & Roll Test"',
    "plugins/BowlPush": "false",
}.items():
    part, count = re.subn(rf"(?m)^{re.escape(key)}=.*$", f"{key}={value}", part)
    if count != 1:
        raise SystemExit(f"export_presets.cfg: {key} found {count} times")
presets.write_text(text[:start] + part + text[end:])
print("Test app settings applied")
