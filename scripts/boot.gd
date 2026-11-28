extends Node

## Loads a downloaded game pack before any other autoload or scene runs.
## Keep this file tiny. A new APK is required to change the loader itself.

const PACK_PATH := "user://update.pck"
const META_PATH := "user://update.meta.json"


func _init() -> void:
	if not FileAccess.file_exists(PACK_PATH):
		return
	if FileAccess.file_exists(META_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			var want := str((parsed as Dictionary).get("sha256", ""))
			if want != "" and FileAccess.get_sha256(PACK_PATH) != want:
				DirAccess.remove_absolute(PACK_PATH)
				DirAccess.remove_absolute(META_PATH)
				return
	ProjectSettings.load_resource_pack(PACK_PATH, true)
