class_name ProceduralNoirAudio
extends Node
## Lightweight procedural coastal rain/drone ambience via AudioStreamGenerator.
## Zero external audio files required; respects Godot 4.7 area_mask=1 rule.

const SAMPLE_RATE: float = 22050.0

var _player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _phase: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_rng.randomize()
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.25

	_player = AudioStreamPlayer.new()
	_player.stream = gen
	_player.volume_db = -20.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames: int = _playback.get_frames_available()
	var stress: float = clampf(HeatManager.paranoia / 100.0, 0.0, 1.0)
	for _i: int in range(frames):
		# Soft rain hiss + subtle low noir sub-drone modulated by paranoia
		var rain: float = (_rng.randf() * 2.0 - 1.0) * 0.14
		var drone: float = sin(_phase * TAU) * (0.04 + stress * 0.05)
		_phase = fmod(_phase + (52.0 + stress * 18.0) / SAMPLE_RATE, 1.0)
		var s: float = rain + drone
		_playback.push_frame(Vector2(s, s))
