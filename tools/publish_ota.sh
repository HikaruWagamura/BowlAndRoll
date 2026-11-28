#!/usr/bin/env bash
# Export a Godot resource pack and write the club / GitHub Pages manifest.
# Usage: tools/publish_ota.sh 1.5.53 62 "Lobby spacing"
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:?version name, e.g. 1.5.53}"
CODE="${2:?version code, e.g. 62}"
NOTES="${3:-Game update}"
MIN_APK="${4:-61}"
GODOT="${GODOT:-/tmp/godot/Godot_v4.5.1-stable_linux.x86_64}"
OUT="$ROOT/dist/FlickDisc-${VERSION}.pck"
mkdir -p "$ROOT/dist" "$ROOT/ota"
cd "$ROOT"
"$GODOT" --headless --export-pack "Android APK" "$OUT"
SHA="$(sha256sum "$OUT" | awk '{print $1}')"
URL="https://hikaruwagamura.github.io/BowlAndRoll/ota/FlickDisc-${VERSION}.pck"
python3 - <<PY
import json
from pathlib import Path
root = Path("$ROOT")
payload = {
    "version": "$VERSION",
    "version_code": int("$CODE"),
    "min_apk": int("$MIN_APK"),
    "pck_url": "$URL",
    "pck_sha256": "$SHA",
    "notes": "$NOTES",
}
text = json.dumps(payload, indent=2) + "\n"
(root / "club" / "ota.json").write_text(text)
(root / "ota" / "latest.json").write_text(text)
print(text)
print("pack", "$OUT")
PY
