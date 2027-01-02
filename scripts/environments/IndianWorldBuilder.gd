class_name IndianWorldBuilder
extends RefCounted
## Builds a rich, lightweight Indian road environment optimized for low/mid-end PCs.
## Includes: highways, divider, bus terminal, toll plaza, petrol pump, railway crossing,
## dhabas, police chowki, temples, shops, houses, farms, trees, Hindi/English boards,
## traffic lights, and designated bus stops.

const ROAD_WIDTH := 15.0
const CORRIDOR_LENGTH := 1600.0  # Along -Z from +100 to -1500


static func build_world(root: Node3D, route: Dictionary) -> Dictionary:
	var stops_data: Array[Dictionary] = []
	var traffic_lights: Array[Dictionary] = []
	var road_materials: Array[StandardMaterial3D] = []

	var terrain := str(route.get("terrain", "highway"))
	var stop_names: Array = route.get("stops", ["Terminal A", "Mid Stop", "Terminal B"])

	# Ground plane with grass texture
	var ground_mat := _textured_mat("res://assets/textures/ground_grass.png", Vector3(60, 60, 1), 0.95)
	if terrain == "mountain":
		ground_mat.albedo_color = Color(0.56, 0.68, 0.52)
	var ground := _add_box(root, Vector3(420, 0.5, CORRIDOR_LENGTH + 400), Vector3(0, -0.35, -CORRIDOR_LENGTH * 0.5 + 100), ground_mat, true)
	ground.name = "Ground"

	# Main highway road surface
	var road_tex := "res://assets/textures/road_village.png" if terrain == "village" else "res://assets/textures/road_asphalt.png"
	var road_mat := _textured_mat(road_tex, Vector3(1, 56, 1), 0.82)
	road_materials.append(road_mat)
	var road := _add_box(root, Vector3(ROAD_WIDTH, 0.22, CORRIDOR_LENGTH + 200), Vector3(0, -0.05, -CORRIDOR_LENGTH * 0.5 + 80), road_mat, true)
	road.name = "MainRoad"

	# Road shoulders / footpath
	var shoulder_mat := _mat(Color(0.56, 0.52, 0.45), 0.92)
	for side in [-1.0, 1.0]:
		_add_box(root, Vector3(4.5, 0.26, CORRIDOR_LENGTH + 200), Vector3(side * (ROAD_WIDTH * 0.5 + 2.25), -0.02, -CORRIDOR_LENGTH * 0.5 + 80), shoulder_mat, true)

	# Concrete central divider segments (with gaps for intersections)
	var div_mat := _mat(Color(0.75, 0.75, 0.72), 0.85)
	var blk_mat := _mat(Color(0.16, 0.16, 0.18), 0.9)
	for z_seg in range(40, -int(CORRIDOR_LENGTH), -28):
		if abs(z_seg % 280) < 24:
			continue  # Intersection gap
		var seg_mat := div_mat if ((abs(z_seg) / 28) % 2 == 0) else blk_mat
		_add_box(root, Vector3(0.45, 0.34, 24.0), Vector3(0, 0.20, float(z_seg)), seg_mat, true)

	# Invisible boundary guardrails outside shoulders so bus stays on map
	for side in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.0, 3.0, CORRIDOR_LENGTH + 220)
		cs.shape = bs
		wall.position = Vector3(side * 24.0, 1.5, -CORRIDOR_LENGTH * 0.5 + 80)
		wall.add_child(cs)
		root.add_child(wall)

	# Streetlights (every 80m, lightweight emissive heads, no heavy real-time shadow lights)
	var pole_mat := _mat(Color(0.28, 0.30, 0.32), 0.6)
	var lamp_mat := _mat_emissive(Color(1.0, 0.92, 0.65), 1.6)
	for z in range(20, -int(CORRIDOR_LENGTH), -80):
		for side in [-1.0, 1.0]:
			var px: float = float(side) * (ROAD_WIDTH * 0.5 + 1.2)
			_add_box(root, Vector3(0.18, 6.2, 0.18), Vector3(px, 3.1, float(z)), pole_mat, false)
			_add_box(root, Vector3(1.2, 0.14, 0.16), Vector3(px - side * 0.6, 6.1, float(z)), pole_mat, false)
			_add_box(root, Vector3(0.45, 0.12, 0.28), Vector3(px - side * 1.1, 6.02, float(z)), lamp_mat, false)

	# Start Bus Terminal + Green Indian Signboard
	_build_terminal(root, -24.0, str(route.get("name", "Indian Highway")))

	# Police Chowki (blue & white booth inspired by reference screenshot!)
	_build_police_chowki(root, Vector3(-13.5, 0, -55.0))

	# Toll Plaza around z = -420
	_build_toll_plaza(root, -420.0)

	# Petrol Pump around z = -640
	_build_petrol_pump(root, Vector3(-19.0, 0, -640.0))

	# Railway Crossing around z = -880
	_build_railway_crossing(root, -880.0)

	# Roadside Dhaba around z = -310 & -1080
	_build_dhaba(root, Vector3(-17.5, 0, -310.0), "SHARMA DHABA • शर्मा ढाबा")
	_build_dhaba(root, Vector3(17.5, 0, -1080.0), "HIGHWAY DHABA • ढाबा")

	# Temple around z = -740
	_build_temple(root, Vector3(20.0, 0, -740.0))

	# Traffic Light intersections (every 280m)
	for tz in [-280.0, -560.0, -840.0, -1120.0]:
		var tl := _build_traffic_light(root, tz)
		traffic_lights.append(tl)

	# Bus stops distributed along the left kerb (Indian left-hand driving!)
	var num_stops := stop_names.size()
	for i in range(num_stops):
		var z_pos: float = -160.0 - float(i) * ((CORRIDOR_LENGTH - 320.0) / maxf(1.0, float(num_stops - 1)))
		var sname := str(stop_names[i])
		var pos := Vector3(-ROAD_WIDTH * 0.5 + 2.2, 0.0, z_pos)
		var wait_count := randi_range(3, 9)
		_build_bus_stop(root, pos, sname, wait_count)
		stops_data.append({
			"name": sname,
			"position": pos,
			"waiting": wait_count,
			"completed": false,
			"is_final": i == num_stops - 1
		})

	# Roadside buildings, shops, houses, farms, and trees (instanced-friendly low poly)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var house_cols := [
		Color(0.88, 0.72, 0.52), Color(0.82, 0.54, 0.44),
		Color(0.76, 0.82, 0.72), Color(0.85, 0.80, 0.62), Color(0.62, 0.72, 0.84)
	]
	for z in range(60, -int(CORRIDOR_LENGTH) + 40, -34):
		for side in [-1.0, 1.0]:
			var bx: float = float(side) * rng.randf_range(21.0, 32.0)
			if absf(float(z) + 420.0) < 28.0 or absf(float(z) + 640.0) < 28.0 or absf(float(z) + 880.0) < 24.0:
				continue
			if rng.randf() < 0.48:
				var w := rng.randf_range(5.5, 9.5)
				var h := rng.randf_range(3.6, 8.2)
				var d := rng.randf_range(5.5, 9.0)
				var col: Color = house_cols[rng.randi() % house_cols.size()]
				_add_box(root, Vector3(w, h, d), Vector3(bx, h * 0.5, float(z)), _mat(col, 0.9), false)
				_add_box(root, Vector3(w + 0.4, 0.35, d + 0.4), Vector3(bx, h + 0.15, float(z)), _mat(Color(0.55, 0.28, 0.20), 0.9), false)
			else:
				_build_tree(root, Vector3(side * rng.randf_range(13.5, 22.0), 0, float(z) + rng.randf_range(-8, 8)), rng.randf_range(0.85, 1.35))

	# Distant mountains/hills on mountain routes for dramatic horizon
	if terrain == "mountain":
		var hill_mat := _mat(Color(0.32, 0.42, 0.34), 0.95)
		for hz in range(0, -int(CORRIDOR_LENGTH), -140):
			for side in [-1.0, 1.0]:
				var hm := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius = rng.randf_range(8.0, 18.0)
				cyl.bottom_radius = rng.randf_range(48.0, 72.0)
				cyl.height = rng.randf_range(36.0, 68.0)
				cyl.radial_segments = 10
				hm.mesh = cyl
				hm.material_override = hill_mat
				hm.position = Vector3(side * 86.0, cyl.height * 0.42, float(hz))
				root.add_child(hm)

	return {
		"stops": stops_data,
		"traffic_lights": traffic_lights,
		"road_materials": road_materials
	}


