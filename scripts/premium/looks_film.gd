extends "res://scripts/premium/crazy_film.gd"

## Photographs the fancy bowls, the shop, the locks in the editor and the
## paid goes, and checks the gold as it goes.
##   godot --path . -- --looks

const Looks := preload("res://scripts/kit.gd")


func run(owner_main) -> void:
	main = owner_main
	menu = main.menu
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _size(720, 1560)
	_dress()
	DirAccess.make_dir_recursive_absolute(OUT_TO)
	var p = menu.profile
	p.wallet = menu.ClubEconomy.default_wallet()
	p.wallet["gold"] = 1000
	p.bowl_skin = "club"
	p.bowl_color = 1
	menu.open_screen("home")
	await _wait(20)
	await _snap("home")
	menu.open_screen("shop")
	menu._set_shop_cat("cosmetics")
	await _developed()
	await _scrolls("shop", ["shop", "shop_2", "shop_3", "shop_4"], 1000)
	menu.pages["shop"].shelf = "colours"
	menu._paint_shop()
	await _developed()
	await _snap("shop_plain")
	await _sheet_of_all()
	menu.kit_tab = "bowl"
	for pane in 3:
		menu.kit_pane = pane
		menu.open_screen("customise")
		await _developed()
		await _snap("editor_%d" % pane)
	menu.kit_pane = 1
	menu._pick_skin("dragon")
	await _wait(20)
	await _snap("offer")
	menu._pick_choice(0)
	await _developed()
	await _snap("editor_dragon")
	_told("dragon bought", str(p.bowl_skin) == "dragon" and p.gold() == 300)
	menu._pick_skin("solar")
	await _wait(20)
	await _snap("offer_poor")
	menu._pick_choice(1)
	_told("solar not worn", str(p.bowl_skin) == "dragon" and p.gold() == 300)
	menu.kit_tab = "disc"
	menu._paint_kit()
	await _developed()
	await _snap("editor_disc")
	# Goes at the Range.
	p.wallet["gold"] = 7
	p.wallet["daily"] = {}
	for turn in 2:
		p.take_go("range")
	menu._launch_range()
	await _wait(40)
	_told("third go free", p.gold() == 7 and p.free_goes("range") == 0)
	main.current.points = 620
	main.current._finish_round()
	await _wait(60)
	await _snap("range_end")
	_told("round paid", p.gold() == 8)
	main.current.hud.again.emit()
	await _wait(20)
	_told("fourth go paid", p.gold() == 3 and not main.current.round_done)
	main.current._on_reset()
	_told("a fresh round is left alone", p.gold() == 3)
	main.current._finish_round()
	await _wait(60)
	await _snap("range_end_poor")
	main.current.hud.again.emit()
	await _wait(5)
	_told("no fifth go", p.gold() == 3 and main.current.round_done)
	main._leave()
	await _wait(20)
	var was = main.current
	menu._launch_range()
	await _wait(20)
	_told("menu says no", main.current == was and p.gold() == 3)
	await _snap("no_gold")
	menu._pick_choice(1)
	_told("and not now means no", main.current == was)
	p.wallet["gold"] = 50
	menu._launch_range()
	await _wait(20)
	await _snap("another_go")
	menu._pick_choice(0)
	await _wait(40)
	_told("bought from the menu", p.gold() == 45 and main.current != null)
	main._leave()
	await _wait(20)
	# On the green.
	p.wallet["gold"] = 20
	for id in ["molten", "watermelon", "peacock", "aurora", "diamond"]:
		for i in 4:
			p.set_slot(i, id, 1)
		p.bowl_skin = id
		p.wallet["daily"] = {}
		main._play({"rink": "range", "back": "home"})
		await _wait(150)
		await _snap("green_" + id)
	main._play({"rink": "lawn", "ditch": true, "back": "home", "match_index": 1, "opponent": "local"})
	await _wait(30)
	_told("matches are free", p.gold() == 20)
	print("CRAZY done looks faults=%d" % faults)
	get_tree().quit(0 if faults == 0 else 2)


func _told(what: String, ok: bool) -> void:
	if not ok:
		faults += 1
	print("CRAZY %s %s" % ["ok" if ok else "FAULT", what])


## Waits until every bowl on the page has had its picture taken.
func _developed() -> void:
	await _wait(8)
	var tries := 0
	while (menu.stand._busy or not menu.stand._queue.is_empty()) and tries < 2500:
		tries += 1
		await _wait(1)
	await _wait(12)


func _scrolls(page: String, names: Array, by: int) -> void:
	for i in names.size():
		var found: Array = menu.pages[page].find_children("*", "ScrollContainer", true, false)
		if not found.is_empty():
			(found[0] as ScrollContainer).scroll_vertical = by * i
		await _wait(5)
		await _snap(names[i])


func _sheet_of_all() -> void:
	var side := 200
	var sheet := Image.create(side * 7, side * 4, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#101a44"))
	for i in Looks.FANCY.size():
		var kit := {"bowl_skin": Looks.FANCY[i], "bowl_color": 1}
		menu.stand.photo(kit)
		await _developed()
		var shot: Texture2D = menu.stand.photo(kit)
		if shot == null:
			_told("%s has a picture" % Looks.FANCY[i], false)
			continue
		var image := shot.get_image()
		image.clear_mipmaps()
		image.resize(side, side, Image.INTERPOLATE_LANCZOS)
		sheet.blend_rect(image, Rect2i(0, 0, side, side), Vector2i(side * (i % 7), side * (i / 7)))
	sheet.convert(Image.FORMAT_RGB8)
	sheet.save_jpg(OUT_TO + "/all.jpg", 0.9)
