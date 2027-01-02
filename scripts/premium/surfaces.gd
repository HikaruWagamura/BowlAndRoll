extends RefCounted
## The painted playing surfaces: what each one is called and how it takes the
## light. Each has a picture in assets/premium/surfaces. They play on any rink.
## tools/surface_art.py paints them.

const ROWS := [
	{"id": "royal_check", "name": "Royal Check", "metres": 4.4},
	{"id": "diamond_cut", "name": "Diamond Cut", "metres": 4.4},
	{"id": "mown_tartan", "name": "Mown Tartan", "metres": 4.8},
	{"id": "daisy_meadow", "name": "Daisy Meadow", "metres": 3.0},
	{"id": "blossom", "name": "Cherry Blossom", "metres": 3.0},
	{"id": "frosted", "name": "Frosted Lawn", "metres": 4.0, "line": Color(0.10, 0.22, 0.46)},
	{"id": "damask", "name": "Navy Damask", "metres": 2.8, "border": 0.5, "trim": Color(0.35, 0.05, 0.10)},
	{"id": "highland", "name": "Highland Tartan", "metres": 4.0, "border": 0.5},
	{"id": "persian", "name": "Persian Rug", "metres": 3.4, "border": 0.5},
	{"id": "deco", "name": "Emerald Deco", "metres": 4.0, "border": 0.5, "trim": Color(0.02, 0.14, 0.11)},
	{"id": "casino", "name": "Casino Royale", "metres": 3.2, "border": 0.5, "trim": Color(0.05, 0.02, 0.04)},
	{"id": "arcade", "name": "Retro Arcade", "metres": 3.4, "border": 0.5, "glow": 0.5},
	{"id": "walnut", "name": "Walnut Parquet", "metres": 2.4, "gloss": 0.8},
	{"id": "marble", "name": "Midnight Marble", "metres": 4.0, "gloss": 0.55},
	{"id": "ice", "name": "Ice Rink", "metres": 5.0, "gloss": 0.9, "line": Color(0.75, 0.08, 0.14)},
	{"id": "mosaic", "name": "Roman Mosaic", "metres": 4.0, "gloss": 0.6, "line": Color(0.08, 0.16, 0.30)},
	{"id": "neon", "name": "Neon Grid", "metres": 4.0, "glow": 0.8},
	{"id": "galaxy", "name": "Galaxy", "metres": 6.0, "glow": 0.8},
	{"id": "molten", "name": "Molten", "metres": 4.6, "glow": 0.9},
	{"id": "ocean", "name": "Deep Ocean", "metres": 4.6, "glow": 0.4},
	{"id": "leopard", "name": "Leopard Print", "metres": 3.6, "border": 0.5, "trim": Color(0.06, 0.03, 0.02)},
	{"id": "bumblebee", "name": "Bumblebee", "metres": 3.6, "border": 0.5, "trim": Color(0.04, 0.03, 0.02)},
	{"id": "supernova", "name": "Supernova", "metres": 8.0, "glow": 0.9},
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
