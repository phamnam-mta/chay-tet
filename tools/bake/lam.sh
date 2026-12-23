#!/bin/sh
# Tính lại ánh sáng phòng: sh tools/bake/lam.sh <thư mục nháp> [chất lượng 0.3..2]
set -e
cd "$(dirname "$0")/../.."
O=$1; Q=${2:-1}; mkdir -p "$O"
[ -x "$O/bake" ] || gcc -O3 -march=native -ffast-math -fopenmp tools/bake/bake.c -o "$O/bake" -lm 2>/dev/null
[ -n "$BOQUA" ] || godot --headless -s tools/bake/phong.gd -- "$O" xuat 2>&1 | grep -a "ERROR\|lỗi\|bản đồ" || true
read W H < "$O/co.txt" || true
for t in ${3:-sang toi dem}; do "$O/bake" "$O/canh.bin" "$O/den_$t.txt" "$O/sang_$t.f32" "$O/luoi_$t.f32" $W $H $Q; done
godot --headless -s tools/bake/phong.gd -- "$O" goi 2>&1 | grep -a "ERROR\|đã gói" || true
