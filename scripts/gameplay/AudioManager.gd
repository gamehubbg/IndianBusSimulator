extends Node
## Audio manager using locally generated royalty-free WAV files.

var _engine_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _brake_player: AudioStreamPlayer
var _indicator_player: AudioStreamPlayer
var _door_player: AudioStreamPlayer
var _gear_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _road_player: AudioStreamPlayer

var master_volume: float = 0.85


func _ready() -> void:
	_engine_player = _make_player("res://assets/sounds/engine_diesel.wav", true, -10.0)
	_horn_player = _make_player("res://assets/sounds/horn_indian.wav", false, -4.0)
	_brake_player = _make_player("res://assets/sounds/air_brake.wav", false, -8.0)
	_indicator_player = _make_player("res://assets/sounds/indicator_tick.wav", false, -14.0)
	_door_player = _make_player("res://assets/sounds/door_pneumatic.wav", false, -7.0)
	_gear_player = _make_player("res://assets/sounds/gear_shift.wav", false, -9.0)
	_rain_player = _make_player("res://assets/sounds/rain_loop.wav", true, -24.0)
	_road_player = _make_player("res://assets/sounds/road_ambience.wav", true, -16.0)
	apply_volume(master_volume)


func _make_player(path: String, looping: bool, vol_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		var stream := load(path)
		if stream is AudioStreamWAV and looping:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		p.stream = stream
	p.volume_db = vol_db
	add_child(p)
	return p


func apply_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	var db := linear_to_db(max(master_volume, 0.001))
	AudioServer.set_bus_volume_db(0, db if master_volume > 0.01 else -80.0)


func start_driving_audio() -> void:
	if _engine_player.stream and not _engine_player.playing:
		_engine_player.play()
	if _road_player.stream and not _road_player.playing:
		_road_player.play()


func stop_driving_audio() -> void:
	_engine_player.stop()
	_road_player.stop()
	_rain_player.stop()


func update_engine(rpm_ratio: float, speed_kmh: float) -> void:
	if _engine_player.stream:
		_engine_player.pitch_scale = lerpf(0.72, 1.95, clampf(rpm_ratio, 0.0, 1.0))
		_engine_player.volume_db = lerpf(-14.0, -5.0, clampf(rpm_ratio, 0.0, 1.0))
	if _road_player.stream:
		var spd := clampf(speed_kmh / 100.0, 0.0, 1.0)
		_road_player.volume_db = lerpf(-28.0, -10.0, spd)
		_road_player.pitch_scale = lerpf(0.85, 1.25, spd)


func set_rain_intensity(intensity: float) -> void:
	if not _rain_player.stream:
		return
	if intensity > 0.05:
		if not _rain_player.playing:
			_rain_player.play()
		_rain_player.volume_db = lerpf(-28.0, -7.0, clampf(intensity, 0.0, 1.0))
	else:
		_rain_player.stop()


func play_horn() -> void:
	if _horn_player.stream and not _horn_player.playing:
		_horn_player.play()


func play_air_brake() -> void:
	if _brake_player.stream and not _brake_player.playing:
		_brake_player.play()


func play_indicator_tick() -> void:
	if _indicator_player.stream:
		_indicator_player.play()


func play_door() -> void:
	if _door_player.stream:
		_door_player.play()


func play_gear_shift() -> void:
	if _gear_player.stream:
		_gear_player.play()
