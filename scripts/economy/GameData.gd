extends Node
## Central catalog for all 10 Indian bus classes, routes, game modes, and upgrades.
## Note: Bus models are original inspired procedural designs, not licensed manufacturer CAD.

const BUSES: Array[Dictionary] = [
	{
		"id": "tata_starbus",
		"name": "Star City Bus (Tata-Inspired)",
		"category": "City Bus",
		"price": 0,
		"seats": 36,
		"max_speed_kmh": 85.0,
		"mass_kg": 9200.0,
		"engine_force": 19500.0,
		"brake_force": 280.0,
		"fuel_capacity": 180.0,
		"fuel_burn_rate": 0.018,
		"length": 10.6,
		"width": 2.45,
		"height": 3.05,
		"axles": 2,
		"body_color": Color(0.95, 0.72, 0.14),
		"stripe_color": Color(0.12, 0.34, 0.62),
		"roof_color": Color(0.94, 0.94, 0.92),
		"ac_unit": false,
		"luggage_rack": true,
		"board_text": "CITY EXPRESS • लोकल सेवा"
	},
	{
		"id": "ashok_viking",
		"name": "Viking Highway (Leyland-Inspired)",
		"category": "Highway Bus",
		"price": 45000,
		"seats": 48,
		"max_speed_kmh": 95.0,
		"mass_kg": 10800.0,
		"engine_force": 22500.0,
		"brake_force": 310.0,
		"fuel_capacity": 240.0,
		"fuel_burn_rate": 0.021,
		"length": 11.4,
		"width": 2.5,
		"height": 3.18,
		"axles": 2,
		"body_color": Color(0.82, 0.18, 0.16),
		"stripe_color": Color(0.98, 0.85, 0.25),
		"roof_color": Color(0.95, 0.95, 0.92),
		"ac_unit": false,
		"luggage_rack": true,
		"board_text": "EXPRESS HIGHWAY • एक्सप्रेस"
	},
	{
		"id": "volvo_9400",
		"name": "V-9400 Multi-Axle (Volvo-Inspired)",
		"category": "Luxury Coach",
		"price": 180000,
		"seats": 52,
		"max_speed_kmh": 118.0,
		"mass_kg": 13600.0,
		"engine_force": 31500.0,
		"brake_force": 420.0,
		"fuel_capacity": 400.0,
		"fuel_burn_rate": 0.026,
		"length": 12.8,
		"width": 2.55,
		"height": 3.45,
		"axles": 3,
		"body_color": Color(0.96, 0.96, 0.98),
		"stripe_color": Color(0.86, 0.16, 0.52),
		"roof_color": Color(0.86, 0.16, 0.52),
		"ac_unit": true,
		"luggage_rack": false,
		"board_text": "SUPER LUXURY AC • लग्जरी"
	},
	{
		"id": "scania_touring",
		"name": "S-Touring Coach (Scania-Inspired)",
		"category": "Luxury Coach",
		"price": 210000,
		"seats": 50,
		"max_speed_kmh": 122.0,
		"mass_kg": 13800.0,
		"engine_force": 33000.0,
		"brake_force": 430.0,
		"fuel_capacity": 420.0,
		"fuel_burn_rate": 0.027,
		"length": 12.8,
		"width": 2.55,
		"height": 3.48,
		"axles": 3,
		"body_color": Color(0.14, 0.24, 0.44),
		"stripe_color": Color(0.96, 0.58, 0.12),
		"roof_color": Color(0.92, 0.94, 0.96),
		"ac_unit": true,
		"luggage_rack": false,
		"board_text": "ROYAL TOURING AC • टूरिंग"
	},
	{
		"id": "eicher_skyline",
		"name": "Skyline Express (Eicher-Inspired)",
		"category": "Semi-Luxury",
		"price": 68000,
		"seats": 40,
		"max_speed_kmh": 98.0,
		"mass_kg": 9800.0,
		"engine_force": 21800.0,
		"brake_force": 300.0,
		"fuel_capacity": 220.0,
		"fuel_burn_rate": 0.019,
		"length": 10.9,
		"width": 2.46,
		"height": 3.12,
		"axles": 2,
		"body_color": Color(0.16, 0.52, 0.36),
		"stripe_color": Color(0.95, 0.95, 0.90),
		"roof_color": Color(0.92, 0.94, 0.92),
		"ac_unit": true,
		"luggage_rack": true,
		"board_text": "SKYLINE INTERCITY • इंटरसिटी"
	},
	{
		"id": "bharatbenz_bus",
		"name": "BB-Coach Deluxe (BharatBenz-Inspired)",
		"category": "Intercity AC",
		"price": 145000,
		"seats": 46,
		"max_speed_kmh": 112.0,
		"mass_kg": 12400.0,
		"engine_force": 28500.0,
		"brake_force": 380.0,
		"fuel_capacity": 350.0,
		"fuel_burn_rate": 0.024,
		"length": 12.0,
		"width": 2.52,
		"height": 3.35,
		"axles": 2,
		"body_color": Color(0.88, 0.90, 0.92),
		"stripe_color": Color(0.12, 0.56, 0.78),
		"roof_color": Color(0.88, 0.90, 0.92),
		"ac_unit": true,
		"luggage_rack": false,
		"board_text": "DELUXE AC • डीलक्स"
	},
	{
		"id": "indian_sleeper",
		"name": "Ratri Sleeper Coach (2+1 AC)",
		"category": "Sleeper Bus",
		"price": 160000,
		"seats": 32,
		"max_speed_kmh": 106.0,
		"mass_kg": 13200.0,
		"engine_force": 27500.0,
		"brake_force": 370.0,
		"fuel_capacity": 380.0,
		"fuel_burn_rate": 0.025,
		"length": 12.4,
		"width": 2.55,
		"height": 3.65,
		"axles": 3,
		"body_color": Color(0.55, 0.14, 0.24),
		"stripe_color": Color(0.96, 0.78, 0.22),
		"roof_color": Color(0.95, 0.92, 0.85),
		"ac_unit": true,
		"luggage_rack": false,
		"board_text": "AC SLEEPER • रात्रि स्लीपर"
	},
	{
		"id": "govt_roadways",
		"name": "Rajya Parivahan (Govt Roadways)",
		"category": "State Transport",
		"price": 25000,
		"seats": 54,
		"max_speed_kmh": 88.0,
		"mass_kg": 10600.0,
		"engine_force": 21200.0,
		"brake_force": 295.0,
		"fuel_capacity": 240.0,
		"fuel_burn_rate": 0.021,
		"length": 11.4,
		"width": 2.48,
		"height": 3.15,
		"axles": 2,
		"body_color": Color(0.92, 0.42, 0.12),
		"stripe_color": Color(0.14, 0.36, 0.18),
		"roof_color": Color(0.96, 0.94, 0.88),
		"ac_unit": false,
		"luggage_rack": true,
		"board_text": "राज्य परिवहन • GOVT ROADWAYS"
	},
	{
		"id": "private_luxury",
		"name": "Maharaja Private Luxury Coach",
		"category": "Private Luxury",
		"price": 195000,
		"seats": 44,
		"max_speed_kmh": 116.0,
		"mass_kg": 13000.0,
		"engine_force": 30500.0,
		"brake_force": 400.0,
		"fuel_capacity": 380.0,
		"fuel_burn_rate": 0.025,
		"length": 12.6,
		"width": 2.54,
		"height": 3.45,
		"axles": 3,
		"body_color": Color(0.98, 0.98, 0.96),
		"stripe_color": Color(0.16, 0.48, 0.86),
		"roof_color": Color(0.98, 0.98, 0.96),
		"ac_unit": true,
		"luggage_rack": false,
		"board_text": "ROYAL EXPRESS • शाही सेवा"
	},
	{
		"id": "mini_bus",
		"name": "Gramin Mini Bus",
		"category": "Mini Bus",
		"price": 18000,
		"seats": 24,
		"max_speed_kmh": 82.0,
		"mass_kg": 6200.0,
		"engine_force": 15000.0,
		"brake_force": 220.0,
		"fuel_capacity": 120.0,
		"fuel_burn_rate": 0.014,
		"length": 7.8,
		"width": 2.25,
		"height": 2.85,
		"axles": 2,
		"body_color": Color(0.96, 0.88, 0.48),
		"stripe_color": Color(0.18, 0.56, 0.24),
		"roof_color": Color(0.96, 0.94, 0.88),
		"ac_unit": false,
		"luggage_rack": true,
		"board_text": "ग्रामीण सेवा • MINI BUS"
	}
]

