extends MapBuilder
class_name SandstoneMap
## SANDSTONE — User-provided full 3D desert map (`assets/maps/sandstone.glb`).
## Uses canonical Standoff 2 spawns/sites: CT (NW highway gate), T (SE SUV courtyard),
## Site A (SW rug balcony courtyard), Site B (NE cargo courtyard).

const GLB_PATH := "res://assets/maps/sandstone.glb"
const RADAR_PATH := "res://assets/maps/sandstone_radar.json"

func _ready() -> void:
	map_id = "sandstone"
	map_bounds = Rect2(-44.0, -42.0, 88.0, 84.0)
	single_site = false
	has_bombsites = true
	site_a = Vector3(-25.0, 0.07, 27.5)
	site_b = Vector3(20.5, 0.03, -18.5)
	alpha_yaw = -2.65 # CT (NW highway gate) facing SE toward Mid / A / B
	bravo_yaw = 1.02 # T (SE SUV courtyard) facing NW toward Mid / A / B
	alpha_spawns = [
		Vector3(-13.2, 0.21, -28.0),
		Vector3(-12.5, 0.14, -25.8),
		Vector3(-14.5, 0.21, -29.5),
		Vector3(-16.0, 0.21, -28.0),
		Vector3(-18.0, 0.21, -27.0),
	]
	bravo_spawns = [
		Vector3(37.2, -0.73, 18.5),
		Vector3(33.43, -0.73, 21.75),
		Vector3(38.0, -0.73, 22.0),
		Vector3(35.5, -0.73, 24.5),
		Vector3(35.8, -0.73, 20.2),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#1f548c"), Color("#d2c0a8"), Color("#9a8062"),
		Vector3(-46.0, -34.0, 0.0), Color("#fff0d6"), 1.05,
		Color("#9eb0c4"), 0.44, Color("#bfa98c"), 0.0028
	)

	load_glb_scene(GLB_PATH, "sand")
	load_radar_json(RADAR_PATH)

	add_site_decal("A", site_a + Vector3(0.0, 0.04, 0.0), Color("#ffab38"))
	add_site_decal("B", site_b + Vector3(0.0, 0.04, 0.0), Color("#3cd3e6"))
	add_atmosphere(Color(0.96, 0.86, 0.68, 0.22), 22, Vector3(42.0, 10.0, 42.0), Vector3(0.75, -0.10, 0.30))

	bake_navigation()

func get_callout_name(pos: Vector3) -> String:
	if pos.x < -8.0 and pos.z < -20.0:
		return "CT KAPISI"
	if pos.x > 26.0 and pos.z > 12.0:
		return "T OTOPARK"
	if pos.x < -14.0 and pos.z > 16.0:
		return "A BÖLGESİ"
	if pos.x > 12.0 and pos.z < -10.0:
		return "B BÖLGESİ"
	if pos.x < -16.0 and pos.z >= -8.0 and pos.z <= 16.0:
		return "DAİRELER / BALKON"
	if pos.x > 16.0 and pos.z >= -10.0 and pos.z <= 12.0:
		return "B KORİDORU"
	if pos.z > 18.0 and pos.x >= -14.0 and pos.x <= 26.0:
		return "ÇEŞME MEYDANI"
	return "ORTA (MID)"
