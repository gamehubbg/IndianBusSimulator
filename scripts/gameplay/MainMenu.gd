extends Control
## Complete working Main Menu, Bus Selection (10 buses), Route & Mode Selection,
## Garage (upgrades, repairs, hired drivers, company stats), and Settings.

var _panels: Dictionary = {}
var _money_lbl: Label
var _xp_lbl: Label
var _status_lbl: Label
var _bus_list: VBoxContainer
var _route_list: VBoxContainer
var _mode_list: VBoxContainer
var _garage_box: VBoxContainer


func _ready() -> void:
	_build_ui()
	_refresh_header()
	_show_panel("home")


func _build_ui() -> void:
	# Rich dark highway gradient background
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.12, 0.18)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Saffron top accent bar
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.95, 0.48, 0.10)
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.custom_minimum_size = Vector2(0, 6)
	add_child(top_bar)

	# Header
	var header := HBoxContainer.new()
	header.position = Vector2(36, 22)
	header.size = Vector2(1208, 56)
	add_child(header)

	var title := Label.new()
	title.text = "INDIAN BUS SIMULATOR"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_money_lbl = Label.new()
	_money_lbl.add_theme_font_size_override("font_size", 22)
	_money_lbl.add_theme_color_override("font_color", Color(0.38, 0.96, 0.52))
	header.add_child(_money_lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(28, 0)
	header.add_child(spacer)

	_xp_lbl = Label.new()
	_xp_lbl.add_theme_font_size_override("font_size", 20)
	_xp_lbl.add_theme_color_override("font_color", Color(0.68, 0.86, 1.0))
	header.add_child(_xp_lbl)

	# Left navigation rail
	var nav := VBoxContainer.new()
	nav.position = Vector2(36, 102)
	nav.size = Vector2(240, 560)
	nav.add_theme_constant_override("separation", 10)
	add_child(nav)

	_add_nav_btn(nav, "▶  PLAY / DRIVE", func(): _start_game("career"))
	_add_nav_btn(nav, "🛣  FREE DRIVE", func(): _start_game("free_drive"))
	_add_nav_btn(nav, "🗺  ROUTES & MODES", func(): _rebuild_routes(); _show_panel("routes"))
	_add_nav_btn(nav, "🚌  BUS SELECTION (10)", func(): _rebuild_buses(); _show_panel("buses"))
	_add_nav_btn(nav, "🔧  GARAGE & COMPANY", func(): _rebuild_garage(); _show_panel("garage"))
	_add_nav_btn(nav, "⚙  SETTINGS", func(): _show_panel("settings"))
	# A browser tab cannot be closed by the game; quitting would just freeze it
	if not OS.has_feature("web"):
		_add_nav_btn(nav, "✖  EXIT", func(): get_tree().quit())

	# Content area container
	var content_bg := Panel.new()
	content_bg.position = Vector2(304, 102)
	content_bg.size = Vector2(940, 560)
	add_child(content_bg)

	# HOME PANEL
	var home := VBoxContainer.new()
	home.position = Vector2(30, 28)
	home.size = Vector2(880, 500)
	home.add_theme_constant_override("separation", 14)
	content_bg.add_child(home)
	_panels["home"] = home

	var h_title := Label.new()
	h_title.text = "Welcome, Captain! Ready for Indian Highways?"
	h_title.add_theme_font_size_override("font_size", 26)
	home.add_child(h_title)

	var h_desc := Label.new()
	h_desc.text = "Drive 10 inspired Indian buses across highways, village roads, and mountain ghats.\nLeft-hand traffic, intelligent AI, passengers, ticket fares, weather, and full career economy.\n\nOptimized for Intel Core i7-2600S & Low/Mid-end PCs (GL Compatibility renderer)."
	h_desc.add_theme_font_size_override("font_size", 17)
	h_desc.add_theme_color_override("font_color", Color(0.82, 0.86, 0.90))
	home.add_child(h_desc)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 19)
	_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	home.add_child(_status_lbl)

	var controls_lbl := Label.new()
	controls_lbl.text = "QUICK CONTROLS:\nW/S or ↑/↓ = Throttle/Brake   |   A/D or ←/→ = Steer   |   Space = Handbrake\nE/Q = Gear Up/Down   |   M = Auto/Manual   |   O = Door   |   H = Horn\nL = Headlights   |   [ / ] = Indicators   |   K = Hazard   |   C = Camera   |   G = Weather   |   ESC = Pause"
	controls_lbl.add_theme_font_size_override("font_size", 15)
	controls_lbl.add_theme_color_override("font_color", Color(0.72, 0.80, 0.88))
	home.add_child(controls_lbl)

	var quick_start := Button.new()
	quick_start.text = "START SELECTED ROUTE NOW"
	quick_start.custom_minimum_size = Vector2(300, 52)
	quick_start.pressed.connect(func(): _start_game(GameData.selected_mode_id))
	home.add_child(quick_start)

	# BUS SELECTION PANEL
	var bus_scroll := ScrollContainer.new()
	bus_scroll.position = Vector2(20, 20)
	bus_scroll.size = Vector2(900, 520)
	content_bg.add_child(bus_scroll)
	_bus_list = VBoxContainer.new()
	_bus_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bus_list.add_theme_constant_override("separation", 8)
	bus_scroll.add_child(_bus_list)
	_panels["buses"] = bus_scroll

	# ROUTES & MODES PANEL
	var routes_split := HBoxContainer.new()
	routes_split.position = Vector2(20, 20)
	routes_split.size = Vector2(900, 520)
	routes_split.add_theme_constant_override("separation", 18)
	content_bg.add_child(routes_split)

	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	routes_split.add_child(r_scroll)
	_route_list = VBoxContainer.new()
	_route_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_route_list.add_theme_constant_override("separation", 8)
	r_scroll.add_child(_route_list)

	var m_scroll := ScrollContainer.new()
	m_scroll.custom_minimum_size = Vector2(320, 0)
	routes_split.add_child(m_scroll)
	_mode_list = VBoxContainer.new()
	_mode_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_list.add_theme_constant_override("separation", 8)
	m_scroll.add_child(_mode_list)
	_panels["routes"] = routes_split

	# GARAGE PANEL
	var g_scroll := ScrollContainer.new()
	g_scroll.position = Vector2(24, 20)
	g_scroll.size = Vector2(892, 520)
	content_bg.add_child(g_scroll)
	_garage_box = VBoxContainer.new()
	_garage_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_box.add_theme_constant_override("separation", 10)
	g_scroll.add_child(_garage_box)
	_panels["garage"] = g_scroll

	# SETTINGS PANEL
	var settings := VBoxContainer.new()
	settings.position = Vector2(36, 30)
	settings.size = Vector2(840, 480)
	settings.add_theme_constant_override("separation", 16)
	content_bg.add_child(settings)
	_panels["settings"] = settings

	var st_title := Label.new()
	st_title.text = "GRAPHICS & GAMEPLAY SETTINGS"
	st_title.add_theme_font_size_override("font_size", 24)
	settings.add_child(st_title)

	var gfx_row := HBoxContainer.new()
	gfx_row.add_theme_constant_override("separation", 12)
	settings.add_child(gfx_row)
	var gfx_lbl := Label.new()
	gfx_lbl.text = "Graphics Preset (i7-2600S: Low or Medium recommended):"
	gfx_lbl.custom_minimum_size = Vector2(440, 0)
	gfx_row.add_child(gfx_lbl)
	for q in ["Low", "Medium", "High", "Ultra"]:
		var qb := Button.new()
		qb.text = q
		qb.custom_minimum_size = Vector2(90, 38)
		qb.pressed.connect(func():
			SettingsManager.graphics_quality = q
			SettingsManager.apply_settings()
		)
		gfx_row.add_child(qb)

	var tx_check := CheckButton.new()
	tx_check.text = "Automatic Transmission (turn off for Manual + Clutch)"
	tx_check.button_pressed = SettingsManager.auto_transmission
	tx_check.toggled.connect(func(v: bool):
		SettingsManager.auto_transmission = v
		SettingsManager.save_settings()
	)
	settings.add_child(tx_check)

	var vol_lbl := Label.new()
	vol_lbl.text = "Master Volume"
	settings.add_child(vol_lbl)
	var vol_slider := HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.value = SettingsManager.volume
	vol_slider.value_changed.connect(func(v: float):
		SettingsManager.volume = v
		SettingsManager.apply_settings()
	)
	settings.add_child(vol_slider)

	var sens_lbl := Label.new()
	sens_lbl.text = "Steering Sensitivity"
	settings.add_child(sens_lbl)
	var sens_slider := HSlider.new()
	sens_slider.min_value = 0.5
	sens_slider.max_value = 1.6
	sens_slider.step = 0.05
	sens_slider.value = SettingsManager.steering_sensitivity
	sens_slider.value_changed.connect(func(v: float):
		SettingsManager.steering_sensitivity = v
		SettingsManager.save_settings()
	)
	settings.add_child(sens_slider)

	var touch_check := CheckButton.new()
	touch_check.text = "Show On-Screen Pedals & Steering Controls in HUD"
	touch_check.button_pressed = SettingsManager.show_touch_controls
	touch_check.toggled.connect(func(v: bool):
		SettingsManager.show_touch_controls = v
		SettingsManager.save_settings()
	)
	settings.add_child(touch_check)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Career Progress"
	reset_btn.custom_minimum_size = Vector2(220, 40)
	reset_btn.pressed.connect(func():
		SaveManager.reset_career()
		_refresh_header()
	)
	settings.add_child(reset_btn)


