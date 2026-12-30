extends MapBuilder
class_name SandstoneMap
## SANDSTONE — User-provided full 3D desert map (`assets/maps/sandstone.glb`).
## Uses canonical Standoff 2 spawns/sites: CT (NW wooden gate courtyard), T (SE black car courtyard),
## Site A (SW courtyard beside Fountain & Apartments/Balcony), Site B (NE courtyard beside Blue Container & Long).

const GLB_PATH := "res://assets/maps/sandstone.glb"
const RADAR_PATH := "res://assets/maps/sandstone_radar.json"

func _ready() -> void:
	map_id = "sandstone"
	map_bounds = Rect2(-44.0, -42.0, 88.0, 84.0)
	single_site = false
	has_bombsites = true
	site_a = Vector3(-22.5, 0.03, 24.5)
	site_b = Vector3(28.0, -0.84, -16.0)
	alpha_yaw = -2.53 # CT (NW) facing SE toward Mid / B / A
	bravo_yaw = 1.36 # T (SE black car courtyard) facing W/NW toward Fountain / Mid / Long
	alpha_spawns = [
		Vector3(-10.0, 0.03, -22.0),
		Vector3(-8.0, 0.03, -22.0),
		Vector3(-7.0, 0.03, -24.2),
		Vector3(-8.5, 0.03, -23.6),
		Vector3(-11.4, 0.03, -24.2),
	]
	bravo_spawns = [
		Vector3(30.2, -0.84, 24.0),
		Vector3(30.2, -0.84, 27.0),
		Vector3(31.6, -0.84, 25.6),
		Vector3(32.8, -0.84, 24.2),
		Vector3(30.2, -0.84, 22.0),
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
	if pos.x < -4.0 and pos.z < -18.0:
		return "CT BAŞLANGIÇ"
	if pos.x > 26.0 and pos.z > 14.0:
		return "T BAŞLANGIÇ"
	if pos.x < -14.0 and pos.z > 16.0:
		return "A BÖLGESİ"
	if pos.x < -15.0 and pos.z >= -16.0 and pos.z <= 16.0:
		return "A MERDİVEN / BALKON"
	if pos.x >= -14.0 and pos.x <= 12.0 and pos.z > 18.0:
		return "ÇEŞME / DAİRELER"
	if pos.x > 16.0 and pos.z < -10.0:
		return "B BÖLGESİ"
	if pos.x > 24.0 and pos.z >= -10.0 and pos.z <= 14.0:
		return "B UZUN (LONG)"
	if pos.x >= 10.0 and pos.x <= 24.0 and pos.z >= -10.0 and pos.z <= 14.0:
		return "B TÜNEL / KARANLIK"
	return "ORTA (MID)"
