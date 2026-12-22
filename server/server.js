// Máy chủ trung gian cho lời thoại hành khách.
// Khóa API chỉ đọc từ biến môi trường của máy chủ (ANTHROPIC_API_KEY), không bao giờ nằm trong game hay trong kho.
// Có: giới hạn lượt mỗi người chơi mỗi ngày, giới hạn theo IP mỗi phút, trần chi phí mỗi ngày, lọc đầu vào và đầu ra.
import http from "node:http";
import fs from "node:fs";
import { createRequire } from "node:module";
import Anthropic from "@anthropic-ai/sdk";
import { checkText } from "./filters.js";

const require = createRequire(import.meta.url);
const CTPrompt = require("../web/prompt.js");
const cards = JSON.parse(fs.readFileSync(new URL("../data/cards.json", import.meta.url)));

const PORT = Number(process.env.PORT || 8787);
const MODEL = process.env.CT_MODEL || "claude-sonnet-5-5";
const DAILY_USD = Number(process.env.CT_DAILY_USD || 3);          // trần chi phí mỗi ngày (USD)
const TURNS_PER_PLAYER = Number(process.env.CT_TURNS_PER_PLAYER || 60);
const PER_IP_PER_MIN = Number(process.env.CT_PER_IP_PER_MIN || 10);
const ALLOW_ORIGIN = process.env.CT_ALLOW_ORIGIN || "*";
// giá USD / 1 triệu token (vào, ra) để ước chi phí; đổi khi đổi model
const PRICE = { "claude-opus-5-5": [4, 20], "claude-sonnet-5-5": [2, 10], "claude-haiku-5-5": [0.1, 0.5] }[MODEL] || [2, 10];

const client = new Anthropic(); // đọc ANTHROPIC_API_KEY từ môi trường máy chủ

let day = "", spentUsd = 0, perPlayer = new Map(), perIp = new Map();
function resetIfNewDay() {
  const d = new Date().toISOString().slice(0, 10);
  if (d !== day) { day = d; spentUsd = 0; perPlayer = new Map(); }
}
function ipAllowed(ip) {
  const now = Date.now(), arr = (perIp.get(ip) || []).filter(t => now - t < 60000);
  if (arr.length >= PER_IP_PER_MIN) { perIp.set(ip, arr); return false; }
  arr.push(now); perIp.set(ip, arr); return true;
}

const SAFE = {
  sexual: { line: "Cậu nói thế là không được. Dừng xe, tôi xuống.", mood: "kho_chiu", clue: "", outcome: "none" },
  crisis: { line: "Em ơi, nghe anh nói này: có chuyện gì thì gọi người nhà, hoặc gọi 115 ngay nhé. Đừng ở một mình.", mood: "binh_thuong", clue: "", outcome: "none" },
};

async function turn(p) {
  const allowed = Array.isArray(p.allowed_outcomes) ? p.allowed_outcomes : ["none"];
  const inCat = checkText(String(p.player_text || ""));
  if (inCat === "sexual" || inCat === "harass") return SAFE.sexual;
  if (inCat === "crisis") return SAFE.crisis;
  const pr = CTPrompt.build(cards, p);
  let res;
  try {
    res = await client.beta.messages.create({
      model: MODEL,
      max_tokens: 2000,
      betas: ["server-side-fallback-2026-07-01"],
      fallbacks: "default",
      output_config: { effort: "low" },
      system: pr.system,
      messages: [{ role: "user", content: pr.user }],
    });
  } catch (error) {
    if (error instanceof Anthropic.RateLimitError) console.warn("rate limited");
    else if (error instanceof Anthropic.APIConnectionError) console.warn("connection error");
    else if (error instanceof Anthropic.APIError) console.warn("api error", error.status);
    else throw error;
    return null;
  }
  const u = res.usage || {};
  spentUsd += ((u.input_tokens || 0) * PRICE[0] + (u.output_tokens || 0) * PRICE[1]) / 1e6;
  if (res.stop_reason === "refusal") return null;
  const text = res.content.filter(b => b.type === "text").map(b => b.text).join("");
  const out = CTPrompt.parse(text, allowed);
  if (!out) return null;
  const outCat = checkText(out.line);
  if (outCat !== "ok" && outCat !== "too_long") return null; // bộ lọc đầu ra: để game dùng câu viết sẵn
  out.suggest = out.suggest.filter(s => checkText(s) === "ok");
  return out;
}

function send(res, code, obj) {
  res.writeHead(code, { "Content-Type": "application/json; charset=utf-8", "Access-Control-Allow-Origin": ALLOW_ORIGIN,
    "Access-Control-Allow-Headers": "Content-Type", "Access-Control-Allow-Methods": "POST, OPTIONS" });
  res.end(obj === null ? "" : JSON.stringify(obj));
}

const server = http.createServer(async (req, res) => {
  if (req.method === "OPTIONS") return send(res, 204, null);
  if (req.method === "GET" && req.url === "/health") { resetIfNewDay(); return send(res, 200, { ok: true, model: MODEL, spent_usd: +spentUsd.toFixed(4), cap_usd: DAILY_USD }); }
  if (req.method !== "POST" || req.url !== "/v1/turn") return send(res, 404, { error: "not_found" });
  resetIfNewDay();
  const ip = (req.headers["x-forwarded-for"] || req.socket.remoteAddress || "").toString().split(",")[0].trim();
  if (!ipAllowed(ip)) return send(res, 429, { error: "slow_down" });
  if (spentUsd >= DAILY_USD) return send(res, 503, { error: "daily_cap" });
  let body = "";
  for await (const chunk of req) { body += chunk; if (body.length > 16000) return send(res, 413, { error: "too_large" }); }
  let p; try { p = JSON.parse(body); } catch { return send(res, 400, { error: "bad_json" }); }
  const pid = String(p.player_id || ip).slice(0, 40);
  const n = (perPlayer.get(pid) || 0) + 1;
  if (n > TURNS_PER_PLAYER) return send(res, 429, { error: "player_daily_limit" });
  perPlayer.set(pid, n);
  try {
    const out = await turn(p);
    return out ? send(res, 200, out) : send(res, 502, { error: "no_line" });
  } catch (e) { console.error(e); return send(res, 500, { error: "server" }); }
});
server.listen(PORT, () => console.log(`chay-tet proxy :${PORT} model=${MODEL} cap=$${DAILY_USD}/ngày`));
