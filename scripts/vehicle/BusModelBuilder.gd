class_name BusModelBuilder
extends RefCounted
## Builds a lightweight, detailed procedural 3D Indian bus model inside a VehicleBody3D.
## Designed for smooth performance on GL Compatibility / Intel Core i7-2600S.

static func build_bus_visuals(root: Node3D, spec: Dictionary) -> Dictionary:
	var length: float = float(spec.get("length", 11.2))
	var width: float = float(spec.get("width", 2.48))
	var height: float = float(spec.get("height", 3.15))
	var body_col: Color = spec.get("body_color", Color(0.95, 0.72, 0.14))
	var stripe_col: Color = spec.get("stripe_color", Color(0.12, 0.34, 0.62))
	var roof_col: Color = spec.get("roof_color", Color(0.94, 0.94, 0.92))
	var has_ac: bool = bool(spec.get("ac_unit", false))
	var has_rack: bool = bool(spec.get("luggage_rack", true))
	var board_text: String = str(spec.get("board_text", "INDIAN EXPRESS"))

	var visual_root := Node3D.new()
	visual_root.name = "VisualBody"
	root.add_child(visual_root)

	var mat_body := _mat(body_col, 0.38, 0.18)
	var mat_stripe := _mat(stripe_col, 0.35, 0.22)
	var mat_roof := _mat(roof_col, 0.55, 0.08)
	var mat_dark := _mat(Color(0.12, 0.13, 0.15), 0.75, 0.2)
	var mat_chrome := _mat(Color(0.82, 0.84, 0.86), 0.22, 0.85)
	var mat_glass := _mat(Color(0.10, 0.18, 0.26, 0.58), 0.10, 0.35, true)
	var mat_curtain := _mat(Color(0.82, 0.62, 0.18), 0.85, 0.0)
	var mat_seat := _mat(Color(0.18, 0.32, 0.56), 0.85, 0.05)

	# Note: Forward direction is -Z in Godot 4.
	var half_l := length * 0.5
	var base_y := 0.55

	# Lower skirt / main chassis shell
	_add_box(visual_root, Vector3(width, 1.18, length), Vector3(0, base_y + 0.59, 0), mat_body)

	# Livery horizontal side stripe
	_add_box(visual_root, Vector3(width + 0.03, 0.28, length * 0.96), Vector3(0, base_y + 0.78, 0), mat_stripe)
	# Diagonal sporty accent stripes (left & right)
	for side in [-1.0, 1.0]:
		var diag := _add_box(visual_root, Vector3(0.04, 1.55, 0.42), Vector3(side * (width * 0.5 + 0.025), base_y + 1.08, -half_l * 0.25), mat_stripe)
		diag.rotation_degrees.x = 24.0
		var diag2 := _add_box(visual_root, Vector3(0.04, 1.4, 0.26), Vector3(side * (width * 0.5 + 0.025), base_y + 1.05, half_l * 0.25), mat_stripe)
		diag2.rotation_degrees.x = -24.0

	# Upper window frame pillars (front, rear, sides)
	var win_y := base_y + 1.18 + 0.68
	# Roof cap
	_add_box(visual_root, Vector3(width * 0.98, 0.22, length * 0.98), Vector3(0, base_y + height - 0.55, 0), mat_roof)
	# Upper rear bulkhead
	_add_box(visual_root, Vector3(width, 1.25, 0.22), Vector3(0, win_y, half_l - 0.11), mat_body)
	# Lower front bumper & grille
	_add_box(visual_root, Vector3(width + 0.06, 0.36, 0.26), Vector3(0, base_y + 0.12, -half_l - 0.04), mat_dark)
	_add_box(visual_root, Vector3(width * 0.62, 0.32, 0.08), Vector3(0, base_y + 0.58, -half_l - 0.02), mat_dark)
	_add_box(visual_root, Vector3(width * 0.58, 0.06, 0.10), Vector3(0, base_y + 0.60, -half_l - 0.02), mat_chrome)

	# Windshield (front)
	_add_box(visual_root, Vector3(width - 0.18, 1.22, 0.08), Vector3(0, win_y + 0.02, -half_l + 0.04), mat_glass)
	# Front corner pillars
	for side in [-1.0, 1.0]:
		_add_box(visual_root, Vector3(0.14, 1.32, 0.18), Vector3(side * (width * 0.5 - 0.07), win_y, -half_l + 0.09), mat_dark)
		# Side glass panels
		_add_box(visual_root, Vector3(0.06, 1.05, length * 0.80), Vector3(side * (width * 0.5 - 0.03), win_y + 0.02, 0.45), mat_glass)
		# Gold curtains on AC luxury coaches
		if has_ac:
			_add_box(visual_root, Vector3(0.04, 0.92, length * 0.72), Vector3(side * (width * 0.5 - 0.09), win_y + 0.02, 0.55), mat_curtain)
		# Window mullions (pillars)
		var count := int(length / 1.9)
		for i in range(count):
			var z_pos: float = -half_l + 1.8 + float(i) * ((length - 2.6) / maxf(1.0, float(count - 1)))
			_add_box(visual_root, Vector3(0.09, 1.18, 0.12), Vector3(side * (width * 0.5 - 0.04), win_y, z_pos), mat_dark)

	# Rear bumper & engine grille + Indian ladder
	_add_box(visual_root, Vector3(width + 0.06, 0.34, 0.24), Vector3(0, base_y + 0.12, half_l + 0.04), mat_dark)
	_add_box(visual_root, Vector3(width * 0.7, 0.65, 0.06), Vector3(0, base_y + 0.62, half_l + 0.02), mat_dark)
	if has_rack:
		# Rear access ladder
		for lx in [-0.28, 0.28]:
			_add_box(visual_root, Vector3(0.04, 2.2, 0.04), Vector3(lx, base_y + 1.4, half_l + 0.12), mat_dark)
		for ry in range(6):
			_add_box(visual_root, Vector3(0.58, 0.04, 0.04), Vector3(0, base_y + 0.6 + float(ry) * 0.34, half_l + 0.12), mat_dark)

	# Destination board above windshield
	_add_box(visual_root, Vector3(width * 0.72, 0.28, 0.09), Vector3(0, base_y + height - 0.72, -half_l + 0.02), mat_dark)
	var dest_label := Label3D.new()
	dest_label.text = board_text
	dest_label.font_size = 24
	dest_label.pixel_size = 0.008
	dest_label.modulate = Color(1.0, 0.88, 0.28)
	dest_label.position = Vector3(0, base_y + height - 0.72, -half_l - 0.04)
	dest_label.rotation_degrees.y = 180.0
	visual_root.add_child(dest_label)

	# Roof AC pod or luggage rack
	if has_ac:
		_add_box(visual_root, Vector3(width * 0.56, 0.32, length * 0.42), Vector3(0, base_y + height - 0.32, -0.4), mat_roof)
	if has_rack:
		_add_box(visual_root, Vector3(width * 0.78, 0.16, length * 0.55), Vector3(0, base_y + height - 0.36, 0.5), mat_dark)
		# Luggage bags
		_add_box(visual_root, Vector3(0.85, 0.35, 1.1), Vector3(-0.35, base_y + height - 0.18, 0.2), _mat(Color(0.65, 0.45, 0.25), 0.9, 0.0))
		_add_box(visual_root, Vector3(0.75, 0.30, 0.95), Vector3(0.40, base_y + height - 0.20, 1.3), _mat(Color(0.28, 0.42, 0.62), 0.85, 0.0))

	# Side mirrors (long coach style)
	for side in [-1.0, 1.0]:
		_add_box(visual_root, Vector3(0.32, 0.06, 0.06), Vector3(side * (width * 0.5 + 0.16), win_y + 0.26, -half_l + 0.06), mat_dark)
		_add_box(visual_root, Vector3(0.08, 0.38, 0.14), Vector3(side * (width * 0.5 + 0.32), win_y + 0.10, -half_l + 0.06), mat_dark)

	# Hinged passenger door (front-left side for Indian left-hand driving kerb boarding!)
	var door_pivot := Node3D.new()
	door_pivot.name = "DoorPivot"
	door_pivot.position = Vector3(-width * 0.5 - 0.02, base_y + 1.02, -half_l + 1.15)
	visual_root.add_child(door_pivot)
	_add_box(door_pivot, Vector3(0.08, 1.98, 0.92), Vector3(0, 0, 0.46), mat_stripe)
	_add_box(door_pivot, Vector3(0.10, 0.92, 0.62), Vector3(0, 0.38, 0.46), mat_glass)

	# Interior: floor, dashboard, right-hand-drive steering wheel, passenger seats
	_add_box(visual_root, Vector3(width - 0.22, 0.10, length - 0.3), Vector3(0, base_y + 0.18, 0), mat_dark)
	# Dashboard (front interior)
	_add_box(visual_root, Vector3(width - 0.28, 0.58, 0.55), Vector3(0, base_y + 0.92, -half_l + 0.48), _mat(Color(0.16, 0.17, 0.20), 0.7, 0.15))

	# Steering wheel (Right-Hand Drive: +X side!)
	var steering_pivot := Node3D.new()
	steering_pivot.name = "SteeringWheel"
	steering_pivot.position = Vector3(width * 0.27, base_y + 1.24, -half_l + 0.86)
	steering_pivot.rotation_degrees.x = -38.0
	visual_root.add_child(steering_pivot)
	var wheel_mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.17
	torus.outer_radius = 0.22
	torus.rings = 16
	torus.ring_segments = 8
	wheel_mesh.mesh = torus
	wheel_mesh.material_override = mat_dark
	steering_pivot.add_child(wheel_mesh)
	_add_box(steering_pivot, Vector3(0.38, 0.04, 0.04), Vector3(0, 0, 0), mat_chrome)

	# Driver seat (+X)
	_add_box(visual_root, Vector3(0.48, 0.48, 0.48), Vector3(width * 0.27, base_y + 0.65, -half_l + 1.45), mat_dark)
	_add_box(visual_root, Vector3(0.48, 0.72, 0.12), Vector3(width * 0.27, base_y + 1.15, -half_l + 1.66), mat_dark)

	# Passenger seats (low-poly rows)
	var rows := int(clampf((length - 3.6) / 1.05, 4, 9))
	for r in range(rows):
		var sz := -half_l + 2.8 + float(r) * 0.95
		for sx in [-width * 0.30, width * 0.30]:
			_add_box(visual_root, Vector3(0.72, 0.36, 0.42), Vector3(sx, base_y + 0.58, sz), mat_seat)
			_add_box(visual_root, Vector3(0.72, 0.58, 0.10), Vector3(sx, base_y + 0.95, sz + 0.18), mat_seat)

	# Lights: Headlights, Brake lights, Left/Right Indicators
	var mat_head_off := _mat(Color(0.95, 0.95, 0.85), 0.2, 0.2)
	var mat_head_on := _mat_emissive(Color(1.0, 0.96, 0.78), 3.0)
	var mat_brake_off := _mat(Color(0.45, 0.08, 0.08), 0.3, 0.1)
	var mat_brake_on := _mat_emissive(Color(1.0, 0.12, 0.08), 2.8)
	var mat_ind_off := _mat(Color(0.52, 0.32, 0.06), 0.35, 0.1)
	var mat_ind_on := _mat_emissive(Color(1.0, 0.68, 0.05), 3.0)

	var head_meshes: Array[MeshInstance3D] = []
	var brake_meshes: Array[MeshInstance3D] = []
	var ind_left_meshes: Array[MeshInstance3D] = []
	var ind_right_meshes: Array[MeshInstance3D] = []
	var spot_lights: Array[SpotLight3D] = []

	for side in [-1.0, 1.0]:
		var hl := _add_box(visual_root, Vector3(0.32, 0.18, 0.08), Vector3(side * (width * 0.36), base_y + 0.42, -half_l - 0.02), mat_head_off)
		head_meshes.append(hl)
		var bl := _add_box(visual_root, Vector3(0.34, 0.20, 0.08), Vector3(side * (width * 0.36), base_y + 0.50, half_l + 0.02), mat_brake_off)
		brake_meshes.append(bl)
		var ind_f := _add_box(visual_root, Vector3(0.18, 0.14, 0.08), Vector3(side * (width * 0.44), base_y + 0.42, -half_l - 0.02), mat_ind_off)
		var ind_r := _add_box(visual_root, Vector3(0.18, 0.14, 0.08), Vector3(side * (width * 0.44), base_y + 0.76, half_l + 0.02), mat_ind_off)
		if side < 0.0:
			ind_left_meshes.append(ind_f)
			ind_left_meshes.append(ind_r)
		else:
			ind_right_meshes.append(ind_f)
			ind_right_meshes.append(ind_r)

		var spot := SpotLight3D.new()
		spot.position = Vector3(side * (width * 0.36), base_y + 0.50, -half_l - 0.15)
		spot.light_color = Color(1.0, 0.94, 0.78)
		spot.light_energy = 2.6
		spot.spot_range = 42.0
		spot.spot_angle = 36.0
		spot.visible = false
		visual_root.add_child(spot)
		spot_lights.append(spot)

	# Windshield wiper
	var wiper_pivot := Node3D.new()
	wiper_pivot.position = Vector3(0, base_y + 1.24, -half_l - 0.03)
	visual_root.add_child(wiper_pivot)
	_add_box(wiper_pivot, Vector3(0.05, 0.85, 0.04), Vector3(0, 0.42, 0), mat_dark)

	return {
		"visual_root": visual_root,
		"door_pivot": door_pivot,
		"steering_wheel": steering_pivot,
		"wiper_pivot": wiper_pivot,
		"head_meshes": head_meshes,
		"brake_meshes": brake_meshes,
		"ind_left_meshes": ind_left_meshes,
		"ind_right_meshes": ind_right_meshes,
		"spot_lights": spot_lights,
		"mat_head_off": mat_head_off,
		"mat_head_on": mat_head_on,
		"mat_brake_off": mat_brake_off,
		"mat_brake_on": mat_brake_on,
		"mat_ind_off": mat_ind_off,
		"mat_ind_on": mat_ind_on
	}


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _mat(col: Color, roughness: float, metallic: float, transparent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _mat_emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m
