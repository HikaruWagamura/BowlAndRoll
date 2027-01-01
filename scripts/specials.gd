class_name SpecialBowls
extends RefCounted

## Configurable special-bowl abilities. Lawn match and the disc read this.

const EXPLODE_RADIUS := 3.4
const EXPLODE_FORCE := 12.0
const EXPLODE_MAX := 1.1
## Eight times a full fire delivery. Faster than that skips the bowls it
## is meant to smash. The knock is what sends the head flying.
const SPEED_SEND := 8.0
const SPEED_KNOCK := 12.0
const PHANTOM_CURL := 1.72
const MAGNET_RADIUS := 2.40
const MAGNET_PULL := 0.55
const MAGNET_MAX := 0.85
const FREEZE_JACK := false
## Aims to stop this far in front of the jack, close but not moving it.
const PRECISION_SHORT := 0.38


static func ids() -> PackedStringArray:
	return PackedStringArray(["explode", "precision", "speed", "phantom", "magnet", "freeze"])


static func valid(ident: String) -> bool:
	return ident in ids()


static func look(ident: String) -> Dictionary:
	match ident:
		"gold":
			return {"body": Color("#E89A18"), "band": Color("#FFE7A6"), "emit": Color("#FFB41E"), "metal": 0.70, "beat": 0.9}
		"explode":
			return {"body": Color("#C41018"), "band": Color("#1A1208"), "emit": Color("#FF6A14"), "metal": 0.42, "beat": 0.55}
		"precision":
			return {"body": Color("#5AD4EA"), "band": Color("#C8D2E0"), "emit": Color("#4CE6FF"), "metal": 0.55, "beat": 0.5}
		"speed":
			return {"body": Color("#E85A12"), "band": Color("#E12A32"), "emit": Color("#FFB020"), "metal": 0.38, "beat": 1.3}
		"phantom":
			return {"body": Color("#4A1A88"), "band": Color("#7A3DFF"), "emit": Color("#A060FF"), "metal": 0.62, "beat": 0.3}
		"magnet":
			return {"body": Color("#D4A017"), "band": Color("#F4F7FF"), "emit": Color("#FFB52A"), "metal": 0.72, "beat": 0.8}
		"freeze":
			return {"body": Color("#9BE7FF"), "band": Color("#F4F7FF"), "emit": Color("#8EE4FF"), "metal": 0.48, "beat": 0.25}
		_:
			return {}


static func apply_send(disc, ident: String) -> void:
	if disc == null:
		return
	disc.special = ident
	disc.special_speed = SPEED_SEND if ident == "speed" else 1.0
	disc.special_knock = SPEED_KNOCK if ident == "speed" else 1.0
	disc.special_curl = PHANTOM_CURL if ident == "phantom" else 1.0
	disc.explode_armed = ident == "explode"
	disc.magnet_armed = ident == "magnet"
	disc.freeze_armed = ident == "freeze"
	if disc.has_method("paint_special"):
		disc.paint_special(ident)


static func clear(disc) -> void:
	if disc == null:
		return
	disc.special = ""
	disc.special_speed = 1.0
	disc.special_knock = 1.0
	disc.special_curl = 1.0
	disc.explode_armed = false
	disc.magnet_armed = false
	disc.freeze_armed = false
	if disc.has_method("paint_special"):
		disc.paint_special("")
