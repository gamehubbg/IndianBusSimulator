class_name BusController
extends VehicleBody3D
## Realistic heavy Indian bus controller with VehicleWheel3D suspension,
## 6-speed gearbox (Auto & Manual), clutch, air brakes, indicators, doors,
## headlights, wipers, fuel, damage, and 6 camera views.

signal stats_updated(data: Dictionary)
signal impact_occurred(severity: float)

const GEAR_RATIOS := {
	-1: -0.58,
	0: 0.0,
	1: 0.42,
	2: 0.65,
	3: 0.85,
	4: 1.0,
	5: 1.15,
	6: 1.28
}

var bus_spec: Dictionary = {}
var refs: Dictionary = {}

# Physics parameters
var max_engine_force: float = 20000.0
var max_brake_force: float = 300.0
var max_speed_kmh: float = 95.0
var fuel_capacity: float = 200.0
var fuel_burn_rate: float = 0.02

# Runtime state
var current_gear: int = 1  # -1 = R, 0 = N, 1..6
var rpm: float = 750.0
var fuel: float = 200.0
var health: float = 100.0
var speed_kmh: float = 0.0
var distance_traveled_km: float = 0.0
var headlights_on: bool = false
var ind_left: bool = false
var ind_right: bool = false
var hazard_on: bool = false
var door_open: bool = false
var wipers_on: bool = false

# Touch/HUD override controls
var hud_throttle: float = 0.0
var hud_brake: float = 0.0
var hud_steer: float = 0.0

var _ind_timer: float = 0.0
var _ind_blink: bool = false
var _door_angle: float = 0.0
var _wiper_time: float = 0.0
var _prev_speed_ms: float = 0.0
var _brake_sound_cooldown: float = 0.0
var _camera_index: int = 1
var _camera: Camera3D
var _wheels: Array[VehicleWheel3D] = []

const CAMERA_NAMES := [
	"First-Person Driver",
	"Third-Person Chase",
	"Front Bumper",
	"Rear View",
	"Side View",
	"Cabin Interior"
]


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	setup_bus(GameData.selected_bus_id)


func setup_bus(bus_id: String) -> void:
	bus_spec = GameData.get_bus(bus_id)
	var eng_lvl := SaveManager.get_upgrade_level("engine")
	var brk_lvl := SaveManager.get_upgrade_level("brakes")
	var tank_lvl := SaveManager.get_upgrade_level("fuel_tank")
	var susp_lvl := SaveManager.get_upgrade_level("suspension")

	mass = float(bus_spec.get("mass_kg", 10000.0))
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.85, 0)
	max_engine_force = float(bus_spec.get("engine_force", 20000.0)) * (1.0 + eng_lvl * 0.12)
	max_brake_force = float(bus_spec.get("brake_force", 300.0)) * (1.0 + brk_lvl * 0.12)
	max_speed_kmh = float(bus_spec.get("max_speed_kmh", 95.0)) + eng_lvl * 4.0
	fuel_capacity = float(bus_spec.get("fuel_capacity", 200.0)) * (1.0 + tank_lvl * 0.15)
	fuel = fuel_capacity
	fuel_burn_rate = float(bus_spec.get("fuel_burn_rate", 0.02))
	health = SaveManager.get_bus_health(bus_id)

	var length := float(bus_spec.get("length", 11.2))
	var width := float(bus_spec.get("width", 2.48))
	var height := float(bus_spec.get("height", 3.15))
	var axles := int(bus_spec.get("axles", 2))

	# Collision shape
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width * 0.96, height * 0.82, length * 0.96)
	col.shape = box
	col.position = Vector3(0, 0.65 + height * 0.42, 0)
	add_child(col)

	# Build visuals
	refs = BusModelBuilder.build_bus_visuals(self, bus_spec)

	# Build VehicleWheel3D axles
	var susp_stiff := 36.0 + susp_lvl * 4.0
	var half_l := length * 0.5
	var wheel_x := width * 0.44
	var front_z := -half_l + 2.05
	var rear_z := half_l - 2.35

	_create_wheel(Vector3(-wheel_x, 0.52, front_z), true, false, susp_stiff)
	_create_wheel(Vector3(wheel_x, 0.52, front_z), true, false, susp_stiff)
	_create_wheel(Vector3(-wheel_x, 0.52, rear_z), false, true, susp_stiff)
	_create_wheel(Vector3(wheel_x, 0.52, rear_z), false, true, susp_stiff)
	if axles >= 3:
		_create_wheel(Vector3(-wheel_x, 0.52, rear_z + 1.35), false, true, susp_stiff)
		_create_wheel(Vector3(wheel_x, 0.52, rear_z + 1.35), false, true, susp_stiff)

	# Camera
	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 68.0
	_camera.far = SettingsManager.get_draw_distance() + 120.0
	add_child(_camera)
	_apply_camera_transform()


