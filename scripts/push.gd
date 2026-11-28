extends Node

## Phone notifications for the club. Android uses the BowlPush plugin.
## iOS uses the small hook compiled into the Xcode app, through user:// files.

signal open_club(event: String, table: String, from_name: String, summary: String)

var enabled := true
var token := ""
var platform := ""
var match_code := ""
var foreground := true
var _net: Node
var _pending: Dictionary = {}
var _plugin: Object


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() == "Android":
		platform = "android"
	elif OS.get_name() == "iOS":
		platform = "ios"
	if Engine.has_singleton("BowlPush"):
		_plugin = Engine.get_singleton("BowlPush")
		if _plugin.has_signal("token_changed"):
			_plugin.connect("token_changed", _on_native_token)
		if _plugin.has_signal("opened"):
			_plugin.connect("opened", _on_native_opened)
		_configure_android()
	_pull_open()
	set_process(platform == "ios" and token == "")


func _process(_delta: float) -> void:
	_poll_ios_state()
	if token != "":
		set_process(false)


func consider(profile) -> void:
	if profile == null:
		return
	enabled = bool(profile.notifications)
	if not enabled:
		_send_prefs()
		return
	if not bool(profile.notifications_asked):
		profile.notifications_asked = true
		profile.save_profile()
		request_permission()
		return
	_pull_token()
	_send_register()


func set_enabled(is_on: bool) -> void:
	enabled = is_on
	_send_prefs()
	if is_on:
		request_permission()


func request_permission() -> void:
	if platform == "android" and _plugin != null and _plugin.has_method("request_permission"):
		_plugin.call("request_permission")
	elif platform == "ios":
		var file := FileAccess.open("user://push_command.json", FileAccess.WRITE)
		if file != null:
			file.store_string("{\"op\":\"register\"}")
		set_process(token == "")
	_pull_token()


func bind_net(net: Node) -> void:
	_net = net
	_send_register()
	_send_presence()


func set_match(code: String) -> void:
	match_code = code.strip_edges().to_upper()
	_send_presence()


func take_pending() -> Dictionary:
	var copy := _pending.duplicate()
	_pending = {}
	return copy


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		foreground = false
		_send_presence()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		foreground = true
		_pull_token()
		_poll_ios_state()
		_pull_open()
		_send_presence()
		_send_register()
		if platform == "ios" and token == "":
			set_process(true)


func _configure_android() -> void:
	if _plugin == null or not _plugin.has_method("configure"):
		return
	var body := _firebase_json()
	if body == "":
		return
	_plugin.call("configure", body)


func _firebase_json() -> String:
	var path := "res://native/firebase/google-services.json"
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_string(path)
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res != null and res.get("data") != null:
			return JSON.stringify(res.data)
	return ""


func _on_native_token(value: String) -> void:
	_remember_token(value)


func _pull_token() -> void:
	if _plugin != null and _plugin.has_method("token"):
		_remember_token(str(_plugin.call("token")))


func _remember_token(value: String) -> void:
	var cleaned := value.strip_edges()
	if cleaned == "" or cleaned == token:
		return
	token = cleaned
	_send_register()


func _send_register() -> void:
	if _net == null or not is_instance_valid(_net) or token == "" or platform == "":
		return
	if _net.has_method("push_register"):
		_net.call("push_register", token, platform, enabled)


func _send_prefs() -> void:
	if _net == null or not is_instance_valid(_net) or not _net.has_method("push_prefs"):
		return
	_net.call("push_prefs", enabled)


func _send_presence() -> void:
	if _net == null or not is_instance_valid(_net) or not _net.has_method("push_presence"):
		return
	_net.call("push_presence", foreground, match_code)


func _pull_open() -> void:
	if _plugin != null and _plugin.has_method("consume_open"):
		var text := str(_plugin.call("consume_open"))
		if text != "":
			_accept_open(text)
	if FileAccess.file_exists("user://push_open.json"):
		var saved := FileAccess.get_file_as_string("user://push_open.json")
		DirAccess.remove_absolute("user://push_open.json")
		if saved != "":
			_accept_open(saved)


func _poll_ios_state() -> void:
	if not FileAccess.file_exists("user://push_state.json"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://push_state.json"))
	if typeof(parsed) == TYPE_DICTIONARY:
		_remember_token(str(parsed.get("token", "")))


func _on_native_opened(text: String) -> void:
	_accept_open(text)
	if _plugin != null and _plugin.has_method("consume_open"):
		_plugin.call("consume_open")


func _accept_open(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var event := str(parsed.get("event", ""))
	var table := str(parsed.get("code", "")).strip_edges().to_upper()
	var from_name := str(parsed.get("from", ""))
	var summary := str(parsed.get("body", ""))
	if event == "" and table == "":
		return
	_pending = {"event": event, "table": table, "from": from_name, "summary": summary}
	open_club.emit(event, table, from_name, summary)
