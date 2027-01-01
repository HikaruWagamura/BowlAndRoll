extends Node

## Gold packs bought with real money. This never decides what you are owed.
## The phone's store takes the payment, the club checks it with Google or
## Apple, and the gold is added when the club says so, once for each payment.

signal changed
signal said(line: String)
signal arrived(gold: int)

const PACKS := [
	{"id": "gold_100", "gold": 100},
	{"id": "gold_350", "gold": 350},
	{"id": "gold_650", "gold": 650},
	{"id": "gold_1500", "gold": 1500},
]
const SAID := {
	"cancelled": "",
	"pending": "Your payment is still going through. The gold comes when it clears.",
	"waiting": "You already paid for this one. Fetching your gold.",
	"unavailable": "The shop is not ready yet. Try again in a moment.",
	"failed": "That payment did not go through. You have not been given any gold.",
}
const RETRY := 20.0

var platform := ""
var club_open := false
var prices := {}
var busy := ""
var _plugin: Object
var _net: Node
var _profile
var _paid := {}
var _asked := {}
var _done := {}
var _checking := 0.0
var _look := 0.0
var _orders := 0
var _stops := -1
var _products_at := 0


func setup(profile, net: Node) -> void:
	_profile = profile
	if _net != net:
		_net = net
		net.gold_credit.connect(_on_credit)
		net.gold_refused.connect(_on_refused)
		net.shop_known.connect(_on_shop)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton("BowlStore"):
		use_plugin(Engine.get_singleton("BowlStore"))
	elif OS.get_name() == "iOS":
		platform = "apple"


func use_plugin(plugin: Object) -> void:
	_plugin = plugin
	platform = "google"
	# Android answers on its own thread.
	plugin.connect("products", _on_products, CONNECT_DEFERRED)
	plugin.connect("purchase", _on_purchase, CONNECT_DEFERRED)
	plugin.connect("stopped", _on_stopped, CONNECT_DEFERRED)


## Nothing is shown until the club can check a payment and the store has
## given real prices.
func ready_to_sell() -> bool:
	return platform != "" and club_open and not prices.is_empty()


func packs() -> Array:
	var out: Array = []
	var best := ""
	var most := 0.0
	for row in PACKS:
		if not prices.has(row["id"]):
			continue
		var price: Dictionary = prices[row["id"]]
		var cost := float(price.get("cost", 0.0))
		var each := float(row["gold"]) / cost if cost > 0.0 else 0.0
		if each > most:
			most = each
			best = str(row["id"])
		out.append({"id": row["id"], "gold": row["gold"], "price": str(price.get("price", "")), "best": false})
	for item in out:
		item["best"] = out.size() > 1 and item["id"] == best
	return out


func buy(ident: String) -> void:
	if busy != "" or not prices.has(ident):
		return
	# Never take money the club could not turn into gold.
	if not ready_to_sell() or _net == null or not _net.connected():
		said.emit("Connect to the internet to buy gold.")
		return
	busy = ident
	if _plugin != null:
		_plugin.call("buy", ident)
	else:
		_order({"op": "buy", "product": ident})
	changed.emit()


func _on_shop(open: Dictionary) -> void:
	var now: bool = platform != "" and bool(open.get(platform, false))
	var fresh := now and not club_open
	club_open = now
	if fresh:
		var ids: Array = []
		for row in PACKS:
			ids.append(row["id"])
		if _plugin != null:
			_plugin.call("load", JSON.stringify(ids))
		else:
			_order({"op": "load", "ids": ids})
	elif now:
		_recheck()
	# Signed in again: whatever was waiting can be asked about now.
	_asked.clear()
	_send_paid()
	changed.emit()


func _recheck() -> void:
	if _plugin != null:
		_plugin.call("recheck")
	elif platform == "apple":
		_order({"op": "recheck"})


func _on_products(text: String) -> void:
	var rows: Variant = JSON.parse_string(text)
	if typeof(rows) != TYPE_ARRAY:
		return
	prices.clear()
	for row in rows:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("price", "")) != "":
			prices[str(row.get("id", ""))] = row
	changed.emit()


