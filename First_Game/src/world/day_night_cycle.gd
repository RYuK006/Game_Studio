class_name DayNightCycle
extends Node
## Lightweight coastal night -> foggy dawn -> overcast dusk lighting curve.
## Zero SDFGI/VoxelGI overhead; updates DirectionalLight3D and Environment only.

var _sun: DirectionalLight3D = null
var _env: Environment = null


func bind(sun_light: DirectionalLight3D, world_env: Environment) -> void:
	_sun = sun_light
	_env = world_env


func _process(_delta: float) -> void:
	if _sun == null or _env == null:
		return
	var hour: float = fmod(GameState.in_game_minutes / 60.0, 24.0)
	# Weight heavily toward moody nocturnal rain/dawn aesthetic
	var day_factor: float = clampf(sin((hour - 6.0) / 12.0 * PI), 0.0, 1.0)
	_sun.light_energy = lerpf(0.55, 1.35, day_factor)
	_sun.light_color = Color(0.56, 0.68, 0.94).lerp(Color(0.95, 0.86, 0.78), day_factor)
	_env.background_color = Color(0.020, 0.030, 0.050).lerp(Color(0.18, 0.22, 0.28), day_factor * 0.75)
	_env.ambient_light_energy = lerpf(0.72, 1.05, day_factor)
