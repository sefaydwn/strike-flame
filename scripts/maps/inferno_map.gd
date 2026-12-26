extends MapBuilder
class_name InfernoMap
## INFERNO — Faithful full-scale CS2 Italian village layout (92m x 88m, angled Banana, 2nd floor Apartments).
## Orientation: T Spawn (West, y=1.2) -> T Ramp -> Curved Banana (Logs, Car, Sandbags, Half-Wall) ->
## B Site (Fountain, Coffins, New Box, Church/Ruins) -> CT Spawn (NE).
## Mid -> Top Mid -> Arch / Library & Short / Boiler -> A Site (Truck, Pit, Quad).
## Second Mid -> Underpass & Stairs -> Apartments (y=3.0) -> Balcony overlook -> A Site.

func _ready() -> void:
	map_id = "inferno"
	map_bounds = Rect2(-46.0, -44.0, 92.0, 88.0)
	site_a = Vector3(22.5, 0.0, 2.0)
	site_b = Vector3(-15.5, 0.0, -25.5)
	alpha_yaw = PI # CT spawns North-East facing South toward Arch/Library/Ruins
	bravo_yaw = -PI * 0.5 # T spawns West facing East down T Ramp/Mid/Banana
	alpha_spawns = [
		Vector3(12.0, 0.15, -28.0), Vector3(15.5, 0.15, -28.0),
		Vector3(13.5, 0.15, -31.0), Vector3(17.5, 0.15, -31.0), Vector3(10.0, 0.15, -30.5),
	]
	bravo_spawns = [
		Vector3(-34.5, 1.35, 19.0), Vector3(-34.5, 1.35, 22.5),
		Vector3(-37.0, 1.35, 20.5), Vector3(-37.0, 1.35, 24.0), Vector3(-32.5, 1.35, 24.5),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#25578f"), Color("#c8beb0"), Color("#826f57"),
		Vector3(-34.0, 30.0, 0.0), Color("#ffdfb0"), 0.96,
		Color("#92a4ba"), 0.36, Color("#a69b8e"), 0.0040
	)

	# Authentic Italian Mediterranean CC0 PBR textures
	var cobble: StandardMaterial3D = make_pbr("cobblestone", Color("#93887b"), 0.30, 0.94, 0.0, 0.95)
	var villa_cream: StandardMaterial3D = make_pbr("stucco_wall", Color("#ccb89c"), 0.24, 0.90, 0.0, 0.80)
	var villa_ochre: StandardMaterial3D = make_pbr("desert_plaster", Color("#c69c6d"), 0.24, 0.90, 0.0, 0.88)
	var villa_terracotta: StandardMaterial3D = make_pbr("sand_bricks", Color("#9d6245"), 0.30, 0.88, 0.0, 0.92)
	var roof_tile: StandardMaterial3D = make_pbr("roof_terracotta", Color("#a95c40"), 0.32, 0.84, 0.0, 0.96)
	var floor_tile: StandardMaterial3D = make_pbr("terracotta_tile", Color("#a38368"), 0.36, 0.84)
	var stone_trim: StandardMaterial3D = make_pbr("concrete_wall", Color("#76726a"), 0.28, 0.88)
	var wood_crate: StandardMaterial3D = make_pbr("wood_crate", Color("#926b44"), 0.42, 0.86)
	var wood_dark: StandardMaterial3D = make_pbr("wood_planks", Color("#5c3d25"), 0.40, 0.84)
	var iron_rail: StandardMaterial3D = make_textured_solid(Color("#252a30"), "painted_metal", 0.9, 0.48, 0.72)

	# ---------------------------------------------------------
	# 1. BASE FLOORS, T RAMP, SECOND FLOOR APARTMENTS & SITE PADS
	# ---------------------------------------------------------
	add_box("FloorBase", Vector3(0.0, -0.5, 0.0), Vector3(90.0, 1.0, 86.0), cobble, true, false, false)
	add_platform("SiteA_Pad", Vector2(22.5, 2.0), Vector2(18.0, 18.0), 0.14, 0.14, floor_tile, Color(0.82, 0.60, 0.34, 0.38))
	add_platform("SiteB_Pad", Vector2(-15.5, -25.5), Vector2(20.0, 19.0), 0.14, 0.14, floor_tile, Color(0.32, 0.68, 0.78, 0.38))

	# T Spawn raised courtyard (West, y=1.2) + T Ramp down into Lower Mid & Banana
	add_platform("TSpawn_Deck", Vector2(-34.5, 22.0), Vector2(16.0, 20.0), 1.2, 1.2, cobble, Color(0.68, 0.58, 0.44, 0.34))
	add_ramp("T_Ramp_Main", Vector3(-26.5, 1.2, 16.5), Vector3(-16.5, 0.0, 11.5), 7.4, cobble, stone_trim)
	add_ramp("T_Ramp_SecondMid", Vector3(-26.5, 1.2, 26.5), Vector3(-16.5, 0.0, 26.5), 6.2, cobble, stone_trim)

	# Elevated 2nd-floor APARTMENTS (y=3.0) + Stairs from Second Mid + Balcony overlooking A Site!
	add_platform("Apts_Floor", Vector2(23.5, 19.0), Vector2(16.0, 8.2), 3.0, 0.45, wood_dark, Color(0.58, 0.44, 0.32, 0.42))
	add_platform("Apts_Balcony", Vector2(29.2, 11.5), Vector2(7.6, 8.5), 3.0, 0.42, floor_tile, Color(0.76, 0.54, 0.34, 0.40))
	add_stairs("Apts_Stairs_West", Vector3(11.0, 0.0, 24.5), Vector3(16.5, 3.0, 20.8), 4.0, 10, wood_dark, stone_trim)
	add_stairs("Apts_Stairs_Boiler", Vector3(15.5, 3.0, 15.5), Vector3(10.5, 0.0, 10.5), 3.8, 10, stone_trim, iron_rail)
	add_railing("Balcony_Rail_N", Vector3(25.6, 3.0, 7.5), Vector3(32.8, 3.0, 7.5), 1.05, iron_rail)
	add_railing("Balcony_Rail_E", Vector3(32.8, 3.0, 7.5), Vector3(32.8, 3.0, 15.5), 1.05, iron_rail)
	# Pit gentle depressed ramp on SE A Site edge
	add_platform("A_Pit_Back", Vector2(36.0, 10.5), Vector2(7.5, 10.0), 0.75, 0.75, stone_trim, Color(0.62, 0.50, 0.38, 0.34))
	add_ramp("A_Pit_Ramp", Vector3(32.2, 0.0, 6.5), Vector3(35.8, 0.75, 8.5), 4.8, stone_trim, null)

	# Bold site decals & beacons
	add_site_decal("A", site_a + Vector3(0.0, 0.16, 0.0), Color("#ffab38"))
	add_site_decal("B", site_b + Vector3(0.0, 0.16, 0.0), Color("#3cd3e6"))

	# ---------------------------------------------------------
	# 2. PITCHED-ROOF MEDITERRANEAN VILLAS & VILLAGE PERIMETER
	# ---------------------------------------------------------
	# Non-square stepped villa blocks wrapping the map with terracotta pitched roofs!
	add_building("Villa_T_West", Vector2(-45.5, 21.0), Vector3(7.0, 8.5, 34.0), villa_ochre, stone_trim, roof_tile, 0.0, true, Color("#3f6346"))
	add_building("Villa_T_South", Vector2(-24.0, 38.5), Vector3(38.0, 8.0, 11.0), villa_cream, stone_trim, roof_tile, 0.0, true, Color("#6e3d32"))
	add_building("Villa_SecMid_S", Vector2(18.0, 36.5), Vector3(44.0, 9.0, 13.0), villa_ochre, stone_trim, roof_tile, 0.0, true, Color("#3a5970"))
	add_building("Villa_Banana_W", Vector2(-34.5, -10.0), Vector3(13.0, 9.2, 32.0), villa_cream, stone_trim, roof_tile, 0.0, true, Color("#4a6b48"))
	add_building("Villa_Church_NW", Vector2(-24.0, -40.5), Vector3(32.0, 11.5, 11.0), villa_terracotta, stone_trim, roof_tile, 0.0, true, Color("#2c3844"))
	add_building("Villa_CT_North", Vector2(14.0, -39.5), Vector3(38.0, 9.0, 10.0), villa_cream, stone_trim, roof_tile, 0.0, true, Color("#3a5970"))
	add_building("Villa_A_East", Vector2(43.5, 4.0), Vector3(8.5, 9.5, 42.0), villa_ochre, stone_trim, roof_tile, 0.0, true, Color("#6e3d32"))
	add_building("Villa_Library_NE", Vector2(36.0, -28.0), Vector3(20.0, 9.0, 20.0), villa_cream, stone_trim, roof_tile, 0.0, true, Color("#3f6346"))

	# Iconic Tuscan Church Belltower rising behind B Site
	add_box("Church_BellTower", Vector3(-31.0, 13.0, -42.0), Vector3(8.5, 26.0, 8.5), villa_terracotta, false, false, false)
	add_box("Church_BellCap", Vector3(-31.0, 27.0, -42.0), Vector3(9.8, 2.2, 9.8), roof_tile, false, false, false)
	add_box("Church_BellBelfry", Vector3(-31.0, 22.0, -42.0), Vector3(3.6, 4.2, 8.8), make_pbr("sand_bricks", Color("#26201c"), 0.4, 0.9), false, false, false)

	# ---------------------------------------------------------
	# 3. BANANA (ICONIC CURVED DIAGONAL CORRIDOR -> B SITE!)
	# ---------------------------------------------------------
	# Curved West wall of Banana using angled segments
	add_angled_wall("Banana_W1", Vector2(-19.5, 7.5), Vector2(-24.5, -2.0), 1.5, 5.8, villa_ochre, roof_tile)
	add_angled_wall("Banana_W2", Vector2(-24.5, -2.0), Vector2(-27.0, -13.0), 1.5, 5.8, villa_cream, roof_tile)
	add_angled_wall("Banana_W3", Vector2(-27.0, -13.0), Vector2(-25.5, -20.0), 1.5, 5.8, villa_ochre, stone_trim)
	# Curved East wall of Banana (forming the authentic sweeping banana bend!)
	add_angled_wall("Banana_E1", Vector2(-11.0, 4.5), Vector2(-14.5, -5.0), 1.5, 5.6, villa_cream, roof_tile)
	add_angled_wall("Banana_E2", Vector2(-14.5, -5.0), Vector2(-15.5, -14.5), 1.5, 5.6, villa_terracotta, stone_trim)
	# Iconic Half-Wall + Sandbags + Logs + Car!
	add_crate_cover("Banana_HalfWall", Vector3(-18.2, 0.0, -16.0), Vector3(3.8, 1.25, 0.9), stone_trim)
	add_crate_cover("Banana_Logs", Vector3(-24.0, 0.0, -4.5), Vector3(1.6, 1.1, 3.2), wood_dark, true, 12.0)
	place_prop("sandbag_stack", Vector3(-17.0, 0.0, -11.5), -18.0, 1.12)
	place_prop("covered_car", Vector3(-23.2, 0.0, -11.8), 16.0, 1.44)
	add_lamp("Banana_Lantern_1", Vector3(-16.5, 4.2, -1.5), Color("#ffc478"), 2.0, 10.5, true)
	add_lamp("Banana_Lantern_2", Vector3(-25.2, 4.2, -13.5), Color("#ffc478"), 1.9, 10.0, true)
	# Iconic CS2 Banana timber pergola rafters casting sun bars across Banana
	for bi in range(5):
		add_box("Banana_Rafter_%d" % bi, Vector3(-20.0 - float(bi) * 0.35, 4.85, -2.0 - float(bi) * 2.4), Vector3(11.0, 0.22, 0.28), wood_dark, false, false, true, Vector3(0.0, 12.0, 0.0))

	# ---------------------------------------------------------
	# 4. B SITE (FOUNTAIN, COFFINS, NEW BOX, DARK, RUINS/CT)
	# ---------------------------------------------------------
	# Iconic octagonal tiered stone fountain centerpiece (`inferno_fountain.glb`)!
	place_prop("inferno_fountain", Vector3(-15.5, 0.14, -25.5), 0.0, 2.35)
	add_box("Fountain_RadarRing", Vector3(-15.5, 0.5, -25.5), Vector3(4.0, 0.9, 4.0), stone_trim, false, true, false)

	add_crate_cover("B_FirstBox", Vector3(-11.2, 0.14, -21.0), Vector3(1.9, 1.55, 1.9), wood_crate)
	add_crate_cover("B_NewBox", Vector3(-11.5, 0.14, -30.5), Vector3(2.2, 1.65, 2.0), wood_crate)
	add_crate_cover("B_Coffins", Vector3(-23.5, 0.14, -31.5), Vector3(3.4, 1.50, 2.2), wood_dark)
	add_crate_cover("B_Dark_Cover", Vector3(-24.2, 0.14, -23.0), Vector3(1.8, 1.40, 1.8), stone_trim)
	# Decorative Church Ruined Arch framing B Site North behind Coffins
	add_archway("Church_Ruined_Arch", Vector3(-23.5, 0.0, -34.8), 6.2, 1.1, 4.4, villa_terracotta, stone_trim, false)
	# Ruins / Construction archway linking B Site East to CT Spawn
	add_archway("Ruins_Arch_B", Vector3(-4.0, 0.0, -27.5), 6.2, 1.4, 4.2, villa_terracotta, stone_trim, true)
	add_wall("Ruins_N", -4.0, -35.0, -4.0, -31.0, 5.4, villa_terracotta, stone_trim)
	add_wall("Ruins_S", -4.0, -24.0, -4.0, -16.5, 5.4, villa_terracotta, stone_trim)
	add_crate_cover("CT_Boost_Box", Vector3(3.5, 0.0, -28.0), Vector3(2.0, 1.25, 2.0), wood_crate)

	# ---------------------------------------------------------
	# 5. MID, SECOND MID, UNDERPASS, ARCH & LIBRARY
	# ---------------------------------------------------------
	# Central block separating Banana/Mid from Second Mid
	add_building("Villa_Center_S", Vector2(-3.5, 16.5), Vector3(11.0, 6.2, 9.5), villa_cream, stone_trim, roof_tile, 0.0, true, Color("#3a5970"))
	# Mid corridor framing wall (South/East side of Mid) + Archway to A Long/Library
	add_building("Villa_Mid_East", Vector2(7.0, -13.5), Vector3(15.0, 6.4, 10.5), villa_ochre, stone_trim, roof_tile, 0.0, true, Color("#6e3d32"))
	add_archway("Mid_Arch_Main", Vector3(7.5, 0.0, -4.5), 6.2, 1.4, 4.2, villa_cream, stone_trim, false)
	add_archway("Arch_To_A", Vector3(16.0, 0.0, -8.5), 5.6, 1.3, 4.0, villa_cream, stone_trim, true)
	add_wall("Arch_Wall_N", 16.0, -18.5, 16.0, -12.0, 5.8, villa_cream, roof_tile)
	add_wall("Library_Wall_E", 25.5, -20.0, 25.5, -8.0, 5.6, villa_terracotta, stone_trim)
	add_lamp("Arch_Lantern", Vector3(11.0, 3.8, -6.5), Color("#ffc478"), 2.0, 10.5, true)
	place_prop("market_cart", Vector3(-6.2, 0.0, 5.5), 28.0, 1.35)

	# Second Mid courtyard + Apartments balcony wall framing + warm interior lights
	add_wall("Apts_Wall_S", 16.0, 23.2, 31.5, 23.2, 6.2, villa_cream, roof_tile)
	add_box("Apts_Roof", Vector3(23.5, 6.3, 19.0), Vector3(16.4, 0.5, 8.8), roof_tile, true, false, true)
	add_lamp("Apts_Lamp_1", Vector3(20.5, 5.4, 19.0), Color("#ffc478"), 2.1, 10.5, true)
	add_lamp("Apts_Lamp_2", Vector3(28.5, 5.4, 15.0), Color("#ffc478"), 1.9, 10.0, true)

	# ---------------------------------------------------------
	# 6. A SITE (TRUCK, QUAD, DEFAULT CRATES, PIT, CYPRESS TREES)
	# ---------------------------------------------------------
	place_prop("flatbed_truck", Vector3(27.0, 0.14, -2.5), -18.0, 2.55)
	add_box("A_Truck_Radar", Vector3(27.0, 1.0, -2.5), Vector3(2.3, 1.9, 5.4), stone_trim, false, true, false, Vector3(0.0, -18.0, 0.0))
	add_crate_cover("A_Quad_Box", Vector3(19.5, 0.14, 1.5), Vector3(2.2, 1.55, 2.2), wood_crate)
	add_crate_cover("A_Default_Crate", Vector3(22.0, 0.14, 5.0), Vector3(2.0, 1.45, 2.0), wood_crate)
	add_crate_cover("A_Short_Box", Vector3(15.5, 0.14, 3.8), Vector3(1.8, 1.35, 1.8), wood_crate)
	add_crate_cover("A_Pit_Wall", Vector3(32.5, 0.0, 3.0), Vector3(1.0, 1.2, 4.4), villa_terracotta)
	# Graveyard stone low pillars & decorative iron railing along East edge of A Site
	for gp_z in [-4.0, 0.25, 4.5]:
		add_box("Grave_Pillar_%d" % int(gp_z * 10.0), Vector3(33.8, 0.72, gp_z), Vector3(0.45, 1.44, 0.45), stone_trim, false, false, true)
	add_railing("Graveyard_Rail", Vector3(33.8, 0.0, -4.0), Vector3(33.8, 0.0, 4.5), 1.08, iron_rail)

	# Iconic Italian Mediterranean cypress trees framing skyline & courtyards!
	place_prop("inferno_cypress", Vector3(-37.0, 1.2, 14.0), 0.0, 8.6, false)
	place_prop("inferno_cypress", Vector3(-28.0, 0.0, -34.0), 40.0, 9.2, false)
	place_prop("inferno_cypress", Vector3(3.0, 0.0, -33.5), 110.0, 8.2, false)
	place_prop("inferno_cypress", Vector3(35.0, 0.0, -14.0), 20.0, 8.8, false)
	place_prop("inferno_cypress", Vector3(-8.5, 0.0, 27.5), 80.0, 7.6, false)

	# Vibrant Italian village awnings
	add_awning("Awning_Banana", Vector3(-16.2, 4.0, 2.5), Vector3(3.8, 0.14, 5.4), Color("#9d3b32"), 0.22)
	add_awning("Awning_Mid", Vector3(-3.5, 3.8, 11.2), Vector3(5.6, 0.14, 2.8), Color("#4c6f46"), 0.20)
	add_awning("Awning_SecMid", Vector3(8.5, 3.8, 28.0), Vector3(4.8, 0.14, 2.8), Color("#c27038"), -0.22)
	add_awning("Awning_B", Vector3(-8.5, 4.0, -19.5), Vector3(3.2, 0.14, 5.2), Color("#9e3e34"), 0.20)

	# CC0 Poly Haven tactical props (planters, crates, barrels, trash cans, power boxes)
	place_prop("planter_pot", Vector3(-21.5, 0.0, 19.0), 0.0, 0.92)
	place_prop("planter_pot", Vector3(-1.5, 0.0, 22.0), 45.0, 0.88)
	place_prop("planter_pot", Vector3(13.5, 0.0, -19.0), 15.0, 0.92)
	place_prop("military_crate", Vector3(18.5, 0.14, -1.5), 18.0, 1.05)
	place_prop("military_crate", Vector3(-19.5, 0.14, -29.5), -14.0, 1.05)
	place_prop("barrel_03", Vector3(-15.0, 0.0, 8.0), 22.0, 1.02)
	place_prop("barrel_03", Vector3(33.5, 0.75, 11.5), 60.0, 1.0)
	place_prop("trash_can", Vector3(-10.5, 0.0, 15.0), 0.0, 0.92)
	place_prop("power_box", Vector3(-11.8, 0.0, 0.5), 90.0, 1.5)

	# Callout signs
	add_callout_sign("← MUZ / B", Vector3(-25.5, 4.6, 17.5), Color("#3cd3e6"), -90.0)
	add_callout_sign("ORTA / KEMER →", Vector3(-24.5, 4.6, 22.0), Color("#f2f7fb"), -90.0)
	add_callout_sign("DAİRELER ↑", Vector3(11.5, 4.2, 23.0), Color("#ffab38"), 0.0)
	add_callout_sign("B ←", Vector3(-5.0, 4.8, -27.5), Color("#3cd3e6"), 90.0)
	add_callout_sign("A →", Vector3(14.5, 4.8, -8.5), Color("#ffab38"), 90.0)

	# Environmental storytelling props (v0.6.0) + warm Italian courtyard pollen motes
	place_prop("ac_unit", Vector3(16.2, 3.3, 22.8), 180.0, 1.15, false)
	place_prop("ac_unit", Vector3(-10.8, 3.1, -18.5), 90.0, 1.15, false)
	place_prop("oil_barrel", Vector3(-24.8, 0.0, 11.2), 12.0, 1.0, false)
	place_prop("oil_barrel", Vector3(31.2, 0.14, 1.2), 55.0, 1.0, false)
	place_prop("floodlight_tripod", Vector3(19.0, 0.14, 7.6), -40.0, 2.05, false)
	place_prop("inferno_belltower", Vector3(8.0, 0.0, -44.5), 14.0, 26.0, false)
	place_prop("inferno_belltower", Vector3(-42.0, 0.0, -24.0), -25.0, 21.0, false)
	add_atmosphere(Color(1.0, 0.90, 0.68, 0.22), 22, Vector3(42, 10, 42), Vector3(0.45, -0.18, 0.25))

	bake_navigation()

