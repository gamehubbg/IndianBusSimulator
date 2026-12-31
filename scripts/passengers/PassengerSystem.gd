class_name PassengerSystem
extends Node
## Manages Indian bus stop boarding, alighting, ticket fares, satisfaction, and announcements.

signal passenger_updated(info: Dictionary)
signal announcement(text: String)
signal route_completed(summary: Dictionary)

var stops: Array[Dictionary] = []
var seat_capacity: int = 36
var onboard: int = 0
var total_boarded: int = 0
var satisfaction: float = 92.0
var revenue_earned: int = 0
var base_fare: int = 120
var current_stop_index: int = 0
var _boarding_cooldown: float = 0.0


func setup(stop_list: Array[Dictionary], capacity: int, fare: int) -> void:
	stops = stop_list
	seat_capacity = capacity
	base_fare = fare
	onboard = 0
	total_boarded = 0
	satisfaction = 92.0
	revenue_earned = 0
	current_stop_index = 0
	_emit_state("Drive to first stop: " + (stops[0]["name"] if stops.size() > 0 else "Terminal"))


func update_passenger_logic(delta: float, bus: BusController) -> void:
	_boarding_cooldown = maxf(0.0, _boarding_cooldown - delta)
	if stops.is_empty():
		return

	var next_stop := _get_next_stop()
	if next_stop.is_empty():
		return

	var dist := bus.global_position.distance_to(next_stop["position"])
	var near_stop := dist < 16.0

	if near_stop and bus.speed_kmh < 6.0 and bus.door_open and _boarding_cooldown <= 0.0:
		_process_stop(next_stop, bus)
		_boarding_cooldown = 1.6
	elif near_stop and bus.speed_kmh < 10.0 and not bus.door_open:
		_emit_state("Open door [O] at %s" % next_stop["name"])
	else:
		_emit_state("Next: %s (%.0fm)" % [next_stop["name"], dist])


func on_bus_impact(severity: float) -> void:
	satisfaction = clampf(satisfaction - severity * 1.6, 15.0, 100.0)
	if severity > 4.0:
		emit_signal("announcement", "Passengers: \"Arre bhaiya, aaram se chalao!\" (Satisfaction -%d%%)" % int(severity * 1.6))


func _process_stop(stop: Dictionary, _bus: BusController) -> void:
	var is_final: bool = bool(stop.get("is_final", false))
	var stop_name := str(stop["name"])

	if is_final:
		var alighted := onboard
		onboard = 0
		stop["completed"] = true
		var bonus := int(round(float(revenue_earned) * (satisfaction / 100.0) * 0.25))
		emit_signal("announcement", "Terminus reached! %s — %d passengers alighted." % [stop_name, alighted])
		emit_signal("route_completed", {
			"passengers": total_boarded,
			"revenue": revenue_earned,
			"bonus": bonus,
			"satisfaction": satisfaction
		})
		return

	# Some passengers alight at intermediate stops
	var alighting := 0
	if onboard > 2 and current_stop_index > 0:
		alighting = min(onboard, randi_range(1, max(1, onboard / 3)))
		onboard -= alighting

	# Waiting passengers board up to seat capacity
	var waiting: int = int(stop.get("waiting", 0))
	var free_seats: int = maxi(0, seat_capacity - onboard)
	var boarding: int = mini(waiting, free_seats)
	if boarding > 0:
		onboard += boarding
		total_boarded += boarding
		var fares: int = boarding * base_fare
		revenue_earned += fares
		SaveManager.add_money(fares)
		emit_signal("announcement", "Stop: %s | +%d boarded (₹%d fare), %d off" % [stop_name, boarding, fares, alighting])
	else:
		emit_signal("announcement", "Stop: %s | %d alighted (bus full or no waiters)" % [stop_name, alighting])

	stop["waiting"] = 0
	stop["completed"] = true
	current_stop_index += 1
	_emit_state("Departing %s — Close door [O]" % stop_name)


func _get_next_stop() -> Dictionary:
	for s in stops:
		if not bool(s.get("completed", false)):
			return s
	return {}


func _emit_state(status_text: String) -> void:
	emit_signal("passenger_updated", {
		"onboard": onboard,
		"capacity": seat_capacity,
		"revenue": revenue_earned,
		"satisfaction": satisfaction,
		"status": status_text
	})
