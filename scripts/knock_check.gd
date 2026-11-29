extends SceneTree

## Count bowl-bowl knocks for one collision. The old path fired every
## physics frame while they overlapped. Run:
##   godot --headless --path . --script res://scripts/knock_check.gd

var _knocks := 0
var _frames := 0
var _disc: Node3D


func _initialize() -> void:
	var world := Node3D.new()
	world.name = "KnockWorld"
	root.add_child(world)
	_disc = DiscController.new()
	_disc.name = "Thrown"
	world.add_child(_disc)
	_disc.global_position = Vector3(0.0, 0.0, 0.0)
	_disc.start_position = _disc.global_position
	var other: Node3D = Bowl.new()
	other.name = "Sitting"
	world.add_child(other)
	other.setup_disc(1, 1.0, 1)
	other.rest_at(Vector3(0.0, 0.0, -2.4))
	_disc.obstacles = [other]
	_disc.impacted.connect(_on_impacted)
	var watcher := Node.new()
	watcher.name = "Watch"
	watcher.set_script(load("res://scripts/knock_watch.gd"))
	world.add_child(watcher)
	call_deferred("_fire")


func _fire() -> void:
	_disc.fire_taken(Vector3(0.0, 0.0, -1.0), 0.62)


func _on_impacted(speed: float, hit_jack: bool, hit_bank: bool) -> void:
	if hit_jack or hit_bank:
		return
	_knocks += 1
	print("KNOCK n=%d speed=%.3f" % [_knocks, speed])


func tick() -> void:
	_frames += 1
	if _frames < 180:
		return
	var ok := _knocks >= 1 and _knocks <= 4
	print("KNOCKCHECK knocks=%d frames=%d ok=%s" % [_knocks, _frames, "1" if ok else "0"])
	quit(0 if ok else 2)
