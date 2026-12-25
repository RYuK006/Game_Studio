class_name SaveableComponent
extends Node
## Duck-typed persistence helper base class for safehouses, server racks, and props.
## Subclasses override both methods with explicit return statements (Godot 4.7 rule).

func to_save_dict() -> Dictionary:
	return {}


func from_save_dict(_data: Dictionary) -> void:
	pass