static func _build_terminal(root: Node3D, z: float, title: String) -> void:
	var green_mat := _mat(Color(0.08, 0.42, 0.22), 0.65)
	var steel_mat := _mat(Color(0.32, 0.34, 0.36), 0.55)
	# Overhead green Indian highway gantry signboard
	_add_box(root, Vector3(0.45, 7.2, 0.45), Vector3(-9.5, 3.6, z), steel_mat, true)
	_add_box(root, Vector3(0.45, 7.2, 0.45), Vector3(9.5, 3.6, z), steel_mat, true)
	_add_box(root, Vector3(19.6, 1.9, 0.28), Vector3(0, 6.4, z), green_mat, false)
	var lbl := Label3D.new()
	lbl.text = "TERMINAL • %s\nबाएं चलें | KEEP LEFT" % title
	lbl.font_size = 38
	lbl.pixel_size = 0.012
	lbl.modulate = Color(1, 1, 1)
	lbl.position = Vector3(0, 6.4, z + 0.22)
	root.add_child(lbl)


static func _build_police_chowki(root: Node3D, pos: Vector3) -> void:
	var white := _mat(Color(0.95, 0.96, 0.98), 0.75)
	var blue := _mat(Color(0.10, 0.36, 0.85), 0.70)
	_add_box(root, Vector3(4.2, 2.8, 3.4), pos + Vector3(0, 1.4, 0), white, true)
	_add_box(root, Vector3(4.7, 0.45, 3.9), pos + Vector3(0, 2.95, 0), blue, false)
	_add_box(root, Vector3(4.3, 0.5, 3.5), pos + Vector3(0, 0.25, 0), blue, false)
	var lbl := Label3D.new()
	lbl.text = "POLICE CHOWKI • पुलिस चौकी"
	lbl.font_size = 24
	lbl.position = pos + Vector3(0, 3.55, 1.8)
	root.add_child(lbl)


