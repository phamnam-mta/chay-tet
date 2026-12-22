#!/usr/bin/env python3
"""Soát giọng đã thu: tệp thiếu, độ dài bất thường, rồi cho Gemini nghe chép lại các câu đáng ngờ.
python3 tools/check_voices.py voice.json [--hear]      (in danh sách tệp cần thu lại)"""
import sys, os, json, base64, subprocess, re, difflib, unicodedata, urllib.request
from concurrent.futures import ThreadPoolExecutor
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "voice")
URL = "https://aiplatform.googleapis.com/v1/publishers/google/models/gemini-3.8-flash:generateContent"
words = lambda t: re.findall(r"\w+", unicodedata.normalize("NFC", t.lower()))
def dur(x):
    p = os.path.join(OUT, x["file"])
    if not os.path.exists(p): return None
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p], capture_output=True, text=True).stdout.strip()
    return float(r or 0)
def hear(x):
    d = base64.b64encode(open(os.path.join(OUT, x["file"]), "rb").read()).decode()
    b = {"contents": [{"role": "user", "parts": [{"inlineData": {"mimeType": "audio/mp3", "data": d}}, {"text": "Chép lại nguyên văn lời tiếng Việt trong đoạn ghi âm. Chỉ trả về lời chép."}]}]}
    for k in range(3):
        try:
            r = json.load(urllib.request.urlopen(urllib.request.Request(URL, json.dumps(b).encode(), {"Content-Type": "application/json"}), timeout=60))
            return "".join(q.get("text", "") for q in r["candidates"][0]["content"]["parts"])
        except Exception as e: err = str(e)
    return "LỖI " + err
items = json.load(open(sys.argv[1]))
with ThreadPoolExecutor(8) as ex: ds = list(ex.map(dur, items))
miss = [x for x, d in zip(items, ds) if d is None]
ok = [(x, d, d / (1.0 + len(words(x["text"])))) for x, d in zip(items, ds) if d is not None]
odd = [t for t in ok if t[2] > 0.62 or t[2] < 0.13]
print(f"{len(ok)}/{len(items)} tệp · {sum(t[1] for t in ok)/60:.1f} phút · thiếu {len(miss)} · đáng ngờ {len(odd)}")
for x in miss: print("THIẾU", x["voice"], x["text"][:80])
if "--hear" in sys.argv:
    with ThreadPoolExecutor(6) as ex:
        for (x, d, r), h in zip(odd, ex.map(lambda t: hear(t[0]), odd)):
            s = difflib.SequenceMatcher(None, words(x["text"]), words(h)).ratio()
            print("%s %.2f %5.1fs %s\n    viết: %s\n    nghe: %s" % ("XẤU" if s < 0.7 else "ổn ", s, d, x["file"] + " " + x["voice"], x["text"], h[:200]))