func _add_nav_btn(parent: Node, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(0, 52)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	parent.add_child(b)


func _show_panel(name: String) -> void:
	for k in _panels.keys():
		_panels[k].visible = (k == name)
	_refresh_header()


func _refresh_header() -> void:
	_money_lbl.text = "₹ %d" % SaveManager.get_money()
	_xp_lbl.text = "XP: %d" % int(SaveManager.data.get("xp", 0))
	var bus := GameData.get_bus(GameData.selected_bus_id)
	var route := GameData.get_route(GameData.selected_route_id)
	var mode := GameData.get_mode(GameData.selected_mode_id)
	if _status_lbl:
		_status_lbl.text = "Selected: %s  |  %s  |  %s" % [bus["name"], route["name"], mode["name"]]


func _rebuild_buses() -> void:
	for c in _bus_list.get_children():
		c.queue_free()
	for b in GameData.BUSES:
		var bid := str(b["id"])
		var owned := SaveManager.is_bus_owned(bid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var info := Label.new()
		info.text = "%s  [%s]  •  %d seats  •  %.0f km/h  •  %d axles" % [
			b["name"], b["category"], int(b["seats"]), float(b["max_speed_kmh"]), int(b["axles"])
		]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 40)
		if GameData.selected_bus_id == bid:
			btn.text = "SELECTED ✓"
			btn.disabled = true
		elif owned:
			btn.text = "SELECT BUS"
			btn.pressed.connect(func():
				GameData.selected_bus_id = bid
				SaveManager.save_game()
				_rebuild_buses()
				_refresh_header()
			)
		else:
			var price := int(b["price"])
			btn.text = "BUY ₹%d" % price
			btn.disabled = SaveManager.get_money() < price
			btn.pressed.connect(func():
				if SaveManager.buy_bus(bid):
					_rebuild_buses()
					_refresh_header()
			)
		row.add_child(btn)
		_bus_list.add_child(row)


func _rebuild_routes() -> void:
	for c in _route_list.get_children():
		c.queue_free()
	var rh := Label.new()
	rh.text = "INDIAN ROUTES"
	rh.add_theme_font_size_override("font_size", 20)
	_route_list.add_child(rh)

	var xp := int(SaveManager.data.get("xp", 0))
	for r in GameData.ROUTES:
		var rid := str(r["id"])
		var locked := xp < int(r.get("unlock_xp", 0))
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 48)
		var mark := " [SELECTED]" if GameData.selected_route_id == rid else ""
		b.text = "%s (%d km • ₹%d reward)%s" % [r["name"], int(r["distance_km"]), int(r["reward_money"]), mark]
		if locked:
			b.text = "🔒 %s (Requires %d XP)" % [r["name"], int(r["unlock_xp"])]
			b.disabled = true
		b.pressed.connect(func():
			GameData.selected_route_id = rid
			_rebuild_routes()
			_refresh_header()
		)
		_route_list.add_child(b)

	for c in _mode_list.get_children():
		c.queue_free()
	var mh := Label.new()
	mh.text = "GAME MODES"
	mh.add_theme_font_size_override("font_size", 20)
	_mode_list.add_child(mh)

	for m in GameData.GAME_MODES:
		var mid := str(m["id"])
		var mb := Button.new()
		mb.custom_minimum_size = Vector2(0, 44)
		mb.text = m["name"] + (" ✓" if GameData.selected_mode_id == mid else "")
		mb.pressed.connect(func():
			GameData.selected_mode_id = mid
			_rebuild_routes()
			_refresh_header()
		)
		_mode_list.add_child(mb)


