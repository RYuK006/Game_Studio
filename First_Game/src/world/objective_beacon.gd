class_name ObjectiveBeacon
extends Node3D
## Thin glowing cyan waypoint pillar hovering over the active CampaignTracker target.

var _pillar: MeshInstance3D = null
var _pulse: float = 0.0


func _ready() -> void:
	_pillar = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.14
	cm.bottom_radius = 0.34
	cm.height = 42.0
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.22, 0.94, 0.86, 0.32)
	cm.material = mat
	_pillar.mesh = cm
	_pillar.position = Vector3(0.0, 21.0, 0.0)
	add_child(_pillar)


func set_target(pos: Vector3, active: bool) -> void:
	visible = active
	if active:
		global_position = Vector3(pos.x, 0.0, pos.z)


func _process(delta: float) -> void:
	if not visible or _pillar == null:
		return
	_pulse += delta * 2.8
	var s: float = 0.85 + 0.25 * sin(_pulse)
	_pillar.scale = Vector3(s, 1.0, s)