func get_callout_name(pos: Vector3) -> String:
	if pos.x < -18.0 and pos.z > 10.0:
		return "T BAŞLANGIÇ"
	if pos.x > 8.0 and pos.z < -14.0:
		return "CT BAŞLANGIÇ"
	if pos.distance_to(Vector3(-15.5, 0.0, -25.5)) < 5.5:
		return "ÇEŞME (B)"
	if pos.x < -6.0 and pos.z < -14.0:
		return "B BÖLGESİ"
	if pos.x < -8.0 and pos.z >= -14.0 and pos.z <= 12.0:
		return "MUZ (BANANA)"
	if pos.y > 2.0 and pos.x > 25.0 and pos.z >= 6.0 and pos.z <= 16.0:
		return "BALKON"
	if pos.x > 29.0 and pos.z >= -4.0 and pos.z <= 13.0:
		return "ÇUKUR / MEZARLIK"
	if pos.x > 12.0 and pos.z < -6.0 and pos.z >= -20.0:
		return "KÜTÜPHANE / KEMER"
	if pos.x > 14.0 and pos.z >= -10.0 and pos.z <= 12.0:
		return "A BÖLGESİ"
	if pos.x > 10.0 and pos.z > 12.0:
		return "DAİRELER (APTS)"
	if pos.x > -6.0 and pos.x <= 14.0 and pos.z > 14.0:
		return "İKİNCİ ORTA"
	return "ORTA (MID)"
