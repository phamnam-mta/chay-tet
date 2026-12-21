#!/bin/sh
# Xuất bản web vào build/web, chép kèm thẻ nhân vật và bộ dựng lời nhắc (không có khóa API nào).
set -e
cd "$(dirname "$0")/.."
mkdir -p build/web
godot --headless --export-release "Web" build/web/index.html
cp web/prompt.js build/web/prompt.js
cp data/cards.json build/web/cards.json
ls -la build/web
# Gói dữ liệu .pck đổi sang base64 (.txt) để mọi máy chủ tĩnh đều phục vụ được
base64 -w0 build/web/index.pck > build/web/index.pck.txt
rm -f build/web/*.import
touch build/.gdignore