func _create_wheel(pos: Vector3, is_steer: bool, is_traction: bool, susp_stiff: float) -> void:
	var w := VehicleWheel3D.new()
	w.position = pos
	w.use_as_steering = is_steer
	w.use_as_traction = is_traction
	w.wheel_radius = 0.52
	w.wheel_rest_length = 0.22
	w.wheel_friction_slip = 3.2
	w.suspension_stiffness = susp_stiff
	w.suspension_travel = 0.24
	w.damping_compression = 3.6
	w.damping_relaxation = 4.4
	# Default 6000 N is far too weak for a multi-tonne bus (it sank and got stuck)
	w.suspension_max_force = mass * 9.8

	var tire := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.52
	cyl.bottom_radius = 0.52
	cyl.height = 0.32
	cyl.radial_segments = 16
	tire.mesh = cyl
	tire.rotation_degrees.z = 90.0
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.11, 0.11, 0.12)
	tm.roughness = 0.88
	tire.material_override = tm
	w.add_child(tire)

	var rim := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.30
	rc.bottom_radius = 0.30
	rc.height = 0.34
	rc.radial_segments = 12
	rim.mesh = rc
	rim.rotation_degrees.z = 90.0
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.75, 0.77, 0.80)
	rm.metallic = 0.8
	rm.roughness = 0.28
	rim.material_override = rm
	w.add_child(rim)

	add_child(w)
	_wheels.append(w)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_camera"):
		cycle_camera()
	elif event.is_action_pressed("headlights"):
		toggle_headlights()
	elif event.is_action_pressed("indicator_left"):
		toggle_indicator_left()
	elif event.is_action_pressed("indicator_right"):
		toggle_indicator_right()
	elif event.is_action_pressed("hazard_lights"):
		toggle_hazard()
	elif event.is_action_pressed("toggle_doors"):
		toggle_doors()
	elif event.is_action_pressed("toggle_wipers"):
		wipers_on = not wipers_on
	elif event.is_action_pressed("horn"):
		AudioManager.play_horn()
	elif event.is_action_pressed("gear_up"):
		shift_gear(1)
	elif event.is_action_pressed("gear_down"):
		shift_gear(-1)
	elif event.is_action_pressed("toggle_transmission"):
		SettingsManager.auto_transmission = not SettingsManager.auto_transmission
		SettingsManager.save_settings()


