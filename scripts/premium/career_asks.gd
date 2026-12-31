extends RefCounted

## The captain asks for one thing each match night. Get it done and the club
## pays, win or lose. The ask is fixed by the year and week, so leaving the
## game and coming back does not change it.

const GOLD := 60
const LIST := [
	{"id": "toucher", "title": "Get one toucher tonight"},
	{"id": "close", "title": "Rest a bowl inside half a metre"},
	{"id": "margin", "title": "Win by three shots or more"},
	{"id": "tight", "title": "Hold them to six shots or fewer"},
	{"id": "big_end", "title": "Take three shots in one end"},
]


static func of(season: Dictionary, fixture: Dictionary) -> Dictionary:
	var at := int(season.get("year", 1)) * 3 + int(fixture.get("week", 0)) * 2 + int(fixture.get("week", 0)) / 5
	return LIST[at % LIST.size()]


static func met(ident: String, night: Dictionary) -> bool:
	var you := int(night.get("you", 0))
	var them := int(night.get("them", 0))
	match ident:
		"toucher":
			return int(night.get("touchers", 0)) > 0
		"close":
			var best := float(night.get("closest", -1.0))
			return best >= 0.0 and best <= 0.5
		"margin":
			return you - them >= 3
		"tight":
			return them <= 6
		"big_end":
			return int(night.get("best_end", 0)) >= 3
	return false
