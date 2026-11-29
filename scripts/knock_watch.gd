extends Node

func _physics_process(_delta: float) -> void:
	var tree := get_tree()
	if tree == null:
		return
	if tree.has_method("tick"):
		tree.tick()