func _physics_process(delta: float) -> void:
	var spd_ms := linear_velocity.length()
	speed_kmh = spd_ms * 3.6
	distance_traveled_km += (spd_ms * delta) / 1000.0
	_brake_sound_cooldown = maxf(0.0, _brake_sound_cooldown - delta)

	# Gather input (keyboard + HUD touch override)
	var throttle_in := maxf(Input.get_action_strength("throttle"), hud_throttle)
	var brake_in := maxf(Input.get_action_strength("brake"), hud_brake)
	var steer_in := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	if absf(hud_steer) > 0.02:
		steer_in = hud_steer
	var handbrake := Input.is_action_pressed("handbrake")
	var clutch_held := Input.is_action_pressed("clutch")

	# Speed-dependent steering for heavy bus feel
	var sens := SettingsManager.steering_sensitivity
	var max_steer := lerpf(0.46, 0.19, clampf(speed_kmh / 105.0, 0.0, 1.0)) * sens
	steering = move_toward(steering, steer_in * max_steer, delta * 1.9)

	# Rotate cabin steering wheel
	var sw: Node3D = refs.get("steering_wheel")
	if sw:
		sw.rotation.z = lerpf(sw.rotation.z, steering * 4.5, delta * 10.0)

	# Automatic transmission logic
	if SettingsManager.auto_transmission:
		if current_gear >= 1:
			if speed_kmh > 78.0 and current_gear < 6:
				current_gear = 6; AudioManager.play_gear_shift()
			elif speed_kmh > 60.0 and current_gear < 5:
				current_gear = 5; AudioManager.play_gear_shift()
			elif speed_kmh > 44.0 and current_gear < 4:
				current_gear = 4; AudioManager.play_gear_shift()
			elif speed_kmh > 28.0 and current_gear < 3:
				current_gear = 3; AudioManager.play_gear_shift()
			elif speed_kmh > 14.0 and current_gear < 2:
				current_gear = 2; AudioManager.play_gear_shift()
			elif speed_kmh < 10.0 and current_gear > 1:
				current_gear = 1
		# Allow smooth reverse when stopped and pressing brake
		if brake_in > 0.5 and speed_kmh < 2.2 and throttle_in < 0.05:
			current_gear = -1
		elif throttle_in > 0.2 and current_gear == -1 and speed_kmh < 2.5:
			current_gear = 1

	# Compute drive / brake forces
	var drive_force := 0.0
	var brake_val := 0.0
	var ratio: float = float(GEAR_RATIOS.get(current_gear, 0.0))

	if fuel > 0.0 and health > 0.0 and not clutch_held and not door_open:
		if current_gear == -1:
			# Auto: brake pedal reverses, throttle stops the bus. Manual: throttle reverses.
			var auto_tx := SettingsManager.auto_transmission
			var rev_in := brake_in if auto_tx else throttle_in
			if auto_tx and throttle_in > 0.05:
				rev_in = 0.0
				brake_val = throttle_in * max_brake_force
			if speed_kmh < 26.0:
				drive_force = -rev_in * max_engine_force * 0.62
		elif current_gear > 0:
			if speed_kmh < max_speed_kmh:
				var dmg_factor := lerpf(0.6, 1.0, health / 100.0)
				drive_force = throttle_in * max_engine_force * (1.15 - minf(0.45, ratio * 0.28)) * dmg_factor
			# Engine braking when coasting
			if throttle_in < 0.05 and speed_kmh > 4.0:
				brake_val = max_brake_force * 0.08
	else:
		# Safety interlock: slightly hold bus when door open
		if door_open and speed_kmh < 6.0:
			brake_val = max_brake_force * 0.35

	if brake_in > 0.05 and current_gear != -1:
		brake_val = maxf(brake_val, brake_in * max_brake_force)
		if brake_in > 0.6 and speed_kmh > 14.0 and _brake_sound_cooldown <= 0.0:
			AudioManager.play_air_brake()
			_brake_sound_cooldown = 1.6
	if handbrake:
		brake_val = max_brake_force * 1.35

	# VehicleBody3D drives toward +Z, but this bus model faces -Z
	engine_force = -drive_force
	brake = brake_val

	# RPM calculation & fuel burn
	var gear_spd_norm := clampf(speed_kmh / maxf(18.0, float(max(1, abs(current_gear))) * 18.0), 0.0, 1.0)
	var target_rpm := 720.0 + gear_spd_norm * 1650.0 + throttle_in * 550.0
	rpm = lerpf(rpm, clampf(target_rpm, 680.0, 2900.0), delta * 6.0)
	if fuel > 0.0:
		fuel = maxf(0.0, fuel - (0.002 + throttle_in * fuel_burn_rate * 2.2) * delta)
	AudioManager.update_engine((rpm - 680.0) / 2200.0, speed_kmh)

	# Update lights & door animation
	_update_lights_and_door(delta, brake_in > 0.05 or handbrake)
	_apply_camera_transform()
	_prev_speed_ms = spd_ms

	emit_signal("stats_updated", {
		"speed_kmh": speed_kmh,
		"rpm": rpm,
		"gear": get_gear_label(),
		"fuel": fuel,
		"fuel_max": fuel_capacity,
		"health": health,
		"headlights": headlights_on,
		"ind_left": ind_left,
		"ind_right": ind_right,
		"hazard": hazard_on,
		"door_open": door_open,
		"auto_tx": SettingsManager.auto_transmission,
		"camera_name": CAMERA_NAMES[_camera_index],
		"distance_km": distance_traveled_km
	})


