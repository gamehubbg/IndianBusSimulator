class_name TrafficManager
extends Node3D
## Lightweight Indian left-hand AI traffic & pedestrian system.
## Types: car, truck, auto_rickshaw, motorcycle, scooter, tractor, bus, police.

var player_bus: Node3D
var traffic_lights: Array = []

var _vehicles: Array[Dictionary] = []
var _pedestrians: Array[Dictionary] = []
var _light_timer: float = 0.0
var _red_phase: bool = false

const TYPES := [
	{"id": "car", "size": Vector3(1.8, 1.45, 4.1), "color": Color(0.88, 0.88, 0.90), "speed": 14.0},
	{"id": "truck", "size": Vector3(2.35, 3.0, 7.6), "color": Color(0.92, 0.42, 0.12), "speed": 10.5},
	{"id": "truck_green", "size": Vector3(2.3, 2.8, 6.8), "color": Color(0.32, 0.48, 0.24), "speed": 10.0},
	{"id": "auto_rickshaw", "size": Vector3(1.35, 1.65, 2.6), "color": Color(0.12, 0.54, 0.24), "speed": 9.0},
	{"id": "motorcycle", "size": Vector3(0.65, 1.25, 2.0), "color": Color(0.18, 0.20, 0.22), "speed": 15.5},
	{"id": "scooter", "size": Vector3(0.68, 1.22, 1.85), "color": Color(0.24, 0.56, 0.78), "speed": 12.0},
	{"id": "tractor", "size": Vector3(2.0, 2.1, 3.8), "color": Color(0.82, 0.18, 0.16), "speed": 6.5},
	{"id": "bus", "size": Vector3(2.45, 3.1, 10.5), "color": Color(0.94, 0.76, 0.22), "speed": 11.5},
	{"id": "police", "size": Vector3(1.85, 1.5, 4.3), "color": Color(0.94, 0.96, 0.98), "speed": 13.5}
]


func setup(bus: Node3D, lights: Array) -> void:
	player_bus = bus
	traffic_lights = lights
	var count := SettingsManager.traffic_density
	var rng := RandomNumberGenerator.new()
	rng.seed = 404

	# Spawn vehicles in Indian LEFT-HAND lanes:
	# Forward (-Z) lanes are on the LEFT side (negative X: -3.6, -5.8)
	# Opposite (+Z) lanes are on the RIGHT side (positive X: +3.6, +5.8)
	for i in range(count):
		var t: Dictionary = TYPES[i % TYPES.size()]
		var dir := -1.0 if (i % 2 == 0) else 1.0
		var lane_x := (-3.6 if i % 4 < 2 else -5.8) if dir < 0.0 else (3.6 if i % 4 < 2 else 5.8)
		var z := -40.0 - float(i) * rng.randf_range(38.0, 58.0)
		var node := _create_vehicle_node(t, dir)
		node.position = Vector3(lane_x, 0.0, z)
		add_child(node)
		_vehicles.append({
			"node": node,
			"dir": dir,
			"lane_x": lane_x,
			"target_speed": float(t["speed"]) * rng.randf_range(0.88, 1.12),
			"cur_speed": float(t["speed"]) * 0.7
		})

	# Spawn calm roadside pedestrians
	for p in range(6):
		var side := -1.0 if p % 2 == 0 else 1.0
		var pnode := _create_pedestrian_node(p)
		pnode.position = Vector3(side * 9.8, 0.0, -90.0 - float(p) * 140.0)
		add_child(pnode)
		_pedestrians.append({
			"node": pnode,
			"dir": 1.0 if p % 3 == 0 else -1.0,
			"speed": rng.randf_range(1.1, 1.7)
		})


