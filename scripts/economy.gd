class_name ClubEconomy
extends RefCounted

## Gold, diamonds, catalogue. Elo never reads this file.

## Everything the game pays, in one place. Gold is meant to be a grind: the
## whole shop is about 28,000 gold, and five matches a day earn under 20.
## Weekly league prizes are paid by the club server: PRIZES in club/league.mjs.
const Surfaces := preload("res://scripts/premium/surfaces.gd")
const GOLD_PLAY := 1
## On top of GOLD_PLAY, for beating Easy, Medium and Hard.
const GOLD_WIN := [1, 2, 4]
## A live win, plus one for each rank you hold above Vice, up to GOLD_LIVE_RANKS.
const GOLD_LIVE_WIN := 4
const GOLD_LIVE_RANKS := 3
const GOLD_DAY_PLAY := 2
const GOLD_DAY_WIN := 2
const GOLD_DAY_THREE := 4
const GOLD_RANK := 25
const GOLD_ASK := 4
const GOLD_CAREER := {"cup": 4, "win": 2, "draw": 1, "loss": 0, "champion": 20, "promoted": 8}
## The Range pays one gold for every five hundred points, and never more than this.
const RANGE_POINTS := 500
const RANGE_MOST := 2
const GOLD_CRAZY := 1
const CRAZY_MOST := 3
## Rounds of each that pay in a day. You can play on for fun.
const PAID_ROUNDS := 3
## Pins pays like the Range: one gold for every eighty points, two at most.
const PINS_POINTS := 80
const PINS_MOST := 2
## Goes at the Range and at Crazy Bowls, each, every day. After that a go
## costs gold. Matches are always free.
const FREE_GOES := 3
const GO_PRICE := 5
## Painting your own bowl, or putting a photo on it.
const PAINT_GOLD := 600
const PAINT_DIAMONDS := 150
const STARTER_GOLD := 25
const STARTER_DIAMONDS := 12
const STARTER_SPECIAL := 2
const PACK_COUNT := 4

const SPECIALS := [
	{"id": "explode", "name": "EXPLODE", "blurb": "Hits, then blasts every bowl in reach.", "fill": Color("#E12A32"), "ink": Color("#FFF6E8"), "gold": 45, "diamonds": 12, "gold3": 100, "diamonds3": 30},
	{"id": "precision", "name": "PRECISION", "blurb": "Finds a line on the green, tight to the jack.", "fill": Color("#5AD4EA"), "ink": Color("#07101C"), "gold": 120, "diamonds": 35, "gold3": 275, "diamonds3": 80},
	{"id": "speed", "name": "SPEED", "blurb": "Fires through the head and smashes whatever it meets.", "fill": Color("#E85A12"), "ink": Color("#FFF6E8"), "gold": 55, "diamonds": 15, "gold3": 125, "diamonds3": 35},
	{"id": "phantom", "name": "PHANTOM", "blurb": "Takes a bigger curve on the same line.", "fill": Color("#7A3DFF"), "ink": Color("#F4F7FF"), "gold": 65, "diamonds": 18, "gold3": 150, "diamonds3": 40},
	{"id": "magnet", "name": "MAGNET", "blurb": "When it rests, it pulls live bowls toward the jack.", "fill": Color("#D4A017"), "ink": Color("#1A1208"), "gold": 60, "diamonds": 16, "gold3": 135, "diamonds3": 38},
	{"id": "freeze", "name": "FREEZE", "blurb": "Once it sits, it is stone. Nothing moves it.", "fill": Color("#9BE7FF"), "ink": Color("#07101C"), "gold": 70, "diamonds": 20, "gold3": 160, "diamonds3": 45},
]

const GRASS := [
	{"id": "championship", "name": "Championship", "a": Color(0.40, 0.82, 0.20), "b": Color(0.16, 0.60, 0.16), "pattern": 0, "width": 0.46},
	{"id": "emerald", "name": "Deep emerald", "a": Color(0.12, 0.48, 0.22), "b": Color(0.06, 0.28, 0.14), "pattern": 0, "width": 0.52},
	{"id": "summer", "name": "Light summer", "a": Color(0.55, 0.86, 0.28), "b": Color(0.32, 0.68, 0.18), "pattern": 0, "width": 0.40},
	{"id": "forest", "name": "Forest", "a": Color(0.18, 0.42, 0.16), "b": Color(0.10, 0.26, 0.10), "pattern": 0, "width": 0.58},
	{"id": "bluegreen", "name": "Blue green", "a": Color(0.18, 0.58, 0.48), "b": Color(0.10, 0.36, 0.34), "pattern": 0, "width": 0.46},
	{"id": "olive", "name": "Olive", "a": Color(0.48, 0.58, 0.18), "b": Color(0.28, 0.36, 0.10), "pattern": 0, "width": 0.50},
	{"id": "autumn", "name": "Autumn", "a": Color(0.62, 0.52, 0.16), "b": Color(0.36, 0.28, 0.08), "pattern": 0, "width": 0.44},
	{"id": "frost", "name": "Frosted winter", "a": Color(0.55, 0.70, 0.58), "b": Color(0.32, 0.44, 0.38), "pattern": 0, "width": 0.48},
	{"id": "stripe_premium", "name": "Premium stripe", "a": Color(0.38, 0.78, 0.22), "b": Color(0.12, 0.42, 0.14), "pattern": 0, "width": 0.28},
	{"id": "check", "name": "Checkerboard", "a": Color(0.36, 0.72, 0.20), "b": Color(0.14, 0.42, 0.14), "pattern": 1, "width": 1.10},
	{"id": "diagonal", "name": "Diagonal cut", "a": Color(0.42, 0.80, 0.22), "b": Color(0.16, 0.50, 0.16), "pattern": 2, "width": 0.70},
	{"id": "circle", "name": "Circular cut", "a": Color(0.40, 0.76, 0.22), "b": Color(0.18, 0.48, 0.16), "pattern": 3, "width": 1.40},
	{"id": "tournament", "name": "Tournament green", "a": Color(0.28, 0.70, 0.22), "b": Color(0.10, 0.38, 0.14), "pattern": 0, "width": 0.34},
	{"id": "lime", "name": "Lime bowl", "a": Color(0.62, 0.90, 0.22), "b": Color(0.34, 0.62, 0.12), "pattern": 0, "width": 0.42},
	{"id": "moss", "name": "Moss bank", "a": Color(0.24, 0.46, 0.18), "b": Color(0.12, 0.28, 0.10), "pattern": 2, "width": 0.62},
	{"id": "sunfade", "name": "Sun-fade stripes", "a": Color(0.50, 0.84, 0.24), "b": Color(0.72, 0.78, 0.20), "pattern": 0, "width": 0.38},
	{"id": "rye", "name": "Rye mix", "a": Color(0.46, 0.74, 0.24), "b": Color(0.30, 0.48, 0.14), "pattern": 0, "width": 0.54},
	{"id": "dew", "name": "Morning dew", "a": Color(0.42, 0.80, 0.36), "b": Color(0.22, 0.52, 0.28), "pattern": 0, "width": 0.44},
	{"id": "drought", "name": "Dry summer", "a": Color(0.70, 0.72, 0.28), "b": Color(0.46, 0.44, 0.14), "pattern": 2, "width": 0.80},
	{"id": "bronze", "name": "Bronze bank", "a": Color(0.58, 0.48, 0.18), "b": Color(0.32, 0.24, 0.08), "pattern": 0, "width": 0.50},
	{"id": "wide", "name": "Wide county cut", "a": Color(0.34, 0.76, 0.22), "b": Color(0.14, 0.44, 0.14), "pattern": 0, "width": 0.72},
	{"id": "herring", "name": "Herringbone green", "a": Color(0.36, 0.70, 0.22), "b": Color(0.16, 0.42, 0.16), "pattern": 7, "width": 0.62},
	{"id": "diamond_cut", "name": "Diamond cut", "a": Color(0.38, 0.78, 0.24), "b": Color(0.16, 0.46, 0.16), "pattern": 6, "width": 0.90},
	{"id": "club_check", "name": "Club check", "a": Color(0.44, 0.80, 0.22), "b": Color(0.18, 0.48, 0.14), "pattern": 1, "width": 0.82},
]

