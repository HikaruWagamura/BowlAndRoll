extends "res://scripts/premium/screen.gd"

## The first thing anybody sees. The name lands, a bowl runs down the bar
## to the jack, and the lights are already on behind it.

const LONG := 2.6
const TIPS: PackedStringArray = [
	"The nearest bowl to the white jack wins the end.",
	"Pull back further for more weight.",
	"Aim wide. Your bowl curves in as it slows.",
	"In Crock & Hole, straight in the hole is worth 20.",
	"Finish in the weekly top five to win gold.",
	"Drag your bowl on the Bowls page to spin it.",
]
var _t := 0.0
var _run := false
var _landed := false
var _hit := false
var _scene: Control
var _mark: TextureRect
var _flash: ColorRect
var _fill: Control
var _bowl: Control
var _jack: Control
var _bar_x := 0.0
var _stars: Array = []
var _tip := -1


func start() -> void:
	_t = 0.0
	_landed = false
	_hit = false
	_run = true
	_tip = randi() % TIPS.size()
	rebuild()


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	if _tip < 0:
		_tip = 0
	var k := maxf(W / 390.0, H * 0.80 / 500.0)
	_scene = Kit.art(self, Kit.tex("scenes/home.webp"), (W - 390.0 * k) * 0.5, 0, 390.0 * k, 500.0 * k, "cover")
	_scene.pivot_offset = _scene.size * Vector2(0.5, 0.75)
	Kit.fade(self, 0, 0, W, H * 0.34, Color(0.02, 0.04, 0.125, 0.92), Color(0.02, 0.04, 0.125, 0))
	Kit.fade(self, 0, H * 0.56, W, H * 0.245, Color(Kit.NIGHT, 0), Kit.NIGHT)
	var under := ColorRect.new()
	under.color = Kit.NIGHT
	under.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, under, 0, H * 0.80, W, H * 0.2)
	_lights(k)
	column()
	var low := H - B - 152.0
	var tall := minf(238.0, low * 0.42)
	var wide := tall * 1.507
	var logo_y := T + clampf((H - 693.0) * 0.32, 22.0, 80.0)
	_mark = Kit.art(col, menu.logo_tex, 195.0 - wide * 0.5, logo_y, wide, tall)
	_mark.pivot_offset = _mark.size * 0.5
	var glow := Kit.art(col, Kit.tex("ui/halo.png"), 195.0 - wide * 0.8, logo_y - tall * 0.5, wide * 1.6, tall * 2.0, "fill")
	glow.modulate = Color(1.0, 0.75, 0.35, 0.40)
	col.move_child(glow, 0)
	Kit.text(col, "Getting the green ready", 14, low, 362, 28, 19, Kit.WHITE, "black", HORIZONTAL_ALIGNMENT_CENTER)
	_bar_x = 45.0
	Kit.plate(col, "track", _bar_x, low + 48.0, 300, 20)
	_fill = Kit.plate(col, "bar_gold", _bar_x + 4.0, low + 52.0, 12, 12)
	_jack = jack(col, _bar_x + 276.0, low + 42.0, 32)
	_bowl = Kit.art(col, Kit.bowl_tex(your_bowl()), _bar_x, low + 34.0, 48, 48)
	_bowl.pivot_offset = _bowl.size * 0.5
	Kit.wrap(Kit.text(col, TIPS[_tip], 34, low + 92.0, 322, 40, 15, Kit.GOLD_SOFT, "bold", HORIZONTAL_ALIGNMENT_CENTER))
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = MOUSE_FILTER_IGNORE
	Kit.put(self, _flash, 0, 0, W, H)
	var hit := Kit.button(self, "", 0, 0, W, H, func() -> void:
		if menu.screen == "splash":
			menu._enter_hub()
	, "Go in")
	hit.mouse_filter = MOUSE_FILTER_STOP
	_pose()


## Bulbs on the clubhouse that come and go.
func _lights(k: float) -> void:
	_stars.clear()
	for spot in [[31, 128], [96, 118], [148, 128], [214, 126], [262, 118], [322, 122], [366, 134], [60, 172], [336, 176]]:
		var side := 30.0 * k
		var star := Kit.art(self, Kit.tex("match/spark.webp"), (W - 390.0 * k) * 0.5 + float(spot[0]) * k - side * 0.5, float(spot[1]) * k - side * 0.5, side, side)
		star.modulate = Color(1.0, 0.82, 0.45, 0.0)
		_stars.append(star)


func _process(delta: float) -> void:
	if not _run or not is_visible_in_tree() or _mark == null:
		return
	# A phone can stall while it loads. Never let one long frame eat the show.
	_t += minf(delta, 0.05)
	_pose()


func _pose() -> void:
	var still: bool = menu._effects_off()
	_scene.scale = Vector2.ONE * (1.0 if still else lerpf(1.10, 1.0, ease(clampf(_t / LONG, 0.0, 1.0), 0.4)))
	var land := clampf((_t - 0.22) / 0.26, 0.0, 1.0)
	var bump := sin(clampf((_t - 0.48) / 0.24, 0.0, 1.0) * PI) * 0.05
	_mark.scale = Vector2.ONE * (1.0 if still else lerpf(2.3, 1.0, land * land) + bump)
	_mark.modulate.a = 1.0 if still else clampf(land * 1.6, 0.0, 1.0)
	if land >= 1.0 and not _landed:
		_landed = true
		if not still:
			_flash.color.a = 0.34
			burst(col, 195.0, (_mark.position.y + _mark.size.y * 0.5) / Kit.S, 70)
		if menu.feel != null and _run:
			menu.feel.ding()
	_flash.color.a = maxf(0.0, _flash.color.a - 0.045)
	var part := clampf((_t - 0.55) / (LONG - 0.95), 0.0, 1.0)
	part = part * part * (3.0 - 2.0 * part)
	var x := _bar_x + part * 236.0
	_bowl.position.x = x * Kit.S
	_bowl.rotation = part * 236.0 / 24.0
	_fill.size.x = maxf(12.0, x - _bar_x + 20.0) * Kit.S
	if part >= 1.0 and not _hit:
		_hit = true
		if not still:
			burst(col, _bar_x + 288.0, (_jack.position.y + _jack.size.y * 0.5) / Kit.S, 18)
		if menu.feel != null and _run:
			menu.feel.contact(0.7, true, false)
	if _hit:
		var after := clampf((_t - LONG + 0.40) / 0.4, 0.0, 1.0)
		_jack.position.x = (_bar_x + 276.0 + (1.0 - pow(1.0 - after, 3.0)) * 22.0) * Kit.S
	for i in _stars.size():
		_stars[i].modulate.a = 0.0 if still else 0.35 + 0.35 * sin(_t * 3.0 + float(i) * 1.9)
