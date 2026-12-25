extends MapBuilder
class_name InfernoMap
## INFERNO — Warm Mediterranean cobblestone & terracotta village defuse map (original geometry + CC0 PBR).
## Lanes: Banana -> B Site (Fountain & Coffins), Mid -> Arch/Library, Apartments -> A Site (Pit & Balcony).

func _ready() -> void:
	map_id = "inferno"
	map_bounds = Rect2(-32.0, -32.0, 64.0, 64.0)
	site_a = Vector3(18.5, 0.0, -14.5)
	site_b = Vector3(-18.5, 0.0, -15.0)
	alpha_spawns = [
		Vector3(-2.0, 0.1, -25.0), Vector3(2.0, 0.1, -25.0),
		Vector3(-5.0, 0.1, -26.5), Vector3(0.0, 0.1, -26.5), Vector3(5.0, 0.1, -26.5),
	]
	bravo_spawns = [
		Vector3(-2.0, 0.1, 25.0), Vector3(2.0, 0.1, 25.0),
		Vector3(-5.0, 0.1, 26.5), Vector3(0.0, 0.1, 26.5), Vector3(5.0, 0.1, 26.5),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#2b5684"), Color("#c0b5a4"), Color("#7c6852"),
		Vector3(-34.0, 32.0, 0.0), Color("#ffdfa8"), 0.94,
		Color("#8d9fb5"), 0.36, Color("#9e9488"), 0.0046
	)

	var cobble: StandardMaterial3D = make_pbr("pavers", Color("#7c7266"), 0.30, 0.94)
	var villa_wall: StandardMaterial3D = make_pbr("stucco_wall", Color("#a69072"), 0.25, 0.90, 0.0, 0.8)
	var terracotta: StandardMaterial3D = make_pbr("sand_bricks", Color("#8f553c"), 0.32, 0.88, 0.0, 0.9)
	var stone_trim: StandardMaterial3D = make_pbr("concrete_wall", Color("#64625e"), 0.30, 0.88)
	var wood_crate: StandardMaterial3D = make_pbr("wood_crate", Color("#866240"), 0.42, 0.86)
	var wood_dark: StandardMaterial3D = make_pbr("wood_planks", Color("#5c3e26"), 0.40, 0.84)
	var site_pad: StandardMaterial3D = make_pbr("tile_floor", Color("#867a68"), 0.35, 0.86)
	var water_mat: StandardMaterial3D = make_solid(Color("#2d6c86"), 0.18, 0.35)

	add_box("FloorMain", Vector3(0, -0.5, 0), Vector3(64, 1.0, 64), cobble, true, false, false)
	add_box("SiteA_Pad", Vector3(18.5, 0.08, -14.5), Vector3(12.5, 0.16, 12.5), site_pad, true, false, false)
	add_box("SiteB_Pad", Vector3(-18.5, 0.08, -15.0), Vector3(12.5, 0.16, 12.5), site_pad, true, false, false)

	# Village perimeter walls & terracotta roofline caps
	add_wall("Perim_N", -31.5, -31.5, 31.5, -30.5, 7.2, villa_wall, terracotta)
	add_wall("Perim_S", -31.5, 30.5, 31.5, 31.5, 7.2, villa_wall, terracotta)
	add_wall("Perim_W", -31.5, -30.5, -30.5, 30.5, 7.8, villa_wall, terracotta)
	add_wall("Perim_E", 30.5, -30.5, 31.5, 30.5, 7.8, villa_wall, terracotta)

	# Belltower & village silhouettes outside walls
	add_box("BellTower", Vector3(-37, 10.5, -22), Vector3(8, 21, 8), villa_wall, false, false, true)
	add_box("BellRoof", Vector3(-37, 21.8, -22), Vector3(9.2, 1.6, 9.2), terracotta, false, false, true)
	add_box("Villa_NE", Vector3(38, 7.0, -14), Vector3(11, 14, 16), villa_wall, false, false, true)

	# BANANA (West) — tight angled corridor with Car, Logs & Half Wall
	add_wall("Banana_L", -26.5, 16.0, -26.5, -5.0, 5.4, villa_wall, terracotta)
	add_wall("Banana_R", -14.0, 14.0, -14.0, -4.0, 5.0, villa_wall, terracotta)
	add_crate_cover("Banana_Car", Vector3(-22.8, 0.0, 8.5), Vector3(2.4, 1.25, 3.6), stone_trim)
	add_crate_cover("Banana_Sandbags", Vector3(-17.8, 0.0, 1.0), Vector3(2.6, 1.1, 1.2), terracotta)
	add_crate_cover("Banana_HalfWall", Vector3(-18.5, 0.0, -4.5), Vector3(3.4, 1.25, 0.9), stone_trim)

	# B SITE — Fountain centerpiece & Coffins
	add_crate_cover("B_Fountain_Base", Vector3(-18.5, 0.0, -15.0), Vector3(3.6, 0.65, 3.6), stone_trim)
	add_box("B_Fountain_Water", Vector3(-18.5, 0.66, -15.0), Vector3(2.9, 0.06, 2.9), water_mat, false, false, false)
	add_box("B_Fountain_Pillar", Vector3(-18.5, 1.35, -15.0), Vector3(0.85, 1.5, 0.85), stone_trim, true, true, true)
	add_crate_cover("B_Coffins", Vector3(-24.2, 0.0, -21.0), Vector3(3.0, 1.45, 2.2), wood_dark)
	add_crate_cover("B_NewBox", Vector3(-13.8, 0.0, -11.5), Vector3(1.8, 1.65, 1.8), wood_crate)

	# MID & ARCHWAY (Center)
	add_wall("Mid_Arch_L", -9.0, -5.0, -3.2, -5.0, 5.2, villa_wall, terracotta)
	add_wall("Mid_Arch_R", 3.2, -5.0, 9.0, -5.0, 5.2, villa_wall, terracotta)
	add_box("Mid_Arch_Top", Vector3(0.0, 4.6, -5.0), Vector3(7.0, 1.6, 1.0), terracotta, true, false, true)
	add_crate_cover("Mid_Cart", Vector3(2.2, 0.0, 9.5), Vector3(2.2, 1.25, 2.8), wood_dark)

	# A SITE & APARTMENTS (East) — Balcony corridor, Pit, Graveyard & Truck
	add_wall("Apts_Wall", 12.0, 15.0, 12.0, -4.0, 5.6, villa_wall, terracotta)
	add_box("Apts_Overhang", Vector3(22.0, 4.8, 3.5), Vector3(14.0, 0.7, 13.0), wood_dark, true, false, true)
	add_crate_cover("A_Truck", Vector3(22.8, 0.0, -9.5), Vector3(2.8, 1.75, 4.2), stone_trim)
	add_crate_cover("A_Pit_Wall", Vector3(25.5, 0.0, -2.5), Vector3(3.8, 1.2, 1.1), terracotta)
	add_crate_cover("A_Site_Boxes", Vector3(17.2, 0.0, -15.5), Vector3(2.2, 1.55, 2.2), wood_crate)
	add_crate_cover("A_Graveyard", Vector3(24.8, 0.0, -21.5), Vector3(3.0, 1.3, 1.4), stone_trim)

	# Tactical props
	place_prop("barrel_03", Vector3(-16.0, 0.0, 9.0), 30.0, 1.0)
	place_prop("barrel_03", Vector3(14.5, 0.0, -18.5), 10.0, 1.05)
	place_prop("concrete_road_barrier", Vector3(0.0, 0.0, -14.0), 0.0, 0.92)
	place_prop("concrete_road_barrier", Vector3(-23.0, 0.0, -9.5), 25.0, 0.92)
	bake_navigation()
