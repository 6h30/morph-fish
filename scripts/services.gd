extends Node
## Dịch vụ của iOS (autoload "Services"): bảng xếp hạng Game Center, thông báo nhắc, quảng cáo tự chọn.
## Mọi lời gọi đều kiểm tra plugin có mặt không, nên trên máy tính game vẫn chạy bình thường.
## Thử giao diện trên máy tính: --fakeios (giả có Game Center, thông báo và quảng cáo).

const BOARD_DEPTH := "morphfish.depth"  # độ sâu lớn nhất (lặn vô tận)
const BOARD_STARS := "morphfish.stars"  # tổng số sao
# Đơn vị "Morph Fish rewarded" trên AdMob. App ID đi cùng nằm trong tools/ci/add_ios_plugins.sh.
const REWARDED_UNIT := "ca-app-pub-1341731351914043/7968249530"
const ADS_API := "res://addons/admob/gdscript/src/api/"
const UMP_DIR := "res://addons/admob/gdscript/src/ump/"
const NOTIF := "NotificationSchedulerPlugin"

var ad_showing := false  # đang chiếu quảng cáo: game không tự bật bảng tạm dừng
var _fake := OS.get_cmdline_user_args().has("--fakeios")
var _game_center: Object
var _notif: Object
var _ad: Object
var _loader: Object
var _ads_ready := false
var _ump: Variant  # hỏi đồng ý quảng cáo (người chơi ở châu Âu)
var _earned := false
var _done := Callable()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ClassDB.class_exists("GameCenterManager"):
		_game_center = ClassDB.instantiate("GameCenterManager")
		_game_center.connect("authentication_error", func(msg: String) -> void: print("Game Center: ", msg))
		_game_center.call("authenticate")
	if Engine.has_singleton(NOTIF):
		_notif = Engine.get_singleton(NOTIF)
		_notif.call("initialize")
		_notif.connect("post_notifications_permission_granted", func(_n: String) -> void: _schedule())
		_notif.connect("post_notifications_permission_denied", func(_n: String) -> void:
			Save.remind = false
			Save.save_data())
		_schedule()
	if OS.get_name() == "iOS" and ResourceLoader.exists(ADS_API + "MobileAds.gd"):
		_ask_consent()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		_schedule()


# --- Bảng xếp hạng ---------------------------------------------------------

func has_game_center() -> bool:
	return _game_center != null or _fake


func show_leaderboards() -> void:
	if _game_center != null:
		ClassDB.class_call_static("GKGameCenterViewController", "show_type", 4)  # bảng tổng quan


func submit(board_id: String, score: int) -> void:
	if _game_center == null or score <= 0:
		return
	var player: Object = _game_center.get("local_player")
	if player == null or not player.get("is_authenticated"):
		return
	ClassDB.class_call_static("GKLeaderboard", "load_leaderboards", PackedStringArray([board_id]),
		func(boards: Array, error: Variant) -> void:
			if error != null or boards.is_empty():
				print("Game Center: không thấy bảng ", board_id, " ", error)
				return
			boards[0].call("submit_score", score, 0, player, func(err: Variant) -> void:
				if err != null:
					print("Game Center: ", err)))


# --- Thông báo nhắc (người chơi tự bật) ------------------------------------

func has_notifications() -> bool:
	return _notif != null or _fake


func set_reminder(on: bool) -> void:
	Save.remind = on
	Save.save_data()
	if _notif == null:
		return
	if on and not _notif.call("has_post_notifications_permission"):
		_notif.call("request_post_notifications_permission")
	else:
		_schedule()


## Đặt lại hai lời nhắc: sau 1 ngày và 3 ngày không mở game. Mở game thì đếm lại.
func _schedule() -> void:
	if _notif == null:
		return
	for id in [1, 2]:
		_notif.call("cancel", id)
	if not Save.remind or not _notif.call("has_post_notifications_permission"):
		return
	var texts := ["Quà hôm nay và nhiệm vụ mới đang chờ bạn!", "Đàn cá nhớ bạn. Bơi một ván nhé?"]
	for i in 2:
		_notif.call("schedule", {
			&"notification_id": i + 1, &"channel_id": "daily", &"title": "Morph Fish",
			&"content": tr(texts[i]), &"small_icon_name": "ic_default_notification",
			&"delay": 86400 * (1 if i == 0 else 3),
		})


