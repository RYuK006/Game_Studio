class_name GreyboxInteractables
extends RefCounted
## Concrete InteractableBase props for Phase 1 physical 3rd-person sabotage & safehouse loop.

class WorldProp extends InteractableBase:
	signal triggered(prop_id: StringName, actor: Node3D)

	@export var prop_id: StringName = &"prop"
	@export var prompt_text: String = "Interact"

	func _ready() -> void:
		body_entered.connect(func(b: Node3D) -> void:
			if b is PlayerController:
				(b as PlayerController).register_interactable(self)
		)
		body_exited.connect(func(b: Node3D) -> void:
			if b is PlayerController:
				(b as PlayerController).unregister_interactable(self)
		)

	func get_prompt() -> String:
		return prompt_text

	func interact(actor: Node3D) -> void:
		triggered.emit(prop_id, actor)
		return
