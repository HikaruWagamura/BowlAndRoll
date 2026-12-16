extends SceneTree

const ClubRating := preload("res://scripts/club_rating.gd")

## godot --headless --path . --script res://scripts/rating_check.gd


func _init() -> void:
	var fresh := ClubRating.line(0, 0)
	if not fresh.contains("1000") or not fresh.contains("BASE"):
		push_error("a new player should show the base rating, got %s" % fresh)
		quit(1)
		return
	if ClubRating.line(ClubRating.START, 0) != fresh:
		push_error("zero games always shows the base, even if a rating was stored")
		quit(1)
		return
	if ClubRating.ai_rating(1) != ClubRating.START:
		push_error("the medium club player is the base rating")
		quit(1)
		return
	var even := ClubRating.delta(1000, 1000, true, true)
	if even != 16:
		push_error("an even live win should be +16, got %d" % even)
		quit(1)
		return
	var drop := ClubRating.delta(1000, 1000, false, true)
	if drop != -16:
		push_error("an even live loss should be -16, got %d" % drop)
		quit(1)
		return
	var up := ClubRating.apply(1000, 1000, true, false)
	if up != 1008:
		push_error("an even club win should land on 1008, got %d" % up)
		quit(1)
		return
	if ClubRating.division_name(ClubRating.START) != "Vice":
		push_error("1000 is the Vice division")
		quit(1)
		return
	print("RATING CHECK ok")
	quit(0)
