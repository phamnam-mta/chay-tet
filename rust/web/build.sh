#!/bin/sh
# Gói web: sh rust/web/build.sh <thư mục đích>
set -e
cd "$(dirname "$0")/.."
cargo build --release --target wasm32-unknown-unknown
W=target/wasm32-unknown-unknown/release/chay-tet.wasm
rm -rf "$1/kho"; mkdir -p "$1/kho"
cp web/chay.js web/tho.js web/gl.js web/ai.js ../web/prompt.js ../data/cards.json $W "$1/"
sed "s/CT_SIZE = 0/CT_SIZE = $(stat -c %s $W)/" web/index.html > "$1/index.html"
python3 ../tools/rust/giong.py --web "$1/kho"
du -sh "$1"
