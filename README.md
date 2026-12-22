# Chạy Tết

Trò chơi lái xe ôm và trò chuyện, bảy ngày cuối năm ở Hà Nội. Godot 4.8, renderer Compatibility (WebGL2), GDScript.
Dành cho người từ 18 tuổi. Mọi tên doanh nghiệp, ứng dụng, bệnh viện trong game đều là tên bịa.

## Chạy thử
- Mở thư mục bằng Godot 4.8 rồi bấm Chạy (F5).
- Bản web: `tools/build_web.sh`, rồi phục vụ thư mục `build/web` bằng một máy chủ tĩnh bất kỳ.
- Truyện: `content.gd` (khởi đầu), `content_week.gd` (cả tuần), `content_deep.gd` (mạch nối tiếp, mẹ Đạt, Sơn, Khoa, các kết riêng). `content_wild.gd` + `wild_director.gd` (thành phố phản ứng với người lái, gặp dọc đường, việc chở hàng), `content_more.gd` (năm khách truyện ngắn). `content_link.gd` (ba cuốc nối các khách với nhau, lượt chơi thứ hai, danh sách kết). Xem cảnh: `-- --deep-show=<thư mục>`; máy tự chơi đúng tốc độ người: `-- --autoweek=1 --human "--pick=câu;câu"`.
- Bản máy tính: Project → Export → Linux / Windows (đã có sẵn cấu hình trong `export_presets.cfg`).

## Điều khiển
| Việc | Bàn phím | Tay cầm |
|---|---|---|
| Ga / phanh | W / S | RT / LT |
| Lái | A / D hoặc ← → (ga, phanh: ↑ ↓) | Cần trái |
| Chọn câu trả lời | ↑ ↓, Space (hoặc chuột) | D-pad, A |
| Trò chuyện tự do | T | Y |
| Điện thoại (nhận cuốc, tin nhắn) | P | Back |
| Bản đồ lớn | M | |
| Sổ tay / ghi câu vừa nghe | J / N | X |
| Hỗ trợ giữ làn | G | |
| Đổi góc máy quay | C | |
| Tạm dừng | Esc | Start |
| Đánh dấu câu thoại lỗi | F9 | |
| Trong phòng trọ | WASD / mũi tên đi lại, E hoặc Space để làm (hoặc bấm vào nhãn) | |

### Buổi sáng ở phòng có tác dụng gì
- Ăn sáng: thêm sức (mì 5.000đ +14, chia cho Sơn 10.000đ, bánh chưng +20). Bỏ bữa thì mau mệt hơn. Sức dưới 30 bị khách chấm thấp, dưới 20 tay lái chao.
- Gọi Sơn dậy: Sơn đi làm đúng ca, đủ ba lần thì góp thêm 100.000đ tiền nhà. Bỏ mặc ba lần thì Sơn mất ca, mình phải bù. Cả hai đều vào đoạn kết.
- Nhắn tin hai chiều với mẹ, chủ trọ, Đạt, Sơn (bấm câu gợi ý hoặc tự gõ): `scripts/story/chats.gd`.

## Hội thoại với AI
Có ba chế độ, tự chọn khi chạy:
1. **artifact**: khi game chạy trong trang Claude, lời khách do Claude viết qua khả năng `sample` của trang (người chơi dùng hạn mức Claude của chính họ).
2. **proxy**: game gọi máy chủ trung gian trong `server/` (xem `server/README.md`). Địa chỉ máy chủ đặt ở `config/ai.cfg` (`proxy_url`) hoặc biến `window.CT_PROXY_URL` trong trang web.
3. **offline**: không có AI, khách trả lời bằng câu viết sẵn theo từ khóa.

**Khóa API không bao giờ nằm trong game hay trong kho này.** Chỉ máy chủ trung gian đọc nó từ biến môi trường.

## Cấu trúc
- `scripts/world`: bản đồ (đồ thị đường, hồ, sông, cầu, ngõ ẩn), dựng thành phố theo khối, giao thông, GPS, ngày đêm.
- `scripts/vehicle`: xe máy, máy quay.
- `scripts/story`: kịch bản (`content.gd`), tạo cuốc xe (`story.gd`), điều khiển một cuốc (`ride_director.gd`), bộ lọc nội dung.
- `scripts/ui`: HUD, bản đồ nhỏ, gương chiếu hậu, các màn hình.
- `data/cards.json`: thẻ nhân vật cho AI. `web/`: vỏ trang web và bộ dựng lời nhắc dùng chung.
- `server/`: máy chủ trung gian AI (Node).

