extends RefCounted
## The painted playing surfaces: what each one is called and how it takes the
## light. Each has a picture in assets/premium/surfaces. They play on any rink.
## tools/surface_art.py paints them.

const ROWS := [
	{"id": "royal_check", "name": "Royal Check", "gold": 600, "diamonds": 150, "blurb": "Mown in big squares.", "metres": 4.4},
	{"id": "diamond_cut", "name": "Diamond Cut", "gold": 600, "diamonds": 150, "blurb": "Mown in crossing diamonds.", "metres": 4.4},
	{"id": "mown_tartan", "name": "Mown Tartan", "gold": 600, "diamonds": 150, "blurb": "A tartan cut into the grass.", "metres": 4.8},
	{"id": "daisy_meadow", "name": "Daisy Meadow", "gold": 600, "diamonds": 150, "blurb": "Daisies all the way up.", "metres": 3.0},
	{"id": "blossom", "name": "Cherry Blossom", "gold": 600, "diamonds": 150, "blurb": "Fallen pink petals.", "metres": 3.0},
	{"id": "frosted", "name": "Frosted Lawn", "gold": 600, "diamonds": 150, "blurb": "A cold, crisp morning.", "metres": 4.0, "line": Color(0.10, 0.22, 0.46)},
	{"id": "damask", "name": "Navy Damask", "gold": 900, "diamonds": 225, "blurb": "Gold crests on navy.", "metres": 2.8, "border": 0.5, "trim": Color(0.35, 0.05, 0.10)},
	{"id": "highland", "name": "Highland Tartan", "gold": 900, "diamonds": 225, "blurb": "Red tartan, wall to wall.", "metres": 4.0, "border": 0.5},
	{"id": "persian", "name": "Persian Rug", "gold": 900, "diamonds": 225, "blurb": "Woven medallions.", "metres": 3.4, "border": 0.5},
	{"id": "deco", "name": "Emerald Deco", "gold": 900, "diamonds": 225, "blurb": "Gold fans on emerald.", "metres": 4.0, "border": 0.5, "trim": Color(0.02, 0.14, 0.11)},
	{"id": "casino", "name": "Casino Royale", "gold": 900, "diamonds": 225, "blurb": "Suits in crimson and gold.", "metres": 3.2, "border": 0.5, "trim": Color(0.05, 0.02, 0.04)},
	{"id": "arcade", "name": "Retro Arcade", "gold": 900, "diamonds": 225, "blurb": "Neon shapes on midnight blue.", "metres": 3.4, "border": 0.5, "glow": 0.5},
	{"id": "walnut", "name": "Walnut Parquet", "gold": 1200, "diamonds": 300, "blurb": "Herringbone wood.", "metres": 2.4, "gloss": 0.8},
	{"id": "marble", "name": "Midnight Marble", "gold": 1200, "diamonds": 300, "blurb": "Dark stone with gold veins.", "metres": 4.0, "gloss": 0.55},
	{"id": "ice", "name": "Ice Rink", "gold": 1200, "diamonds": 300, "blurb": "Skate marks and all.", "metres": 5.0, "gloss": 0.9, "line": Color(0.75, 0.08, 0.14)},
	{"id": "mosaic", "name": "Roman Mosaic", "gold": 1200, "diamonds": 300, "blurb": "Thousands of tiny tiles.", "metres": 4.0, "gloss": 0.6, "line": Color(0.08, 0.16, 0.30)},
	{"id": "neon", "name": "Neon Grid", "gold": 1800, "diamonds": 450, "blurb": "Lit lines, pink to blue.", "metres": 4.0, "glow": 0.8},
	{"id": "galaxy", "name": "Galaxy", "gold": 1800, "diamonds": 450, "blurb": "Bowl across the stars.", "metres": 6.0, "glow": 0.8},
	{"id": "molten", "name": "Molten", "gold": 1800, "diamonds": 450, "blurb": "Lava between the rocks.", "metres": 4.6, "glow": 0.9},
	{"id": "ocean", "name": "Deep Ocean", "gold": 1800, "diamonds": 450, "blurb": "Light through deep water.", "metres": 4.6, "glow": 0.4},
	{"id": "leopard", "name": "Leopard Print", "gold": 900, "diamonds": 225, "blurb": "Gold fur with dark rosettes.", "metres": 3.6, "border": 0.5, "trim": Color(0.06, 0.03, 0.02)},
	{"id": "bumblebee", "name": "Bumblebee", "gold": 900, "diamonds": 225, "blurb": "Honeycomb gold and black fur.", "metres": 3.6, "border": 0.5, "trim": Color(0.04, 0.03, 0.02)},
	{"id": "supernova", "name": "Supernova", "gold": 1800, "diamonds": 450, "blurb": "Stars going out with a bang.", "metres": 8.0, "glow": 0.45},
]


static func row_of(ident: String) -> Dictionary:
	for row in ROWS:
		if row["id"] == ident:
			return row
	return {}


static func dress(mat: ShaderMaterial, row: Dictionary) -> void:
	mat.shader = preload("res://shaders/surface.gdshader")
	mat.set_shader_parameter("face", load("res://assets/premium/surfaces/%s.webp" % row["id"]))
	mat.set_shader_parameter("metres", row.get("metres", 4.0))
	mat.set_shader_parameter("glow", row.get("glow", 0.0))
	mat.set_shader_parameter("gloss", row.get("gloss", 0.4))
	mat.set_shader_parameter("lift", row.get("lift", 1.0))
	mat.set_shader_parameter("border", row.get("border", 0.0))
	mat.set_shader_parameter("trim", row.get("trim", Color(0.05, 0.09, 0.26)))
	mat.set_shader_parameter("line_colour", row.get("line", Color(0.95, 0.96, 0.92)))
