class_name WeatherSystem
extends Node3D
## Dynamic Day/Night & Indian Weather System (Clear, Fog, Rain, Thunderstorm).
## Uses lightweight CPUParticles3D & simple Environment settings for smooth i7-2600S FPS.

signal weather_changed(label: String)

var sun: DirectionalLight3D
var world_env: WorldEnvironment
var env: Environment
var rain_particles: CPUParticles3D
var road_materials: Array[StandardMaterial3D] = []

var time_of_day: float = 0.35  # 0.0 = midnight, 0.25 = sunrise, 0.5 = noon, 0.75 = sunset
var weather_mode: String = "clear"  # clear, fog, rain, storm
var _weather_list := ["clear", "fog", "rain", "storm"]
var _lightning_timer: float = 0.0
var _player_bus: Node3D


func setup(bus: Node3D, initial_time: float, initial_weather: String, road_mats: Array[StandardMaterial3D]) -> void:
	_player_bus = bus
	time_of_day = initial_time
	weather_mode = initial_weather if initial_weather in _weather_list else "clear"
	road_materials = road_mats

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = SettingsManager.graphics_quality != "Low"
	sun.light_energy = 1.25
	add_child(sun)

	world_env = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	world_env.environment = env
	add_child(world_env)

	# Lightweight rain particle emitter following the player bus
	rain_particles = CPUParticles3D.new()
	rain_particles.amount = 180 if SettingsManager.graphics_quality in ["Low", "Medium"] else 320
	rain_particles.lifetime = 0.85
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(18, 1, 22)
	rain_particles.direction = Vector3(0.08, -1.0, 0.0)
	rain_particles.spread = 4.0
	rain_particles.initial_velocity_min = 18.0
	rain_particles.initial_velocity_max = 22.0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.03, 0.75, 0.03)
	rain_particles.mesh = drop
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.75, 0.84, 0.96, 0.55)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_particles.material_override = dm
	rain_particles.emitting = false
	add_child(rain_particles)

	_apply_atmosphere()


func _process(delta: float) -> void:
	# Slow natural day/night cycle (~12 minutes per full day)
	time_of_day = fmod(time_of_day + delta * 0.0014, 1.0)
	if _player_bus:
		rain_particles.global_position = _player_bus.global_position + Vector3(0, 14.0, -8.0)

	if weather_mode == "storm":
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(5.0, 12.0)
			env.ambient_light_energy = 2.1
		else:
			env.ambient_light_energy = move_toward(env.ambient_light_energy, 0.35, delta * 3.5)

	_apply_sun_and_sky()


func cycle_weather() -> void:
	var idx := _weather_list.find(weather_mode)
	weather_mode = _weather_list[(idx + 1) % _weather_list.size()]
	_apply_atmosphere()
	emit_signal("weather_changed", get_weather_label())


func _apply_atmosphere() -> void:
	var raining := weather_mode == "rain" or weather_mode == "storm"
	rain_particles.emitting = raining
	AudioManager.set_rain_intensity(0.85 if weather_mode == "storm" else (0.55 if weather_mode == "rain" else 0.0))

	# Wet road reflection sheen in rain/storm
	for rm in road_materials:
		rm.roughness = 0.28 if raining else 0.84
		rm.metallic = 0.22 if raining else 0.0

	match weather_mode:
		"clear":
			env.fog_density = 0.0022
		"fog":
			env.fog_density = 0.014
		"rain":
			env.fog_density = 0.0075
		"storm":
			env.fog_density = 0.011


func _apply_sun_and_sky() -> void:
	var angle := (time_of_day - 0.25) * TAU
	var sun_height := sin(angle)  # -1 night .. +1 noon
	sun.rotation.x = -clampf(sun_height * 1.1, -0.2, 1.35)
	sun.rotation.y = deg_to_rad(-32.0)

	var sky_col: Color
	if sun_height > 0.25:
		# Daytime
		sky_col = Color(0.50, 0.72, 0.94)
		sun.light_color = Color(1.0, 0.96, 0.88)
		sun.light_energy = 1.25
		if weather_mode != "storm":
			env.ambient_light_energy = 0.68
	elif sun_height > -0.05:
		# Sunrise / Sunset
		sky_col = Color(0.90, 0.56, 0.36)
		sun.light_color = Color(1.0, 0.62, 0.34)
		sun.light_energy = 0.88
		if weather_mode != "storm":
			env.ambient_light_energy = 0.45
	else:
		# Night
		sky_col = Color(0.05, 0.08, 0.16)
		sun.light_color = Color(0.45, 0.58, 0.85)
		sun.light_energy = 0.32
		if weather_mode != "storm":
			env.ambient_light_energy = 0.26

	if weather_mode in ["rain", "storm"]:
		sky_col = sky_col.darkened(0.42)
		sun.light_energy *= 0.55
	elif weather_mode == "fog":
		sky_col = sky_col.lerp(Color(0.76, 0.79, 0.82), 0.62)

	env.background_color = sky_col
	env.fog_light_color = sky_col


func get_weather_label() -> String:
	match weather_mode:
		"clear": return "Clear"
		"fog": return "Foggy"
		"rain": return "Rain"
		"storm": return "Thunderstorm"
	return "Clear"
