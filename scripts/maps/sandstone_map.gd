extends MapBuilder
class_name SandstoneMap
## SANDSTONE — User-provided full 3D desert map (`assets/maps/sandstone.glb`).
## Coordinates are aligned to the in-game Sandstone layout: T Spawn west, CT Spawn east,
## Site A north-east, Site B south-east. The shared MapBuilder handles nav-safe projection.

const GLB_PATH := "res://assets/maps/sandstone.glb"
const RADAR_PATH := "res://assets/maps/sandstone_radar.json"

func _ready() -> void:
	map_id = "sandstone"
	map_bounds = Rect2(-44.0, -42.0, 88.0, 84.0)
	single_site = false
	has_bombsites = true
	site_a = Vector3(26.0, 0.03, -34.0)
	site_b = Vector3(13.0, -0.84, 31.0)
	alpha_yaw = 1.48 # CT Spawn (east), facing west toward Mid and the sites
	bravo_yaw = -1.48 # T Spawn (west), facing east toward Mid and the sites
	alpha_spawns = [
		Vector3(31.0, 0.03, 0.5),
		Vector3(32.8, 0.03, 0.5),
		Vector3(31.0, 0.03, 2.3),
		Vector3(32.8, 0.03, 2.3),
		Vector3(33.8, 0.03, 1.4),
	]
	bravo_spawns = [
		Vector3(-39.0, -0.84, 0.5),
		Vector3(-37.5, -0.84, 0.5),
		Vector3(-39.0, -0.84, 2.2),
		Vector3(-37.5, -0.84, 2.2),
		Vector3(-40.2, -0.84, 1.3),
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
	# Team starts are at opposite ends of the playable map.
	if pos.x < -32.0 and absf(pos.z) < 12.0:
		return "T BAŞLANGIÇ / ÇARŞI"
	if pos.x > 28.0 and absf(pos.z) < 12.0:
		return "CT ÜSSÜ"
	# The two objective sites sit on the eastern side, A to the north and B to the south.
	if pos.x > 18.0 and pos.z < -25.0:
		return "A BÖLGESİ"
	if pos.x > 6.0 and pos.z > 24.0:
		return "B BÖLGESİ"
	if pos.x < -20.0 and pos.z > 8.0:
		return "ÇARŞI / MARKET"
	if pos.x > 20.0 and pos.z >= -24.0 and pos.z <= -8.0:
		return "A MERDİVEN / KISA"
	if pos.x >= 6.0 and pos.x <= 26.0 and pos.z >= -10.0 and pos.z <= 18.0:
		return "UZUN / B GEÇİDİ"
	return "ORTA (MID)"
