class_name Commentary
extends Node

## Retired. Scott's showtime / great / winner clips are gone.
## Match voice is the 300-clip Announcer bank. HUD shouts still flash.


func has_line(_key: String) -> bool:
	return false


func can_say(_key: String) -> bool:
	return false


func is_talking() -> bool:
	return false


func last_said() -> String:
	return ""


func say(_key: String, _force: bool = false) -> bool:
	return false
