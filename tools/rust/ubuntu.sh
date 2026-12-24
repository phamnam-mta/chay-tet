#!/bin/sh
# Dựng bản Ubuntu chạy được từ 20.04 (glibc 2.31). Cần: pip install ziglang cargo-zigbuild.
# ALSA_CU: thư mục có libasound.so và alsa.pc lấy từ gói libasound2-dev của Ubuntu 20.04 (bản mới hơn sẽ đòi glibc mới).
set -e
cd "$(dirname "$0")/../../rust"
RUSTFLAGS="-L native=$ALSA_CU" PKG_CONFIG_PATH="$ALSA_CU" cargo zigbuild --release --target x86_64-unknown-linux-gnu.2.31
B=target/x86_64-unknown-linux-gnu/release/chay-tet
objdump -T $B | grep -o 'GLIBC_[0-9.]*' | sort -Vu | tail -1
