extends MapBuilder
class_name ImportedMap
## Generic loader for user-supplied 3D USDZ->GLB maps:
## - 5v5: sakura, office, nuke
## - 2v2: dust2_short, stornig (single bombsite)
## - training: polygon (shooting range, passive targets, no bombsites)

const MAP_IDS: Array[String] = ["sakura", "office", "nuke", "dust2_short", "stornig", "polygon"]

var target_map_id: String = "sakura"

func _init(p_map_id: String = "sakura") -> void:
	super._init()
	if MAP_IDS.has(p_map_id):
		target_map_id = p_map_id

func set_map_id(p_map_id: String) -> void:
	if MAP_IDS.has(p_map_id):
		target_map_id = p_map_id

func _ready() -> void:
	map_id = target_map_id
	_configure_map(map_id)
	setup_roots()

	match map_id:
		"sakura":
			build_sky_and_sun(
				Color("#4a6b9e"), Color("#e8d6df"), Color("#9aa3b2"),
				Vector3(-42.0, -32.0, 0.0), Color("#ffe9ec"), 1.05,
				Color("#b8c2d8"), 0.50, Color("#d4c8d4"), 0.0022
			)
		"office":
			build_sky_and_sun(
				Color("#5a7088"), Color("#c8d6e4"), Color("#8e9eac"),
				Vector3(-38.0, 28.0, 0.0), Color("#eef5ff"), 0.95,
				Color("#b0c0d0"), 0.58, Color("#c0ccd8"), 0.0032
			)
		"nuke":
			build_sky_and_sun(
				Color("#2f5074"), Color("#b6c6d8"), Color("#788694"),
				Vector3(-44.0, -24.0, 0.0), Color("#f2f6ff"), 1.0,
				Color("#9eb2c6"), 0.52, Color("#a8b6c4"), 0.0024
			)
		"dust2_short":
			build_sky_and_sun(
				Color("#235892"), Color("#d8c6aa"), Color("#9c8364"),
				Vector3(-48.0, -36.0, 0.0), Color("#fff0d4"), 1.08,
				Color("#a4b4c8"), 0.46, Color("#c6b092"), 0.0026
			)
		"stornig":
			build_sky_and_sun(
				Color("#324968"), Color("#b4c0ce"), Color("#707a86"),
				Vector3(-40.0, -40.0, 0.0), Color("#f8ece0"), 0.98,
				Color("#98a8bc"), 0.48, Color("#9ca6b2"), 0.0028
			)
		"polygon":
			build_sky_and_sun(
				Color("#28303c"), Color("#44505e"), Color("#2c323c"),
				Vector3(-55.0, 20.0, 0.0), Color("#fff8ee"), 0.72,
				Color("#c4cdd8"), 0.82, Color("#3a424c"), 0.0012
			)

	var default_surf: String = "concrete"
	match map_id:
		"sakura":
			default_surf = "wood"
		"dust2_short":
			default_surf = "sand"
		"office":
			default_surf = "concrete"
		"nuke", "stornig":
			default_surf = "metal"
		"polygon":
			default_surf = "concrete"

	load_glb_scene("res://assets/maps/%s.glb" % map_id, default_surf)
	load_radar_json("res://assets/maps/%s_radar.json" % map_id)

	if has_bombsites:
		add_site_decal("A", site_a + Vector3(0.0, 0.04, 0.0), Color("#ffab38"))
		if not single_site:
			add_site_decal("B", site_b + Vector3(0.0, 0.04, 0.0), Color("#3cd3e6"))

	_add_map_extras()
	bake_navigation()

