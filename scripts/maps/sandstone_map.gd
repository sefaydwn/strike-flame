extends MapBuilder
class_name SandstoneMap
## SANDSTONE — User-provided full 3D desert map (`assets/maps/sandstone.glb`).
## Canonical Standoff 2 zones (GLB rotated 180 deg vs standard minimap):
## CT Spawn = West terrace (elevated), T Spawn = East protruding courtyard,
## Site A = SW courtyard (Apartments & Fountain), Site B = NW angled courtyard (Skull Crate).

const GLB_PATH := "res://assets/maps/sandstone.glb"
const RADAR_PATH := "res://assets/maps/sandstone_radar.json"

func _ready() -> void:
	map_id = "sandstone"
	map_bounds = Rect2(-44.0, -42.0, 92.5, 85.0)
	single_site = false
	has_bombsites = true
	site_a = Vector3(-22.5, 0.03, 23.0)
	site_b = Vector3(-13.5, 0.07, -28.0)
	alpha_yaw = -1.57 # CT Spawn (West terrace), facing East toward Mid Stairs / A / B
	bravo_yaw = 1.57 # T Spawn (East courtyard), facing West toward exit doorway
	alpha_spawns = [
		Vector3(-34.0, 2.07, 0.0),
		Vector3(-36.0, 2.07, -2.0),
		Vector3(-36.0, 2.07, 2.0),
		Vector3(-38.0, 2.07, 0.5),
		Vector3(-38.0, 2.07, 2.5),
	]
	bravo_spawns = [
		Vector3(39.5, -0.87, -0.5),
		Vector3(41.5, -0.87, -0.5),
		Vector3(43.5, -0.87, -0.5),
		Vector3(40.5, -0.87, -3.2),
		Vector3(43.0, -0.87, -3.2),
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
	if pos.x <= -28.0 and pos.z >= -10.0 and pos.z <= 10.0:
		return "CT ÜSSÜ"
	if pos.x >= 36.5 and pos.z >= -8.0 and pos.z <= 8.0:
		return "T BAŞLANGIÇ"
	if pos.x < -14.0 and pos.z > 15.0:
		return "A BÖLGESİ"
	if pos.x < -6.0 and pos.z < -19.0:
		return "B BÖLGESİ"
	if pos.x <= -20.0 and pos.z > 8.0 and pos.z <= 15.0:
		return "A MERDİVEN"
	if pos.x <= -16.0 and pos.z < -10.0 and pos.z >= -19.0:
		return "B MERDİVEN"
	if pos.x >= -14.0 and pos.x <= 18.0 and pos.z > 18.0:
		return "ÇEŞME / DAİRELER"
	if pos.x > 18.0 and pos.z > 8.0:
		return "ZİGZAG / GEÇİT"
	if pos.x > 18.0 and pos.z >= -16.0 and pos.z <= 8.0:
		return "ÇARŞI / PAZAR"
	if pos.x >= -6.0 and pos.z < -19.0:
		return "B UZUN (LONG)"
	return "ORTA (MID)"
