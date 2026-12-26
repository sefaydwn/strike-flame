extends MapBuilder
class_name VertigoMap
## VERTIGO — Faithful full-scale 2-FLOOR CS2 skyscraper construction site (80m x 80m).
## Lower Floor (y=0.0): T Spawn (SW), T Corridor/Tunnels, Lower Mid/Bridge, bottom of A Ramp & B Stairs.
## Main Floor (y=4.0): CT Spawn (N), A Site (E, sandbags, crane corner, scaffold), Elevators/Mid,
## B Site (NW, yellow generator, double stack, B platform), connected by long walkable ramps & stairs.

func _ready() -> void:
	map_id = "vertigo"
	map_bounds = Rect2(-40.0, -40.0, 80.0, 80.0)
	site_a = Vector3(22.0, 4.0, 2.0)
	site_b = Vector3(-20.0, 4.0, -16.5)
	alpha_yaw = PI # CT spawns North on Upper Floor facing South
	bravo_yaw = -PI * 0.28 # T spawns SW on Lower Floor facing NE toward A Ramp / Mid / B Stairs
	alpha_spawns = [
		Vector3(-2.5, 4.15, -24.5), Vector3(1.0, 4.15, -24.5),
		Vector3(4.5, 4.15, -24.5), Vector3(-1.0, 4.15, -27.5), Vector3(3.0, 4.15, -27.5),
	]
	bravo_spawns = [
		Vector3(-22.0, 0.15, 22.0), Vector3(-18.5, 0.15, 22.5),
		Vector3(-20.5, 0.15, 25.5), Vector3(-24.5, 0.15, 24.5), Vector3(-16.5, 0.15, 24.5),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#1f5b9e"), Color("#a8c8e2"), Color("#6d869c"),
		Vector3(-38.0, -48.0, 0.0), Color("#f6f4ee"), 0.96,
		Color("#98b6d0"), 0.38, Color("#a3bdd4"), 0.0044
	)

	# Authentic high-altitude construction CC0 PBR materials
	var deck_mat: StandardMaterial3D = make_pbr("deck_concrete", Color("#7c8186"), 0.28, 0.92, 0.0, 0.88)
	var lower_slab: StandardMaterial3D = make_pbr("concrete_floor", Color("#64696e"), 0.26, 0.94)
	var conc_wall: StandardMaterial3D = make_pbr("concrete_wall", Color("#787f86"), 0.26, 0.88, 0.0, 0.85)
	var steel: StandardMaterial3D = make_pbr("steel_panel", Color("#405261"), 0.38, 0.45, 0.72)
	var steel_dark: StandardMaterial3D = make_pbr("steel_panel", Color("#283440"), 0.42, 0.46, 0.78)
	var caution_y: StandardMaterial3D = make_textured_solid(Color("#e5a922"), "painted_metal", 0.85, 0.52, 0.18)
	var safety_o: StandardMaterial3D = make_textured_solid(Color("#df5b22"), "painted_metal", 0.85, 0.58, 0.15)
	var tarp_b: StandardMaterial3D = make_textured_solid(Color("#2b618c"), "fabric", 0.62, 0.84, 0.0)
	var plywood: StandardMaterial3D = make_pbr("wood_crate", Color("#9a7952"), 0.42, 0.86)
	var site_pad: StandardMaterial3D = make_pbr("tile_floor", Color("#7a8086"), 0.36, 0.88)

	# ---------------------------------------------------------
	# 1. LOWER FLOOR (y=0.0): T SPAWN, TUNNELS, BRIDGE, BOTTOM RAMP
	# ---------------------------------------------------------
	add_box("Lower_Slab_Base", Vector3(-6.0, -0.6, 17.5), Vector3(54.0, 1.2, 27.0), lower_slab, true, false, false)
	add_radar_floor_rect(Vector2(-6.0, 17.5), Vector2(54.0, 27.0), Color(0.32, 0.38, 0.44, 0.34))
	# Extended Tunnels wing under B Site
	add_box("Lower_Tunnel_B", Vector3(-22.5, -0.6, 4.0), Vector3(17.0, 1.2, 16.0), lower_slab, true, false, false)
	add_radar_floor_rect(Vector2(-22.5, 4.0), Vector2(17.0, 16.0), Color(0.32, 0.38, 0.44, 0.34))

	# Lower floor perimeter safety walls + glowing work lights
	add_wall("Low_Wall_S", -33.0, 30.5, 21.0, 30.5, 1.35, conc_wall, safety_o, 0.0)
	add_wall("Low_Wall_W", -33.0, -3.5, -33.0, 30.5, 1.35, conc_wall, safety_o, 0.0)
	add_wall("Low_Wall_E_Ramp", 21.0, 17.0, 21.0, 30.5, 1.35, conc_wall, safety_o, 0.0)
	add_wall("Low_Tunnel_Divider", -12.0, 6.0, -12.0, 20.0, 3.8, conc_wall, caution_y, 0.0)
	add_lamp("Low_WorkLight_T", Vector3(-20.0, 3.2, 18.0), Color("#d8ecff"), 2.0, 11.0, false)
	add_lamp("Low_WorkLight_Tun", Vector3(-22.5, 3.2, 4.0), Color("#ffe0a8"), 2.0, 11.0, false)
	add_lamp("Low_WorkLight_Mid", Vector3(-2.0, 3.2, 16.0), Color("#d8ecff"), 1.9, 10.5, false)

	# ---------------------------------------------------------
	# 2. MAIN UPPER FLOOR (y=4.0): CT SPAWN, A SITE, MID, B SITE
	# ---------------------------------------------------------
	# North-center CT Spawn & Upper Main Floor
	add_platform("Upper_CT_Main", Vector2(-1.0, -17.5), Vector2(58.0, 27.0), 4.0, 0.9, deck_mat, Color(0.48, 0.54, 0.60, 0.42))
	# East A Site & Crane deck (y=4.0)
	add_platform("Upper_A_Site", Vector2(22.5, 2.5), Vector2(18.0, 22.0), 4.0, 0.9, deck_mat, Color(0.80, 0.62, 0.34, 0.42))
	add_box("SiteA_Pad", Vector3(22.0, 4.02, 2.0), Vector3(11.0, 0.04, 11.0), site_pad, false, false, false)
	# Side corridor deck bridging Mid & A Site
	add_platform("Upper_A_Side", Vector2(8.0, -1.0), Vector2(14.0, 10.0), 4.0, 0.9, deck_mat, Color(0.50, 0.56, 0.62, 0.36))
	# West B Site platform deck
	add_platform("Upper_B_Site", Vector2(-21.0, -17.5), Vector2(21.0, 24.0), 4.0, 0.9, deck_mat, Color(0.32, 0.68, 0.78, 0.42))
	add_box("SiteB_Pad", Vector3(-20.0, 4.02, -16.5), Vector3(11.0, 0.04, 11.0), site_pad, false, false, false)
	# High-visibility yellow/orange caution trim strips around drop edges
	add_box("Edge_N", Vector3(-1.0, 4.02, -30.5), Vector3(60.0, 0.05, 0.42), caution_y, false, false, false)
	add_box("Edge_E", Vector3(31.2, 4.02, -9.0), Vector3(0.42, 0.05, 44.0), caution_y, false, false, false)
	add_box("Edge_W", Vector3(-31.2, 4.02, -17.5), Vector3(0.42, 0.05, 25.0), caution_y, false, false, false)

	# Drop-guard parapets + orange construction safety rails (clear sky view, safe for touch controls!)
	add_wall("Rail_N", -31.5, -31.2, 31.5, -31.2, 1.35, conc_wall, safety_o, 4.0)
	add_wall("Rail_E_A", 31.5, -31.2, 31.5, 13.5, 1.35, conc_wall, safety_o, 4.0)
	add_wall("Rail_W_B", -31.5, -31.2, -31.5, -5.5, 1.35, conc_wall, safety_o, 4.0)
	add_railing("Safety_A_South", Vector3(22.6, 4.0, 13.0), Vector3(31.0, 4.0, 13.0), 1.2, safety_o)
	add_railing("Safety_B_South", Vector3(-31.0, 4.0, -5.6), Vector3(-25.8, 4.0, -5.6), 1.2, safety_o)

	# Bold site decals & floating beacons
	add_site_decal("A", site_a + Vector3(0.0, 0.05, 0.0), Color("#ffab38"))
	add_site_decal("B", site_b + Vector3(0.0, 0.05, 0.0), Color("#3cd3e6"))

	# ---------------------------------------------------------
	# 3. WALKABLE RAMPS & STAIRS CONNECTING LOWER -> UPPER FLOOR
	# ---------------------------------------------------------
	# Iconic long sloped A RAMP (SE corner Lower y=0 -> Upper A Site y=4.0!)
	add_ramp("A_Ramp_Main", Vector3(15.5, 0.0, 26.0), Vector3(19.0, 4.0, 10.5), 6.2, deck_mat, caution_y)
	# Parallel Scaffold narrow flanking catwalk next to A Ramp
	add_ramp("A_Scaffold_Walk", Vector3(9.5, 0.0, 24.5), Vector3(12.2, 4.0, 10.5), 2.8, steel, safety_o)
	add_railing("Scaffold_Rail", Vector3(8.0, 0.0, 24.5), Vector3(10.8, 4.0, 10.5), 1.05, safety_o)

	# MID concrete ramp/stairs climbing from Lower Mid (y=0.0) up to Upper Mid/Elevators (y=4.0)
	add_stairs("Mid_Main_Stairs", Vector3(-3.5, 0.0, 11.5), Vector3(-3.5, 4.0, -3.5), 5.4, 14, deck_mat, caution_y)
	# Ladder Room shortcut stairs (parallel steel industrial stair climbing beside Mid)
	add_stairs("Ladder_Room_Stairs", Vector3(-11.0, 0.0, 7.5), Vector3(-11.0, 4.0, -4.5), 3.4, 14, steel, caution_y)

	# Iconic B STAIRS climbing from Lower Tunnels (y=0.0) straight up onto B Site (y=4.0)!
	add_stairs("B_Main_Stairs", Vector3(-22.0, 0.0, 6.0), Vector3(-22.0, 4.0, -6.5), 6.2, 14, deck_mat, caution_y)

	# ---------------------------------------------------------
	# 4. STRUCTURAL I-BEAM COLUMNS, ELEVATOR CORE, SITES & COVER
	# ---------------------------------------------------------
	# Exposed structural steel I-beam columns supporting the unfinished skyscraper
	for col_xz in [
		Vector2(-30.0, -29.0), Vector2(-12.0, -29.0), Vector2(10.0, -29.0), Vector2(30.0, -29.0),
		Vector2(-30.0, -6.5), Vector2(30.0, -6.5), Vector2(30.0, 12.0), Vector2(14.5, -16.0),
	]:
		add_box("IBeam_%d_%d" % [int(col_xz.x), int(col_xz.y)], Vector3(col_xz.x, 8.8, col_xz.y), Vector3(0.85, 9.6, 0.85), steel_dark, true, false, true)
	# Overhead steel crane gantry beam spanning above A Site & Mid
	add_box("Gantry_Main", Vector3(2.0, 13.0, -14.0), Vector3(62.0, 0.95, 0.95), steel_dark, false, false, true)
	add_box("Gantry_Trim", Vector3(2.0, 13.55, -14.0), Vector3(62.4, 0.18, 1.05), caution_y, false, false, false)

	# Center ELEVATOR CORE structure on Upper Floor dividing CT Spawn, Mid & A Site
	add_wall("Elev_Core_W", -7.5, -19.5, -7.5, -7.5, 5.2, conc_wall, caution_y, 4.0)
	add_wall("Elev_Core_E", 4.5, -19.5, 4.5, -7.5, 5.2, conc_wall, caution_y, 4.0)
	add_wall("Elev_Core_N", -7.5, -19.5, 4.5, -19.5, 5.2, conc_wall, caution_y, 4.0)
	add_box("Elev_Core_Roof", Vector3(-1.5, 9.3, -13.5), Vector3(13.2, 0.6, 13.0), steel, true, false, true)
	add_box("Elev_Shaft_Door1", Vector3(-4.0, 5.5, -19.0), Vector3(2.4, 3.0, 0.25), steel, true, true, false)
	add_box("Elev_Shaft_Door2", Vector3(1.0, 5.5, -19.0), Vector3(2.4, 3.0, 0.25), steel, true, true, false)
	add_lamp("Elev_WorkLight", Vector3(-1.5, 8.4, -13.5), Color("#d8ecff"), 2.1, 12.0, true)
	# Galvanized HVAC rooftop units on Elevator Core + stacked drywall pallet cover in Upper Mid
	add_box("Elev_HVAC_1", Vector3(-4.0, 10.1, -13.5), Vector3(2.8, 1.0, 3.6), steel, false, false, true)
	add_box("Elev_HVAC_2", Vector3(1.6, 10.0, -14.2), Vector3(2.2, 0.85, 2.8), steel_dark, false, false, true)
	add_box("Elev_HVAC_Duct", Vector3(-1.2, 9.9, -11.0), Vector3(4.8, 0.55, 0.72), steel, false, false, false)
	add_crate_cover("Mid_Drywall_Pallet", Vector3(-7.2, 4.0, -2.2), Vector3(1.8, 1.25, 1.4), plywood)

	# A Site iconic cover: Sandbags, Crane crates, Yellow/Steel Double Box, Blue Tarp walls
	place_prop("sandbag_stack", Vector3(15.5, 4.0, 7.5), 14.0, 1.15)
	add_crate_cover("A_Default_Steel", Vector3(22.5, 4.0, 2.0), Vector3(2.8, 1.65, 2.2), steel)
	add_crate_cover("A_Double_Base", Vector3(26.5, 4.0, -4.5), Vector3(2.4, 1.45, 2.4), plywood)
	add_crate_cover("A_Double_Top", Vector3(26.5, 5.45, -4.5), Vector3(1.5, 1.25, 1.5), plywood, false, 12.0)
	add_crate_cover("A_Crane_Box", Vector3(28.0, 4.0, 9.0), Vector3(2.4, 1.35, 2.0), caution_y)
	add_angled_wall("A_Side_Tarp", Vector2(10.5, -4.0), Vector2(15.5, -10.5), 0.7, 3.2, tarp_b, caution_y, 4.0)
	add_lamp("A_Site_WorkLight", Vector3(22.0, 7.6, -2.0), Color("#eef6ff"), 1.9, 12.0, false)

	# B Site iconic cover: Yellow Generator (`portable_generator.glb`), Double Stack, Back of B
	place_prop("portable_generator", Vector3(-20.0, 4.0, -16.5), 18.0, 1.55)
	add_box("B_Gen_Radar", Vector3(-20.0, 4.8, -16.5), Vector3(2.2, 1.5, 2.2), caution_y, false, true, false, Vector3(0.0, 18.0, 0.0))
	add_crate_cover("B_Default_Ply", Vector3(-15.5, 4.0, -12.0), Vector3(2.4, 1.55, 2.0), plywood)
	add_crate_cover("B_Double_Back", Vector3(-25.5, 4.0, -21.5), Vector3(2.8, 1.60, 2.2), steel)
	add_crate_cover("B_Pillar_Cover", Vector3(-14.0, 4.0, -22.5), Vector3(2.2, 1.45, 2.2), conc_wall)
	add_wall("B_Mid_Partition", -11.5, -24.0, -11.5, -14.0, 4.2, tarp_b, caution_y, 4.0)

	# ---------------------------------------------------------
	# 5. TOWERING REAL LATTICE CRANE & PANORAMIC CITY SKYLINE
	# ---------------------------------------------------------
	place_prop("vertigo_crane", Vector3(44.0, -8.0, 14.0), 148.0, 38.0, false)
	# Distant skyscraper towers below the construction deck with horizontal steel floor bands
	for tinfo in [
		[Vector3(-56.0, -18.0, -22.0), Vector3(18.0, 62.0, 18.0), steel_dark],
		[Vector3(-48.0, -22.0, 28.0), Vector3(20.0, 52.0, 16.0), conc_wall],
		[Vector3(58.0, -16.0, -24.0), Vector3(22.0, 68.0, 22.0), steel],
		[Vector3(54.0, -26.0, 36.0), Vector3(18.0, 46.0, 18.0), conc_wall],
		[Vector3(0.0, -20.0, -64.0), Vector3(28.0, 66.0, 16.0), steel_dark],
		[Vector3(-28.0, -24.0, -58.0), Vector3(16.0, 54.0, 16.0), conc_wall],
	]:
		var tp: Vector3 = tinfo[0]
		var tsz: Vector3 = tinfo[1]
		add_box("SkyTower_%d_%d" % [int(tp.x), int(tp.z)], tp, tsz, tinfo[2], false, false, false)
		for band_i in range(3):
			var by: float = tp.y + tsz.y * 0.5 - 5.0 - float(band_i) * 9.0
			add_box("SkyBand_%d_%d_%d" % [int(tp.x), int(tp.z), band_i], Vector3(tp.x, by, tp.z), Vector3(tsz.x + 0.5, 0.45, tsz.z + 0.5), steel_dark if tinfo[2] != steel_dark else caution_y, false, false, false)

	# CC0 Poly Haven construction props
	place_prop("concrete_road_barrier", Vector3(19.0, 4.0, -13.5), 14.0, 0.94)
	place_prop("concrete_road_barrier", Vector3(-11.0, 4.0, -26.5), -10.0, 0.94)
	place_prop("concrete_road_barrier", Vector3(-6.0, 0.0, 22.0), 0.0, 0.94)
	place_prop("military_crate", Vector3(25.0, 4.0, -11.0), -18.0, 1.05)
	place_prop("military_crate", Vector3(-27.0, 4.0, -11.0), 12.0, 1.05)
	place_prop("barrel_03", Vector3(-27.5, 0.0, 14.0), 25.0, 1.02)
	place_prop("barrel_03", Vector3(28.5, 4.0, 3.0), 75.0, 1.0)
	place_prop("power_box", Vector3(4.2, 4.0, -12.0), 90.0, 1.55)
	place_prop("trash_can", Vector3(-15.5, 0.0, 18.0), 0.0, 0.92)

	# Clear multi-floor tactical signage
	add_callout_sign("A RAMP →", Vector3(6.5, 3.2, 22.5), Color("#ffab38"), 0.0)
	add_callout_sign("↑ ORTA / ASANSÖR", Vector3(-3.5, 3.6, 13.5), Color("#f2f7fb"), 0.0)
	add_callout_sign("↑ B MERDİVEN", Vector3(-22.0, 3.6, 8.5), Color("#3cd3e6"), 0.0)
	add_callout_sign("ASANSÖR", Vector3(-1.5, 8.0, -20.0), Color("#ffcf56"), 0.0)

	# Construction site props (v0.6.0) + high-altitude skyscraper wind wisps
	place_prop("traffic_cone", Vector3(10.5, 0.0, 20.5), 0.0, 0.78, false)
	place_prop("traffic_cone", Vector3(12.2, 0.0, 19.6), 40.0, 0.78, false)
	place_prop("traffic_cone", Vector3(-17.8, 4.0, -8.8), 15.0, 0.78, false)
	place_prop("traffic_cone", Vector3(24.0, 4.0, 5.2), 80.0, 0.78, false)
	place_prop("floodlight_tripod", Vector3(20.5, 4.0, -5.8), 32.0, 2.2, false)
	place_prop("floodlight_tripod", Vector3(-13.5, 4.0, -18.8), -52.0, 2.2, false)
	place_prop("oil_barrel", Vector3(29.2, 4.0, -8.5), 25.0, 1.0, false)
	place_prop("oil_barrel", Vector3(-25.8, 4.0, -24.2), 95.0, 1.0, false)
	place_prop("vertigo_banner", Vector3(24.0, 4.0, -14.6), 0.0, 4.2, false)
	place_prop("vertigo_banner", Vector3(-19.5, 4.0, -28.0), 12.0, 4.2, false)
	add_atmosphere(Color(0.84, 0.92, 1.0, 0.20), 22, Vector3(40, 12, 40), Vector3(1.4, -0.05, 0.5))

	bake_navigation()

func get_callout_name(pos: Vector3) -> String:
	if pos.y < 1.8:
		if pos.z > 18.0 and pos.x < 8.0:
			return "T BAŞLANGIÇ"
		if pos.x >= 8.0 and pos.x <= 13.5:
			return "İSKELE (SCAFFOLD)"
		if pos.x > 13.5:
			return "A RAMP"
		if pos.x <= -14.0:
			return "B MERDİVEN ALT"
		return "ALT KAT"
	if pos.x >= -13.0 and pos.x <= -8.5 and pos.z >= -6.0 and pos.z <= 8.5:
		return "MERDİVEN ODASI"
	if pos.distance_to(Vector3(-20.0, 4.0, -16.5)) < 5.0:
		return "JENERATÖR (B)"
	if pos.x > 8.0 and pos.z > -12.0:
		return "A BÖLGESİ"
	if pos.x < -10.0 and pos.z < -6.0:
		return "B BÖLGESİ"
	if pos.x >= -10.0 and pos.x <= 10.0 and pos.z < -12.0:
		return "CT / ASANSÖR"
	if pos.x < -10.0 and pos.z >= -6.0:
		return "B MERDİVEN"
	return "ORTA (MID)"
