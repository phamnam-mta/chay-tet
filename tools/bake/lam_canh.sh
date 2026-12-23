#!/bin/sh
# Dựng và tính sáng một cảnh quán xá, nhà quê: sh tools/bake/lam_canh.sh <thư mục nháp> <com|pho|lau|tra_da|que> [chất lượng 0.3..2]
set -e
cd "$(dirname "$0")/../.."
O=$1/$2; Q=${3:-1}; mkdir -p "$O"
[ -x "$1/bake" ] || gcc -O3 -march=native -ffast-math -fopenmp tools/bake/bake.c -o "$1/bake" -lm 2>/dev/null
godot --headless -s tools/bake/canh.gd -- "$O" xuat $2 2>&1 | grep -a "ERROR\|lỗi\|bản đồ\|at:" || true
read W H < "$O/co.txt" || true
"$1/bake" "$O/canh.bin" "$O/den_a.txt" "$O/sang_a.f32" "$O/luoi_a.f32" $W $H $Q
godot --headless -s tools/bake/canh.gd -- "$O" goi $2 2>&1 | grep -a "ERROR\|đã gói" || true