const CARPETS := [
	{"id": "carpet_blue", "name": "Light blue carpet", "a": Color(0.55, 0.74, 0.92), "b": Color(0.38, 0.56, 0.78), "pattern": 4, "width": 0.18, "pile": 0.70, "pace": 1.10, "gold": 0, "diamonds": 0, "blurb": "Club indoor. Medium pile."},
	{"id": "carpet_navy", "name": "Navy indoor", "a": Color(0.22, 0.34, 0.58), "b": Color(0.14, 0.22, 0.40), "pattern": 4, "width": 0.16, "pile": 0.85, "pace": 1.04, "gold": 280, "diamonds": 70, "blurb": "Darker weave. Fuller pile."},
	{"id": "carpet_ice", "name": "Ice hall", "a": Color(0.72, 0.84, 0.94), "b": Color(0.50, 0.64, 0.80), "pattern": 1, "width": 0.90, "pile": 0.45, "pace": 1.22, "gold": 320, "diamonds": 80, "blurb": "Thin ice check. Fast floor."},
	{"id": "carpet_royal", "name": "Royal indoor", "a": Color(0.28, 0.28, 0.62), "b": Color(0.72, 0.62, 0.22), "pattern": 0, "width": 0.40, "pile": 0.90, "pace": 1.00, "gold": 380, "diamonds": 96, "blurb": "Gold lane on navy. Thick pile."},
	{"id": "carpet_felt", "name": "Fast felt", "a": Color(0.48, 0.70, 0.88), "b": Color(0.34, 0.52, 0.72), "pattern": 5, "width": 0.22, "pile": 0.35, "pace": 1.28, "gold": 400, "diamonds": 104, "blurb": "Thin felt. Quicker than grass."},
	{"id": "carpet_plush", "name": "Plush pile", "a": Color(0.50, 0.68, 0.90), "b": Color(0.32, 0.46, 0.70), "pattern": 4, "width": 0.20, "pile": 1.45, "pace": 0.86, "gold": 420, "diamonds": 110, "blurb": "Deep pile. Slower indoor."},
	{"id": "carpet_stripe", "name": "Lane stripe", "a": Color(0.58, 0.76, 0.94), "b": Color(0.36, 0.50, 0.74), "pattern": 0, "width": 0.32, "pile": 0.60, "pace": 1.14, "gold": 300, "diamonds": 76, "blurb": "Lane lines on a medium carpet."},
	{"id": "carpet_check", "name": "Indoor check", "a": Color(0.42, 0.62, 0.86), "b": Color(0.26, 0.40, 0.64), "pattern": 1, "width": 0.84, "pile": 0.55, "pace": 1.16, "gold": 300, "diamonds": 76, "blurb": "Checker hall. Light pile."},
	{"id": "carpet_herring", "name": "Herringbone", "a": Color(0.46, 0.58, 0.78), "b": Color(0.28, 0.36, 0.54), "pattern": 7, "width": 0.28, "pile": 0.75, "pace": 1.08, "gold": 350, "diamonds": 84, "blurb": "Herringbone weave."},
	{"id": "carpet_diamond", "name": "Diamond weave", "a": Color(0.38, 0.46, 0.72), "b": Color(0.62, 0.54, 0.28), "pattern": 6, "width": 0.70, "pile": 0.80, "pace": 1.06, "gold": 380, "diamonds": 90, "blurb": "Exhibition lozenge."},
	{"id": "carpet_rib", "name": "Ribbed felt", "a": Color(0.60, 0.78, 0.92), "b": Color(0.40, 0.56, 0.74), "pattern": 8, "width": 0.14, "pile": 0.50, "pace": 1.20, "gold": 350, "diamonds": 84, "blurb": "Fine ribs. Fast run."},
	{"id": "carpet_green", "name": "Baize green", "a": Color(0.18, 0.52, 0.32), "b": Color(0.10, 0.32, 0.20), "pattern": 5, "width": 0.24, "pile": 0.65, "pace": 1.12, "gold": 320, "diamonds": 80, "blurb": "Snooker baize, indoor."},
	{"id": "carpet_red", "name": "Tournament red", "a": Color(0.72, 0.22, 0.24), "b": Color(0.42, 0.12, 0.16), "pattern": 4, "width": 0.18, "pile": 0.72, "pace": 1.10, "gold": 400, "diamonds": 100, "blurb": "Match red indoor."},
	{"id": "carpet_charcoal", "name": "Night charcoal", "a": Color(0.22, 0.24, 0.28), "b": Color(0.12, 0.14, 0.18), "pattern": 7, "width": 0.22, "pile": 0.88, "pace": 1.02, "gold": 380, "diamonds": 96, "blurb": "Dark hall, fuller pile."},
	{"id": "carpet_gold", "name": "Exhibition gold", "a": Color(0.82, 0.68, 0.28), "b": Color(0.48, 0.36, 0.14), "pattern": 6, "width": 0.56, "pile": 0.78, "pace": 1.08, "gold": 450, "diamonds": 120, "blurb": "Show-court gold."},
	{"id": "carpet_teal", "name": "Coastal teal", "a": Color(0.18, 0.58, 0.62), "b": Color(0.10, 0.36, 0.42), "pattern": 8, "width": 0.16, "pile": 0.58, "pace": 1.16, "gold": 350, "diamonds": 84, "blurb": "Teal rib. Quick indoor."},
]