## Tài sản
Xem `assets/LICENSES.md`. Hình khối đều dựng bằng code; kết cấu CC0 từ Poly Haven; phông Be Vietnam Pro (OFL).

## Kiểm tra tự động
- `godot --headless -- --check-story`: soát dữ liệu truyện (địa danh, cờ, điều kiện, chỗ trống).
- `godot --headless --fixed-fps 10 -- --autoweek=1 [keen]`: người chơi máy đi hết 7 ngày.
- `godot --headless --fixed-fps 60 -- --street-test --log`: thử chuyện ngoài đường (nhường người đi bộ, va chạm, còi, lấn làn, vỉa hè, tốc độ, cảnh sát, đèn đếm giây).
- `-- --stage-show=<thư mục>`: chụp mọi cảnh ngoài cuốc xe (phòng 204, quán ăn, bếp ở quê, giao thừa…). Cảnh dựng trong `scripts/world/stage.gd`, nhân vật nhìn gần trong `stage_actor.gd`.
- `-- --home-show=<thư mục> --part=1..5`: đi qua luồng phòng trọ, điện thoại, bữa ăn, gọi video, kết và chụp. Lời nằm trong `scripts/story/home_life.gd`, điều khiển ở `home_director.gd`.
- `-- --hang-show=<thư mục>`: chụp các cảnh đi chơi, ví, tin nhắn.
- `godot --headless --fixed-fps 60 -- --control-test`: sau khi đón khách, tông người, bị phạt, hết cuốc… phím WASD và mũi tên còn lái được không.
- `-- --autoweek=1 --resume`: như trên nhưng liên tục tắt máy rồi mở lại từ bản lưu.
- `godot --headless --fixed-fps 60 -- --curb-test`: xe leo vỉa hè, chĩa đầu vào tường, có người hoặc hàng xe chắn, có xuống lại đường được không.
- `godot --headless --fixed-fps 60 -- --wild-test`: thử tai tiếng khi tông xe, khóa tài khoản, việc chở hàng, gặp dọc đường, chạy tự do, hai kết riêng. Thêm `--wild` vào `--autoweek` để máy phá phách cả tuần; `-- --wild-show=<thư mục>` để chụp hình.
- `godot --headless -- --life-test`: thử nhắn tin, ăn sáng, gọi Sơn, tiền nhà.
- `-- --view-show=<thư mục> --part=0|1|2`: chụp phố ở nhiều khu, nhiều giờ, kèm thời gian dựng ô phố và số tam giác.
- `-- --street-show=<thư mục>`: chụp hình các loại xe, người và bảng va chạm. Lời thoại đường phố nằm trong `scripts/story/content_street.gd`.
- `godot --headless --fixed-fps 60 -- --drive-test`: đo cảm giác lái bằng phím mũi tên.

## Bảng cuốc xe
`scripts/story/ride_board.gd`: ba chỗ, cuốc nổ dần, có đếm ngược, để lâu thì tài xế khác nhận. Khách cốt truyện đặt trước nên không mất. Kiểm tra: `-- --board-test[=thư mục ảnh]`; đếm người trên phố: `--fixed-fps 10 -- --crowd-test`.

## Phố Tết
`scripts/world/tet_decor.gd` bày đào, quất, mai, cờ, phướn, dây cờ, cổng chào; dày dần theo ngày, chạy tự do thì đủ cả. Mẫu cây ở `tet_plants.gd`. Xem hình: `-- --view-show=<thư mục> --part=3 --market --tet-day=7` (`--kind=0..2`: phố, đường lớn, ngõ).

## Bản cài và mức đồ họa
`sh tools/build_desktop.sh` ra `build/ChayTet-Windows.zip` và `build/ChayTet-Ubuntu.tar.gz`. Bốn mức đồ họa ở `scripts/core/gfx.gd`: 0-2 dùng OpenGL, 3 dùng Forward+ (Vulkan). Thử một mức: `-- --gfx=0..3`, riêng mức 3 thêm `--rendering-method forward_plus` trước dấu `--`. So độ nặng các mức: `-- --bench --gfx=N`. Trong game: F3 xem số hình mỗi giây, F11 toàn màn hình.

## Giọng thu sẵn
`tools/make_voices.py` thu các câu viết sẵn bằng Gemini TTS vào `assets/voice/`. Khóa không nằm trong kho hay trong game. Câu chưa có tệp thì trên trang Claude dùng giọng Claude, nơi khác dùng giọng của máy.