func _rebuild_garage() -> void:
	for c in _garage_box.get_children():
		c.queue_free()

	var comp := Label.new()
	comp.text = "COMPANY: %s   |   Trips: %d   |   Passengers: %d   |   Hired Drivers: %d" % [
		str(SaveManager.data.get("company_name", "Bharat Roadways")),
		int(SaveManager.data.get("missions_completed", 0)),
		int(SaveManager.data.get("total_passengers", 0)),
		int(SaveManager.data.get("hired_drivers", 0))
	]
	comp.add_theme_font_size_override("font_size", 18)
	_garage_box.add_child(comp)

	var health := SaveManager.get_bus_health(GameData.selected_bus_id)
	var repair_btn := Button.new()
	repair_btn.text = "Repair Selected Bus (Condition: %.0f%%)" % health
	repair_btn.custom_minimum_size = Vector2(360, 44)
	repair_btn.pressed.connect(func():
		SaveManager.repair_bus(GameData.selected_bus_id)
		_rebuild_garage()
		_refresh_header()
	)
	_garage_box.add_child(repair_btn)

	for part in ["engine", "brakes", "fuel_tank", "suspension"]:
		var lvl := SaveManager.get_upgrade_level(part)
		var cost := SaveManager.upgrade_cost(part)
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "%s Upgrade: Level %d / 5" % [part.capitalize(), lvl]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var ub := Button.new()
		ub.text = "MAXED" if lvl >= 5 else "Upgrade (₹%d)" % cost
		ub.disabled = lvl >= 5 or SaveManager.get_money() < cost
		ub.custom_minimum_size = Vector2(180, 38)
		ub.pressed.connect(func():
			if SaveManager.buy_upgrade(part):
				_rebuild_garage()
				_refresh_header()
		)
		row.add_child(ub)
		_garage_box.add_child(row)

	var hire_cost := 12000 + int(SaveManager.data.get("hired_drivers", 0)) * 8000
	var hire_btn := Button.new()
	hire_btn.text = "Hire Company Driver (+₹450 passive per completed trip) — ₹%d" % hire_cost
	hire_btn.custom_minimum_size = Vector2(520, 44)
	hire_btn.disabled = SaveManager.get_money() < hire_cost
	hire_btn.pressed.connect(func():
		if SaveManager.hire_driver():
			_rebuild_garage()
			_refresh_header()
	)
	_garage_box.add_child(hire_btn)


func _start_game(mode_id: String) -> void:
	GameData.selected_mode_id = mode_id
	SaveManager.save_game()
	get_tree().change_scene_to_file("res://scenes/gameplay/Gameplay.tscn")
