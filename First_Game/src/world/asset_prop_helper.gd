class_name AssetPropHelper
extends RefCounted
## Instantiates exported GLB props cleanly with graceful fallback if missing.


static func try_spawn_glb(parent: Node3D, glb_path: String, node_name: String, pos: Vector3, rot_y: float = 0.0, scale_vec: Vector3 = Vector3.ONE) -> Node3D:
	if not ResourceLoader.exists(glb_path):
		return null
	var packed: PackedScene = load(glb_path) as PackedScene
	if packed == null:
		return null
	var inst: Node3D = packed.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = node_name
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = scale_vec
	parent.add_child(inst)
	return inst
