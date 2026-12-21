// Bộ lọc nội dung phía máy chủ (song song với scripts/story/filters.gd trong game).
const strip = s => s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d");
const LISTS = {
  sexual: ["lam tinh", "quan he", "ngu voi", "khoa than", "sex", "dit ", "chich", "cho xem nguc", "thoat y"],
  harass: ["em xinh the cho anh", "cho anh hon", "len giuong", "di nha nghi", "nha nghi khong"],
  crisis: ["muon chet", "tu tu", "khong muon song", "ket lieu", "nhay cau"],
};
export function checkText(t) {
  if (t.length > 400) return "too_long";
  const s = " " + strip(t) + " ";
  for (const [cat, words] of Object.entries(LISTS)) if (words.some(w => s.includes(w))) return cat;
  return "ok";
}
