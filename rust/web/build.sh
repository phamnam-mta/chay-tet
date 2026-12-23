#!/bin/sh
# Gói web: sh rust/web/build.sh <thư mục đích>
set -e
cd "$(dirname "$0")/.."
cargo build --release --target wasm32-unknown-unknown
mkdir -p "$1"
cp web/index.html web/chay.js web/tho.js web/gl.js target/wasm32-unknown-unknown/release/chay-tet.wasm "$1/"
