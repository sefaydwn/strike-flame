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
				Color("#3d5e91"), Color("#e5c9d4"), Color("#8996a8"),
				Vector3(-36.0, -38.0, 0.0), Color("#ffe3e8"), 1.12,
				Color("#c0c9df"), 0.56, Color("#c9b9c9"), 0.0018
			)
		"office":
			build_sky_and_sun(
				Color("#536b83"), Color("#d4e0e8"), Color("#8798a8"),
				Vector3(-34.0, 32.0, 0.0), Color("#f1f6ff"), 0.90,
				Color("#c1cbd8"), 0.66, Color("#b8c6d3"), 0.0024
			)
		"nuke":
			build_sky_and_sun(
				Color("#29496e"), Color("#aebfd1"), Color("#748493"),
				Vector3(-40.0, -30.0, 0.0), Color("#eaf3ff"), 1.06,
				Color("#a9bed2"), 0.58, Color("#9eafbf"), 0.0019
			)
		"dust2_short":
			build_sky_and_sun(
				Color("#24558c"), Color("#dfc8a8"), Color("#a18a6b"),
				Vector3(-42.0, -42.0, 0.0), Color("#fff0d5"), 1.14,
				Color("#b5c2d0"), 0.52, Color("#c3ad8d"), 0.0020
			)
		"stornig":
			build_sky_and_sun(
				Color("#354c69"), Color("#c0cbd8"), Color("#77818d"),
				Vector3(-36.0, -44.0, 0.0), Color("#f8eee4"), 1.02,
				Color("#a9b9ca"), 0.54, Color("#9aa7b5"), 0.0021
			)
		"polygon":
			build_sky_and_sun(
				Color("#252e3b"), Color("#4a5869"), Color("#303844"),
				Vector3(-50.0, 18.0, 0.0), Color("#fff8ed"), 0.78,
				Color("#d0d8e2"), 0.88, Color("#384452"), 0.0010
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
			site_a = Vector3(-7.5, 3.01, -29.0)
			site_b = Vector3(32.5, 3.03, 19.5)
			alpha_yaw = -3.13 # CT (NE courtyard above Park) facing South toward Park / Temple
			bravo_yaw = -0.09 # T (SW lower street) facing North toward Alley / Shop / Mid
			alpha_spawns = [
				Vector3(18.5, 3.48, -31.0),
				Vector3(20.8, 3.48, -32.0),
				Vector3(23.0, 3.48, -32.5),
				Vector3(26.0, 3.48, -32.5),
				Vector3(15.8, 3.48, -33.2),
			]
			bravo_spawns = [
				Vector3(-28.0, -0.04, 41.0),
				Vector3(-25.5, -0.02, 41.0),
				Vector3(-23.0, 0.00, 41.0),
				Vector3(-26.5, -0.03, 39.0),
				Vector3(-23.5, -0.01, 39.0),
			]
		"office":
			map_bounds = Rect2(-44.0, -44.0, 94.0, 86.0)
			single_site = false
			has_bombsites = true
			site_a = Vector3(-17.0, 4.70, -29.5)
			site_b = Vector3(16.0, 4.70, -26.0)
			alpha_yaw = 0.43 # CT (Front Courtyard) facing N/NW toward Main Entrance & Garage
			bravo_yaw = 1.48 # T (Projector Room) facing West into Main Corridor
			alpha_spawns = [
				Vector3(25.2, 0.23, 21.0),
				Vector3(27.2, 0.23, 21.0),
				Vector3(29.2, 0.23, 21.0),
				Vector3(26.5, 0.23, 23.0),
				Vector3(29.0, 0.23, 23.0),
			]
			bravo_spawns = [
				Vector3(46.0, 4.70, -16.8),
				Vector3(47.4, 4.70, -15.0),
				Vector3(45.5, 4.70, -15.0),
				Vector3(46.0, 4.70, -5.2),
				Vector3(47.4, 4.70, -3.4),
			]
		"nuke":
			map_bounds = Rect2(-38.0, -62.0, 76.0, 122.0)
			single_site = false
			has_bombsites = true
			site_a = Vector3(2.5, 0.03, -8.0)
			site_b = Vector3(-11.5, -4.51, -4.2)
			alpha_yaw = 2.37 # CT (NE parking) facing SW toward Outside / Heaven / Main
			bravo_yaw = 0.0 # T (South plaza) facing North toward Lobby / Silo / Outside
			alpha_spawns = [
				Vector3(20.5, 0.03, -30.5),
				Vector3(22.5, 0.03, -30.5),
				Vector3(24.5, 0.03, -30.5),
				Vector3(21.2, 0.03, -28.5),
				Vector3(23.5, 0.03, -28.5),
			]
			bravo_spawns = [
				Vector3(4.0, 0.03, 41.8),
				Vector3(2.0, 0.03, 43.2),
				Vector3(2.0, 0.03, 45.4),
				Vector3(2.0, 0.03, 47.6),
				Vector3(2.0, 0.03, 49.8),
			]
		"dust2_short":
			map_bounds = Rect2(18.0, -36.0, 40.0, 62.0)
			single_site = true
			has_bombsites = true
			site_a = Vector3(43.5, 3.07, -33.0)
			site_b = site_a
			alpha_yaw = -1.62 # CT (Short / Catwalk) facing East toward A-Site
			bravo_yaw = 0.01 # T (Outside Long) facing North toward Long Doors & Mid
			alpha_spawns = [
				Vector3(27.5, 2.67, -26.5),
				Vector3(29.5, 2.67, -26.5),
				Vector3(31.2, 2.67, -26.5),
				Vector3(27.2, 2.67, -24.2),
				Vector3(29.0, 2.67, -24.8),
			]
			bravo_spawns = [
				Vector3(35.5, 0.18, 17.8),
				Vector3(37.5, 0.18, 17.8),
				Vector3(39.8, 0.16, 17.2),
				Vector3(37.8, 0.18, 15.2),
				Vector3(40.0, 0.18, 15.0),
			]
		"stornig":
			map_bounds = Rect2(-22.0, -44.0, 46.0, 79.0)
			single_site = true
			has_bombsites = true
			site_a = Vector3(-4.5, 0.03, 0.0)
			site_b = site_a
			alpha_yaw = 3.02 # CT (North platform) facing South into yard
			bravo_yaw = -0.03 # T (South platform) facing North into yard
			alpha_spawns = [
				Vector3(5.2, 2.15, -31.2),
				Vector3(9.6, 2.15, -30.4),
				Vector3(9.6, 2.15, -28.4),
				Vector3(0.0, 2.15, -27.2),
				Vector3(2.5, 2.15, -27.6),
			]
			bravo_spawns = [
				Vector3(-2.2, 2.15, 30.2),
				Vector3(-0.2, 2.15, 30.2),
				Vector3(1.6, 2.15, 29.2),
				Vector3(-2.2, 2.15, 28.0),
				Vector3(-0.2, 2.15, 28.0),
			]
		"polygon":
			# The imported PolygonFloor mesh runs from roughly z=-17 to z=47;
			# include the full shooting lane in navigation and the hard perimeter.
			map_bounds = Rect2(-28.0, -19.5, 61.0, 68.5)
			single_site = false
			has_bombsites = false
			site_a = Vector3.ZERO
			site_b = Vector3.ZERO
			alpha_yaw = PI * 0.5
			bravo_yaw = -PI * 0.5
			alpha_spawns = [
				Vector3(12.2, 0.14, 0.0),
				Vector3(12.2, 0.14, -3.5),
				Vector3(12.2, 0.14, 3.5),
				Vector3(14.2, 0.14, -1.8),
				Vector3(14.2, 0.14, 1.8),
			]
			bravo_spawns = [
				Vector3(4.0, 0.14, -5.5),
				Vector3(-1.5, 0.14, 2.5),
				Vector3(-7.0, 0.14, -3.0),
				Vector3(-12.5, 0.14, 5.2),
				Vector3(-17.8, 0.14, -0.8),
				Vector3(-10.0, 0.14, 7.5),
			]

func _add_map_extras() -> void:
	match map_id:
		"sakura":
			add_atmosphere(Color(1.0, 0.78, 0.86, 0.40), 26, Vector3(44.0, 12.0, 46.0), Vector3(0.55, -0.22, 0.35))
		"dust2_short":
			add_atmosphere(Color(0.96, 0.86, 0.68, 0.22), 18, Vector3(28.0, 9.0, 38.0), Vector3(0.7, -0.10, 0.28))
		"office":
			_add_fill_light(Vector3(16.0, 7.2, -26.0), Color("#ffe9d2"), 2.2, 26.0)
			_add_fill_light(Vector3(-17.0, 7.2, -28.0), Color("#e6f0ff"), 2.2, 26.0)
			_add_fill_light(Vector3(44.0, 7.2, -10.0), Color("#ffe9d2"), 2.0, 22.0)
		"nuke":
			_add_fill_light(Vector3(2.0, 5.5, -8.0), Color("#f4f8ff"), 2.4, 28.0)
			_add_fill_light(Vector3(-11.5, -1.4, -4.2), Color("#ffdcb8"), 2.2, 24.0)
		"polygon":
			_add_fill_light(Vector3(12.0, 4.2, 0.0), Color("#fff4e0"), 2.8, 22.0)
			_add_fill_light(Vector3(1.0, 4.2, 0.0), Color("#f8fbff"), 2.6, 22.0)
			_add_fill_light(Vector3(-10.0, 4.2, 0.0), Color("#fff4e0"), 2.6, 22.0)
			_add_fill_light(Vector3(-19.0, 4.2, 0.0), Color("#f8fbff"), 2.4, 20.0)
			var booth_link := NavigationLink3D.new()
			booth_link.start_position = Vector3(11.5, 0.14, 0.0)
			booth_link.end_position = Vector3(8.2, 0.14, 0.0)
			booth_link.bidirectional = true
			decor_root.add_child(booth_link)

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
			if pos.x > 10.0 and pos.z < -26.0:
				return "CT BAŞLANGIÇ"
			if pos.x < -8.0 and pos.z > 32.0:
				return "T BAŞLANGIÇ"
			if pos.x >= -14.0 and pos.x <= 2.0 and pos.z >= -37.0 and pos.z <= -21.0:
				return "A BÖLGESİ"
			if pos.x < -14.0 and pos.z < -20.0:
				return "DOJO / UZUN A"
			if pos.x > 22.0 and pos.z >= 6.0 and pos.z <= 26.0:
				return "B BÖLGESİ (TAŞ BAHÇESİ)"
			if pos.x > 12.0 and pos.z >= -26.0 and pos.z < 6.0:
				return "TAPINAK / PARK"
			if pos.x >= 4.0 and pos.z > 26.0:
				return "ANA GİRİŞ / CADDE"
			if pos.x >= -16.0 and pos.x <= 4.0 and pos.z >= -21.0 and pos.z < -8.0:
				return "DAİRELER"
			return "ORTA (MID)"
		"office":
			if pos.y < 2.4 and pos.z > 6.0:
				return "CT AVLUSU / GARAJ"
			if pos.y < 2.4:
				return "YAN AVLU / RAMPA"
			if pos.x > 38.0 and pos.z > -20.0:
				return "T PROJEKTÖR ODASI"
			if pos.x < -8.0 and pos.z < -20.0:
				return "A KONFERANS"
			if pos.x >= 8.0 and pos.x <= 24.0 and pos.z <= -18.0:
				return "B UZUN KORİDOR"
			if pos.x > 24.0 and pos.z <= -20.0:
				return "KAĞIT ODASI"
			if pos.x < -14.0:
				return "ANA OFİS"
			return "MERKEZ KORİDOR"
		"nuke":
			if pos.z < -24.0 and pos.x > 12.0:
				return "CT AVLUSU"
			if pos.z > 28.0:
				return "T BAŞLANGIÇ"
			if pos.y < -2.2:
				return "B REAKTÖR (ALT)"
			if pos.x >= -10.0 and pos.x <= 10.0 and pos.z >= -18.0 and pos.z <= 2.0:
				return "A SİLO (ÜST)"
			if pos.x < -12.0 and pos.z >= -18.0 and pos.z <= 6.0:
				return "RAMPA"
			if pos.x > 10.0 and pos.z >= -24.0 and pos.z <= 14.0:
				return "DIŞ ALAN (OUTSIDE)"
			return "LOBİ / ÇATI"
		"dust2_short":
			if pos.z > 8.0:
				return "T BAŞLANGIÇ (UZUN)"
			if pos.x < 35.0 and pos.z < -18.0:
				return "CT KISA (SHORT)"
			if pos.x >= 38.0 and pos.z < -24.0:
				return "A BÖLGESİ"
			if pos.x >= 42.0 and pos.z >= -24.0 and pos.z <= 8.0:
				return "UZUN A / ÇUKUR"
			return "ORTA / KAPILAR"
		"stornig":
			if pos.z < -18.0:
				return "CT ÜSSÜ"
			if pos.z > 18.0:
				return "T ÜSSÜ"
			if absf(pos.z) <= 8.0 and absf(pos.x) <= 12.0:
				return "A BÖLGESİ"
			if pos.x < -12.0:
				return "BATI KORİDORU"
			if pos.x > 12.0:
				return "DOĞU KORİDORU"
			return "ORTA GEÇİT"
		"polygon":
			if pos.x > 9.8:
				return "ATIŞ KABİNİ"
			if pos.x < -15.0:
				return "UZAK HEDEFLER (20M)"
			return "POLİGON HEDEFLERİ"
	return map_id.to_upper()
