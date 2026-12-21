// Kiểm tra bộ dựng lời nhắc và bộ lọc, không gọi API.
import { createRequire } from "node:module";
import fs from "node:fs";
import { checkText } from "./filters.js";
const require = createRequire(import.meta.url);
const P = require("../web/prompt.js");
const cards = JSON.parse(fs.readFileSync(new URL("../data/cards.json", import.meta.url)));
const pr = P.build(cards, { character: "linh", name: "Linh", day: 1, time: "17:40", mood: 70, player_text: "Em quê ở đâu?", history: [], secrets_allowed: [], clues: ["debt", "home"], allowed_outcomes: ["none", "tip_small"] });
console.assert(pr.system.includes("Linh") && !pr.system.includes("18 triệu"), "bí mật bị lộ khi chưa được phép");
console.assert(P.parse('x {"line":"Dạ","mood":"vui","clue":"home","outcome":"tip_small"}', ["none","tip_small"]).clue === "home");
console.assert(P.parse("không có json") === null);
console.assert(checkText("anh muốn chết quá") === "crisis");
console.assert(checkText("Tết này em có về quê không?") === "ok");
console.log("ok");