const ARENAS := [
	{"id": "club", "name": "Club green", "blurb": "Trees, clubhouse, outdoor green.", "indoor": false, "pace": 1.0, "theme": "club", "gold": 0, "diamonds": 0},
	{"id": "coastal", "name": "Coastal green", "blurb": "Sea backdrop, sand trim, brighter sky.", "indoor": false, "pace": 1.03, "theme": "coast", "gold": 350, "diamonds": 88},
	{"id": "garden", "name": "Garden club", "blurb": "Hedges, flowers, a soft summer sky.", "indoor": false, "pace": 0.98, "theme": "garden", "gold": 300, "diamonds": 76},
	{"id": "stadium", "name": "Championship stadium", "blurb": "Stands, banners, flood-ready.", "indoor": false, "pace": 1.0, "theme": "stadium", "gold": 500, "diamonds": 138},
	{"id": "night", "name": "Night floodlit", "blurb": "Evening sky and lamps. Outdoor green.", "indoor": false, "pace": 1.0, "theme": "night", "gold": 825, "diamonds": 225},
	{"id": "alpine", "name": "Alpine green", "blurb": "Cool hills and pine. Outdoor.", "indoor": false, "pace": 0.97, "theme": "alpine", "gold": 400, "diamonds": 100},
	{"id": "desert", "name": "Desert rink", "blurb": "Warm sky, sand banks, dry air.", "indoor": false, "pace": 1.05, "theme": "desert", "gold": 400, "diamonds": 100},
	{"id": "harbour", "name": "Harbour green", "blurb": "Slate clubhouse on the water.", "indoor": false, "pace": 1.02, "theme": "harbour", "gold": 380, "diamonds": 96},
	{"id": "county", "name": "County ground", "blurb": "Cream brick, formal trim.", "indoor": false, "pace": 1.0, "theme": "county", "gold": 420, "diamonds": 104},
	{"id": "village", "name": "Village green", "blurb": "Warm brick clubhouse, red roof.", "indoor": false, "pace": 0.99, "theme": "village", "gold": 320, "diamonds": 80},
	{"id": "pine_night", "name": "Pine floodlit", "blurb": "Night pines and beams from the lamps. Damp grass, slower run.", "indoor": false, "pace": 0.92, "theme": "pine_night", "gold": 900, "diamonds": 264},
	{"id": "orchard", "name": "Orchard green", "blurb": "Blossom trees and a spring bank. Wide enough for a wide bowl.", "indoor": false, "pace": 1.04, "theme": "orchard", "half": 10.0, "gold": 380, "diamonds": 96},
	{"id": "meadow", "name": "Wide meadow", "blurb": "Timber clubhouse. A wide bowl has room before the ditch.", "indoor": false, "pace": 1.01, "theme": "meadow", "half": 10.0, "gold": 400, "diamonds": 100},
	{"id": "common", "name": "The Common", "blurb": "Open pavilion. Really wide, so wide bowls stay on.", "indoor": false, "pace": 1.0, "theme": "common", "half": 16.0, "gold": 550, "diamonds": 150},
	{"id": "showground", "name": "Showground", "blurb": "Marquee and stands. The ditch is a long way off.", "indoor": false, "pace": 1.02, "theme": "showground", "half": 18.0, "gold": 600, "diamonds": 162},
	{"id": "indoor", "name": "Indoor carpet", "blurb": "Light hall. Carpet speed. No wind or rain.", "indoor": true, "pace": 1.08, "theme": "indoor", "gold": 675, "diamonds": 186},
	{"id": "royal_in", "name": "Royal indoor", "blurb": "Navy and gold hall. No weather.", "indoor": true, "pace": 1.12, "theme": "royal_in", "gold": 975, "diamonds": 300},
	{"id": "gym", "name": "Club gym", "blurb": "Bright indoor court. Faster base. No weather.", "indoor": true, "pace": 1.18, "theme": "gym", "gold": 750, "diamonds": 207},
	{"id": "expo", "name": "Exhibition hall", "blurb": "Dark indoor arena. No weather.", "indoor": true, "pace": 1.10, "theme": "expo", "gold": 825, "diamonds": 225},
	{"id": "night_in", "name": "Night indoor", "blurb": "Mood-lit carpet hall. No weather.", "indoor": true, "pace": 1.06, "theme": "night_in", "gold": 780, "diamonds": 216},
]

const LIGHTS := [
	{"id": "day", "name": "Bright day", "sky": 0.0, "sun": 1.22, "flood": false},
	{"id": "overcast", "name": "Overcast", "sky": 0.35, "sun": 0.72, "flood": false},
	{"id": "sunset", "name": "Golden sunset", "sky": 0.22, "sun": 0.85, "flood": false},
	{"id": "evening", "name": "Evening", "sky": 0.55, "sun": 0.42, "flood": false},
	{"id": "night", "name": "Night", "sky": 0.82, "sun": 0.12, "flood": true},
	{"id": "flood", "name": "Floodlit", "sky": 0.78, "sun": 0.18, "flood": true},
]

const TITLES := [
	{"id": "clubmate", "name": "Club mate", "earn": ""},
	{"id": "precision", "name": "Precision player", "earn": "career_club"},
	{"id": "strategist", "name": "The strategist", "earn": "stolen"},
	{"id": "elite", "name": "Elite bowler", "earn": "wins_50"},
	{"id": "rising", "name": "Rising star", "earn": "wins_25"},
	{"id": "veteran", "name": "Veteran", "earn": "wins_100"},
	{"id": "champion", "name": "Club champion", "earn": "career_club"},
	{"id": "county", "name": "County call", "earn": "career_county"},
	{"id": "country", "name": "Country shirt", "earn": "career_country"},
]

const FRAMES := [
	{"id": "none", "name": "Plain", "color": Color("#F5C84B")},
	{"id": "silver", "name": "Silver", "color": Color("#C8D2E0")},
	{"id": "gold", "name": "Gold", "color": Color("#F5C84B")},
	{"id": "emerald", "name": "Emerald", "color": Color("#2DBE6C")},
	{"id": "sapphire", "name": "Sapphire", "color": Color("#1C6CFF")},
	{"id": "diamond", "name": "Diamond", "color": Color("#F4F7FF")},
]

