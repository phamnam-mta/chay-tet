// Cầu nối AI trong trang (artifact), máy chủ trung gian, và giọng đọc cho câu AI tự nghĩ. Không có khóa API nào ở đây.
window.ctEvents = [];
(function(){
  let sample = null, tts = null, cards = null;
  const proxy = (window.CT_PROXY_URL || "");
  fetch("cards.json").then(r => r.json()).then(j => cards = j).catch(() => {});
  if (window.claude && window.claude.use) {
    window.claude.use("sample").then(s => { sample = s; }).catch(() => {});
    window.claude.use("tts").then(t => { tts = t; }).catch(() => {});
  }
  function reply(id, obj){ window.ctEvents.push(["ai", id, obj ? JSON.stringify(obj) : ""]); }
  let backoffUntil = 0, why = "";
  window.ctAI = {
    mode(){ return (sample && cards) ? "artifact" : (proxy ? "proxy" : "offline"); },
    why(){ return why; },
    async ask(id, payloadStr){
      const p = JSON.parse(payloadStr);
      if (!sample || !cards || Date.now() < backoffUntil) return reply(id, null);
      const pr = CTPrompt.build(cards, p);
      try {
        const r = await sample([{role:"user", content: pr.system + "\n\n---\n\n" + pr.user}], {modelTier:"default", cache:false});
        const out = CTPrompt.parse(r.text, p.allowed_outcomes);
        why = out ? "" : "AI trả lời sai định dạng";
        reply(id, out);
      } catch(e) {
        why = "AI đang trục trặc";
        if (e && e.code === "rate_limited") { backoffUntil = Date.now() + 60000; why = "Tài khoản đang hết lượt hỏi AI, thử lại sau một phút"; }
        if (e && e.code === "not_granted") { sample = null; why = "Trang chưa được cho phép dùng AI, tải lại trang rồi bấm đồng ý"; }
        reply(id, null);
      }
    },
    async askProxy(id, url, payloadStr){
      try {
        const r = await fetch(url.replace(/\/$/, "") + "/v1/turn", {method:"POST", headers:{"Content-Type":"application/json"}, body: payloadStr});
        reply(id, r.ok ? await r.json() : null);
      } catch(e){ reply(id, null); }
    }
  };
  // ---------------- giọng đọc cho câu không có tệp thu sẵn: giọng Claude trước (tự nhiên hơn), rồi mới tới giọng máy của trình duyệt ----------------
  const WOMEN = ["linh", "lua", "hanh", "mai", "guest_f"], OLD = ["hung", "thang", "lua"];
  let viVoice = null;
  function pickVoice(){ const vs = speechSynthesis.getVoices(); viVoice = vs.find(v => /^vi/i.test(v.lang)) || null; }
  if (window.speechSynthesis){ pickVoice(); speechSynthesis.onvoiceschanged = pickVoice; }
  window.ctVoice = {
    speak(text, kind, who){
      if (tts && kind === "npc"){
        tts.speak(text, {language:"vi", voice: OLD.includes(who) ? "rounded" : (WOMEN.includes(who) ? "airy" : "buttery")})
          .catch(e => { if (e && e.code === "not_granted") { tts = null; this.browser(text, kind, who); } });
        return;
      }
      this.browser(text, kind, who);
    },
    browser(text, kind, who){
      if (window.speechSynthesis && viVoice){
        if (kind === "nav") speechSynthesis.cancel();
        const u = new SpeechSynthesisUtterance(text); u.voice = viVoice; u.lang = viVoice.lang;
        u.rate = kind === "nav" ? 1.1 : 1.0; u.pitch = OLD.includes(who) ? 0.85 : (WOMEN.includes(who) ? 1.2 : 1.0);
        speechSynthesis.speak(u);
      }
    },
    stop(){ if (window.speechSynthesis) speechSynthesis.cancel(); if (tts) try{ tts.stop(); }catch(e){} }
  };
})();
