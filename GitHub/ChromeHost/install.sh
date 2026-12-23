#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
support="$HOME/Library/Application Support"
host="$support/Glide Tabs"
manifest="$support/Google/Chrome/NativeMessagingHosts/local.glide.tabs.json"
if [[ -e "$host/glide-tabs" || -e "$manifest" ]]; then echo "Ya hay un lector. Comprueba su versión."; exit 1; fi
codesign --verify --strict build/glide-tabs
mkdir -p "$host" "$(dirname "$manifest")"
install -m 755 build/glide-tabs "$host/glide-tabs"
install -m 644 build/local.glide.tabs.json "$manifest"
python3 ChromeHost/probe.py "$manifest"
