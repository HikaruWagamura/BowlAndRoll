extends "res://scripts/premium/shots.gd"

## Buys gold packs from a pretend Google through a real club on this computer,
## and checks that money turns into gold exactly once.
##   node club/pretend_gold_club.mjs   then   godot --path . -- --goldshot

const OUT_TO := "/tmp/crazy"


class Till:
	extends Object
	signal products(text: String)
	signal purchase(text: String)
	signal stopped(why: String)
	var mode := "good"
	var made := 0
	var held := {}
	var closed: Array = []

	func load(_ids: String) -> void:
		products.emit(JSON.stringify([
			{"id": "gold_100", "price": "£0.99", "cost": 0.99}, {"id": "gold_350", "price": "£2.99", "cost": 2.99},
			{"id": "gold_650", "price": "£4.99", "cost": 4.99}, {"id": "gold_1500", "price": "£9.99", "cost": 9.99}]))

	func buy(product: String) -> void:
		if mode == "cancel":
			stopped.emit("cancelled")
			return
		if mode == "hold":
			return
		made += 1
		var receipt := "%s-%s-%d-%d" % [mode, product, made, Time.get_ticks_usec()]
		held[receipt] = product
		recheck()

	func recheck() -> void:
		for receipt in held:
			purchase.emit(JSON.stringify({"product": held[receipt], "receipt": receipt}))

	func finish(receipt: String) -> void:
		closed.append(receipt)
		held.erase(receipt)


var _bad := 0
var till: Till


func run(owner_main) -> void:
	main = owner_main
	menu = main.menu
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _size(720, 1560)
	_dress()
	DirAccess.make_dir_recursive_absolute(OUT_TO)
	menu.profile.name_claimed = true
	menu.profile.wallet["gold"] = 25
	till = Till.new()
	menu._ensure_live_net()
	var shop = menu.gold_store
	_say("nothing on sale without a store", not shop.ready_to_sell())
	shop.use_plugin(till)
	menu.live_net._ws = null
	menu.live_net._open()
	await _until(func() -> bool: return shop.ready_to_sell(), 20.0)
	_say("packs go on sale once the club and the store answer", shop.ready_to_sell() and shop.packs().size() == 4)
	menu.open_screen("shop")
	menu._set_shop_cat("gold")
	await _beat(1.0)
	await _keep("gold_page")

	till.mode = "hold"
	menu._buy_gold("gold_350")
	await _beat(0.6)
	await _keep("gold_wait")
	shop._on_stopped("cancelled")

	till.mode = "good"
	await _buy("gold_350", 350, "a paid pack adds its gold")
	_say("and the store is told it was delivered", till.closed.size() == 1 and till.held.is_empty())
	await _keep("gold_bought")
	till.held["good-gold_350-again"] = "gold_350"
	till.held.clear()
	shop._on_credit({"id": str(menu.profile.purse()["bought"][0]), "gold": 350})
	await _beat(0.5)
	_say("the same payment twice adds nothing", menu.profile.gold() == 375)
	await _buy("gold_1500", 1500, "a second pack works straight after")

	till.mode = "cancel"
	await _buy("gold_650", 0, "backing out costs and gives nothing")
	till.mode = "fake"
	await _buy("gold_650", 0, "a made-up receipt gives nothing")
	_say("and its payment is left open, not swallowed", till.closed.size() == 2 and till.held.size() == 1)
	till.held.clear()

	# The app dies between paying and being paid.
	till.mode = "good"
	shop._done.clear()
	shop._paid.clear()
	menu.live_net.gold_credit.disconnect(shop._on_credit)
	var before: int = menu.profile.gold()
	menu._buy_gold("gold_100")
	await _beat(2.0)
	_say("lost on the way, no gold yet", menu.profile.gold() == before)
	shop._paid.clear()
	shop.busy = ""
	menu.live_net.gold_credit.connect(shop._on_credit)
	menu.live_net._ws.close()
	await _until(func() -> bool: return menu.profile.gold() == before + 100, 15.0)
	_say("it arrives when the phone comes back", menu.profile.gold() == before + 100)
	await _beat(3.0)
	_say("and only once", menu.profile.gold() == before + 100)
	_say("the store is free to sell it again", till.held.is_empty())

	var copy = load("res://scripts/flickdisc_profile.gd").new()
	if copy.has_method("load_profile"):
		copy.load_profile()
		_say("bought gold is saved", copy.gold() == menu.profile.gold())
	menu.live_net._want = false
	menu.live_net._ws.close()
	await _beat(1.5)
	before = menu.profile.gold()
	var made := till.made
	menu._buy_gold("gold_100")
	await _beat(0.5)
	_say("offline, no money is taken", till.made == made and menu.profile.gold() == before)
	print("GOLD bad=%d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _say(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("GOLD %s %s (%d)" % ["ok" if ok else "BAD", what, menu.profile.gold()])


func _beat(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _until(done: Callable, secs: float) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while not done.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _buy(ident: String, gold: int, what: String) -> void:
	var before: int = menu.profile.gold()
	menu._buy_gold(ident)
	await _until(func() -> bool: return gold > 0 and menu.profile.gold() != before, 6.0 if gold > 0 else 2.5)
	await _beat(0.6)
	_say(what, menu.profile.gold() == before + gold)


func _keep(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [OUT_TO, name], 0.88)
