#!/usr/bin/env bash
# Run from project root, after installing the official Godot 4.5.1 Android templates.
set -euo pipefail
templates="${1:-$HOME/.local/share/godot/export_templates/4.5.1.stable}"
mkdir -p android/build
unzip -qo "$templates/android_source.zip" -d android/build
touch android/build/.gdignore
printf '4.5.1.stable\n' >android/.build_version
chmod +x android/build/gradlew
install -Dm644 android/native/YardFiles.java android/build/src/com/enoootina/floweryard3d/YardFiles.java
python3 - <<'PY'
from pathlib import Path
p=Path("android/build/AndroidManifest.xml")
s=p.read_text()
assert '<application' in s
s=s.replace('</application>', '<meta-data android:name="org.godotengine.plugin.v2.YardFiles" android:value="com.enoootina.floweryard3d.YardFiles" />\n    </application>')
assert 'org.godotengine.plugin.v2.YardFiles' in s
p.write_text(s)
PY