static func _build_toll_plaza(root: Node3D, z: float) -> void:
	var canopy := _mat(Color(0.16, 0.32, 0.56), 0.65)
	var white := _mat(Color(0.92, 0.92, 0.92), 0.8)
	for px in [-10.0, 0.0, 10.0]:
		_add_box(root, Vector3(1.1, 6.2, 1.4), Vector3(px, 3.1, z), white, true)
	_add_box(root, Vector3(23.0, 0.9, 6.0), Vector3(0, 6.2, z), canopy, false)
	var lbl := Label3D.new()
	lbl.text = "FASTAG TOLL PLAZA • टोल प्लाज़ा"
	lbl.font_size = 38
	lbl.modulate = Color(1.0, 0.90, 0.30)
	lbl.position = Vector3(0, 6.2, z + 3.15)
	root.add_child(lbl)


static func _build_petrol_pump(root: Node3D, pos: Vector3) -> void:
	var orange := _mat(Color(0.92, 0.42, 0.12), 0.65)
	var blue := _mat(Color(0.12, 0.32, 0.72), 0.65)
	var white := _mat(Color(0.94, 0.94, 0.94), 0.8)
	_add_box(root, Vector3(10.0, 0.75, 12.0), pos + Vector3(0, 5.2, 0), blue, false)
	_add_box(root, Vector3(10.2, 0.25, 12.2), pos + Vector3(0, 4.75, 0), orange, false)
	for ox in [-3.5, 3.5]:
		for oz in [-4.0, 4.0]:
			_add_box(root, Vector3(0.45, 5.0, 0.45), pos + Vector3(ox, 2.5, oz), white, true)
	_add_box(root, Vector3(1.2, 1.6, 0.7), pos + Vector3(0, 0.8, 0), orange, true)
	var lbl := Label3D.new()
	lbl.text = "PETROL & DIESEL PUMP • पेट्रोल पंप"
	lbl.font_size = 28
	lbl.position = pos + Vector3(0, 5.3, 6.2)
	root.add_child(lbl)


