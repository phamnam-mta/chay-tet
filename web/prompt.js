// Dựng lời nhắc cho một lượt thoại của hành khách. Dùng chung cho trang web (chế độ artifact)
// và máy chủ trung gian. Không chứa khóa API.
(function (root) {
  function build(cards, p) {
    const ch = cards.characters[p.character] || cards.characters.guest;
    const allowed = (p.secrets_allowed || []).map(id => `- ${id}: ${ch.secrets[id] || ""}`).join("\n") || "- (không có)";
    const clues = Object.entries(ch.clues || {}).filter(([id]) => (p.clues || []).includes(id))
      .map(([id, d]) => `- ${id}: ${d}`).join("\n") || "- (không có)";
    const arch = p.archetype ? (cards.archetypes[p.archetype] || "") : "";
    const hist = (p.history || []).slice(-10).map(h => (h.who === "player" ? "Người lái: " : "Bạn: ") + String(h.text).slice(0, 300)).join("\n");
    const mood = p.mood >= 75 ? "đang khá hài lòng" : p.mood >= 50 ? "bình thường" : "đang khó chịu";
    const sms = p.channel === "sms";
    const rules = cards.rules.slice();
    if (sms) rules[0] = "Bạn đóng vai MỘT người quen đang NHẮN TIN điện thoại với người lái (không ngồi trên xe). Chỉ viết đúng tin nhắn của nhân vật, ngắn, tự nhiên như người Việt nhắn tin. Không hứa cho tiền, không tự đổi số tiền nợ, không báo tin lớn (ốm nặng, qua đời, mất việc).";
    const system = [
      cards.world, "", "LUẬT:", ...rules.map(r => "- " + r), "",
      "NHÂN VẬT: " + ch.persona + (arch ? " Kiểu khách: " + arch : ""),
      "Tên hiển thị: " + p.name + ". Người lái tên " + (p.player_name || "Tùng") + ".",
      "Thời điểm: ngày " + (p.day + 23) + " tháng Chạp, " + p.time + ". Tâm trạng hiện tại: " + mood + ".",
      "Bí mật ĐƯỢC PHÉP nói lượt này:\n" + allowed,
      "Manh mối có thể kích hoạt (trả id trong 'clue' nếu người lái chạm đúng):\n" + clues,
      "allowed_outcomes: " + JSON.stringify(p.allowed_outcomes || ["none"]),
    ].join("\n");
    const user = (hist ? "Đoạn hội thoại vừa rồi:\n" + hist + "\n\n" : "") +
      "Người lái vừa nói: \"" + String(p.player_text).slice(0, 300) + "\"\nTrả lời bằng JSON duy nhất.";
    return { system, user };
  }
  function parse(text, allowedOutcomes) {
    const m = String(text || "").match(/\{[\s\S]*\}/);
    if (!m) return null;
    let o; try { o = JSON.parse(m[0]); } catch (e) { return null; }
    if (typeof o.line !== "string" || !o.line.trim()) return null;
    const moods = ["kho_chiu", "binh_thuong", "vui", "rat_vui"];
    return {
      line: o.line.trim().slice(0, 280),
      mood: moods.includes(o.mood) ? o.mood : "binh_thuong",
      clue: typeof o.clue === "string" ? o.clue.slice(0, 40) : "",
      outcome: (allowedOutcomes || ["none"]).includes(o.outcome) ? o.outcome : "none",
    };
  }
  const api = { build, parse };
  if (typeof module !== "undefined") module.exports = api; else root.CTPrompt = api;
})(typeof window !== "undefined" ? window : globalThis);
