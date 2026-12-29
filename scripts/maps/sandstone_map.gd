extends MapBuilder
class_name SandstoneMap
## SANDSTONE — User-provided full 3D desert map (`assets/maps/sandstone.glb`).
## Uses canonical Standoff 2 spawns/sites: CT (NW wooden gate courtyard), T (SE black car courtyard),
## Site A (NE rug balcony / apartments / Long A), Site B (SW courtyard via Fountain & Dark).

const GLB_PATH := "res://assets/maps/sandstone.glb"
const RADAR_PATH := "res://assets/maps/sandstone_radar.json"

func _ready() -> void:
	map_id = "sandstone"
	map_bounds = Rect2(-44.0, -42.0, 88.0, 84.0)
	single_site = false
	has_bombsites = true
	site_a = Vector3(26.5, -0.84, -17.5)
	site_b = Vector3(-23.0, 0.03, 23.5)
	alpha_yaw = -2.64 # CT (NW wooden gate) facing SE toward Mid / A / B
	bravo_yaw = 0.86 # T (SE black car courtyard) facing NW toward Long A / Mid / Fountain
	alpha_spawns = [
		Vector3(-13.2, 0.10, -26.5),
		Vector3(-11.2, 0.03, -25.8),
		Vector3(-9.5, 0.03, -22.2),
		Vector3(-11.5, 0.03, -23.5),
		Vector3(-9.6, 0.03, -24.8),
	]
	bravo_spawns = [
		Vector3(36.8, -0.84, 19.0),
		Vector3(37.5, -0.84, 22.0),
		Vector3(35.2, -0.84, 24.2),
		Vector3(32.5, -0.84, 23.2),
		Vector3(34.8, -0.84, 26.2),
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
	if pos.x < -6.0 and pos.z < -19.0:
		return "CT BAŞLANGIÇ"
	if pos.x > 26.0 and pos.z > 14.0:
		return "T BAŞLANGIÇ"
	if pos.x > 14.0 and pos.z < -10.0:
		return "A BÖLGESİ"
	if pos.x > 24.0 and pos.z >= -10.0 and pos.z <= 14.0:
		return "UZUN A (LONG)"
	if pos.x >= 10.0 and pos.x <= 24.0 and pos.z >= -10.0 and pos.z <= 12.0:
		return "DAİRELER / BALKON"
	if pos.x < -14.0 and pos.z > 14.0:
		return "B BÖLGESİ"
	if pos.x < -16.0 and pos.z >= -10.0 and pos.z <= 14.0:
		return "B KORİDORU"
	if pos.z > 18.0 and pos.x >= -14.0 and pos.x <= 26.0:
		return "ÇEŞME MEYDANI"
	return "ORTA (MID)"