func _process(delta: float) -> void:
	# Cycle traffic lights every 11 seconds
	_light_timer += delta
	if _light_timer >= 11.0:
		_light_timer = 0.0
		_red_phase = not _red_phase
		for tl in traffic_lights:
			tl["is_red"] = _red_phase
			tl["red_mesh"].material_override = tl["red_on"] if _red_phase else tl["red_off"]
			tl["green_mesh"].material_override = tl["grn_off"] if _red_phase else tl["grn_on"]

	var player_pos := player_bus.global_position if player_bus else Vector3.ZERO

	# Update AI vehicles
	for v in _vehicles:
		var node: Node3D = v["node"]
		var dir: float = v["dir"]
		var desired_spd: float = v["target_speed"]

		# Stop at red lights ahead
		for tl in traffic_lights:
			if tl["is_red"]:
				var dz: float = float(tl["z"]) - node.position.z
				if dir < 0.0 and dz < -4.0 and dz > -20.0:
					desired_spd = 0.0
				elif dir > 0.0 and dz > 4.0 and dz < 20.0:
					desired_spd = 0.0

		# React to player bus ahead in same lane
		var px_diff := absf(player_pos.x - node.position.x)
		var pz_diff := player_pos.z - node.position.z
		if px_diff < 2.6:
			if dir < 0.0 and pz_diff < -3.0 and pz_diff > -19.0:
				desired_spd = 0.0
			elif dir > 0.0 and pz_diff > 3.0 and pz_diff < 19.0:
				desired_spd = 0.0

		# Maintain spacing with other AI vehicles
		for other in _vehicles:
			if other == v:
				continue
			var onode: Node3D = other["node"]
			if absf(onode.position.x - node.position.x) < 2.2:
				var odz := onode.position.z - node.position.z
				if dir < 0.0 and odz < -2.0 and odz > -15.0:
					desired_spd = minf(desired_spd, float(other["cur_speed"]))
				elif dir > 0.0 and odz > 2.0 and odz < 15.0:
					desired_spd = minf(desired_spd, float(other["cur_speed"]))

		v["cur_speed"] = move_toward(float(v["cur_speed"]), desired_spd, delta * 9.0)
		node.position.z += dir * float(v["cur_speed"]) * delta

		# Wrap smoothly relative to player bus so traffic stays populated everywhere
		if player_bus:
			if node.position.z > player_pos.z + 110.0:
				node.position.z = player_pos.z - 260.0
			elif node.position.z < player_pos.z - 320.0:
				node.position.z = player_pos.z + 90.0

	# Update pedestrians
	for p in _pedestrians:
		var pn: Node3D = p["node"]
		pn.position.z += float(p["dir"]) * float(p["speed"]) * delta
		if player_bus and pn.position.z > player_pos.z + 80.0:
			pn.position.z = player_pos.z - 180.0
		elif player_bus and pn.position.z < player_pos.z - 210.0:
			pn.position.z = player_pos.z + 60.0


func _create_vehicle_node(t: Dictionary, dir: float) -> Node3D:
	var root := Node3D.new()
	var sz: Vector3 = t["size"]
	var col: Color = t["color"]
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	body.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.45
	body.material_override = mat
	body.position = Vector3(0, sz.y * 0.5 + 0.25, 0)
	root.add_child(body)

	# Auto-rickshaw yellow top cap
	if t["id"] == "auto_rickshaw":
		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(sz.x * 0.98, 0.48, sz.z * 0.92)
		cap.mesh = cm
		var ym := StandardMaterial3D.new()
		ym.albedo_color = Color(0.96, 0.82, 0.14)
		cap.material_override = ym
		cap.position = Vector3(0, sz.y + 0.12, 0)
		root.add_child(cap)
	# Police lightbar
	elif t["id"] == "police":
		var bar := MeshInstance3D.new()
		var bar_m := BoxMesh.new()
		bar_m.size = Vector3(0.9, 0.18, 0.26)
		bar.mesh = bar_m
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.15, 0.35, 0.95)
		pm.emission_enabled = true
		pm.emission = Color(0.25, 0.45, 1.0)
		pm.emission_energy_multiplier = 2.0
		bar.material_override = pm
		bar.position = Vector3(0, sz.y + 0.34, 0)
		root.add_child(bar)

	# Light kinematic collision body so impacts register with player bus
	var sb := AnimatableBody3D.new()
	# Must be off: this body is moved via its parent, otherwise the collider stays at the spawn point
	sb.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz * 0.94
	cs.shape = bs
	cs.position = Vector3(0, sz.y * 0.5 + 0.25, 0)
	sb.add_child(cs)
	root.add_child(sb)

	if dir > 0.0:
		root.rotation_degrees.y = 180.0
	return root


func _create_pedestrian_node(idx: int) -> Node3D:
	var root := Node3D.new()
	var cols := [Color(0.85, 0.30, 0.22), Color(0.22, 0.48, 0.82), Color(0.90, 0.72, 0.20), Color(0.22, 0.65, 0.35)]
	var torso := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.42, 0.95, 0.26)
	torso.mesh = tb
	var tm := StandardMaterial3D.new()
	tm.albedo_color = cols[idx % cols.size()]
	torso.material_override = tm
	torso.position = Vector3(0, 0.95, 0)
	root.add_child(torso)

	var head := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(0.28, 0.28, 0.28)
	head.mesh = hb
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.62, 0.42, 0.28)
	head.material_override = hm
	head.position = Vector3(0, 1.58, 0)
	root.add_child(head)
	return root
