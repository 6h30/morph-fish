# Đưa Morph Fish lên iOS (TestFlight rồi App Store)

Cùng quy trình với Focus aquarium: dựng trên máy macOS của GitHub Actions, không cần Mac.

## Đã làm sẵn
- `export_presets.cfg` có preset `iOS` (bundle `app.morphfish.ios`, iPhone, dọc, iOS 15+). `XXXXXXXXXX` là chỗ trống cho Team ID, workflow tự điền.
- `art/app_icon_1024.png`: icon vuông không trong suốt.
- `.github/workflows/ios-release.yml`: cài Godot, xuất Xcode, ký, tải lên.
- Giao diện chừa chỗ cho tai thỏ / Dynamic Island (`scripts/safe_area.gd`).
- `privacy.html`, `APP-STORE-LISTING.md`, 5 ảnh trong `store/ios/`.

## Việc cần làm theo thứ tự
1. Tạo repo GitHub `6h30/morph-fish` và đẩy thư mục này lên (công khai thì dùng được GitHub Pages miễn phí cho trang chính sách; riêng tư thì phút macOS tính gấp 10).
2. Bật GitHub Pages (Settings → Pages → nhánh `main`) để có `https://6h30.github.io/morph-fish/privacy.html`.
3. **Bạn tự nhập** 4 secret vào repo: `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64` (như bên Focus aquarium).
4. Trong App Store Connect tạo App ID `app.morphfish.ios` và bản ghi app (SKU `morphfish1`).
5. Chạy workflow **iOS release** (version `1.0.0`, build `1`). Lần đầu có thể phải sửa lỗi dựng.
6. Cài qua TestFlight, chơi thử trên iPhone thật.
7. Điền hồ sơ theo `APP-STORE-LISTING.md`, tải ảnh, gắn build, bấm **Add for Review**.

## Lưu ý
- Xuất được dự án Xcode trên Windows để kiểm cấu hình, nhưng chỉ máy macOS mới ra file .ipa.
- Chụp lại ảnh cửa hàng: `godot --path . tools/capture.tscn -- --scene=menu --out=...`
