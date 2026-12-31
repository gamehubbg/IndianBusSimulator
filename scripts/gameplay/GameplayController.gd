class_name GameplayController
extends Node3D
## Orchestrates the complete 3D driving gameplay session:
## Bus spawning, Indian world, AI traffic, passengers, weather, modes, HUD & pause.

var bus: BusController
var traffic: TrafficManager
var passengers: PassengerSystem
var weather: WeatherSystem
var hud: Control

var route_data: Dictionary = {}
var mode_data: Dictionary = {}
var time_remaining: float = 180.0
var toll_paid: bool = false
var mission_finished: bool = false


func _ready() -> void:
	route_data = GameData.get_route(GameData.selected_route_id)
	mode_data = GameData.get_mode(GameData.selected_mode_id)

	# Build Indian 3D world
	var world_info := IndianWorldBuilder.build_world(self, route_data)

	# Spawn player bus in the LEFT-hand lane (Indian driving rules!)
	bus = BusController.new()
	bus.position = Vector3(-4.2, 0.35, 0.0)
	add_child(bus)
	bus.impact_occurred.connect(_on_bus_impact)

	# Attach Weather & Day/Night system
	weather = WeatherSystem.new()
	add_child(weather)
	var init_weather := str(route_data.get("weather", "clear"))
	if mode_data["id"] == "mountain":
		init_weather = "fog"
	weather.setup(bus, float(route_data.get("time_of_day", 0.35)), init_weather, world_info["road_materials"])

	# Attach TrafficManager (Indian left-hand traffic + pedestrians)
	traffic = TrafficManager.new()
	add_child(traffic)
	traffic.setup(bus, world_info["traffic_lights"])

	# Attach PassengerSystem
	passengers = PassengerSystem.new()
	add_child(passengers)
	var bus_spec := GameData.get_bus(GameData.selected_bus_id)
	passengers.setup(world_info["stops"], int(bus_spec.get("seats", 36)), int(route_data.get("base_fare", 120)))
	passengers.route_completed.connect(_on_route_completed)

	# Start driving audio
	AudioManager.start_driving_audio()

	# Instance HUD
	var hud_scene := load("res://scenes/gameplay/DrivingHUD.tscn") as PackedScene
	if hud_scene:
		hud = hud_scene.instantiate()
		add_child(hud)
		hud.bind_gameplay(self, bus, passengers, weather, route_data, mode_data)

	# Parking bay visual marker for Parking Challenge
	if mode_data["id"] == "parking":
		var bay := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(4.2, 0.12, 14.5)
		bay.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.15, 0.92, 0.25, 0.6)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bay.material_override = mat
		bay.position = Vector3(-4.2, 0.12, -95.0)
		add_child(bay)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		toggle_pause()
	elif event.is_action_pressed("cycle_weather"):
		weather.cycle_weather()
	elif event.is_action_pressed("interact_stop"):
		# Refuel at petrol pump or pay toll manually
		if absf(bus.global_position.z + 640.0) < 35.0:
			var cost := 600
			if SaveManager.spend_money(cost):
				bus.refuel_full()
				passengers.emit_signal("announcement", "Refueled tank full at Petrol Pump! (-₹%d)" % cost)


func _process(delta: float) -> void:
	if mission_finished or get_tree().paused:
		return

	passengers.update_passenger_logic(delta, bus)

	# Toll plaza deduction at z = -420
	if not toll_paid and bus.global_position.z < -420.0:
		toll_paid = true
		var fee := int(route_data.get("toll_fee", 0))
		if fee > 0:
			SaveManager.spend_money(fee)
			passengers.emit_signal("announcement", "FASTag Toll Plaza paid: -₹%d" % fee)

	# Mode-specific objectives
	if mode_data["id"] == "time_trial":
		time_remaining = maxf(0.0, time_remaining - delta)
		if time_remaining <= 0.0:
			_finish_mission("Time Trial Failed — Out of time!", 0, 0, 0)
	elif mode_data["id"] == "parking":
		var dist_bay := bus.global_position.distance_to(Vector3(-4.2, 0.35, -95.0))
		if dist_bay < 5.0 and bus.speed_kmh < 1.5:
			_finish_mission("Parking Challenge Passed! Perfect park.", 0, 1800, 100.0)


func _on_bus_impact(severity: float) -> void:
	passengers.on_bus_impact(severity)


func _on_route_completed(summary: Dictionary) -> void:
	if mission_finished:
		return
	var route_reward := int(route_data.get("reward_money", 2000))
	var bonus := route_reward + int(summary.get("bonus", 0))
	_finish_mission(
		"Route Completed: %s!" % str(route_data.get("name", "")),
		int(summary.get("passengers", 0)),
		bonus,
		float(summary.get("satisfaction", 90.0))
	)


func _finish_mission(title: String, pax: int, bonus: int, sat: float) -> void:
	mission_finished = true
	AudioManager.stop_driving_audio()
	var total := SaveManager.record_mission_complete(pax, bus.distance_traveled_km, bonus)
	if hud and hud.has_method("show_mission_complete"):
		hud.show_mission_complete(title, pax, total, sat)


func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	if hud and hud.has_method("set_pause_visible"):
		hud.set_pause_visible(get_tree().paused)


func exit_to_menu() -> void:
	get_tree().paused = false
	AudioManager.stop_driving_audio()
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")


func restart_session() -> void:
	get_tree().paused = false
	AudioManager.stop_driving_audio()
	get_tree().reload_current_scene()