static func _build_railway_crossing(root: Node3D, z: float) -> void:
	var rail_mat := _mat(Color(0.32, 0.28, 0.26), 0.65)
	var yellow_mat := _mat(Color(0.95, 0.78, 0.12), 0.6)
	for rz in [-1.2, 1.2]:
		_add_box(root, Vector3(44.0, 0.16, 0.18), Vector3(0, 0.10, z + rz), rail_mat, false)
	for sx in [-9.2, 9.2]:
		_add_box(root, Vector3(0.28, 3.8, 0.28), Vector3(sx, 1.9, z + 3.2), yellow_mat, true)
		_add_box(root, Vector3(3.4, 0.14, 0.14), Vector3(sx - signf(sx) * 1.8, 3.2, z + 3.2), yellow_mat, false)
	var lbl := Label3D.new()
	lbl.text = "RAILWAY CROSSING • रेल क्रॉसिंग"
	lbl.font_size = 28
	lbl.modulate = Color(1.0, 0.88, 0.22)
	lbl.position = Vector3(-9.2, 4.3, z + 3.2)
	root.add_child(lbl)


static func _build_dhaba(root: Node3D, pos: Vector3, title: String) -> void:
	var wall := _mat(Color(0.94, 0.82, 0.56), 0.9)
	var roof := _mat(Color(0.82, 0.28, 0.16), 0.85)
	_add_box(root, Vector3(8.5, 3.2, 10.0), pos + Vector3(0, 1.6, 0), wall, true)
	_add_box(root, Vector3(9.4, 0.45, 11.0), pos + Vector3(0, 3.35, 0), roof, false)
	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 26
	lbl.modulate = Color(1.0, 0.92, 0.25)
	lbl.position = pos + Vector3(0, 4.1, 5.2)
	root.add_child(lbl)


static func _build_temple(root: Node3D, pos: Vector3) -> void:
	var saffron := _mat(Color(0.96, 0.58, 0.18), 0.8)
	var white := _mat(Color(0.96, 0.94, 0.90), 0.85)
	_add_box(root, Vector3(7.0, 3.6, 7.0), pos + Vector3(0, 1.8, 0), white, true)
	var dome := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.25
	cone.bottom_radius = 2.8
	cone.height = 4.2
	cone.radial_segments = 8
	dome.mesh = cone
	dome.material_override = saffron
	dome.position = pos + Vector3(0, 5.7, 0)
	root.add_child(dome)


