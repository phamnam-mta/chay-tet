#!/bin/sh
# Đóng gói bản cài: build/ChayTet-Windows.zip và build/ChayTet-Ubuntu.tar.gz.
# Mỗi gói một tệp chạy, kèm các tệp mở sẵn theo mức đồ họa.
set -e
cd "$(dirname "$0")/.."
W=build/windows/ChayTet; L=build/linux/ChayTet
rm -rf build/windows build/linux; mkdir -p $W $L
godot --headless --export-release "Windows" $W/ChayTet.exe
godot --headless --export-release "Linux" $L/ChayTet.x86_64
i=0
for n in may-khong-card may-vua may-kha may-co-card-manh; do
	printf '@echo off\r\ncd /d "%%~dp0"\r\nstart "" ChayTet.exe -- --gfx=%s\r\n' $i > "$W/$i-$n.bat"
	printf '#!/bin/sh\ncd "$(dirname "$0")"\nexec ./ChayTet.x86_64 -- --gfx=%s\n' $i > "$L/$i-$n.sh"
	i=$((i + 1))
done
chmod +x $L/*
sed 's/$/\r/' tools/HUONG-DAN-windows.txt > $W/HUONG-DAN.txt
cp tools/HUONG-DAN-ubuntu.txt $L/HUONG-DAN.txt
cp assets/LICENSES.md $W/; cp assets/LICENSES.md $L/
python3 - <<'PY'
import shutil
shutil.make_archive("build/ChayTet-Windows", "zip", "build/windows", "ChayTet")
PY
tar -C build/linux -czf build/ChayTet-Ubuntu.tar.gz ChayTet
ls -la build/ChayTet-*
