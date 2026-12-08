extends Node

## Over-the-air game pack. Scripts, art, and audio can land without a new APK.
## A new install is only required when the Godot engine or Android binary changes.

signal status_changed(text: String)
signal ready_to_restart

const VERSION_NAME := "1.5.57"
const VERSION_CODE := 66
const MANIFEST_URLS := [
	"https://bowl-roll-club.fly.dev/ota.json",
	"https://hikaruwagamura.github.io/BowlAndRoll/ota.json",
]
const PACK_PATH := "user://update.pck"
const PART_PATH := "user://update.pck.part"
const META_PATH := "user://update.meta.json"

var status := "Ready"
var notes := ""
var remote: Dictionary = {}
var downloading := false
var restart_needed := false
var http: HTTPRequest
var _manifest_i := 0
var _want_pack := false


func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 180
	http.use_threads = true
	add_child(http)
	http.request_completed.connect(_on_http)
	if _skip_network():
		status = "Updates off in this test"
		return
	if _is_ota_test():
		status_changed.connect(_on_ota_test_status)
	call_deferred("check")


func _is_ota_test() -> bool:
	return OS.get_cmdline_user_args().has("--otatest")


func _on_ota_test_status(text: String) -> void:
	if text.begins_with("Checking") or text.begins_with("Downloading"):
		return
	print("OTA_STATUS %s" % text)
	print("OTA_CODE %d" % current_code())
	print("OTA_REMOTE %d" % int(remote.get("version_code", 0)))
	get_tree().quit()


func current_code() -> int:
	return maxi(VERSION_CODE, int(_read_meta().get("version_code", 0)))


func current_name() -> String:
	var packed := str(_read_meta().get("version", ""))
	return packed if packed != "" else VERSION_NAME


func check() -> void:
	if downloading or http == null:
		return
	_want_pack = false
	_manifest_i = 0
	status = "Checking for update…"
	status_changed.emit(status)
	_request_manifest()


func install() -> void:
	if restart_needed:
		restart()
		return
	if downloading:
		return
	if remote.is_empty():
		check()
		return
	_start_pack()


func restart() -> void:
	OS.set_restart_on_exit(true)
	get_tree().quit()


func _skip_network() -> bool:
	var args := OS.get_cmdline_user_args()
	return args.has("--menutest") or args.has("--layouttest") or args.has("--otadump") or args.has("--callouttest") or args.has("--cuetest") or args.has("--pulltest") or args.has("--clubshot") or args.has("--rangetest") or args.has("--rollshot") or args.has("--hubshot") or args.has("--hudshot")


func _request_manifest() -> void:
	if _manifest_i >= MANIFEST_URLS.size():
		status = "Could not reach the update club"
		status_changed.emit(status)
		return
	http.download_file = ""
	var err := http.request(MANIFEST_URLS[_manifest_i], PackedStringArray([
		"Accept: application/json",
		"User-Agent: BowlRoll/%s" % VERSION_NAME,
	]))
	if err != OK:
		_manifest_i += 1
		_request_manifest()


func _on_http(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _want_pack:
		_want_pack = false
		downloading = false
		set_process(false)
		_finish_pack(result, code)
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_manifest_i += 1
		_request_manifest()
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		_manifest_i += 1
		_request_manifest()
		return
	_apply_manifest(parsed)


func _apply_manifest(data: Dictionary) -> void:
	remote = data
	var remote_code := int(data.get("version_code", 0))
	var min_apk := int(data.get("min_apk", VERSION_CODE))
	notes = str(data.get("notes", ""))
	if remote_code <= 0:
		status = "Update club sent a bad list"
		status_changed.emit(status)
		return
	if min_apk > VERSION_CODE:
		status = "Install Bowl & Roll %s from the new APK" % str(data.get("version", remote_code))
		status_changed.emit(status)
		return
	if remote_code <= current_code():
		status = "You're on %s" % current_name()
		status_changed.emit(status)
		return
	var url := str(data.get("pck_url", "")).strip_edges()
	if url == "":
		status = "You're on %s" % current_name()
		status_changed.emit(status)
		return
	var local_sha := ""
	if FileAccess.file_exists(PACK_PATH):
		local_sha = FileAccess.get_sha256(PACK_PATH)
	if local_sha != "" and local_sha == str(data.get("pck_sha256", "")):
		restart_needed = true
		status = "Restart to play %s" % str(data.get("version", remote_code))
		status_changed.emit(status)
		ready_to_restart.emit()
		return
	status = "Downloading %s…" % str(data.get("version", remote_code))
	status_changed.emit(status)
	_start_pack()


func _start_pack() -> void:
	var url := str(remote.get("pck_url", "")).strip_edges()
	if url == "" or downloading:
		return
	if FileAccess.file_exists(PART_PATH):
		DirAccess.remove_absolute(PART_PATH)
	http.download_file = PART_PATH
	_want_pack = true
	downloading = true
	set_process(true)
	var err := http.request(url, PackedStringArray([
		"Accept: application/octet-stream",
		"User-Agent: BowlRoll/%s" % VERSION_NAME,
	]))
	if err != OK:
		downloading = false
		_want_pack = false
		set_process(false)
		status = "Could not start the download"
		status_changed.emit(status)


func _process(_delta: float) -> void:
	if not downloading or http == null:
		return
	var got := http.get_downloaded_bytes()
	var total := http.get_body_size()
	if total > 0:
		status = "Downloading %d%%" % int(round((float(got) / float(total)) * 100.0))
	else:
		status = "Downloading %d MB" % int(got / 1000000)
	status_changed.emit(status)


func _finish_pack(result: int, code: int) -> void:
	http.download_file = ""
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not FileAccess.file_exists(PART_PATH):
		if FileAccess.file_exists(PART_PATH):
			DirAccess.remove_absolute(PART_PATH)
		status = "Download failed. Try again in Gear."
		status_changed.emit(status)
		return
	var want := str(remote.get("pck_sha256", "")).strip_edges().to_lower()
	var got := FileAccess.get_sha256(PART_PATH).to_lower()
	if want != "" and got != want:
		DirAccess.remove_absolute(PART_PATH)
		status = "Update file did not match. Try again."
		status_changed.emit(status)
		return
	if FileAccess.file_exists(PACK_PATH):
		DirAccess.remove_absolute(PACK_PATH)
	var err := DirAccess.rename_absolute(PART_PATH, PACK_PATH)
	if err != OK:
		status = "Could not save the update"
		status_changed.emit(status)
		return
	_write_meta({
		"version": str(remote.get("version", "")),
		"version_code": int(remote.get("version_code", 0)),
		"sha256": got,
	})
	restart_needed = true
	status = "Restart to play %s" % str(remote.get("version", current_name()))
	if notes != "":
		status = "%s\n%s" % [status, notes]
	status_changed.emit(status)
	ready_to_restart.emit()


func _read_meta() -> Dictionary:
	if not FileAccess.file_exists(META_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


func _write_meta(data: Dictionary) -> void:
	var file := FileAccess.open(META_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data))