# --- Quảng cáo tự chọn -----------------------------------------------------

func _script_new(path: String) -> Object:
	return load(ADS_API + path).new()


## Hỏi đồng ý trước, rồi mới bật quảng cáo. Ngoài châu Âu thì không hiện bảng nào.
func _ask_consent() -> void:
	_ump = load(UMP_DIR + "api/UserMessagingPlatform.gd")
	var params: Object = load(UMP_DIR + "core/ConsentRequestParameters.gd").new()
	_ump.consent_information.update(params,
		func() -> void:
			var info: Object = _ump.consent_information
			if info.get_consent_status() == 2 and info.get_is_consent_form_available():  # 2 = cần hỏi
				_ump.load_consent_form(
					func(form: Object) -> void: form.show(func(_error: Variant) -> void: _init_ads()),
					func(_error: Variant) -> void: _init_ads())
			else:
				_init_ads(),
		func(_error: Variant) -> void: _init_ads())


## Người chơi được quyền đổi lại lựa chọn quảng cáo (bắt buộc ở châu Âu).
func has_ad_choices() -> bool:
	return _ump != null and _ump.consent_information.get_privacy_options_requirement_status() == 2


func show_ad_choices() -> void:
	if has_ad_choices():
		_ump.show_privacy_options_form(func(_error: Variant) -> void: pass)


func _init_ads() -> void:
	# Chưa trả lời câu hỏi đồng ý thì không tải quảng cáo
	if _ads_ready or _ump.consent_information.get_consent_status() == 2:
		return
	var config := _script_new("core/RequestConfiguration.gd")
	config.max_ad_content_rating = "G"  # trẻ em cũng chơi: chỉ quảng cáo phù hợp mọi lứa tuổi
	var ads: GDScript = load(ADS_API + "MobileAds.gd")
	ads.call("set_request_configuration", config)
	ads.call("initialize")
	_ads_ready = true
	_load_ad()


func _load_ad() -> void:
	if not _ads_ready or _ad != null:
		return
	var callback := _script_new("listeners/RewardedAdLoadCallback.gd")
	callback.on_ad_loaded = func(ad: Object) -> void: _ad = ad
	callback.on_ad_failed_to_load = func(_error: Object) -> void:
		get_tree().create_timer(30.0).timeout.connect(_load_ad)
	_loader = _script_new("RewardedAdLoader.gd")
	_loader.call("load", REWARDED_UNIT, _script_new("core/AdRequest.gd"), callback)


func ad_ready() -> bool:
	return _ad != null or _fake


## Chiếu quảng cáo; `done` nhận true nếu người chơi xem đủ để được thưởng.
func show_ad(done: Callable) -> void:
	if not ad_ready() or ad_showing:
		done.call(false)
		return
	ad_showing = true
	_earned = false
	_done = done
	if _fake:
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			_earned = true
			_ad_closed())
		return
	var content := _script_new("listeners/FullScreenContentCallback.gd")
	content.on_ad_dismissed_full_screen_content = _ad_closed
	content.on_ad_failed_to_show_full_screen_content = func(_error: Object) -> void: _ad_closed()
	_ad.set("full_screen_content_callback", content)
	var reward := _script_new("listeners/OnUserEarnedRewardListener.gd")
	reward.on_user_earned_reward = func(_item: Object) -> void: _earned = true
	AudioServer.set_bus_mute(0, true)
	_ad.call("show", reward)


func _ad_closed() -> void:
	if not ad_showing:
		return
	AudioServer.set_bus_mute(0, false)
	if _ad != null:
		_ad.call("destroy")
		_ad = null
	# Chờ một nhịp: phần thưởng có thể tới ngay sau khi quảng cáo đóng.
	await get_tree().create_timer(0.3).timeout
	ad_showing = false
	_load_ad()
	if _done.is_valid():
		var cb := _done
		_done = Callable()
		cb.call(_earned)
