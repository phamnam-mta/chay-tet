#!/usr/bin/env python3
"""Thu sẵn giọng cho các câu thoại viết sẵn bằng Gemini TTS -> assets/voice/<md5>.mp3
Cách dùng:
  godot --headless -- --check-story --dump-voice=/đường/dẫn/voice.json
  python3 tools/make_voices.py /đường/dẫn/voice.json [--limit N] [--only hung,linh]
Khóa: đọc từ biến môi trường GEMINI_API_KEY nếu có; trong phiên đám mây thì proxy tự gắn khóa
(Network secret cho aiplatform.googleapis.com nếu là key Google Cloud, hoặc
generativelanguage.googleapis.com nếu là key AI Studio; header x-goog-api-key). Không ghi khóa vào tệp nào.
Tệp đã có thì bỏ qua, nên chạy lại chỉ thu phần còn thiếu."""
import sys, os, json, base64, time, subprocess, urllib.request, urllib.error, re
from concurrent.futures import ThreadPoolExecutor
API = "https://generativelanguage.googleapis.com/v1beta/"
# Key tạo ở console.cloud.google.com (Vertex / Agent Platform) dùng cổng này, tính tiền qua Google Cloud:
VERTEX = "https://aiplatform.googleapis.com/v1/publishers/google/"
VERTEX_MODELS = ["gemini-3.8-flash-tts", "gemini-3.1-flash-tts-preview", "gemini-2.5-flash-tts"]
MODEL = os.environ.get("GEMINI_TTS_MODEL", "")
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "voice")
# giọng Gemini + cách nói cho từng nhân vật
V = {
 "pho_nam": ("Algenib", "người đàn ông ngoài đường 40 tuổi, giọng Hà Nội, nói to, bực mà hài hước"),
 "pho_nu": ("Laomedeia", "chị bán hàng ngoài đường 45 tuổi, giọng Hà Nội, đanh đá mà duyên"),
 "pho_gia": ("Rasalgethi", "ông cụ 70 tuổi, giọng Hà Nội, khàn, tếu táo"),
 "pho_gia_nu": ("Vindemiatrix", "bà cụ 75 tuổi, hiền, hóm hỉnh, thở hơi gấp"),
 "pho_tre": ("Achird", "thanh niên 20 tuổi, nhanh nhảu, dí dỏm"),
 "dat": ("Iapetus", "thanh niên 25 tuổi quê Bắc Bộ, trầm, ít lời, điềm đạm mà ấm"),
 "son": ("Achird", "thanh niên 23 tuổi, giọng Hà Nội, mồm mép, nhanh, hay đùa"),
 "cuong": ("Algenib", "anh xe ôm 45 tuổi, giọng Hà Nội, to, hào sảng, vui vẻ"),
 "chohoa": ("Laomedeia", "cô bán hoa chợ Tết 50 tuổi, giọng Bắc, xởi lởi, đanh đá mà duyên"),
 "medat": ("Gacrux", "phụ nữ nông thôn Bắc Bộ 58 tuổi, hiền, hóm hỉnh, nói chậm, ấm"),
 "khoa": ("Enceladus", "thanh niên 21 tuổi, nói nhỏ, ngập ngừng, buồn"),
 "van": ("Erinome", "chị kế toán 38 tuổi, giọng Hà Nội, hớt hải, nói nhanh, hài hước"),
 "quyet": ("Zubenelgenubi", "người chồng 40 tuổi đang dỗi vợ, giọng Bắc, hậm hực mà buồn cười"),
 "lap": ("Rasalgethi", "ông già 68 tuổi, nghiêm trang, nói gọn, chính xác như đồng hồ, giọng Hà Nội"),
 "nguyet": ("Achernar", "cô gái 25 tuổi, nói rất khẽ, chậm, bí ẩn, hơi lạnh, thỉnh thoảng lộ ra tinh nghịch"),
 "thu_dau": ("Aoede", "cô dâu 28 tuổi, phấn khích, thở gấp, cười nhiều, nói to"),
 "fan_m": ("Achird", "thanh niên 19 tuổi, cực kỳ phấn khích, hâm mộ, rồi sợ dần"),
 "baohiem_f": ("Despina", "chị bán bảo hiểm 35 tuổi, ngọt ngào, chuyên nghiệp, hài hước"),
 "mugoi_f": ("Vindemiatrix", "bà cô 60 tuổi, cẩn thận, thản nhiên, hóm hỉnh"),
 "congan": ("Orus", "cảnh sát giao thông 40 tuổi, nghiêm, điềm tĩnh, dứt khoát"),
 "narr": ("Sulafat", "người phụ nữ 35 tuổi kể chuyện, giọng Hà Nội nhẹ, ấm, thủ thỉ"),
 "nav": ("Kore", "giọng chỉ đường nữ trẻ, rõ, ngắn gọn, giọng Hà Nội"),
 "hung": ("Charon", "đàn ông 58 tuổi, trầm, mệt, kiệm lời, giọng Hà Nội"),
 "linh": ("Leda", "cô gái 21 tuổi, nhanh nhảu, hay cười, hơi mệt"),
 "bao": ("Puck", "người bán hàng livestream 35 tuổi, cực kỳ hào hứng, tếu táo, nói nhanh"),
 "hanh": ("Achernar", "phụ nữ 32 tuổi, nói nhỏ, dè dặt, lo lắng"),
 "thang": ("Algenib", "ông già 66 tuổi, khàn, cộc lốc, cau có"),
 "mai": ("Gacrux", "phụ nữ nông thôn Bắc Bộ 55 tuổi, hiền, lo lắng"),
 "lua": ("Vindemiatrix", "bà cụ 74 tuổi, chậm rãi, hiền từ, hơi run"),
 "tamnga": ("Fenrir", "anh chồng 27 tuổi đang cuống quýt, thở gấp, nói nhanh"),
 "viet": ("Iapetus", "đàn ông hơn 50 tuổi, xúc động, điềm đạm"),
 "quan": ("Orus", "đàn ông 38 tuổi, điềm tĩnh, dò hỏi"),
 "buonchuyen_f": ("Laomedeia", "bà cô buôn chuyện, hào hứng, kéo dài giọng, hài hước"),
 "khoecon_m": ("Sadachbia", "ông bố tự hào, khoe con, vui vẻ"),
 "gatrong_m": ("Umbriel", "anh nông dân vui tính, tỉnh bơ"),
 "xemboi_f": ("Autonoe", "chị gái mê bói toán, bí hiểm mà hài hước"),
 "bacxeom_m": ("Rasalgethi", "bác già xe ôm, khàn, khó tính mà hóm"),
 "capdoi_m": ("Zubenelgenubi", "anh chồng khổ sở, rụt rè, hài hước"),
 "cogiao_f": ("Sulafat", "cô giáo dạy văn, mực thước, ngao ngán một cách hài hước"),
 "sinhvien_f": ("Aoede", "nữ sinh viên, vui vẻ"), "sinhvien_m": ("Achird", "nam sinh viên, vui vẻ"),
 "vanphong_f": ("Despina", "nữ nhân viên văn phòng, mệt"), "vanphong_m": ("Schedar", "nam nhân viên văn phòng, mệt"),
 "tatnien_m": ("Enceladus", "người đàn ông say, lè nhè, vui"), "lua_m": ("Zephyr", "thanh niên lấp lửng, nói nhỏ nhanh"),
 "dao_f": ("Callirrhoe", "phụ nữ trung niên, xởi lởi"), "dao_m": ("Algieba", "đàn ông trung niên, xởi lởi"),
 "meconbenhvien_f": ("Pulcherrima", "người mẹ già, lo lắng"), "nuocngoai_m": ("Alnilam", "khách du lịch nước ngoài nói tiếng Việt bập bẹ, vui"),
}
V["lua_m"] = ("Sadaltager", V["lua_m"][1])

