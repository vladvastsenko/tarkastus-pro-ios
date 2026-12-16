#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
base='https://raw.githubusercontent.com/vladvastsenko/tarkastuspro/6ec29151cf7a13768b7606aca5a1baafa9762a77/app/src/main/res'
curl -fsSL "$base/mipmap-xxxhdpi/ic_launcher.png" -o "$tmp/icon.png"
curl -fsSL "$base/drawable-nodpi/pro_welcome_artwork.webp" -o "$tmp/welcome.webp"
test "$(git hash-object "$tmp/icon.png")" = '5aca6c5e3a031465d55ae6495dd4d6a362bd226b'
test "$(git hash-object "$tmp/welcome.webp")" = 'ac0ffd4436fe90fae033c5e8d04440128014f4f3'
curl -fsSL 'https://raw.githubusercontent.com/vladvastsenko/tarkastuspro/6ec29151cf7a13768b7606aca5a1baafa9762a77/tarkastus/src/main/res/drawable-nodpi/suite_pro_header_icon.png' -o "$tmp/header.png"
test "$(git hash-object "$tmp/header.png")" = '67a3263adea1e6a04543c6211feb299e9805c581'
assets="$root/TarkastusPro/Assets.xcassets"
mkdir -p "$assets/AppIcon.appiconset" "$assets/ProHeaderIcon.imageset" "$assets/ProWelcome.imageset"
swift "$root/scripts/opaque_icon.swift" "$tmp/icon.png" "$assets/AppIcon.appiconset/AppIcon.png"
cp "$tmp/header.png" "$assets/ProHeaderIcon.imageset/icon.png"
sips -s format png "$tmp/welcome.webp" --out "$assets/ProWelcome.imageset/welcome.png" >/dev/null
printf '%s\n' '{"images":[{"filename":"AppIcon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}' > "$assets/AppIcon.appiconset/Contents.json"
printf '%s\n' '{"images":[{"filename":"icon.png","idiom":"universal"}],"info":{"author":"xcode","version":1}}' > "$assets/ProHeaderIcon.imageset/Contents.json"
printf '%s\n' '{"images":[{"filename":"welcome.png","idiom":"universal"}],"info":{"author":"xcode","version":1}}' > "$assets/ProWelcome.imageset/Contents.json"
printf '%s\n' '{"info":{"author":"xcode","version":1}}' > "$assets/Contents.json"
