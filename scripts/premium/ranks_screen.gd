extends "res://scripts/premium/screen.gd"

## All ten ranks, best at the top, with yours picked out.


func build() -> void:
	backdrop("scenes/hall.webp", -60.0, 500.0).modulate = Color(0.75, 0.75, 0.78)
	Kit.fade(self, 0, 90, W, 350.0 * W / 390.0, Color(Kit.NIGHT, 0), Kit.NIGHT)
	var rating: int = menu.ranked.rating()
	var mine := Ranked.tier_index(rating)
	var ladder: Array = Ranked.ClubRating.DIVISIONS
	var tall := 20.0
	for i in ladder.size():
		tall += _tall(i, mine, ladder.size()) + 10.0
	column()
	head("The ten ranks", "New players start at 1000", menu._show.bind("rank_home"))
	var content := scroll_area(T + 72.0, B, tall + 14.0)
	var y := 12.0
	for i in range(ladder.size() - 1, -1, -1):
		var h := _tall(i, mine, ladder.size())
		var ident: String = Ranked.TIERS[i]
		var line := Kit.area(content, 12, y, 366, h)
		if i == mine:
			Kit.plate(line, "ring_gold", 0, 0, 366, h)
		Kit.plate(line, "tier_%s" % ident, 0, 0, 366, h)
		var side := h + 18.0
		Kit.crest(line, ident, 60.0 - side * 0.5, -9, side)
		var low := int(ladder[i]["min"])
		var span := "Under %d" % int(ladder[1]["min"])
		if i == ladder.size() - 1:
			span = "%d and up" % low
		elif i > 0:
			span = "%d to %d" % [low, int(ladder[i + 1]["min"]) - 1]
		Kit.text(line, str(ladder[i]["name"]), 126, h * 0.5 - 27.0, 170, 30, 25 if i == ladder.size() - 1 else 21)
		Kit.text(line, span, 126, h * 0.5 + 3.0, 170, 22, 14, Kit.WHITE, "bold")
		if i == mine:
			Kit.bowl(line, your_bowl(), 306, h * 0.5 - 36.0, 44)
			Kit.text(line, str(rating), 292, h * 0.5 + 12.0, 72, 22, 15, Kit.GOLD, "black", HORIZONTAL_ALIGNMENT_CENTER)
		y += h + 10.0
	scroll_ready()


func _tall(i: int, mine: int, count: int) -> float:
	if i == count - 1:
		return 104.0
	return 92.0 if i == mine else 84.0
