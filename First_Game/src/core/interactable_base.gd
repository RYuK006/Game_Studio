@abstract
class_name InteractableBase
extends Area3D
## Shared contract for physical 3D world interactables (fuse boxes, Wi-Fi drops,
## signal jammers, laptops, doors, fences, stashes, and dead-drop dongles).

@abstract func get_prompt() -> String
@abstract func interact(actor: Node3D) -> void


func can_interact(_actor: Node3D) -> bool:
	return true
