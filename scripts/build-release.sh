#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source_dir="$root/src"
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT

version=$(python3 - "$source_dir" <<'PY'
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

source = Path(sys.argv[1])
metadata = json.loads((source / "metadata.json").read_text())
plugin = metadata["KPlugin"]
version = plugin["Version"]
if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version):
    sys.exit("Expected a numeric MAJOR.MINOR.PATCH package version")
if (metadata["KPackageStructure"], plugin["Id"], plugin["License"]) != (
    "Plasma/Applet", "com.ktapps.upsbuddies", "MIT"
):
    sys.exit("Unexpected applet structure, ID or license")
ET.parse(source / "contents/config/main.xml")
print(version)
PY
)

runtime_files=(
    metadata.json
    contents/config/{config.qml,main.xml}
    contents/ui/{main.qml,configGeneral.qml,configAppearance.qml,configHardware.qml}
    contents/ui/{usbPermissions.js,nut.js,NutSettings.qml}
    contents/scripts/{read-ups.py,setup-usb-permissions.sh}
    contents/icons/ups-buddies.png
)
for file in "${runtime_files[@]}"; do
    if [[ ! -s "$source_dir/$file" || -L "$source_dir/$file" ]]; then
        printf 'Missing, empty or symlinked package file: %s\n' "$file" >&2
        exit 1
    fi
    install -D -m 0644 "$source_dir/$file" "$stage/$file"
done
install -m 0644 "$root/LICENSE" "$stage/LICENSE"

(
    cd "$source_dir"
    PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
    bash -n contents/scripts/setup-usb-permissions.sh
)
qml_files=("$stage"/contents/{config,ui}/*.qml)
if command -v qmllint >/dev/null; then
    qmllint "${qml_files[@]}"
elif [[ -x /usr/lib/qt6/bin/qmllint ]]; then
    /usr/lib/qt6/bin/qmllint "${qml_files[@]}"
else
    printf '%s\n' 'qmllint unavailable. QML lint skipped.'
fi

artifact="ups-buddies-v$version.plasmoid"
(
    cd "$stage"
    zip -q "$artifact" "${runtime_files[@]}" LICENSE
    unzip -tq "$artifact"
    sha256sum "$artifact" > "$artifact.sha256"
)
mkdir -p "$root/dist"
install -m 0644 "$stage/$artifact" "$stage/$artifact.sha256" "$root/dist/"
printf 'Version %s: %s/dist/%s\n' "$version" "$root" "$artifact"
