class_name SpecialBowls
extends RefCounted

## Configurable special-bowl abilities. Lawn match and the disc read this.

const EXPLODE_RADIUS := 1.85
const EXPLODE_FORCE := 4.6
const EXPLODE_MAX := 1.35
const SPEED_SEND := 2.35
const SPEED_KNOCK := 1.75
const PHANTOM_CURL := 1.72
const MAGNET_RADIUS := 2.40
const MAGNET_PULL := 0.55
const MAGNET_MAX := 0.85
const FREEZE_JACK := false
const PRECISION_WANT := 0.28


static func ids() -> PackedStringArray:
	return PackedStringArray(["explode", "precision", "speed", "phantom", "magnet", "freeze"])


static func valid(ident: String) -> bool:
	return ident in ids()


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