def call(path, body=None):
    h = {"Content-Type": "application/json"}
    if os.environ.get("GEMINI_API_KEY"): h["x-goog-api-key"] = os.environ["GEMINI_API_KEY"]
    r = urllib.request.Request(API + path, json.dumps(body).encode() if body else None, h)
    return json.load(urllib.request.urlopen(r, timeout=90))

def pick_vertex():
    """Thử cổng Vertex bằng một câu rất ngắn; trả về tên model dùng được, hoặc rỗng."""
    global API
    old, API = API, VERTEX
    for m in ([MODEL] if MODEL else VERTEX_MODELS):
        try:
            call(f"models/{m}:generateContent", request("Chào anh.", "Puck"))
            return m
        except urllib.error.HTTPError as e:
            print("Vertex", m, "HTTP", e.code, json.loads(e.read() or b"{}").get("error", {}).get("message", "")[:200])
            if e.code == 401: break
    API = old
    return ""

def request(text, voice, style=""):
    """Model 3.8 đọc nguyên văn mọi thứ trong text, nên cách diễn phải nằm ở speechMetadata.style."""
    part = {"text": text}
    if style and "3.8" in MODEL: part["speechMetadata"] = {"style": style}
    elif style: part["text"] = f"### DIRECTOR'S NOTES\nStyle: {style}\nLanguage: Vietnamese\n\n### TRANSCRIPT\n{text}"
    return {"contents": [{"role": "user", "parts": [part]}],
            "generationConfig": {"responseModalities": ["AUDIO"], "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}}}}

def pick_model():
    names = [m["name"].split("/")[-1] for m in call("models?pageSize=1000")["models"]]
    tts = sorted(n for n in names if "tts" in n)
    print("model TTS có sẵn:", tts)
    flash = [n for n in tts if "flash" in n]
    return (flash or tts)[-1]

def make(x):
    out = os.path.join(OUT, x["file"])
    if os.path.exists(out): return "có sẵn"
    voice, style = V[x["voice"]]
    body = request(x["text"], voice, style + ", nói chuyện tự nhiên, nhịp đời thường")
    for k in range(6):
        try:
            d = call(f"models/{MODEL}:generateContent", body)["candidates"][0]["content"]["parts"][0]["inlineData"]
            rate = (re.search(r"rate=(\d+)", d["mimeType"]) or [0, "24000"])[1]
            raw = base64.b64decode(d["data"])
            fmt = [] if raw[:4] == b"RIFF" else ["-f", "s16le", "-ar", rate, "-ac", "1"]
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *fmt, "-i", "-", "-af",
                "silenceremove=start_periods=1:start_threshold=-45dB,loudnorm=I=-17:TP=-2", "-ar", "24000", "-b:a", "40k", out],
                input=raw, check=True)
            return "ok"
        except urllib.error.HTTPError as e:
            msg = e.read()[:300]
            if e.code == 402:
                print("DỪNG: tài khoản Gemini hết tiền trả trước, nạp thêm ở https://aistudio.google.com/billing", flush=True)
                os._exit(2)
            if e.code in (401, 403) or (e.code == 400 and k > 1): return f"HTTP {e.code} {msg}"
            time.sleep(min(60, 5 * 2 ** k))
        except (KeyError, IndexError, urllib.error.URLError, TimeoutError): time.sleep(3)
    return "bỏ qua: " + x["text"]

if __name__ == "__main__":
    a = sys.argv[1:]
    items = [x for x in json.load(open(a[0])) if "{" not in x["text"]]
    if "--only" in a: ks = a[a.index("--only") + 1].split(","); items = [x for x in items if x["voice"] in ks]
    if "--limit" in a: items = items[: int(a[a.index("--limit") + 1])]
    miss = {x["voice"] for x in items} - set(V)
    assert not miss, miss
    os.makedirs(OUT, exist_ok=True)
    MODEL = pick_vertex() or MODEL or pick_model(); print("dùng", MODEL, "·", len(items), "câu")
    from collections import Counter; c = Counter()
    with ThreadPoolExecutor(4) as ex:
        for r in ex.map(make, items):
            c[r if r in ("ok", "có sẵn") else "lỗi"] += 1
            if r not in ("ok", "có sẵn"): print(r)
    print(dict(c))