const ROUTES: Array[Dictionary] = [
	{
		"id": "bhopal_indore",
		"name": "Bhopal → Indore",
		"hindi": "भोपाल → इंदौर",
		"distance_km": 195,
		"base_fare": 180,
		"toll_fee": 120,
		"stops": ["Bhopal ISBT", "Sehore Dhaba", "Ashta Bypass", "Dewas Terminal", "Indore Sarwate"],
		"time_of_day": 0.35,
		"weather": "clear",
		"terrain": "highway",
		"unlock_xp": 0,
		"reward_money": 3200
	},
	{
		"id": "sagar_bhopal",
		"name": "Sagar → Bhopal",
		"hindi": "सागर → भोपाल",
		"distance_km": 170,
		"base_fare": 150,
		"toll_fee": 80,
		"stops": ["Sagar Bus Stand", "Raisen Fort Stop", "Vidisha Crossing", "Bhopal Nadra"],
		"time_of_day": 0.42,
		"weather": "clear",
		"terrain": "highway",
		"unlock_xp": 0,
		"reward_money": 2800
	},
	{
		"id": "village_city",
		"name": "Village → City Route",
		"hindi": "ग्राम → शहर मार्ग",
		"distance_km": 42,
		"base_fare": 45,
		"toll_fee": 0,
		"stops": ["Rampur Gaon", "Kisan Chowk", "Railway Crossing", "Petrol Pump", "City Terminal"],
		"time_of_day": 0.28,
		"weather": "clear",
		"terrain": "village",
		"unlock_xp": 0,
		"reward_money": 1400
	},
	{
		"id": "delhi_agra",
		"name": "Delhi → Agra Express",
		"hindi": "दिल्ली → आगरा",
		"distance_km": 230,
		"base_fare": 240,
		"toll_fee": 250,
		"stops": ["Kashmiri Gate ISBT", "Greater Noida Plaza", "Mathura Dhaba", "Agra ISBT"],
		"time_of_day": 0.32,
		"weather": "fog",
		"terrain": "highway",
		"unlock_xp": 150,
		"reward_money": 4800
	},
	{
		"id": "mumbai_pune",
		"name": "Mumbai → Pune Ghat",
		"hindi": "मुंबई → पुणे",
		"distance_km": 150,
		"base_fare": 260,
		"toll_fee": 220,
		"stops": ["Dadar TT", "Khalapur Toll", "Lonavala Hill Stop", "Wakad", "Pune Swargate"],
		"time_of_day": 0.62,
		"weather": "rain",
		"terrain": "mountain",
		"unlock_xp": 250,
		"reward_money": 5400
	},
	{
		"id": "jaipur_delhi",
		"name": "Jaipur → Delhi Night",
		"hindi": "जयपुर → दिल्ली",
		"distance_km": 270,
		"base_fare": 290,
		"toll_fee": 280,
		"stops": ["Sindhi Camp", "Behror Dhaba", "Manesar Toll", "Dhaula Kuan"],
		"time_of_day": 0.88,
		"weather": "clear",
		"terrain": "highway",
		"unlock_xp": 350,
		"reward_money": 6200
	},
	{
		"id": "manali_mountain",
		"name": "Manali Mountain Ghat",
		"hindi": "मनाली पर्वतीय मार्ग",
		"distance_km": 115,
		"base_fare": 320,
		"toll_fee": 100,
		"stops": ["Mandi Depot", "Aut Tunnel", "Kullu Stop", "Mall Road Manali"],
		"time_of_day": 0.25,
		"weather": "fog",
		"terrain": "mountain",
		"unlock_xp": 500,
		"reward_money": 7500
	}
]