func _update_lights_and_door(delta: float, braking: bool) -> void:
	# Brake lights
	var bm: Array = refs.get("brake_meshes", [])
	var bmat: Material = refs.get("mat_brake_on") if braking else refs.get("mat_brake_off")
	for m in bm:
		m.material_override = bmat

	# Indicators
	if ind_left or ind_right or hazard_on:
		_ind_timer += delta
		if _ind_timer >= 0.42:
			_ind_timer = 0.0
			_ind_blink = not _ind_blink
			if _ind_blink:
				AudioManager.play_indicator_tick()
	else:
		_ind_blink = false
		_ind_timer = 0.0

	var left_lit := _ind_blink and (ind_left or hazard_on)
	var right_lit := _ind_blink and (ind_right or hazard_on)
	for m in refs.get("ind_left_meshes", []):
		m.material_override = refs.get("mat_ind_on") if left_lit else refs.get("mat_ind_off")
	for m in refs.get("ind_right_meshes", []):
		m.material_override = refs.get("mat_ind_on") if right_lit else refs.get("mat_ind_off")

	# Door swing
	var target_ang := deg_to_rad(-82.0) if door_open else 0.0
	_door_angle = move_toward(_door_angle, target_ang, delta * 2.4)
	var dp: Node3D = refs.get("door_pivot")
	if dp:
		dp.rotation.y = _door_angle

	# Wipers
	var wp: Node3D = refs.get("wiper_pivot")
	if wp:
		if wipers_on:
			_wiper_time += delta * 4.5
			wp.rotation.z = sin(_wiper_time) * 0.65
		else:
			wp.rotation.z = move_toward(wp.rotation.z, 0.0, delta * 2.0)


func _on_body_entered(_body: Node) -> void:
	if _prev_speed_ms > 5.0:
		var dmg := clampf((_prev_speed_ms - 4.0) * 1.4, 0.5, 18.0)
		health = maxf(0.0, health - dmg)
		SaveManager.set_bus_health(str(bus_spec.get("id", "tata_starbus")), health)
		emit_signal("impact_occurred", dmg)


func _apply_camera_transform() -> void:
	if not _camera:
		return
	var l := float(bus_spec.get("length", 11.2))
	var w := float(bus_spec.get("width", 2.48))
	var h := float(bus_spec.get("height", 3.15))
	var half_l := l * 0.5

	match _camera_index:
		0: # First-Person Driver (Right-hand drive Indian cabin)
			_camera.position = Vector3(w * 0.27, 2.25, -half_l + 1.18)
			_camera.rotation_degrees = Vector3(-4, 0, 0)
			_camera.fov = 72.0
		1: # Third-Person Chase
			_camera.position = Vector3(0, h + 3.4, half_l + 11.5)
			_camera.rotation_degrees = Vector3(-14, 0, 0)
			_camera.fov = 66.0
		2: # Front Bumper
			_camera.position = Vector3(0, 1.45, -half_l - 0.55)
			_camera.rotation_degrees = Vector3(-2, 0, 0)
			_camera.fov = 74.0
		3: # Rear View
			_camera.position = Vector3(0, h + 1.2, half_l + 5.8)
			_camera.rotation_degrees = Vector3(-12, 180, 0)
			_camera.fov = 70.0
		4: # Side View
			_camera.position = Vector3(w + 7.2, 2.8, 0.5)
			_camera.rotation_degrees = Vector3(-8, 90, 0)
			_camera.fov = 64.0
		5: # Cabin Interior (Passenger aisle)
			_camera.position = Vector3(0, 2.38, -half_l + 3.6)
			_camera.rotation_degrees = Vector3(-6, 0, 0)
			_camera.fov = 78.0


func cycle_camera() -> void:
	_camera_index = (_camera_index + 1) % CAMERA_NAMES.size()
	_apply_camera_transform()


func toggle_headlights() -> void:
	headlights_on = not headlights_on
	for m in refs.get("head_meshes", []):
		m.material_override = refs.get("mat_head_on") if headlights_on else refs.get("mat_head_off")
	for s in refs.get("spot_lights", []):
		s.visible = headlights_on


func toggle_indicator_left() -> void:
	ind_left = not ind_left
	if ind_left:
		ind_right = false
		hazard_on = false


func toggle_indicator_right() -> void:
	ind_right = not ind_right
	if ind_right:
		ind_left = false
		hazard_on = false


func toggle_hazard() -> void:
	hazard_on = not hazard_on


func toggle_doors() -> void:
	if speed_kmh > 8.0 and not door_open:
		return
	door_open = not door_open
	AudioManager.play_door()


func shift_gear(delta_g: int) -> void:
	current_gear = clampi(current_gear + delta_g, -1, 6)
	AudioManager.play_gear_shift()


func get_gear_label() -> String:
	if current_gear == -1: return "R"
	if current_gear == 0: return "N"
	return str(current_gear)


func refuel_full() -> void:
	fuel = fuel_capacity
