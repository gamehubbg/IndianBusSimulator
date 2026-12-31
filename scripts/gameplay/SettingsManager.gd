extends Node
## Graphics & gameplay settings tuned for smooth performance on low/mid-end PCs
## including Intel Core i7-2600S @ 2.80GHz (4C/8T).

const SETTINGS_PATH := "user://settings.json"

var graphics_quality: String = "Medium"  # Low, Medium, High, Ultra
var auto_transmission: bool = true
var volume: float = 0.85
var show_touch_controls: bool = true
var steering_sensitivity: float = 1.0
var traffic_density: int = 8  # Dynamically scaled by graphics preset

signal settings_changed


func _ready() -> void:
	load_settings()
	apply_settings()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		graphics_quality = str(parsed.get("graphics_quality", "Medium"))
		auto_transmission = bool(parsed.get("auto_transmission", true))
		volume = float(parsed.get("volume", 0.85))
		show_touch_controls = bool(parsed.get("show_touch_controls", true))
		steering_sensitivity = float(parsed.get("steering_sensitivity", 1.0))


func save_settings() -> void:
	var d := {
		"graphics_quality": graphics_quality,
		"auto_transmission": auto_transmission,
		"volume": volume,
		"show_touch_controls": show_touch_controls,
		"steering_sensitivity": steering_sensitivity
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d, "\t"))


func apply_settings() -> void:
	var vp := get_viewport()
	match graphics_quality:
		"Low":
			traffic_density = 5
			if vp:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 0.8
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 512)
		"Medium":
			traffic_density = 8
			if vp:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 1.0
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 1024)
		"High":
			traffic_density = 12
			if vp:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.scaling_3d_scale = 1.0
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 2048)
		"Ultra":
			traffic_density = 16
			if vp:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.scaling_3d_scale = 1.0
			ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 4096)

	AudioManager.apply_volume(volume)
	save_settings()
	emit_signal("settings_changed")


func get_draw_distance() -> float:
	match graphics_quality:
		"Low": return 190.0
		"Medium": return 290.0
		"High": return 420.0
		"Ultra": return 580.0
	return 290.0
