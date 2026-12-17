#!/usr/bin/env bash
# Tải đúng phiên bản các plugin iOS (kiểm mã băm), gắn vào dự án trước khi xuất Xcode.
# Chạy trên máy build của GitHub; tệp plugin không nằm trong repo vì quá nặng.
set -euo pipefail
GAP_TAG=build-2d9c470e5ad3cddf49bc35f18a3defcd60f30a40
GAP_ZIP=GodotApplePlugins-addons-2d9c470e5ad3cddf49bc35f18a3defcd60f30a40.zip
NOTIF_ZIP=NotificationSchedulerPlugin-iOS-v6.0.zip
ADMOB_ZIP=poing-godot-admob-v5.1.0.zip
ADMOB_IOS_ZIP=ios-template-v4.7.2.zip
ROOT="$PWD"
TMP="$(mktemp -d)"
GH=https://github.com
curl -sSfL -o "$TMP/$GAP_ZIP" "$GH/xibbon/GodotApplePlugins/releases/download/$GAP_TAG/$GAP_ZIP"
curl -sSfL -o "$TMP/$NOTIF_ZIP" "$GH/godot-mobile-plugins/godot-notification-scheduler/releases/download/v6.0/$NOTIF_ZIP"
curl -sSfL -o "$TMP/$ADMOB_ZIP" "$GH/poingstudios/godot-admob-plugin/releases/download/v5.1.0/$ADMOB_ZIP"
curl -sSfL -o "$TMP/$ADMOB_IOS_ZIP" "$GH/poingstudios/godot-admob-plugin/releases/download/v5.1.0/$ADMOB_IOS_ZIP"
(cd "$TMP" && shasum -a 256 -c "$ROOT/tools/ci/plugins.sha256")

mkdir -p addons ios/plugins "$TMP/gap" "$TMP/notif" "$TMP/admob"
# Game Center: chỉ cần hai thư mục (GDExtension, không cần bật trong editor)
unzip -q "$TMP/$GAP_ZIP" -d "$TMP/gap"
cp -R "$TMP/gap/dist/addons/GodotApplePluginsGameCenter" "$TMP/gap/dist/addons/GodotApplePluginsRuntime" addons/
test -d addons/GodotApplePluginsGameCenter/bin/GodotApplePluginsGameCenter.xcframework
test -d addons/GodotApplePluginsRuntime/bin/SwiftGodotRuntime.xcframework

# Thông báo: chỉ lấy thư viện gốc, khai các khung hệ thống ngay trong .gdip (game gọi thẳng singleton)
unzip -q "$TMP/$NOTIF_ZIP" -d "$TMP/notif"
cp -R "$TMP/notif/res/ios/plugins/." ios/plugins/
sed -i.bak 's|^system=\[\]|system=["Foundation.framework", "UIKit.framework", "UserNotifications.framework", "AudioToolbox.framework"]|; s|^linker_flags=\[\]|linker_flags=["-ObjC"]|' ios/plugins/NotificationSchedulerPlugin.gdip
rm ios/plugins/NotificationSchedulerPlugin.gdip.bak

# AdMob: addon + thư viện iOS; tạo sẵn package.gd để addon không tự tải thêm gì khi chạy headless
unzip -q "$TMP/$ADMOB_ZIP" -d "$TMP/admob"
cp -R "$TMP/admob/poing-godot-admob/addons/admob" addons/admob
rm -rf addons/admob/gdscript/sample addons/admob/internal/sample_registry.gd addons/admob/csharp
mkdir -p addons/admob/ios/bin addons/admob/android/bin
unzip -q "$TMP/$ADMOB_IOS_ZIP" 'ads/*' -d addons/admob/ios/bin
echo 'const VERSION := "v5.1.0"' > addons/admob/ios/bin/package.gd
echo 'const VERSION := "v5.1.0"' > addons/admob/android/bin/package.gd

# MÃ THỬ của Google; thay bằng App ID AdMob thật trước khi phát hành (cùng REWARDED_UNIT trong services.gd)
printf '\n[admob]\n\ngeneral/ios/app_id="ca-app-pub-3940256099942544~1458002511"\n\n[editor_plugins]\n\nenabled=PackedStringArray("res://addons/admob/plugin.cfg")\n' >> project.godot
python3 - <<'PY'
p = 'export_presets.cfg'
s = open(p, encoding='utf-8').read()
s = s.replace('privacy/user_defaults_access_reasons=1', 'privacy/user_defaults_access_reasons=1\nentitlements/game_center=true\nplugins/NotificationSchedulerPlugin=true')
open(p, 'w', encoding='utf-8').write(s)
PY
echo "iOS plugins added."
