# Indian Bus Simulator (Godot 4.x)

A playable, lightweight 3D **Indian Bus Simulator** built with **Godot 4.x** and **GDScript**, specifically optimized to run smoothly on low and medium-end PCs — including **Intel(R) Core(TM) i7-2600S @ 2.80GHz (4 cores / 8 threads)** using the `GL Compatibility` renderer.

> **Honest Scope Note:** All 10 bus classes use original procedural 3D meshes and liveries *inspired by* classic Indian bus styles (not licensed manufacturer CAD models). Audio effects and textures are royalty-free procedural assets generated locally by `tools/generate_assets.py`.

## Features Included
- **10 Playable Indian Bus Classes:**
  1. Star City Bus (Tata-inspired)
  2. Viking Highway (Leyland-inspired)
  3. V-9400 Multi-Axle (Volvo-inspired)
  4. S-Touring Coach (Scania-inspired)
  5. Skyline Express (Eicher-inspired)
  6. BB-Coach Deluxe (BharatBenz-inspired)
  7. Ratri Sleeper Coach (2+1 AC)
  8. Rajya Parivahan (Govt Roadways)
  9. Maharaja Private Luxury Coach
  10. Gramin Mini Bus
- **Realistic Heavy Bus Physics:** `VehicleBody3D` + `VehicleWheel3D` suspension (2-axle and 3-axle layouts), 6-speed + Reverse gearbox, Automatic & Manual transmission (`M`), clutch (`Shift`), engine braking, air brake sound, speed-dependent steering, fuel consumption, and collision damage.
- **Right-Hand Drive (RHD) Indian Cabin & 6 Camera Views:** First-Person Driver, Third-Person Chase, Front Bumper, Rear View, Side View, Cabin Interior (`C` to switch).
- **Indian Road Environment:** Left-hand driving highway corridor with divider, terminal gantry signs (Hindi & English), police chowki, toll plaza (FASTag deduction), petrol pump (refuel with `F`), railway crossing, dhabas, temple, traffic light intersections, shops, houses, trees, streetlights, and bus stops with waiting passengers.
- **Indian AI Traffic & Pedestrians:** Cars, trucks, auto-rickshaws, motorcycles, scooters, tractors, other buses, and police vehicles following left-hand lane rules, stopping at red lights, maintaining safe distance, and reacting to the player's bus.
- **Passenger & Ticket System:** Open doors (`O`) at stops to board/alight passengers, collect ticket fares, monitor seat capacity, satisfaction, complaints, and announcements.
- **7 Indian Routes & 8 Game Modes:** Bhopal–Indore, Sagar–Bhopal, Village–City, Delhi–Agra, Mumbai–Pune, Jaipur–Delhi, Manali Mountain Ghat; Career Mode, Free Drive, Highway Mode, City Bus Mode, Mountain Driving, Parking Challenge, Passenger Transport, and Time Trial.
- **Career Mode & Garage:** Persistent save (`user://indian_bus_save.json`), money, XP, route unlocks, buying buses, upgrading engine/brakes/fuel tank/suspension, repairing bus damage, hiring company drivers for passive trip bonuses, and achievements.
- **Weather & Day/Night Cycle:** Sunrise, Day, Sunset, Night, Clear, Fog, Rain, and Thunderstorm (`G` to cycle weather) with wet road sheen and lightweight `CPUParticles3D` rain.
- **Procedural Audio:** Diesel engine RPM pitch, dual-tone Indian horn, air brake hiss, indicator relay tick, pneumatic door, gear shift clunk, rain loop, and road ambience.

## Optimization for Intel Core i7-2600S (2.80GHz)
- Uses Godot 4 **`GL Compatibility`** renderer (OpenGL 3.3 / low GPU overhead).
- Default preset is **Medium** (1024 shadow map, MSAA off, capped AI traffic = 8, low-poly procedural meshes).
- For maximum FPS on integrated graphics, switch to **Low** in **Settings** (512 shadow map, 0.8x 3D scale, 5 AI vehicles, shadows disabled).

## Controls
| Key | Action |
|-----|--------|
| `W` / `Up` | Throttle |
| `S` / `Down` | Brake / Reverse (Auto) |
| `A` / `D` or `Left` / `Right` | Steer |
| `Space` | Handbrake |
| `Shift` | Clutch |
| `E` / `Q` | Gear Up / Down |
| `M` | Toggle Auto / Manual Transmission |
| `O` | Open / Close Passenger Door |
| `H` | Indian Dual-Tone Horn |
| `L` | Headlights |
| `[` / `]` | Left / Right Indicator |
| `K` | Hazard Lights |
| `V` | Windshield Wipers |
| `C` | Switch Camera (6 views) |
| `G` | Cycle Weather (Clear/Fog/Rain/Storm) |
| `F` | Refuel at Petrol Pump |
| `ESC` | Pause Menu |

## Project Structure
```text
IndianBusSimulator/
├── project.godot
├── .gitignore
├── README.md
├── tools/
│   └── generate_assets.py
├── assets/
│   ├── sounds/
│   ├── textures/
│   └── ui/
├── scenes/
│   ├── main_menu/MainMenu.tscn
│   └── gameplay/{Gameplay.tscn, DrivingHUD.tscn}
└── scripts/
    ├── economy/{GameData.gd, SaveManager.gd}
    ├── vehicle/{BusController.gd, BusModelBuilder.gd}
    ├── environments/IndianWorldBuilder.gd
    ├── traffic/TrafficManager.gd
    ├── passengers/PassengerSystem.gd
    └── gameplay/{AudioManager.gd, SettingsManager.gd, WeatherSystem.gd, GameplayController.gd, MainMenu.gd, DrivingHUD.gd}
```

## How to Run
1. Install **Godot 4.3+** (Standard build).
2. Open Godot → **Import** → select `IndianBusSimulator/project.godot`.
3. Press **F5** (Play).

### Regenerate Assets (optional)
```bash
python tools/generate_assets.py
```

## Exporting (Windows)
1. In Godot, go to **Editor → Manage Export Templates** and download templates for your version.
2. Go to **Project → Export → Add → Windows Desktop**.
3. Choose an output folder outside the repo (or in `builds/`, which is gitignored) and click **Export Project**.

## Asset Credits & License
- Code, procedural 3D meshes, textures, and audio generated specifically for this repository. Zero paid assets or external runtime APIs required.
