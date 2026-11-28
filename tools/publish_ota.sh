#!/usr/bin/env bash
# Build the over-the-air pack and write ota.json.
# This does not upload anything. GitHub Actions workflow "Publish OTA update" does that.
# Usage: tools/publish_ota.sh 1.5.55 64 "Lobby spacing"
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:?version name, e.g. 1.5.55}"
CODE="${2:?version code, e.g. 64}"
NOTES="${3:-Game update}"
GODOT="${GODOT:-godot}"
if [[ ! -x "$GODOT" && "$GODOT" == "godot" && -x /tmp/godot/Godot_v4.5.1-stable_linux.x86_64 ]]; then
  GODOT="/tmp/godot/Godot_v4.5.1-stable_linux.x86_64"
fi
PACK="$ROOT/build/ota/BowlAndRoll-${VERSION}.pck"
python3 "$ROOT/tools/bowl_release.py" --root "$ROOT" check
python3 "$ROOT/tools/bowl_release.py" --root "$ROOT" export-pack --godot "$GODOT" --dest "$PACK"
SHA="$(python3 - "$PACK" <<'PY'
import hashlib, pathlib, sys
print(hashlib.sha256(pathlib.Path(sys.argv[1]).read_bytes()).hexdigest())
PY
)"
mkdir -p "$ROOT/club/packs" "$ROOT/club/ota" "$ROOT/build/ota"
cp "$PACK" "$ROOT/club/packs/BowlAndRoll-${VERSION}.pck"
cp "$PACK" "$ROOT/club/ota/FlickDisc-${VERSION}.pck"
python3 "$ROOT/tools/bowl_release.py" --root "$ROOT" manifest \
  --version "$VERSION" \
  --code "$CODE" \
  --sha "$SHA" \
  --notes "$NOTES" \
  --out "$ROOT/club/ota.json" \
  --out "$ROOT/ota/latest.json" \
  --out "$ROOT/build/ota/ota.json"
echo "Pack is ready at club/packs/BowlAndRoll-${VERSION}.pck"
echo "Players do not have it yet. Run the GitHub Action named Publish OTA update."
