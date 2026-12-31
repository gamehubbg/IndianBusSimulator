extends Control
## Complete Driving HUD: Speedometer, RPM, Gear, Fuel, Damage, Passenger count,
## Route & Stop info, Mini-map progress bar, Weather/Camera indicator,
## optional on-screen controls, Pause menu, and Mission Complete summary.

var _gc: GameplayController
var _bus: BusController
var _pax: PassengerSystem
var _weather: WeatherSystem

var _top_route_lbl: Label
var _top_pax_lbl: Label
var _top_meta_lbl: Label
var _speed_lbl: Label
var _gear_lbl: Label
var _rpm_bar: ProgressBar
var _fuel_bar: ProgressBar
var _health_bar: ProgressBar
var _toast_lbl: Label
var _minimap_progress: ProgressBar
var _pause_panel: Panel
var _complete_panel: Panel
var _complete_lbl: Label
var _toast_timer: float = 0.0
var _touch_box: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()


func bind_gameplay(gc: GameplayController, bus: BusController, pax: PassengerSystem, weather: WeatherSystem, route: Dictionary, mode: Dictionary) -> void:
	_gc = gc
	_bus = bus
	_pax = pax
	_weather = weather

	_top_route_lbl.text = "%s  •  %s" % [str(route.get("name", "")), str(mode.get("name", ""))]
	_bus.stats_updated.connect(_on_bus_stats)
	_pax.passenger_updated.connect(_on_pax_updated)
	_pax.announcement.connect(_show_toast)
	_weather.weather_changed.connect(func(w): _show_toast("Weather changed: %s" % w))


func _build_hud() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Top bar background
	var top_bg := ColorRect.new()
	top_bg.color = Color(0.06, 0.09, 0.14, 0.78)
	top_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bg.custom_minimum_size = Vector2(0, 56)
	top_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bg)

	var top_row := HBoxContainer.new()
	top_row.position = Vector2(18, 10)
	top_row.size = Vector2(1244, 38)
	top_row.add_theme_constant_override("separation", 20)
	add_child(top_row)

	_top_route_lbl = Label.new()
	_top_route_lbl.add_theme_font_size_override("font_size", 18)
	_top_route_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	_top_route_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_top_route_lbl)

	_top_pax_lbl = Label.new()
	_top_pax_lbl.text = "Pax: 0/36  |  ₹0"
	_top_pax_lbl.add_theme_font_size_override("font_size", 17)
	top_row.add_child(_top_pax_lbl)

	_top_meta_lbl = Label.new()
	_top_meta_lbl.text = "Clear  |  Chase"
	_top_meta_lbl.add_theme_font_size_override("font_size", 16)
	_top_meta_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	top_row.add_child(_top_meta_lbl)

	var pause_btn := Button.new()
	pause_btn.text = "⏸ PAUSE"
	pause_btn.custom_minimum_size = Vector2(96, 32)
	pause_btn.pressed.connect(func(): if _gc: _gc.toggle_pause())
	top_row.add_child(pause_btn)

	# Mini-map progress strip (top-center below header)
	_minimap_progress = ProgressBar.new()
	_minimap_progress.position = Vector2(440, 64)
	_minimap_progress.size = Vector2(400, 14)
	_minimap_progress.min_value = 0.0
	_minimap_progress.max_value = 1500.0
	_minimap_progress.show_percentage = false
	_minimap_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_minimap_progress)

	# Center toast notification
	_toast_lbl = Label.new()
	_toast_lbl.position = Vector2(240, 96)
	_toast_lbl.size = Vector2(800, 44)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 20)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.45))
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_lbl)

	# Bottom-left instrument cluster
	var dash := Panel.new()
	dash.position = Vector2(18, 520)
	dash.size = Vector2(310, 182)
	add_child(dash)

	_speed_lbl = Label.new()
	_speed_lbl.text = "0 km/h"
	_speed_lbl.position = Vector2(16, 10)
	_speed_lbl.add_theme_font_size_override("font_size", 32)
	_speed_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
	dash.add_child(_speed_lbl)

	_gear_lbl = Label.new()
	_gear_lbl.text = "1 (A)"
	_gear_lbl.position = Vector2(210, 12)
	_gear_lbl.add_theme_font_size_override("font_size", 28)
	_gear_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	dash.add_child(_gear_lbl)

	_rpm_bar = _make_labeled_bar(dash, "RPM", 60, Color(0.95, 0.62, 0.16), 2900.0)
	_fuel_bar = _make_labeled_bar(dash, "Fuel", 98, Color(0.28, 0.88, 0.42), 100.0)
	_health_bar = _make_labeled_bar(dash, "Body", 136, Color(0.42, 0.72, 1.0), 100.0)

	# Bottom-right interactive controls (touch / mouse friendly like reference screenshots)
	_touch_box = Control.new()
	_touch_box.position = Vector2(860, 528)
	_touch_box.size = Vector2(400, 174)
	_touch_box.visible = SettingsManager.show_touch_controls
	add_child(_touch_box)

	var grid := HBoxContainer.new()
	grid.position = Vector2(0, 0)
	grid.add_theme_constant_override("separation", 8)
	_touch_box.add_child(grid)

	_add_action_btn(grid, "◀", func(): if _bus: _bus.toggle_indicator_left())
	_add_action_btn(grid, "▶", func(): if _bus: _bus.toggle_indicator_right())
	_add_action_btn(grid, "HORN", func(): AudioManager.play_horn())
	_add_action_btn(grid, "DOOR", func(): if _bus: _bus.toggle_doors())
	_add_action_btn(grid, "LIGHT", func(): if _bus: _bus.toggle_headlights())
	_add_action_btn(grid, "CAM", func(): if _bus: _bus.cycle_camera())

	var pedals := HBoxContainer.new()
	pedals.position = Vector2(18, 66)
	pedals.add_theme_constant_override("separation", 12)
	_touch_box.add_child(pedals)

	var brake_btn := Button.new()
	brake_btn.text = "BRAKE"
	brake_btn.custom_minimum_size = Vector2(110, 88)
	brake_btn.button_down.connect(func(): if _bus: _bus.hud_brake = 1.0)
	brake_btn.button_up.connect(func(): if _bus: _bus.hud_brake = 0.0)
	pedals.add_child(brake_btn)

	var gas_btn := Button.new()
	gas_btn.text = "GAS"
	gas_btn.custom_minimum_size = Vector2(110, 88)
	gas_btn.button_down.connect(func(): if _bus: _bus.hud_throttle = 1.0)
	gas_btn.button_up.connect(func(): if _bus: _bus.hud_throttle = 0.0)
	pedals.add_child(gas_btn)

	# Pause Overlay
	_pause_panel = Panel.new()
	_pause_panel.position = Vector2(440, 190)
	_pause_panel.size = Vector2(400, 320)
	_pause_panel.visible = false
	add_child(_pause_panel)
	var pv := VBoxContainer.new()
	pv.position = Vector2(36, 26)
	pv.size = Vector2(328, 270)
	pv.add_theme_constant_override("separation", 14)
	_pause_panel.add_child(pv)
	var pt := Label.new()
	pt.text = "PAUSED"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 28)
	pv.add_child(pt)
	_add_menu_btn(pv, "Resume Driving", func(): if _gc: _gc.toggle_pause())
	_add_menu_btn(pv, "Cycle Weather", func(): if _weather: _weather.cycle_weather())
	_add_menu_btn(pv, "Restart Route", func(): if _gc: _gc.restart_session())
	_add_menu_btn(pv, "Main Menu", func(): if _gc: _gc.exit_to_menu())

	# Mission Complete Overlay
	_complete_panel = Panel.new()
	_complete_panel.position = Vector2(390, 190)
	_complete_panel.size = Vector2(500, 320)
	_complete_panel.visible = false
	add_child(_complete_panel)
	var cv := VBoxContainer.new()
	cv.position = Vector2(32, 26)
	cv.size = Vector2(436, 270)
	cv.add_theme_constant_override("separation", 14)
	_complete_panel.add_child(cv)
	_complete_lbl = Label.new()
	_complete_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_lbl.add_theme_font_size_override("font_size", 20)
	cv.add_child(_complete_lbl)
	_add_menu_btn(cv, "Drive Again", func(): if _gc: _gc.restart_session())
	_add_menu_btn(cv, "Return to Main Menu", func(): if _gc: _gc.exit_to_menu())