static func _build_traffic_light(root: Node3D, z: float) -> Dictionary:
	var pole := _mat(Color(0.22, 0.22, 0.24), 0.6)
	var box_x := -ROAD_WIDTH * 0.5 - 1.1
	_add_box(root, Vector3(0.24, 5.2, 0.24), Vector3(box_x, 2.6, z), pole, true)
	_add_box(root, Vector3(0.55, 1.35, 0.45), Vector3(box_x, 4.5, z), pole, false)
	var red_m := _add_box(root, Vector3(0.28, 0.28, 0.12), Vector3(box_x, 4.92, z + 0.22), _mat_emissive(Color(1.0, 0.15, 0.10), 2.5), false)
	var grn_m := _add_box(root, Vector3(0.28, 0.28, 0.12), Vector3(box_x, 4.10, z + 0.22), _mat(Color(0.08, 0.28, 0.10), 0.4), false)
	return {
		"z": z,
		"is_red": false,
		"red_mesh": red_m,
		"green_mesh": grn_m,
		"red_on": _mat_emissive(Color(1.0, 0.15, 0.10), 2.8),
		"red_off": _mat(Color(0.32, 0.06, 0.06), 0.4),
		"grn_on": _mat_emissive(Color(0.15, 0.96, 0.28), 2.8),
		"grn_off": _mat(Color(0.06, 0.28, 0.08), 0.4)
	}


static func _build_bus_stop(root: Node3D, pos: Vector3, sname: String, wait_count: int) -> void:
	var shelter := _mat(Color(0.18, 0.42, 0.72), 0.65)
	var yellow := _mat(Color(0.96, 0.80, 0.15), 0.7)
	# Kerb bay markings
	_add_box(root, Vector3(3.8, 0.06, 14.0), Vector3(pos.x, 0.08, pos.z), yellow, false)
	# Shelter
	_add_box(root, Vector3(2.2, 0.2, 6.2), Vector3(pos.x - 4.4, 2.85, pos.z), shelter, false)
	_add_box(root, Vector3(0.22, 2.8, 6.2), Vector3(pos.x - 5.4, 1.4, pos.z), _mat(Color(0.88, 0.88, 0.88), 0.8), true)
	var lbl := Label3D.new()
	lbl.text = "BUS STOP • %s\n(%d waiting)" % [sname, wait_count]
	lbl.font_size = 24
	lbl.modulate = Color(1.0, 0.95, 0.55)
	lbl.position = Vector3(pos.x - 4.2, 3.65, pos.z)
	root.add_child(lbl)

	# Low-poly waiting passengers at shelter
	var shirt_cols := [Color(0.85, 0.22, 0.22), Color(0.22, 0.55, 0.86), Color(0.92, 0.72, 0.18), Color(0.22, 0.72, 0.36)]
	for i in range(min(wait_count, 7)):
		var pz := pos.z - 2.2 + float(i) * 0.72
		var p_pos := Vector3(pos.x - 3.6, 0.0, pz)
		_add_box(root, Vector3(0.42, 0.92, 0.28), p_pos + Vector3(0, 0.96, 0), _mat(shirt_cols[i % shirt_cols.size()], 0.85), false)
		_add_box(root, Vector3(0.28, 0.28, 0.28), p_pos + Vector3(0, 1.58, 0), _mat(Color(0.62, 0.42, 0.28), 0.85), false)


static func _build_tree(root: Node3D, pos: Vector3, scale_f: float) -> void:
	var trunk := _mat(Color(0.38, 0.26, 0.16), 0.95)
	var leaf := _mat(Color(0.18, 0.46, 0.18), 0.92)
	_add_box(root, Vector3(0.48 * scale_f, 3.4 * scale_f, 0.48 * scale_f), pos + Vector3(0, 1.7 * scale_f, 0), trunk, false)
	var crown := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 2.1 * scale_f
	sph.height = 3.2 * scale_f
	sph.radial_segments = 8
	sph.rings = 5
	crown.mesh = sph
	crown.material_override = leaf
	crown.position = pos + Vector3(0, 4.2 * scale_f, 0)
	root.add_child(crown)


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, with_col: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.position = pos
		sb.add_child(cs)
		parent.add_child(sb)
	return mi


static func _mat(col: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	return m


static func _mat_emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


static func _textured_mat(path: String, uv_scale: Vector3, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.uv1_scale = uv_scale
	m.roughness = roughness
	return m
