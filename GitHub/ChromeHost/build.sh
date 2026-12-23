#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
python3 - <<'PY'
from pathlib import Path
import base64,hashlib,json
key=json.loads(Path("Glide Tabs/manifest.json").read_text())["key"]
digest=hashlib.sha256(base64.b64decode(key)).hexdigest()[:32]
ext="".join(chr(97+int(c,16)) for c in digest)
print("Glide Tabs",ext)
origin="chrome-extension://"+ext+"/"
Path("build/Origin.h").write_text('#define ORIGIN "'+origin+'"\n')
host={"name":"local.glide.tabs","description":"Glide Tabs para Chrome","path":str(Path.home()/"Library/Application Support/Glide Tabs/glide-tabs"),"type":"stdio","allowed_origins":[origin]}
Path("build/local.glide.tabs.json").write_text(json.dumps(host,indent=2))
PY
clang -Wall -O2 -fobjc-arc -DGLIDE_PAD_ONLY -ISources -Ibuild -framework Cocoa Sources/Hardware.m ChromeHost/main.m -o build/glide-tabs
codesign --force --sign - --identifier local.glide.tabs build/glide-tabs
codesign --verify --strict build/glide-tabs
clang ChromeHost/test.c -o build/swipe-tests && build/swipe-tests