func _make_labeled_bar(parent: Control, label_text: String, y: float, col: Color, max_v: float) -> ProgressBar:
	var lbl := Label.new()
	lbl.text = label_text
	lbl.position = Vector2(16, y)
	lbl.add_theme_font_size_override("font_size", 14)
	parent.add_child(lbl)
	var pb := ProgressBar.new()
	pb.position = Vector2(68, y + 2)
	pb.size = Vector2(224, 20)
	pb.max_value = max_v
	pb.show_percentage = false
	pb.modulate = col
	parent.add_child(pb)
	return pb


func _add_action_btn(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(58, 46)
	b.pressed.connect(cb)
	parent.add_child(b)


func _add_menu_btn(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.pressed.connect(cb)
	parent.add_child(b)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_lbl.text = ""


func _on_bus_stats(d: Dictionary) -> void:
	_speed_lbl.text = "%d km/h" % int(round(float(d["speed_kmh"])))
	_gear_lbl.text = "%s (%s)" % [str(d["gear"]), "A" if d["auto_tx"] else "M"]
	_rpm_bar.value = float(d["rpm"])
	_fuel_bar.value = (float(d["fuel"]) / maxf(1.0, float(d["fuel_max"]))) * 100.0
	_health_bar.value = float(d["health"])
	var w_txt := _weather.get_weather_label() if _weather else "Clear"
	_top_meta_lbl.text = "%s  |  %s" % [w_txt, str(d["camera_name"])]
	if _bus:
		_minimap_progress.value = clampf(-_bus.global_position.z, 0.0, 1500.0)


func _on_pax_updated(info: Dictionary) -> void:
	_top_pax_lbl.text = "Pax: %d/%d  |  ₹%d  |  %s" % [
		int(info["onboard"]), int(info["capacity"]), int(info["revenue"]), str(info["status"])
	]


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_timer = 4.2


func set_pause_visible(v: bool) -> void:
	_pause_panel.visible = v


func show_mission_complete(title: String, pax: int, total_money: int, sat: float) -> void:
	_complete_lbl.text = "%s\n\nPassengers Carried: %d\nSatisfaction: %.0f%%\nTotal Earned (incl. drivers): ₹%d" % [
		title, pax, sat, total_money
	]
	_complete_panel.visible = true
