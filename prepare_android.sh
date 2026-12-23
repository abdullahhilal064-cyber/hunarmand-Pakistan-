#!/usr/bin/env bash
# Generate Android platform files using the SAME Flutter SDK that builds the app.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [[ ! -f android/app/src/main/AndroidManifest.xml ]]; then
  template="$(mktemp -d)"
  trap 'rm -rf "$template"' EXIT
  flutter create --platforms=android --org pk.hunarmand --project-name hunar_mand_pakistan --no-pub "$template/hunar_mand_pakistan"
  cp -R "$template/hunar_mand_pakistan/android" ./android
  if [[ ! -f .metadata ]]; then
    cp "$template/hunar_mand_pakistan/.metadata" ./.metadata
  fi
fi

# Apply the application name and launcher art without changing Flutter's Gradle
# configuration, which varies with the SDK version.
python3 - <<'PY'
from pathlib import Path
import re
manifest = Path("android/app/src/main/AndroidManifest.xml")
text = manifest.read_text(encoding="utf-8")
text = re.sub(r'android:label="[^"]*"', 'android:label="ہنر مند پاکستان"', text, count=1)
text = re.sub(r'android:icon="[^"]*"', 'android:icon="@drawable/hunar_launcher"', text, count=1)
manifest.write_text(text, encoding="utf-8")
icon = manifest.parent / "res/drawable/hunar_launcher.xml"
icon.parent.mkdir(parents=True, exist_ok=True)
icon.write_text('''<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#0A5C36" android:pathData="M0,0H108V108H0Z"/>
    <path android:fillColor="#F59E0B" android:pathData="M35,79L29,73L57,45L53,36L60,29L79,48L72,55L63,51Z"/>
    <path android:fillColor="#FFFFFF" android:pathData="M28,31H42V39H28Z M31,42H39V53H31Z M72,68H80V79H72Z"/>
</vector>
''', encoding="utf-8")
PY