func _configure_map(id: String) -> void:
	match id:
		"sakura":
			map_bounds = Rect2(-46.0, -52.0, 94.0, 104.0)
			single_site = false
			has_bombsites = true
			site_a = Vector3(18.0, 3.03, 2.0)
			site_b = Vector3(-18.5, 3.03, -2.0)
			alpha_yaw = -2.72
			bravo_yaw = 0.44
			alpha_spawns = [
				Vector3(-22.0, 3.14, -44.5),
				Vector3(-19.5, 3.14, -44.5),
				Vector3(-17.0, 3.14, -44.0),
				Vector3(-14.5, 3.14, -43.5),
				Vector3(-20.0, 3.14, -42.0),
			]
			bravo_spawns = [
				Vector3(17.0, 3.11, 42.5),
				Vector3(20.0, 3.14, 42.5),
				Vector3(23.0, 3.63, 42.5),
				Vector3(25.75, 3.79, 42.07),
				Vector3(21.5, 3.14, 44.5),
			]
		"office":
			map_bounds = Rect2(-44.0, -44.0, 94.0, 86.0)
			single_site = false
			has_bombsites = true
			site_a = Vector3(-21.0, 4.70, -25.0)
			site_b = Vector3(15.5, 4.70, -34.0)
			alpha_yaw = 0.84
			bravo_yaw = 1.57
			alpha_spawns = [
				Vector3(22.0, 0.34, 18.0),
				Vector3(24.5, 0.34, 18.5),
				Vector3(27.0, 0.34, 19.0),
				Vector3(25.0, 0.34, 22.0),
				Vector3(28.0, 0.34, 22.5),
			]
			bravo_spawns = [
				Vector3(37.0, 4.81, -11.5),
				Vector3(40.5, 4.81, -12.5),
				Vector3(37.0, 4.81, -9.5),
				Vector3(41.0, 4.81, -8.5),
				Vector3(40.73, 4.81, -7.5),
			]
		"nuke":
			map_bounds = Rect2(-38.0, -62.0, 76.0, 122.0)
			single_site = false
			has_bombsites = true
			site_a = Vector3(2.5, 0.03, -8.0)
			site_b = Vector3(-6.0, -4.51, -12.0)
			alpha_yaw = -2.55
			bravo_yaw = 0.05
			alpha_spawns = [
				Vector3(20.0, 0.14, -33.0),
				Vector3(22.5, 0.14, -32.0),
				Vector3(24.5, 0.14, -31.0),
				Vector3(21.5, 0.14, -29.5),
				Vector3(25.5, 0.14, -28.5),
			]
			bravo_spawns = [
				Vector3(-4.0, 0.14, 40.0),
				Vector3(-1.5, 0.14, 41.0),
				Vector3(1.0, 0.14, 42.0),
				Vector3(-2.5, 0.14, 44.5),
				Vector3(1.5, 0.14, 45.5),
			]
		"dust2_short":
			map_bounds = Rect2(0.0, -56.0, 62.0, 86.0)
			single_site = true
			has_bombsites = true
			site_a = Vector3(47.5, 3.19, -41.5)
			site_b = site_a
			alpha_yaw = -2.80
			bravo_yaw = -0.38
			alpha_spawns = [
				Vector3(25.5, 2.78, -23.5),
				Vector3(28.0, 2.78, -22.5),
				Vector3(30.07, 3.50, -21.75),
				Vector3(26.5, 2.78, -20.0),
				Vector3(29.25, 3.39, -19.07),
			]
			bravo_spawns = [
				Vector3(13.0, 0.38, 18.0),
				Vector3(15.5, 0.35, 19.0),
				Vector3(18.0, 0.32, 20.0),
				Vector3(14.5, 0.30, 21.5),
				Vector3(17.5, 0.29, 22.0),
			]
		"stornig":
			map_bounds = Rect2(-24.0, -38.0, 48.0, 74.0)
			single_site = true
			has_bombsites = true
			site_a = Vector3(-1.5, 0.03, -2.0)
			site_b = site_a
			alpha_yaw = PI
			bravo_yaw = 0.0
			alpha_spawns = [
				Vector3(-2.5, 2.40, -32.5),
				Vector3(-0.43, 2.40, -32.25),
				Vector3(3.5, 2.28, -31.5),
				Vector3(-1.5, 2.28, -29.0),
				Vector3(1.5, 2.28, -29.0),
			]
			bravo_spawns = [
				Vector3(-2.5, 2.28, 27.0),
				Vector3(0.0, 2.28, 27.5),
				Vector3(2.5, 2.28, 28.0),
				Vector3(-1.5, 2.28, 29.5),
				Vector3(1.5, 2.28, 29.5),
			]
		"polygon":
			map_bounds = Rect2(-26.0, -16.0, 56.0, 60.0)
			single_site = false
			has_bombsites = false
			site_a = Vector3.ZERO
			site_b = Vector3.ZERO
			alpha_yaw = PI * 0.5
			bravo_yaw = -PI * 0.5
			alpha_spawns = [
				Vector3(13.5, 0.25, 0.0),
				Vector3(13.5, 0.25, -4.5),
				Vector3(13.5, 0.25, 4.5),
				Vector3(15.5, 0.25, -2.0),
				Vector3(15.5, 0.25, 2.0),
			]
			bravo_spawns = [
				Vector3(3.0, 0.25, -6.0),
				Vector3(-2.0, 0.25, 2.5),
				Vector3(-7.5, 0.25, -3.5),
				Vector3(-13.0, 0.25, 5.5),
				Vector3(-18.5, 0.25, -1.0),
				Vector3(-10.5, 0.25, 8.0),
			]

