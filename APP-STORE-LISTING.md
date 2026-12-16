# Morph Fish: nội dung điền ở App Store Connect

## Thông tin app
- Tên (tối đa 30 ký tự): `Morph Fish: Cá lớn nuốt cá bé`
- Phụ đề (tối đa 30): `Ăn gì tiến hóa nấy`
- Bundle ID: `app.morphfish.ios` · SKU: `morphfish1`
- Ngôn ngữ chính: Tiếng Việt (game hiện chỉ có tiếng Việt)
- Danh mục: Trò chơi → Phiêu lưu hành động (phụ: Arcade)
- Giá: Miễn phí. Không mua trong app, không quảng cáo.
- Thiết bị: chỉ iPhone, màn dọc

## Văn bản quảng bá (tối đa 170)
Cá bé lặn xuống biển sâu: ăn, lớn, lấy gen của con mồi, hạ boss. Chơi một mình, không cần mạng, không quảng cáo.

## Mô tả
Bạn là một chú cá nhỏ giữa đại dương. Ăn cá bé hơn để lớn lên, tránh cá lớn hơn, và đừng để bụng đói.

ĂN GÌ THÀNH NẤY
Ăn cá mang gen để có khả năng của nó: búng mình như tép, phóng điện, phun mực, phồng gai, hàm rộng và nhiều hơn nữa.

TO CHƯA CHẮC ĐÃ MẠNH
Càng to càng chậm và nhanh đói. Con cá nhỏ biết dùng gen vẫn thoát được kẻ săn.

BIỂN CÓ TRÍ NHỚ
Ăn quá tay một loài thì loài đó biến mất, kéo theo cả những con săn nó.

- 6 màn từ vịnh nắng đến vực thẳm, 3 boss
- Chế độ lặn vô tận
- Combo ăn liên tiếp, 3 sao mỗi màn
- Nâng cấp vĩnh viễn bằng điểm tiến hóa
- Chơi bằng một ngón tay, không cần mạng

## Từ khóa (tối đa 100 ký tự)
`cá lớn nuốt cá bé,cá ăn cá,game cá,biển,tiến hóa,sinh tồn,boss,offline,fish,evolve`

## URL
- Chính sách quyền riêng tư: địa chỉ GitHub Pages của `privacy.html`
- Hỗ trợ: trang repo hoặc trang cá nhân của bạn

## Khai báo (bạn tự xác nhận khi điền)
- Quyền riêng tư app: "Không thu thập dữ liệu"
- Mã hóa: không dùng mã hóa không được miễn trừ (đã đặt sẵn trong Info.plist)
- Độ tuổi: trả lời bộ câu hỏi; chỉ có bạo lực hoạt hình rất nhẹ (cá ăn cá)
- Quảng cáo: không

## Ghi chú cho người duyệt
Single-player offline game. No account, no login, no ads, no in-app purchases. The interface is in Vietnamese. Tap "BƠI!" to play, drag anywhere to swim; eat fish with a green outline and avoid fish with a red outline.

## Ảnh chụp (iPhone 6.9"/6.7", 1290×2796)
`store/ios/` 1_play → 5_evolve, tải theo thứ tự.

## Bản tiếng Anh (thêm ngôn ngữ English (U.S.) ở App Store Connect)
- Name: `Morph Fish: Eat and Evolve`
- Subtitle: `Big fish eat small fish`
- Keywords: `fish eat fish,big fish,feeding,ocean,evolution,survival,boss,offline,shark,grow,arcade`

### Promotional text
Dive deep as a tiny fish: eat, grow, steal your prey's genes and beat the bosses. Solo, offline, no ads.

### Description
You are a tiny fish in a big ocean. Eat smaller fish to grow, stay away from bigger ones, and don't go hungry.

YOU ARE WHAT YOU EAT
Eat gene fish to gain their powers: dash like a shrimp, zap, spray ink, puff up your spikes, open a wider jaw and more.

BIGGER IS NOT ALWAYS STRONGER
The bigger you get, the slower you swim and the faster you starve. A small fish with the right genes can still escape.

THE SEA REMEMBERS
Eat too much of one species and it disappears, along with the hunters that fed on it.

- 6 levels from Sunny Bay to The Abyss, 3 bosses
- Endless dive mode
- Eating combos, 3 stars per level
- Permanent upgrades with evolution points
- One-finger controls, plays offline

Dùng bản này cùng build có tiếng Anh trong game (build 3 trở lên). Chưa có ảnh chụp tiếng Anh: nếu để trống, App Store dùng ảnh tiếng Việt.
Ghi chú cho người duyệt khi gửi build đó: Single-player offline game. No account, no login, no ads, no in-app purchases. The interface is in English or Vietnamese (follows the device language; switch with the VI/EN button on the home screen). Tap "SWIM!" to play, drag anywhere to swim; eat fish with a green outline and avoid fish with a red outline.

## Bản 1.0.2: thêm iPad (chuẩn bị 2026-12-16, CHƯA gửi Apple)
- `export_presets.cfg`: `targeted_device_family=2` (iPhone + iPad, Xcode ra `TARGETED_DEVICE_FAMILY = "1,2"`). Info.plist tự có `UIRequiresFullScreen`, chỉ màn dọc, nên không phải làm đủ 4 hướng.
- `scripts/menu.gd`: màn rộng hơn 720 thì nội dung giữ ở giữa. iPhone không đổi.
- Ảnh iPad 13" (2064×2752): `store/ipad_13/en/` và `store/ipad_13/vi/`, 5 ảnh mỗi bộ, chụp bằng `tools/capture.tscn -- --size=2064x2752 --view=960x1280 --lang=en|vi` với bản lưu mẫu (đã trả lại bản lưu thật).
- Còn lại: build mới số ≥5 (`1.0.2`) qua workflow iOS release, thử trên iPad thật, tạo phiên bản 1.0.2 trong App Store Connect, tải ảnh iPad, gắn build, gửi duyệt khi người dùng bảo.