## The fancy bowls. Looks only: they roll like any other.
const FANCY_SETS := [
	{"id": "blossom", "name": "Cherry Blossom", "blurb": "White blossom on deep pink.", "gold": 600, "diamonds": 150, "rarity": "rare", "kind": "kit_skin", "payload": "blossom"},
	{"id": "leopard", "name": "Leopard", "blurb": "Gold with dark rosettes.", "gold": 600, "diamonds": 150, "rarity": "rare", "kind": "kit_skin", "payload": "leopard"},
	{"id": "zebra", "name": "Zebra", "blurb": "Black and white stripes.", "gold": 600, "diamonds": 150, "rarity": "rare", "kind": "kit_skin", "payload": "zebra"},
	{"id": "tiger", "name": "Tiger", "blurb": "Orange with black stripes.", "gold": 600, "diamonds": 150, "rarity": "rare", "kind": "kit_skin", "payload": "tiger"},
	{"id": "honeycomb", "name": "Honeycomb", "blurb": "Cells of amber honey.", "gold": 600, "diamonds": 150, "rarity": "rare", "kind": "kit_skin", "payload": "honeycomb"},
	{"id": "watermelon", "name": "Watermelon", "blurb": "Green rind, red inside.", "gold": 600, "diamonds": 150, "rarity": "rare", "kind": "kit_skin", "payload": "watermelon"},
	{"id": "candy", "name": "Candy Swirl", "blurb": "Red and white twist.", "gold": 600, "diamonds": 150, "rarity": "rare", "kind": "kit_skin", "payload": "candy"},
	{"id": "harlequin", "name": "Harlequin", "blurb": "Jewel diamonds edged in gold.", "gold": 600, "diamonds": 150, "rarity": "rare", "kind": "kit_skin", "payload": "harlequin"},
	{"id": "koi", "name": "Koi", "blurb": "Teal and gold fish scales.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "koi"},
	{"id": "glass", "name": "Stained Glass", "blurb": "Coloured panes that light up.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "glass"},
	{"id": "circuit", "name": "Circuit", "blurb": "Glowing tracks on a green board.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "circuit"},
	{"id": "neon", "name": "Neon Grid", "blurb": "Lit lines, pink to blue.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "neon"},
	{"id": "deepsea", "name": "Deep Sea", "blurb": "Glowing jellyfish in dark water.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "deepsea"},
	{"id": "aurora", "name": "Northern Lights", "blurb": "Green light over a night sky.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "aurora"},
	{"id": "damascus", "name": "Damascus", "blurb": "Folded steel with a flowing grain.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "damascus"},
	{"id": "filigree", "name": "Gold Filigree", "blurb": "Fine gold work on midnight blue.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "filigree"},
	{"id": "kintsugi", "name": "Golden Cracks", "blurb": "Black glaze mended with gold.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "kintsugi"},
	{"id": "opal", "name": "Opal", "blurb": "Milky stone with fire inside.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "opal"},
	{"id": "peacock", "name": "Peacock", "blurb": "Feathers with shining eyes.", "gold": 900, "diamonds": 220, "rarity": "epic", "kind": "kit_skin", "payload": "peacock"},
	{"id": "storm", "name": "Lightning", "blurb": "Live lightning in a dark cloud.", "gold": 1400, "diamonds": 350, "rarity": "legendary", "kind": "kit_skin", "payload": "storm"},
	{"id": "molten", "name": "Molten", "blurb": "Black rock split by lava.", "gold": 1400, "diamonds": 350, "rarity": "legendary", "kind": "kit_skin", "payload": "molten"},
	{"id": "dragon", "name": "Dragon Scale", "blurb": "Red scales with embers beneath.", "gold": 1400, "diamonds": 350, "rarity": "legendary", "kind": "kit_skin", "payload": "dragon"},
	{"id": "diamond", "name": "Diamond", "blurb": "Cut facets that sparkle.", "gold": 1400, "diamonds": 350, "rarity": "legendary", "kind": "kit_skin", "payload": "diamond"},
	{"id": "phoenix", "name": "Phoenix", "blurb": "Feathers of fire.", "gold": 1400, "diamonds": 350, "rarity": "legendary", "kind": "kit_skin", "payload": "phoenix"},
	{"id": "solar", "name": "Solar Flare", "blurb": "The face of the sun.", "gold": 1400, "diamonds": 350, "rarity": "legendary", "kind": "kit_skin", "payload": "solar"},
	{"id": "starfall", "name": "Shooting Stars", "blurb": "Falling stars through a nebula.", "gold": 1400, "diamonds": 350, "rarity": "legendary", "kind": "kit_skin", "payload": "starfall"},
]

const BOWL_SETS := [
	{"id": "camo", "name": "Woodland", "blurb": "Club camo. Same outdoor physics.", "gold": 280, "diamonds": 70, "rarity": "common", "kind": "kit_skin", "payload": "camo"},
	{"id": "arctic", "name": "Arctic", "blurb": "Ice graphic. Same outdoor physics.", "gold": 300, "diamonds": 76, "rarity": "common", "kind": "kit_skin", "payload": "arctic"},
	{"id": "desert", "name": "Desert", "blurb": "Sand graphic. Same outdoor physics.", "gold": 320, "diamonds": 80, "rarity": "common", "kind": "kit_skin", "payload": "desert"},
	{"id": "digital", "name": "Digital", "blurb": "Block camo. Same outdoor physics.", "gold": 320, "diamonds": 80, "rarity": "common", "kind": "kit_skin", "payload": "digital"},
	{"id": "urban", "name": "Urban", "blurb": "City camo. Same outdoor physics.", "gold": 300, "diamonds": 76, "rarity": "common", "kind": "kit_skin", "payload": "urban"},
	{"id": "carbon", "name": "Carbon", "blurb": "Dark carbon face. Same outdoor physics.", "gold": 300, "diamonds": 76, "rarity": "common", "kind": "kit_skin", "payload": "carbon"},
	{"id": "marble", "name": "Marble", "blurb": "Stone face. Same outdoor physics.", "gold": 300, "diamonds": 76, "rarity": "common", "kind": "kit_skin", "payload": "marble"},
	{"id": "metal", "name": "Metal", "blurb": "Brushed metal. Same outdoor physics.", "gold": 350, "diamonds": 88, "rarity": "common", "kind": "kit_skin", "payload": "metal"},
	{"id": "flame", "name": "Flame", "blurb": "Hot wrap. Same outdoor physics.", "gold": 400, "diamonds": 100, "rarity": "rare", "kind": "kit_skin", "payload": "flame"},
	{"id": "galaxy", "name": "Galaxy", "blurb": "Night sky wrap. Same outdoor physics.", "gold": 450, "diamonds": 124, "rarity": "rare", "kind": "kit_skin", "payload": "galaxy"},
	{"id": "crimson", "name": "Crimson", "blurb": "Deep red club colour.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "2"},
	{"id": "tangerine", "name": "Tangerine", "blurb": "Match orange.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "3"},
	{"id": "gold", "name": "Gold", "blurb": "Championship gold.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "4"},
	{"id": "lime", "name": "Lime", "blurb": "Bright lime.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "5"},
	{"id": "forest", "name": "Forest", "blurb": "Deep green.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "6"},
	{"id": "mint", "name": "Mint", "blurb": "Fresh mint.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "7"},
	{"id": "ice", "name": "Ice", "blurb": "Precision blue.", "gold": 220, "diamonds": 56, "rarity": "common", "kind": "kit_pal", "payload": "8"},
	{"id": "teal", "name": "Teal", "blurb": "Harbour teal.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "9"},
	{"id": "royal", "name": "Royal", "blurb": "Deep blue club colours.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "10"},
	{"id": "navy", "name": "Navy", "blurb": "Night navy.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "11"},
	{"id": "violet", "name": "Violet", "blurb": "Phantom purple.", "gold": 220, "diamonds": 56, "rarity": "common", "kind": "kit_pal", "payload": "12"},
	{"id": "magenta", "name": "Magenta", "blurb": "Club magenta.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "13"},
	{"id": "rose", "name": "Rose", "blurb": "Soft rose.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "14"},
	{"id": "coral", "name": "Coral", "blurb": "Warm coral.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "15"},
	{"id": "copper", "name": "Copper", "blurb": "Burnished copper.", "gold": 220, "diamonds": 56, "rarity": "common", "kind": "kit_pal", "payload": "16"},
	{"id": "chalk", "name": "Chalk", "blurb": "Match white.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "17"},
	{"id": "cream", "name": "Cream", "blurb": "Warm cream.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "18"},
	{"id": "slate", "name": "Slate", "blurb": "Cool slate.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "19"},
	{"id": "charcoal", "name": "Charcoal", "blurb": "Dark charcoal.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "20"},
	{"id": "black", "name": "Black", "blurb": "Match black.", "gold": 200, "diamonds": 50, "rarity": "common", "kind": "kit_pal", "payload": "21"},
]

const EMOJIS := [
	{"id": "brilliant", "name": "Brilliant shot"},
	{"id": "unbelievable", "name": "Unbelievable"},
	{"id": "good_game", "name": "Good game"},
	{"id": "close", "name": "Close one"},
	{"id": "delivery", "name": "What a delivery"},
	{"id": "well_played", "name": "Well played"},
	{"id": "lucky", "name": "Lucky"},
	{"id": "applause", "name": "Applause"},
]

const CATS: PackedStringArray = ["bowls", "rinks", "cosmetics", "profiles"]
const CAT_NAMES: PackedStringArray = ["BOWLS", "RINKS", "COSMETICS", "PROFILES"]


static func default_wallet() -> Dictionary:
	var specials := {}
	for row in SPECIALS:
		specials[str(row["id"])] = STARTER_SPECIAL
	return {
		"gold": STARTER_GOLD,
		"diamonds": STARTER_DIAMONDS,
		"owned": PackedStringArray([
			"arena_club", "grass_championship", "carpet_carpet_blue", "light_day",
			"frame_none", "title_clubmate",
			"emoji_brilliant", "emoji_well_played", "emoji_good_game", "emoji_applause",
		]),
		"specials": specials,
		"arena": "club",
		"grass": "championship",
		"carpet": "carpet_blue",
		"surface": "",
		"light": "day",
		"frame": "none",
		"title": "clubmate",
		"banner": "",
		"effects_off": false,
		"daily": {},
		"ledger": [],
		"looks_kept": false,
		"run": {},
		"chest": {},
		"tries": {},
		"hole_best": {},
		"seen": {},
		"owed_events": [],
		"gifts_taken": [],
	}


static func ensure_wallet(data) -> Dictionary:
	var base := default_wallet()
	if typeof(data) != TYPE_DICTIONARY:
		return base
	var wallet: Dictionary = data
	base["gold"] = maxi(0, int(wallet.get("gold", STARTER_GOLD)))
	base["diamonds"] = maxi(0, int(wallet.get("diamonds", STARTER_DIAMONDS)))
	var owned := PackedStringArray()
	for ident in wallet.get("owned", base["owned"]):
		owned.append(str(ident).replace(":", "_"))
	if owned.is_empty():
		owned = base["owned"]
	base["owned"] = owned
	var specials: Dictionary = base["specials"]
	var saved: Dictionary = wallet.get("specials", {})
	for key in specials.keys():
		specials[key] = maxi(0, int(saved.get(key, STARTER_SPECIAL)))
	base["specials"] = specials
	base["arena"] = str(wallet.get("arena", "club"))
	base["grass"] = str(wallet.get("grass", "championship"))
	base["carpet"] = str(wallet.get("carpet", "carpet_blue"))
	base["surface"] = str(wallet.get("surface", ""))
	base["light"] = str(wallet.get("light", "day"))
	base["frame"] = str(wallet.get("frame", "none"))
	base["title"] = str(wallet.get("title", "clubmate"))
	base["banner"] = str(wallet.get("banner", ""))
	base["effects_off"] = bool(wallet.get("effects_off", false))
	base["daily"] = wallet.get("daily", {})
	base["ledger"] = wallet.get("ledger", [])
	base["looks_kept"] = bool(wallet.get("looks_kept", false))
	for key in ["run", "chest", "tries", "hole_best", "seen", "owed_events", "gifts_taken"]:
		if typeof(wallet.get(key)) == typeof(base[key]):
			base[key] = wallet[key]
	return base


static func products() -> Array:
	var out: Array = []
	for row in SPECIALS:
		out.append(_product(
			"pack_%s" % row["id"], "bowls", "%s pack" % row["name"],
			"Four bowls. One each end. %s" % row["blurb"],
			int(row["gold"]), int(row["diamonds"]), "rare", "pack", str(row["id"])
		))
	for row in SPECIALS:
		out.append(_product(
			"pack3_%s" % row["id"], "bowls", "%s three-pack" % row["name"],
			"Twelve bowls. %s" % row["blurb"],
			int(row["gold3"]), int(row["diamonds3"]), "rare", "pack3", str(row["id"])
		))
	for row in FANCY_SETS + BOWL_SETS:
		out.append(_product(
			"bowl_%s" % row["id"], "cosmetics", "%s set" % row["name"],
			"A set of four. %s" % row["blurb"],
			int(row["gold"]), int(row["diamonds"]), str(row["rarity"]), str(row["kind"]), str(row["payload"])
		))
	out.append(_product("bowl_paint", "cosmetics", "Paint your own", "Draw on your bowls, or use a photo.", PAINT_GOLD, PAINT_DIAMONDS, "epic", "kit_paint"))
	for row in ARENAS:
		var metres := int(round(float(row.get("half", 6.0)) * 2.0))
		var blurb := "%s %d m wide, 68 m long." % [str(row["blurb"]), metres]
		out.append(_product("arena_%s" % row["id"], "rinks", str(row["name"]), blurb, int(row["gold"]), int(row["diamonds"]), "rare" if bool(row["indoor"]) else "common", "arena", str(row["id"])))
	for row in Surfaces.ROWS:
		out.append(_product("surface_%s" % row["id"], "cosmetics", str(row["name"]), str(row["blurb"]), int(row["gold"]), int(row["diamonds"]), "epic", "surface", str(row["id"])))
	for row in GRASS:
		var ident := str(row["id"])
		var price := 0 if ident == "championship" else 250
		var diamonds := 0 if price == 0 else 62
		out.append(_product("grass_%s" % ident, "cosmetics", str(row["name"]), "Outdoor lawn look. Same 68 m rink.", price, diamonds, "common", "grass", ident))
	for row in CARPETS:
		var ident := str(row["id"])
		var pile := float(row.get("pile", 0.7))
		var pace := float(row.get("pace", 1.0))
		var pile_word := "plush" if pile >= 1.15 else ("thick" if pile >= 0.85 else ("thin" if pile <= 0.5 else "medium"))
		var blurb := "%s  %s pile. Indoor ×%.2f. No wind." % [str(row.get("blurb", "Indoor carpet.")), pile_word, pace]
		out.append(_product("carpet_%s" % ident, "cosmetics", str(row["name"]), blurb, int(row.get("gold", 110)), int(row.get("diamonds", 28)), "rare", "carpet", ident))
	for row in LIGHTS:
		var ident := str(row["id"])
		var diamonds := 0
		var gold := 0
		if ident == "night" or ident == "flood":
			gold = 275
			diamonds = 70
		elif ident != "day":
			gold = 140
			diamonds = 35
		out.append(_product("light_%s" % ident, "cosmetics", str(row["name"]), "Lighting only on an outdoor green.", gold, diamonds, "rare" if diamonds > 50 else "common", "light", ident))
	for row in FRAMES:
		var ident := str(row["id"])
		out.append(_product("frame_%s" % ident, "profiles", str(row["name"]), "Profile frame.", 0 if ident == "none" else 200, 0 if ident == "none" else 50, "common", "frame", ident))
	for row in TITLES:
		out.append(_product("title_%s" % row["id"], "profiles", str(row["name"]), "Shown on Me.", 150 if str(row.get("earn", "")) == "" else 0, 40 if str(row.get("earn", "")) == "" else 0, "common", "title", str(row["id"])))
	for row in EMOJIS:
		out.append(_product("emoji_%s" % row["id"], "profiles", str(row["name"]), "Match reaction.", 100, 25, "common", "emoji", str(row["id"])))
	out.append(_product("ex_dia_10", "profiles", "10 diamonds", "Club exchange. Gold in, diamonds out.", 300, 0, "rare", "exchange", "10"))
	out.append(_product("ex_dia_40", "profiles", "40 diamonds", "Club exchange. Gold in, diamonds out.", 1100, 0, "rare", "exchange", "40"))
	out.append(_product("iap_note", "profiles", "Store diamond packs", "Apple and Google purchases ship with the next store build. This pack will not mint diamonds from a fake receipt.", 0, 0, "legendary", "iap"))
	return out


static func product_of(ident: String) -> Dictionary:
	for row in products():
		if str(row["id"]) == ident:
			return row
	return {}


static func special_of(ident: String) -> Dictionary:
	for row in SPECIALS:
		if str(row["id"]) == ident:
			return row
	return {}


static func grass_of(ident: String) -> Dictionary:
	for row in GRASS:
		if str(row["id"]) == ident:
			return row
	return GRASS[0]


static func light_of(ident: String) -> Dictionary:
	for row in LIGHTS:
		if str(row["id"]) == ident:
			return row
	return LIGHTS[0]


static func arena_of(ident: String) -> Dictionary:
	for row in ARENAS:
		if str(row["id"]) == ident:
			return row
	return ARENAS[0]


static func owns_arena(wallet: Dictionary, ident: String) -> bool:
	if ident == "" or ident == "club":
		return true
	return owns(wallet, "arena_%s" % ident)


static func half_of(arena: Dictionary) -> float:
	return clampf(float(arena.get("half", 6.0)), 6.0, 24.0)


static func look_of(ident: String) -> Dictionary:
	var arena := arena_of(ident)
	var theme := str(arena.get("theme", "club"))
	var half := half_of(arena)
	var look := {
		"sky": Color(0.34, 0.60, 0.95),
		"horizon": Color(0.62, 0.80, 0.96),
		"hill": Color(0.45, 0.58, 0.62),
		"grass": Color(0.20, 0.72, 0.28),
		"grass_b": Color(0.12, 0.55, 0.22),
		"house": Color(0.95, 0.93, 0.88),
		"roof": Color(0.28, 0.36, 0.48),
		"trim": Color(0.86, 0.74, 0.50),
		"sign": "BOWL & ROLL",
		"theme": theme,
		"house_kind": "club",
		"trees": "round",
		"extra": "",
		"flood": false,
		"indoor": bool(arena.get("indoor", false)),
		"half": half,
		"name": str(arena.get("name", "Club green")),
		"metres": int(round(half * 2.0)),
	}
	match theme:
		"coast":
			look["sky"] = Color(0.42, 0.70, 0.96)
			look["horizon"] = Color(0.78, 0.88, 0.96)
			look["roof"] = Color(0.18, 0.38, 0.52)
			look["sign"] = "COASTAL"
			look["extra"] = "sea"
		"garden":
			look["horizon"] = Color(0.70, 0.86, 0.72)
			look["grass"] = Color(0.16, 0.78, 0.28)
			look["roof"] = Color(0.42, 0.28, 0.22)
			look["sign"] = "GARDEN"
		"stadium":
			look["sky"] = Color(0.22, 0.32, 0.48)
			look["horizon"] = Color(0.48, 0.56, 0.64)
			look["house"] = Color(0.18, 0.20, 0.24)
			look["roof"] = Color(0.12, 0.12, 0.14)
			look["sign"] = "CHAMPIONSHIP"
			look["extra"] = "stands"
			look["flood"] = true
		"night":
			look["sky"] = Color(0.04, 0.06, 0.14)
			look["horizon"] = Color(0.16, 0.18, 0.28)
			look["hill"] = Color(0.16, 0.20, 0.28)
			look["grass"] = Color(0.10, 0.28, 0.16)
			look["house"] = Color(0.22, 0.24, 0.30)
			look["roof"] = Color(0.10, 0.12, 0.18)
			look["sign"] = "NIGHT"
			look["flood"] = true
		"alpine":
			look["sky"] = Color(0.46, 0.66, 0.88)
			look["horizon"] = Color(0.82, 0.88, 0.92)
			look["hill"] = Color(0.72, 0.76, 0.80)
			look["grass"] = Color(0.12, 0.40, 0.26)
			look["sign"] = "ALPINE"
			look["trees"] = "pine"
		"desert":
			look["sky"] = Color(0.62, 0.72, 0.88)
			look["horizon"] = Color(0.92, 0.78, 0.56)
			look["hill"] = Color(0.78, 0.62, 0.38)
			look["grass"] = Color(0.50, 0.52, 0.24)
			look["grass_b"] = Color(0.36, 0.40, 0.18)
			look["house"] = Color(0.86, 0.70, 0.52)
			look["roof"] = Color(0.48, 0.28, 0.18)
			look["sign"] = "DESERT"
			look["extra"] = "dunes"
		"harbour":
			look["sky"] = Color(0.36, 0.52, 0.70)
			look["horizon"] = Color(0.62, 0.72, 0.80)
			look["house"] = Color(0.62, 0.68, 0.74)
			look["roof"] = Color(0.22, 0.26, 0.32)
			look["sign"] = "HARBOUR"
			look["extra"] = "sea"
		"county":
			look["house"] = Color(0.90, 0.86, 0.78)
			look["roof"] = Color(0.32, 0.28, 0.24)
			look["trim"] = Color(0.72, 0.42, 0.28)
			look["sign"] = "COUNTY"
		"village":
			look["house"] = Color(0.72, 0.42, 0.28)
			look["roof"] = Color(0.52, 0.18, 0.14)
			look["sign"] = "VILLAGE"
		"pine_night":
			look["sky"] = Color(0.02, 0.03, 0.08)
			look["horizon"] = Color(0.22, 0.14, 0.08)
			look["hill"] = Color(0.18, 0.22, 0.28)
			look["grass"] = Color(0.05, 0.20, 0.12)
			look["grass_b"] = Color(0.04, 0.14, 0.09)
			look["house"] = Color(0.16, 0.18, 0.22)
			look["roof"] = Color(0.08, 0.10, 0.12)
			look["sign"] = "PINE NIGHT"
			look["trees"] = "pine"
			look["extra"] = "pylons"
			look["flood"] = true
		"orchard":
			look["horizon"] = Color(0.96, 0.82, 0.86)
			look["hill"] = Color(0.78, 0.62, 0.66)
			look["roof"] = Color(0.55, 0.28, 0.36)
			look["sign"] = "ORCHARD"
			look["trees"] = "bloom"
		"meadow":
			look["horizon"] = Color(0.78, 0.88, 0.70)
			look["grass"] = Color(0.28, 0.74, 0.30)
			look["house"] = Color(0.86, 0.72, 0.48)
			look["roof"] = Color(0.36, 0.28, 0.18)
			look["sign"] = "MEADOW"
		"common":
			look["horizon"] = Color(0.86, 0.90, 0.84)
			look["house"] = Color(0.96, 0.95, 0.90)
			look["roof"] = Color(0.22, 0.28, 0.34)
			look["sign"] = "THE COMMON"
			look["house_kind"] = "pavilion"
		"showground":
			look["sky"] = Color(0.32, 0.52, 0.86)
			look["horizon"] = Color(0.95, 0.78, 0.42)
			look["house"] = Color(0.96, 0.93, 0.84)
			look["roof"] = Color(0.72, 0.16, 0.18)
			look["sign"] = "SHOWGROUND"
			look["house_kind"] = "marquee"
			look["extra"] = "stands"
		"royal_in":
			look["house"] = Color(0.16, 0.18, 0.32)
			look["roof"] = Color(0.08, 0.10, 0.16)
			look["trim"] = Color(0.78, 0.62, 0.22)
			look["grass"] = Color(0.28, 0.28, 0.62)
			look["grass_b"] = Color(0.72, 0.62, 0.22)
			look["sign"] = "ROYAL"
		"gym":
			look["house"] = Color(0.92, 0.90, 0.84)
			look["roof"] = Color(0.78, 0.76, 0.70)
			look["trim"] = Color(0.18, 0.48, 0.28)
			look["grass"] = Color(0.55, 0.78, 0.62)
			look["grass_b"] = Color(0.28, 0.52, 0.36)
			look["sign"] = "GYM"
		"expo":
			look["house"] = Color(0.18, 0.18, 0.20)
			look["roof"] = Color(0.08, 0.08, 0.10)
			look["trim"] = Color(0.86, 0.86, 0.88)
			look["grass"] = Color(0.22, 0.24, 0.30)
			look["grass_b"] = Color(0.42, 0.44, 0.52)
			look["sign"] = "EXPO"
		"night_in":
			look["house"] = Color(0.10, 0.12, 0.18)
			look["roof"] = Color(0.06, 0.08, 0.12)
			look["trim"] = Color(0.28, 0.46, 0.72)
			look["grass"] = Color(0.16, 0.22, 0.36)
			look["grass_b"] = Color(0.28, 0.36, 0.58)
			look["sign"] = "NIGHT HALL"
		"indoor":
			look["house"] = Color(0.88, 0.90, 0.94)
			look["roof"] = Color(0.12, 0.16, 0.22)
			look["trim"] = Color(0.16, 0.28, 0.46)
			look["grass"] = Color(0.55, 0.74, 0.92)
			look["grass_b"] = Color(0.38, 0.56, 0.78)
			look["sign"] = "INDOOR"
	if bool(look["indoor"]):
		look["house_kind"] = "hall"
	return look


static func carpet_of(ident: String) -> Dictionary:
	for row in CARPETS:
		if str(row["id"]) == ident:
			return row
	return CARPETS[0]


## A painted floor goes down on any rink, in or out of doors.
static func surface_of(wallet: Dictionary) -> Dictionary:
	var laid: Dictionary = Surfaces.row_of(str(wallet.get("surface", "")))
	if not laid.is_empty():
		return laid
	var arena: Dictionary = arena_of(str(wallet.get("arena", "club")))
	if bool(arena.get("indoor", false)):
		return carpet_of(str(wallet.get("carpet", "carpet_blue")))
	return grass_of(str(wallet.get("grass", "championship")))


static func pace_of(wallet: Dictionary) -> float:
	var arena: Dictionary = arena_of(str(wallet.get("arena", "club")))
	var pace := float(arena.get("pace", 1.0))
	if bool(arena.get("indoor", false)) and Surfaces.row_of(str(wallet.get("surface", ""))).is_empty():
		pace *= float(carpet_of(str(wallet.get("carpet", "carpet_blue"))).get("pace", 1.0))
	return clampf(pace, 0.78, 1.42)


static func title_of(ident: String) -> Dictionary:
	for row in TITLES:
		if str(row["id"]) == ident:
			return row
	return TITLES[0]


static func frame_of(ident: String) -> Dictionary:
	for row in FRAMES:
		if str(row["id"]) == ident:
			return row
	return FRAMES[0]


static func cat_name(ident: String) -> String:
	var i := CATS.find(ident)
	if i < 0:
		return ident.to_upper()
	return str(CAT_NAMES[i])


static func owns(wallet: Dictionary, ident: String) -> bool:
	return ident in PackedStringArray(wallet.get("owned", PackedStringArray()))


static func special_count(wallet: Dictionary, ident: String) -> int:
	var bag: Dictionary = wallet.get("specials", {})
	return maxi(0, int(bag.get(ident, 0)))


static func can_buy(wallet: Dictionary, product: Dictionary, pay: String = "gold") -> String:
	if product.is_empty():
		return "Missing item."
	var kind := str(product.get("kind", ""))
	if kind == "info" or kind == "iap":
		return "Needs the store build." if kind == "iap" else "Not for sale."
	if kind == "pack" or kind == "pack3" or kind == "exchange":
		pass
	elif owns(wallet, str(product["id"])):
		return "Owned."
	if kind == "title":
		var row: Dictionary = title_of(str(product.get("payload", "")))
		if str(row.get("earn", "")) != "":
			return "To earn it: %s" % Honours.body_of(str(row["earn"]))
	var gold := int(product.get("gold", 0))
	var diamonds := int(product.get("diamonds", 0))
	if pay == "diamonds":
		if diamonds <= 0:
			return "No diamond price."
		if int(wallet.get("diamonds", 0)) < diamonds:
			return "Need %d diamonds." % diamonds
		return ""
	if gold <= 0 and diamonds > 0:
		return "Pay with diamonds."
	if gold > 0 and int(wallet.get("gold", 0)) < gold:
		return "Need %d gold." % gold
	return ""


static func grant_specials(wallet: Dictionary, ident: String, count: int) -> Dictionary:
	var bag: Dictionary = wallet.get("specials", {})
	bag[ident] = maxi(0, int(bag.get(ident, 0)) + count)
	wallet["specials"] = bag
	return wallet


static func take_special(wallet: Dictionary, ident: String) -> Dictionary:
	if special_count(wallet, ident) <= 0:
		return wallet
	return grant_specials(wallet, ident, -1)


static func add_owned(wallet: Dictionary, ident: String) -> Dictionary:
	var owned := PackedStringArray(wallet.get("owned", PackedStringArray()))
	if ident != "" and ident not in owned:
		owned.append(ident)
	wallet["owned"] = owned
	return wallet


static func spend_gold(wallet: Dictionary, amount: int, why: String) -> Dictionary:
	wallet["gold"] = maxi(0, int(wallet.get("gold", 0)) - maxi(0, amount))
	_note(wallet, "gold", -amount, why)
	return wallet


static func grant_gold(wallet: Dictionary, amount: int, why: String) -> Dictionary:
	wallet["gold"] = maxi(0, int(wallet.get("gold", 0)) + maxi(0, amount))
	_note(wallet, "gold", amount, why)
	return wallet


static func spend_diamonds(wallet: Dictionary, amount: int, why: String) -> Dictionary:
	wallet["diamonds"] = maxi(0, int(wallet.get("diamonds", 0)) - maxi(0, amount))
	_note(wallet, "diamonds", -amount, why)
	return wallet


static func grant_diamonds(wallet: Dictionary, amount: int, why: String) -> Dictionary:
	wallet["diamonds"] = maxi(0, int(wallet.get("diamonds", 0)) + maxi(0, amount))
	_note(wallet, "diamonds", amount, why)
	return wallet


static func apply_buy(wallet: Dictionary, product: Dictionary, pay: String = "gold") -> Dictionary:
	var err := can_buy(wallet, product, pay)
	if err != "":
		return wallet
	if pay == "diamonds":
		spend_diamonds(wallet, int(product.get("diamonds", 0)), str(product.get("name", "buy")))
	elif int(product.get("gold", 0)) > 0:
		spend_gold(wallet, int(product.get("gold", 0)), str(product.get("name", "buy")))
	var kind := str(product.get("kind", ""))
	var payload := str(product.get("payload", ""))
	if kind == "pack":
		grant_specials(wallet, payload, PACK_COUNT)
	elif kind == "pack3":
		grant_specials(wallet, payload, PACK_COUNT * 3)
	elif kind == "exchange":
		grant_diamonds(wallet, int(payload), str(product.get("name", "exchange")))
	else:
		add_owned(wallet, str(product["id"]))
		match kind:
			"grass", "carpet", "surface":
				lay(wallet, kind, payload)
			"arena":
				wallet["arena"] = payload
			"light":
				wallet["light"] = payload
			"frame":
				wallet["frame"] = payload
			"title":
				wallet["title"] = payload
	return wallet


## One thing is on the ground at a time. Plain grass or carpet lifts the floor.
static func lay(wallet: Dictionary, kind: String, ident: String) -> void:
	wallet["surface"] = ident if kind == "surface" else ""
	if kind != "surface":
		wallet[kind] = ident


static func today_key() -> String:
	var t := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(t.year), int(t.month), int(t.day)]


## What a win adds. rank is how many ranks you stand above Vice.
static func win_gold(them_rating: int, live: bool, rank: int) -> int:
	if live:
		return GOLD_LIVE_WIN + clampi(rank, 0, GOLD_LIVE_RANKS)
	if them_rating >= 1280:
		return int(GOLD_WIN[2])
	if them_rating >= 1000:
		return int(GOLD_WIN[1])
	return int(GOLD_WIN[0])


static func range_gold(points: int) -> int:
	return clampi(int(points / float(RANGE_POINTS)), 0, RANGE_MOST)


static func pins_gold(points: int) -> int:
	return clampi(int(points / float(PINS_POINTS)), 0, PINS_MOST)


static func crazy_gold(strokes: int, par: int) -> int:
	return clampi(GOLD_CRAZY + maxi(0, par - strokes), 0, CRAZY_MOST)


static func _today(wallet: Dictionary) -> Dictionary:
	var daily: Dictionary = wallet.get("daily", {})
	var day := today_key()
	if str(daily.get("day", "")) != day:
		daily = {"day": day, "play": 0, "win": 0, "claimed": []}
	return daily


## Pays for a practice round, a few times a day. Gives back the gold paid.
static func pay_round(wallet: Dictionary, game: String, gold: int) -> int:
	var daily := _today(wallet)
	var done := int(daily.get(game, 0))
	if gold <= 0 or done >= PAID_ROUNDS:
		return 0
	daily[game] = done + 1
	wallet["daily"] = daily
	grant_gold(wallet, gold, game)
	return gold


## Free goes left today at "range", "crazy" or "pins".
static func free_goes(wallet: Dictionary, game: String) -> int:
	return maxi(0, FREE_GOES - int(_today(wallet).get(game + "_goes", 0)))


## What the next go costs. Nothing while there are free ones left.
static func go_price(wallet: Dictionary, game: String) -> int:
	return 0 if free_goes(wallet, game) > 0 else GO_PRICE


## Uses up a free go, or pays for one. False means there was not enough gold,
## and nothing has changed.
static func take_go(wallet: Dictionary, game: String) -> bool:
	var price := go_price(wallet, game)
	if int(wallet.get("gold", 0)) < price:
		return false
	var daily := _today(wallet)
	daily[game + "_goes"] = int(daily.get(game + "_goes", 0)) + 1
	wallet["daily"] = daily
	if price > 0:
		spend_gold(wallet, price, "%s go" % game)
	return true


static func note_play(wallet: Dictionary, won: bool, bonus: int = 0) -> Dictionary:
	grant_gold(wallet, GOLD_PLAY, "match")
	if won:
		grant_gold(wallet, bonus, "win")
	var daily := _today(wallet)
	daily["play"] = int(daily.get("play", 0)) + 1
	if won:
		daily["win"] = int(daily.get("win", 0)) + 1
	wallet["daily"] = daily
	return wallet


static func claim_dailies(wallet: Dictionary) -> Dictionary:
	var daily: Dictionary = wallet.get("daily", {})
	if str(daily.get("day", "")) != today_key():
		return wallet
	var claimed: Array = daily.get("claimed", [])
	if int(daily.get("play", 0)) >= 1 and "play" not in claimed:
		grant_gold(wallet, GOLD_DAY_PLAY, "daily play")
		claimed.append("play")
	if int(daily.get("win", 0)) >= 1 and "win" not in claimed:
		grant_gold(wallet, GOLD_DAY_WIN, "daily win")
		claimed.append("win")
	if int(daily.get("play", 0)) >= 3 and "three" not in claimed:
		grant_gold(wallet, GOLD_DAY_THREE, "daily three")
		grant_diamonds(wallet, 1, "daily three")
		claimed.append("three")
	daily["claimed"] = claimed
	wallet["daily"] = daily
	return wallet


static func _note(wallet: Dictionary, currency: String, amount: int, why: String) -> void:
	var ledger: Array = wallet.get("ledger", [])
	ledger.append({"t": Time.get_unix_time_from_system(), "c": currency, "n": amount, "why": why})
	if ledger.size() > 40:
		ledger = ledger.slice(ledger.size() - 40)
	wallet["ledger"] = ledger


static func _product(ident: String, cat: String, name: String, blurb: String, gold: int, diamonds: int, rarity: String, kind: String, payload: String = "") -> Dictionary:
	return {
		"id": ident,
		"cat": cat,
		"name": name,
		"blurb": blurb,
		"gold": gold,
		"diamonds": diamonds,
		"rarity": rarity,
		"kind": kind,
		"payload": payload,
	}
