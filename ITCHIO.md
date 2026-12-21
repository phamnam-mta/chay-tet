# Đăng lên itch.io (tự làm, tài khoản của anh)

1. `tools/build_web.sh` để có thư mục `build/web`. Nén **nội dung** thư mục đó (không nén thư mục cha): `cd build/web && zip -r ../chaytet-web.zip .`
2. Trên itch.io: Dashboard → Create new project.
   - Kind of project: **HTML**. Tải lên `chaytet-web.zip`, tích "This file will be played in the browser".
   - Viewport: 1280 × 720, tích "Fullscreen button". Không cần bật SharedArrayBuffer (bản không dùng luồng).
3. Bản máy tính: Godot → Project → Export → Linux / Windows, nén từng tệp, tải lên cùng trang (đánh dấu nền tảng tương ứng).
4. Mục Content: đánh dấu nội dung người lớn (18+), ghi rõ có rượu bia, nợ nần, bạo lực gia đình, không có nội dung tình dục.
5. Để thử trước, đặt Visibility là **Draft** hoặc **Restricted** (chỉ người có link). Chỉ chuyển sang Public khi anh muốn.
6. AI trên itch.io: trang itch không có khả năng `sample` của Claude, nên cần máy chủ trung gian (xem `server/README.md`) và đặt `window.CT_PROXY_URL` trong `web/shell.html` trước khi xuất bản. Không có máy chủ thì game vẫn chơi được với câu viết sẵn.