func _on_purchase(text: String) -> void:
	var row: Variant = JSON.parse_string(text)
	if typeof(row) == TYPE_DICTIONARY:
		_hold(row)
		_checking = 25.0
		_send_paid()


func _hold(row: Dictionary) -> void:
	var receipt := str(row.get("receipt", ""))
	if receipt != "" and not _paid.has(receipt) and not _done.has(receipt):
		_paid[receipt] = str(row.get("product", ""))


func _send_paid() -> void:
	if _net == null or not _net.connected():
		return
	var now := Time.get_ticks_msec() / 1000.0
	for receipt in _paid:
		if now - float(_asked.get(receipt, -RETRY)) >= RETRY:
			_asked[receipt] = now
			_net.send_gold_receipt(platform, str(_paid[receipt]), str(receipt))


func _on_stopped(why: String) -> void:
	busy = ""
	var line := str(SAID.get(why, SAID["failed"]))
	if line != "":
		said.emit(line)
	changed.emit()


func _on_credit(row: Dictionary) -> void:
	var ident := str(row.get("id", ""))
	var receipt := str(row.get("receipt", ""))
	if ident == "" or _profile == null:
		return
	var gold := 0
	if not bool(row.get("taken", false)):
		gold = _profile.take_bought(ident, int(row.get("gold", 0)))
		_net.send_gold_taken(ident)
	if receipt != "":
		_let_go(receipt)
	if gold > 0:
		arrived.emit(gold)
	changed.emit()


func _on_refused(row: Dictionary) -> void:
	var receipt := str(row.get("receipt", ""))
	var why := str(row.get("reason", ""))
	var final := bool(row.get("final", false))
	if final:
		var buying := busy != ""
		# A payment the club turned down is never closed from here. If the club
		# is the one that is wrong, the player can still be paid or refunded.
		_let_go(receipt, why == "already_used")
		if buying:
			said.emit("%s could not confirm that payment, so no gold was added." % ("Apple" if platform == "apple" else "Google"))
	elif busy != "":
		busy = ""
		said.emit("Your payment is safe. The gold comes as soon as it is checked.")
	changed.emit()


## Done with. The store can forget it and sell the same pack again.
func _let_go(receipt: String, close: bool = true) -> void:
	busy = ""
	_checking = 0.0
	_paid.erase(receipt)
	_asked.erase(receipt)
	_done[receipt] = true
	if not close:
		return
	if _plugin != null:
		_plugin.call("finish", receipt)
	else:
		_order({"op": "finish", "receipt": receipt})


func _process(delta: float) -> void:
	_look += delta
	if _look < 0.5:
		return
	_look = 0.0
	if platform == "apple" and club_open:
		_read_apple()
	if not _paid.is_empty():
		_send_paid()
	if _checking > 0.0 and busy != "":
		_checking -= 0.5
		if _checking <= 0.0:
			busy = ""
			said.emit("Your payment is safe. The gold comes as soon as it is checked.")
			changed.emit()


# ---- iPhone: small files, read by native/ios/BowlStore.m ----------------------

func _order(body: Dictionary) -> void:
	if platform != "apple":
		return
	_orders += 1
	var path := "user://store_cmd_%010d_%04d.json" % [Time.get_ticks_msec(), _orders]
	var file := FileAccess.open(path + ".part", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(body))
	file.close()
	DirAccess.rename_absolute(path + ".part", path)


func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _read_apple() -> void:
	var at := int(FileAccess.get_modified_time("user://store_products.json")) if FileAccess.file_exists("user://store_products.json") else 0
	if at != _products_at or (at > 0 and prices.is_empty()):
		_products_at = at
		_on_products(FileAccess.get_file_as_string("user://store_products.json"))
	var paid: Variant = _read("user://store_paid.json")
	if typeof(paid) == TYPE_ARRAY:
		for row in paid:
			if typeof(row) == TYPE_DICTIONARY:
				_hold(row)
	var stop: Variant = _read("user://store_stopped.json")
	if typeof(stop) == TYPE_DICTIONARY:
		DirAccess.remove_absolute("user://store_stopped.json")
		if int(stop.get("n", 0)) != _stops:
			_stops = int(stop.get("n", 0))
			_on_stopped(str(stop.get("why", "failed")))
