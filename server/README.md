# Máy chủ trung gian AI cho Chạy Tết

Nhận một lượt thoại từ game (`POST /v1/turn`), dựng lời nhắc từ `data/cards.json` bằng `web/prompt.js`, gọi Claude, lọc đầu ra, trả về `{line, mood, clue, outcome}`.

## Bảo vệ
- Khóa API chỉ đọc từ biến môi trường `ANTHROPIC_API_KEY` của máy chủ. Không đặt khóa trong game, trong kho, trong `config/ai.cfg`.
- `CT_TURNS_PER_PLAYER` (mặc định 60): số lượt mỗi người chơi mỗi ngày.
- `CT_PER_IP_PER_MIN` (mặc định 10): số lượt mỗi địa chỉ IP mỗi phút.
- `CT_DAILY_USD` (mặc định 3): trần chi phí ước tính mỗi ngày; vượt trần thì trả 503 và game tự dùng câu viết sẵn.
- Bộ lọc đầu vào (tình dục, quấy rối, khủng hoảng) và đầu ra (`filters.js`).
- `CT_ALLOW_ORIGIN`: tên miền trang game được phép gọi (nên đặt, đừng để `*` khi chạy thật).
- `CT_MODEL` (mặc định `claude-sonnet-5-5`). Muốn mạnh hơn đặt `claude-opus-5-5`, muốn rẻ hơn nhiều đặt `claude-haiku-5-5`.

## Chạy thử trên máy
```
cd server && npm install
ant auth login        # hoặc đặt ANTHROPIC_API_KEY
npm start             # nghe ở cổng 8787
```
Rồi đặt `proxy_url="http://localhost:8787"` trong `config/ai.cfg` (chỉ trên máy của bạn, đừng đẩy lên kho nếu là địa chỉ riêng).

## Triển khai
Máy chủ là một tệp Node thuần, chạy được trên bất kỳ dịch vụ Node nào (một máy ảo nhỏ, Fly.io, Render, Railway…). Cần: Node 20+, biến môi trường ở trên, mở cổng `PORT`. Bộ đếm lượt và chi phí nằm trong bộ nhớ; nếu chạy nhiều bản sao thì cần chuyển sang một kho chung (Redis, KV).
