#!/usr/bin/env python3
"""Gom các kịch bản cần cho bản Rust vào một tệp: rust/data/kich.gd. Chạy lại sau khi sửa scripts/."""
import os, re
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
L = [('gfx', None)]
out = []
def add(path, name=None):
    s = open(os.path.join(R, path), encoding='utf-8').read()
    m = re.search(r'^class_name (\w+)', s, re.M)
    n = name or (m.group(1) if m else os.path.basename(path)[:-3])
    # bỏ dòng chú thích và dòng trống cho nhẹ
    keep = [l for l in s.split('\n') if l.strip() and not l.strip().startswith('#')]
    out.append('#== %s\n%s\n' % (n, '\n'.join(keep)))
for f in sorted(os.listdir(os.path.join(R, 'scripts/story'))):
    if f.endswith('.gd'): add('scripts/story/' + f)
for f in ['game', 'inputs', 'sfx', 'voice', 'ai_client']: add('scripts/core/%s.gd' % f)
for f in sorted(os.listdir(os.path.join(R, 'scripts/ui'))):
    if f.endswith('.gd'): add('scripts/ui/' + f)
for f in 'city_map gps police stage stage_actor figure face food room_view set_view set_data room_data roam_props roadside_set tet_plants props'.split(): add('scripts/world/%s.gd' % f)
for f in ['models', 'fine']: add('scripts/vehicle/%s.gd' % f)
add('tools/autoweek.gd', 'autoweek')
s = ''.join(out)
# búi tóc: dựng thẳng bằng Rust
s, n = re.subn(r'\t*var S := MeshKit\.new\(\)\n.*\n(\t*)for t in range\(0, S\.v\.size\(\), 3\).*', r'\1Sys.m_bun(k, hd, pts, knot, tone.call())', s)
assert n == 1
open(os.path.join(R, 'rust/data/kich.gd'), 'w', encoding='utf-8').write(s)
print('%d lớp, %d KB' % (len(out), len(s.encode()) // 1024))