func _add_map_extras() -> void:
	match map_id:
		"sakura":
			add_atmosphere(Color(1.0, 0.78, 0.86, 0.40), 26, Vector3(44.0, 12.0, 46.0), Vector3(0.55, -0.22, 0.35))
		"dust2_short":
			add_atmosphere(Color(0.96, 0.86, 0.68, 0.22), 18, Vector3(28.0, 9.0, 38.0), Vector3(0.7, -0.10, 0.28))
		"office":
			_add_fill_light(Vector3(12.0, 7.2, -16.0), Color("#ffe9d2"), 2.2, 26.0)
			_add_fill_light(Vector3(-14.0, 7.2, -22.0), Color("#e6f0ff"), 2.2, 26.0)
			_add_fill_light(Vector3(34.0, 7.2, -8.0), Color("#ffe9d2"), 2.0, 22.0)
		"nuke":
			_add_fill_light(Vector3(2.0, 5.5, -8.0), Color("#f4f8ff"), 2.4, 28.0)
			_add_fill_light(Vector3(-6.0, -1.2, -12.0), Color("#ffdcb8"), 2.2, 24.0)
		"polygon":
			_add_fill_light(Vector3(12.0, 4.2, 0.0), Color("#fff4e0"), 2.8, 22.0)
			_add_fill_light(Vector3(1.0, 4.2, 0.0), Color("#f8fbff"), 2.6, 22.0)
			_add_fill_light(Vector3(-10.0, 4.2, 0.0), Color("#fff4e0"), 2.6, 22.0)
			_add_fill_light(Vector3(-19.0, 4.2, 0.0), Color("#f8fbff"), 2.4, 20.0)

func _add_fill_light(pos: Vector3, col: Color, energy: float, range_m: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.25
	l.shadow_enabled = false
	decor_root.add_child(l)

func get_callout_name(pos: Vector3) -> String:
	match map_id:
		"sakura":
			if pos.z < -30.0:
				return "CT BAHÇESİ"
			if pos.z > 30.0:
				return "T TAPINAK"
			if pos.x > 10.0 and absf(pos.z) < 16.0:
				return "A BÖLGESİ"
			if pos.x < -10.0 and absf(pos.z) < 16.0:
				return "B BÖLGESİ"
			return "ZEN ORTA"
		"office":
			if pos.z > 8.0:
				return "CT GARAJ / AVLU"
			if pos.x > 26.0 and pos.z < 2.0:
				return "T OFİSİ"
			if pos.x < -10.0 and pos.z < -12.0:
				return "A KONFERANS"
			if pos.x >= -10.0 and pos.x <= 24.0 and pos.z < -22.0:
				return "B PROJEKTÖR"
			return "ANA KORİDOR"
		"nuke":
			if pos.z < -22.0:
				return "CT AVLUSU"
			if pos.z > 28.0:
				return "T BAŞLANGIÇ"
			if pos.y < -2.2:
				return "B REAKTÖR (ALT)"
			if absf(pos.z + 8.0) < 14.0:
				return "A SİLO (ÜST)"
			return "RAMPA / DIŞ ALAN"
		"dust2_short":
			if pos.z > 8.0:
				return "T KISA (SHORT)"
			if pos.x > 36.0 and pos.z < -30.0:
				return "A BÖLGESİ"
			if pos.z < -14.0:
				return "CT GEÇİT"
			return "KISA MERDİVEN"
		"stornig":
			if pos.z < -20.0:
				return "CT KONTEYNER"
			if pos.z > 18.0:
				return "T KONTEYNER"
			if absf(pos.z + 2.0) < 10.0:
				return "A BÖLGESİ"
			return "ORTA KORİDOR"
		"polygon":
			if pos.x > 9.0:
				return "ATIŞ KABİNİ"
			return "POLİGON HEDEFLERİ"
	return map_id.to_upper()
