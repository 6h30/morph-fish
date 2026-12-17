extends Node
## Ngôn ngữ (autoload "Lang"). Chữ gốc trong code là tiếng Việt và cũng là khóa dịch.
## Máy đặt tiếng Việt thì hiện tiếng Việt, còn lại hiện tiếng Anh; người chơi đổi được ở menu.

const EN := {
	# Loài cá
	"Tép": "Shrimp", "Cá bống": "Goby", "Cá điện": "Electric fish", "Cá nóc": "Pufferfish",
	"Cá vược": "Bass", "Mực": "Squid", "Cá thu": "Mackerel", "Cá mập": "Shark",
	"Cá lồng đèn": "Anglerfish", "Mực khổng lồ": "Giant squid", "Cá mập khổng lồ": "Giant shark",
	# Gen
	"Búng tép": "Shrimp flick", "Vảy trơn": "Slick scales", "Hàm rộng": "Wide jaw",
	"Dạ dày bền": "Iron stomach", "Giáp sần": "Rough armor", "Giật điện": "Zap",
	"Phồng gai": "Spike puff", "Phun mực": "Ink cloud",
	"Bấm để lao vút một đoạn ngắn": "Tap to dash a short way",
	"Bơi nhanh hơn 12%": "Swim 12% faster",
	"Ăn được cả cá chỉ nhỏ hơn mình một chút": "Eat fish only slightly smaller",
	"Đói chậm hơn 35%": "Get hungry 35% slower",
	"Tự chống một cú đớp chí mạng, 25 giây mới hồi": "Blocks one deadly bite (every 25 s)",
	"Bấm để làm choáng cá xung quanh 2,5 giây": "Tap to stun nearby fish for 2.5 s",
	"Bấm để phồng to 3 giây, đổi lại bơi chậm": "Tap: puff up for 3 s, but swim slower",
	"Bấm để phun màn mực, cá săn không thấy bạn trong đó": "Tap: hide from hunters in ink",
	"Nhận gen: %s": "Gene gained: %s",
	"Gen mới: %s": "New gene: %s",
	"Chạm ô gen muốn thay": "Tap the gene to replace",
	"Chạm để nhận": "Tap to take it",
	"Chạm để chọn ô thay": "Tap to choose a slot",
	# Màn và vùng nước
	"Vịnh nắng": "Sunny Bay", "Rạn san hô": "Coral Reef", "Hoàng hôn": "Twilight",
	"Biển tối": "Dark Sea", "Hang mực": "Squid Cave", "Vực thẳm": "The Abyss",
	"Vùng nắng": "Sunlit Zone",
	"Lớn đến cỡ %d": "Grow to size %d",
	"Ăn %d con cá": "Eat %d fish",
	"Hạ %s": "Defeat the %s",
	# Trong ván
	"%s sắp tuyệt chủng!": "%s is nearly extinct!",
	"%s đã tuyệt chủng!": "%s is extinct!",
	"%s xuất hiện!": "%s appears!",
	"Màn %d: %s": "Level %d: %s",
	"Sâu %d m  ·  Cỡ %d": "Depth %d m  ·  Size %d",
	"Xuống đáy, hạ vua biển": "Dive deep, beat the sea king",
	"Mục tiêu: cỡ %d / %d": "Goal: size %d / %d",
	"Mục tiêu: ăn %d / %d": "Goal: eat %d / %d",
	"Mục tiêu: hạ %s": "Goal: defeat the %s",
	"Hoàn thành màn %d!": "Level %d complete!",
	"Hoàn thành!": "Complete!",
	"Hạ gục %s!": "%s defeated!",
	"Chiến thắng! Bạn đã nuốt vua biển!": "Victory! You ate the sea king!",
	"Đói quá rồi!": "You starved!",
	"Bị cá lớn ăn mất!": "A bigger fish ate you!",
	"Chơi lại": "Retry", "Màn tiếp": "Next level", "Tiếp tục": "Resume", "Về menu": "Main menu",
	"Âm thanh: TẮT": "Sound: OFF", "Âm thanh: BẬT": "Sound: ON",
	"Chạm và kéo ngón tay để bơi": "Touch and drag to swim",
	"Viền XANH: ăn được.  Dấu ! đỏ: chạy đi!": "GREEN outline: food.  Red ! : run!",
	"Thanh cam là độ no. Hết thanh là chết đói, hãy ăn tiếp!": "The orange bar is food. Keep eating or you starve!",
	"\n\nChạm để về màn hình chính": "\n\nTap to return to the menu",
	"\nSao thêm: combo x%d · dưới %d giây": "\nBonus stars: combo x%d · under %d s",
	"%s%s\n\nCỡ %d · sâu %d m\nĐã ăn %d · combo cao nhất x%d\n\n+%d điểm tiến hóa%s": "%s%s\n\nSize %d · depth %d m\nEaten %d · best combo x%d\n\n+%d evolution points%s",
	# Nhiệm vụ ngày, quà, sổ cá
	"Ăn %d con tép": "Eat %d shrimp", "Ăn %d con cá bống": "Eat %d gobies",
	"Ăn %d con cá nóc": "Eat %d pufferfish", "Đạt combo x%d": "Reach combo x%d",
	"Thắng %d màn": "Win %d levels", "Nhận %d gen": "Take %d genes",
	"Loài mới trong sổ: %s": "New in your book: %s",
	"Xong nhiệm vụ ngày! +%d điểm": "Daily mission done! +%d pts",
	"Còn %d con nữa là qua màn!": "Only %d more fish to win!",
	"Còn %d cỡ nữa là qua màn!": "Only %d more size to win!",
	"Lớn thêm rồi quay lại hạ nó!": "Grow bigger and take it down!",
	"\nThưởng nhiệm vụ: +%d": "\nMission bonus: +%d",
	"NHIỆM VỤ %d/3": "MISSIONS %d/3", "SỔ CÁ": "FISH BOOK", "Sổ cá": "Fish book",
	"Nhiệm vụ hôm nay": "Today's missions",
	"Mỗi nhiệm vụ +%d điểm. Mai có bộ mới.": "Each mission +%d pts. New ones tomorrow.",
	"Đã xong": "Done",
	"Đã gặp %d / %d loài. Loài mới +%d điểm.": "Found %d / %d species. New species +%d pts.",
	"Đã ăn %d": "Eaten %d", "Sâu từ %d m": "From %d m",
	"Quà hôm nay": "Daily gift", "Ngày %d": "Day %d", "Nhận +%d điểm": "Claim +%d pts",
	"Lỡ một ngày cũng không mất bậc.": "Missing a day never resets it.",
	# Màn 7-12, thử thách tuần, màu cá, Giáng Sinh
	"Rong xanh": "Kelp Forest", "Bãi cá vàng": "Golden Shoal", "Khu bảo tồn": "Sanctuary",
	"Đêm đói": "Hungry Night", "Dòng vàng": "Gold Current", "Vườn mực": "Squid Garden",
	"Tuần đói gấp đôi": "Double hunger week", "Tuần biển tép": "Shrimp sea week",
	"Tuần không gen": "No genes week", "Tuần săn cá mập": "Shark hunt week",
	"Sống sót %d giây": "Survive %d seconds", "Bắt %d cá vàng": "Catch %d golden fish",
	"Ăn %d con, chừa %s": "Eat %d, spare the %s",
	"Sống sót: còn %d giây": "Survive: %d s left", "Cá vàng: %d / %d": "Golden fish: %d / %d",
	"Ăn %d / %d · %s: %d / %d": "Eat %d / %d · %s: %d / %d",
	"Hoàn thành thử thách tuần!": "Weekly challenge complete!",
	"\nThưởng tuần này đã vào túi!": "\nThis week's reward is yours!",
	"Bạn đã ăn quá nhiều loài cần giữ!": "You ate too many protected fish!",
	"Bắt được cá vàng! %d / %d": "Golden fish caught! %d / %d",
	"Đừng ăn %s! %d / %d": "Spare the %s! %d / %d",
	"Chỉ còn %d giây nữa thôi!": "Only %d more seconds!",
	"Còn %d cá vàng nữa là qua màn!": "Only %d golden fish to go!",
	"\nSao thêm: combo x%d · ăn %d con": "\nBonus stars: combo x%d · eat %d fish",
	"Màn %d–%d": "Levels %d–%d", "THỬ THÁCH TUẦN": "WEEKLY", "MÀU CÁ": "COLORS",
	"Thử thách tuần": "Weekly challenge", "Kỷ lục tuần này: ăn %d con": "Best this week: %d fish",
	"Đã nhận thưởng tuần này": "Reward claimed this week",
	"Thưởng %d điểm (mỗi tuần một lần)": "Reward: %d pts (once a week)", "BẮT ĐẦU": "START",
	"Màu cá": "Fish colors", "Cam gốc": "Classic orange", "Hồng san hô": "Coral pink",
	"Xanh ngọc": "Mint", "Xanh biển": "Ocean blue", "Tím đêm": "Night purple",
	"Vàng ròng": "Pure gold", "Đỏ Giáng Sinh": "Christmas red",
	"ĐANG DÙNG": "IN USE", "Đã có": "Owned", "Quà Giáng Sinh": "Xmas reward",
	"GIÁNG SINH: %d hộp quà": "CHRISTMAS: %d gifts", "Giáng Sinh": "Christmas",
	"Bơi vào hộp quà trôi trong mọi màn để nhặt. Sự kiện kéo dài đến hết ngày 5/1.": "Swim into drifting gift boxes in any level. The event runs through January 5.",
	"Đã nhặt: %d hộp": "Collected: %d gifts", "%d hộp: +%d điểm": "%d gifts: +%d pts",
	"và màu cá Đỏ Giáng Sinh": "and the Christmas red color",
	"Quà Giáng Sinh! +%d": "Christmas gift! +%d",
	# Xếp hạng, nhắc, quảng cáo tự chọn
	"XẾP HẠNG": "RANKS", "QUYỀN RIÊNG TƯ": "PRIVACY", "NHẮC: BẬT": "REMIND: ON", "NHẮC: TẮT": "REMIND: OFF",
	"Quà hôm nay và nhiệm vụ mới đang chờ bạn!": "Your daily gift and new missions are waiting!",
	"Đàn cá nhớ bạn. Bơi một ván nhé?": "The fish miss you. One more swim?",
	"Xem video để hồi sinh": "Watch a video to revive", "Thôi, xem kết quả": "No thanks",
	"Bơi tiếp nào!": "Keep swimming!",
	"Xem video: thêm %d điểm": "Watch a video: +%d pts", "Đã nhận thêm %d điểm": "Got +%d pts",
	# Menu
	"Chọn màn": "Levels", "← Quay lại": "← Back", "Lặn vô tận": "Endless dive",
	"Qua màn 2 để mở": "Beat level 2 to unlock", "Qua màn %d để mở": "Beat level %d to unlock",
	"Điểm tiến hóa: %d": "Evolution points: %d",
	"BƠI!  Màn %d": "SWIM!  Level %d",
	"TIẾN HÓA": "EVOLVE", "CÁC MÀN": "LEVELS", "Tiến hóa": "Evolution",
	"Cá to hơn": "Bigger fish", "Đói chậm": "Less hungry", "Ô gen 4": "4th gene slot",
	"Gen xuất phát": "Starting gene",
	"Ăn cá mang gen trong màn để mở khóa": "Eat gene fish in a level to unlock",
	"TỐI ĐA": "MAX", "%d điểm": "%d pts", "ĐÃ CHỌN": "PICKED",
}


func _ready() -> void:
	var en := Translation.new()
	en.locale = "en"
	for k: String in EN:
		en.add_message(k, EN[k])
	TranslationServer.add_translation(en)
	var code: String = Save.lang
	for a in OS.get_cmdline_user_args():  # debug: --lang=vi|en
		if a.begins_with("--lang="):
			code = a.substr(7)
	if code == "":
		code = "vi" if OS.get_locale_language() == "vi" else "en"
	TranslationServer.set_locale(code)


func is_english() -> bool:
	return TranslationServer.get_locale().begins_with("en")


## Đổi ngôn ngữ và nhớ lựa chọn.
func toggle() -> void:
	Save.lang = "vi" if is_english() else "en"
	TranslationServer.set_locale(Save.lang)
	Save.save_data()