const GAME_MODES: Array[Dictionary] = [
	{"id": "career", "name": "Career Mode", "desc": "Build your Indian bus company & complete routes"},
	{"id": "free_drive", "name": "Free Drive", "desc": "Drive freely across highways, city & village roads"},
	{"id": "highway", "name": "Highway Mode", "desc": "High-speed multi-lane highway cruising"},
	{"id": "city", "name": "City Bus Mode", "desc": "Frequent stops, traffic signals & crowds"},
	{"id": "mountain", "name": "Mountain Driving", "desc": "Steep climbs, sharp bends & fog"},
	{"id": "parking", "name": "Parking Challenge", "desc": "Reverse and park accurately in the depot bay"},
	{"id": "passenger", "name": "Passenger Transport", "desc": "Maximize ticket revenue & satisfaction"},
	{"id": "time_trial", "name": "Time Trial", "desc": "Reach the terminal before the clock runs out"}
]

var selected_bus_id: String = "tata_starbus"
var selected_route_id: String = "bhopal_indore"
var selected_mode_id: String = "career"


func get_bus(id: String) -> Dictionary:
	for b in BUSES:
		if b["id"] == id:
			return b
	return BUSES[0]


func get_route(id: String) -> Dictionary:
	for r in ROUTES:
		if r["id"] == id:
			return r
	return ROUTES[0]


func get_mode(id: String) -> Dictionary:
	for m in GAME_MODES:
		if m["id"] == id:
			return m
	return GAME_MODES[0]
