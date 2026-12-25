extends MapBuilder
class_name SolarisMap
## SOLARIS — Original sunlit Mediterranean/desert tactical defuse map.
## Three crisp readable lanes: A-Long (West), Mid + Double Doors + Catwalk (Center), B-Tunnels (East).

func _ready() -> void:
	map_id = "solaris"
	map_bounds = Rect2(-32.0, -32.0, 64.0, 64.0)
	site_a = Vector3(-19.5, 0.0, -14.5)
	site_b = Vector3(19.5, 0.0, -14.5)
	alpha_spawns = [
		Vector3(-2.5, 0.1, -24.5), Vector3(2.5, 0.1, -24.5),
		Vector3(-5.0, 0.1, -26.0), Vector3(0.0, 0.1, -26.2), Vector3(5.0, 0.1, -26.0),
	]
	bravo_spawns = [
		Vector3(-2.5, 0.1, 24.5), Vector3(2.5, 0.1, 24.5),
		Vector3(-5.0, 0.1, 26.0), Vector3(0.0, 0.1, 26.2), Vector3(5.0, 0.1, 26.0),
	]
	setup_roots()
	_build_atmosphere()
	_build_architecture()
	_build_cover_and_props()
	bake_navigation()

func _build_atmosphere() -> void:
	build_sky_and_sun(
		Color("#245282"), # rich crisp Mediterranean azure zenith
		Color("#a8b4b8"), # balanced dusty horizon
		Color("#8d7b60"), # desert ground bounce
		Vector3(-42.0, -36.0, 0.0),
		Color("#ffeed0"), 0.98,
		Color("#8ba0b4"), 0.36,
		Color("#a69a84"), 0.0045
	)

func _build_architecture() -> void:
	var sand_floor := make_pbr("pavers", Color("#94846c"), 0.28, 0.94)
	var mid_road := make_pbr("asphalt", Color("#6a6258"), 0.22, 0.96)
	var wall_sand := make_pbr("sandstone_wall", Color("#a29076"), 0.26, 0.90, 0.0, 1.0)
	var wall_stucco := make_pbr("stucco_wall", Color("#ab9c85"), 0.25, 0.92, 0.0, 0.75)
	var wall_brick := make_pbr("sand_bricks", Color("#96795a"), 0.30, 0.90, 0.0, 0.9)
	var trim := make_pbr("sand_bricks", Color("#7c6246"), 0.35, 0.92)
	var wood_door := make_pbr("wood_planks", Color("#755233"), 0.40, 0.84)
	var cool_tunnel := make_pbr("concrete_wall", Color("#626c75"), 0.30, 0.90)
	var site_tile := make_pbr("tile_floor", Color("#8c7f68"), 0.35, 0.86)

	# Ground slab + contrasting Mid asphalt strip + elevated site pads
	add_box("FloorMain", Vector3(0, -0.5, 0), Vector3(64, 1.0, 64), sand_floor, true, false, false)
	add_box("MidRoad", Vector3(0, 0.01, 0), Vector3(11.0, 0.02, 56.0), mid_road, false, false, false)
	add_box("SiteA_Pad", Vector3(-19.5, 0.08, -14.5), Vector3(12.5, 0.16, 12.5), site_tile, true, false, false)
	add_box("SiteB_Pad", Vector3(19.5, 0.08, -14.5), Vector3(12.5, 0.16, 12.5), site_tile, true, false, false)

	# Tall stepped outer perimeter (skyline variety like Mirage/Dust II!)
	add_wall("Perim_N", -31.5, -31.5, 31.5, -30.5, 7.6, wall_sand, trim)
	add_wall("Perim_S", -31.5, 30.5, 31.5, 31.5, 7.6, wall_sand, trim)
	add_wall("Perim_W", -31.5, -30.5, -30.5, 30.5, 8.2, wall_stucco, trim)
	add_wall("Perim_E", 30.5, -30.5, 31.5, 30.5, 7.2, wall_brick, trim)

	# Background skyline towers / minarets (outside play area for depth & parallax!)
	add_box("SkyTower_NW", Vector3(-37, 7.5, -24), Vector3(10, 15, 11), wall_stucco, false, false, true)
	add_box("SkyTower_NE", Vector3(38, 9.0, -18), Vector3(12, 18, 12), wall_sand, false, false, true)
	add_box("SkyTower_SW", Vector3(-38, 6.5, 18), Vector3(10, 13, 12), wall_brick, false, false, true)
	add_box("SkyTower_N", Vector3(-4, 8.0, -40), Vector3(14, 16, 10), wall_stucco, false, false, true)
	add_box("SkyTower_N2", Vector3(16, 6.0, -39), Vector3(10, 12, 9), wall_sand, false, false, true)
	add_box("SkyTower_Dome", Vector3(-22, 10.5, -38), Vector3(9, 10, 9), wall_stucco, false, false, true)

	# --- Lane dividers: A-Long (West) ---
	add_wall("MidW_North", -8.8, -19.5, -7.8, -6.5, 4.8, wall_stucco, trim)
	add_wall("MidW_South", -8.8, 3.5, -7.8, 18.5, 5.0, wall_sand, trim)
	# A-Long outer arch & side wall creating long rifle duel corridor
	add_wall("ALong_Split", -20.5, 3.0, -19.5, 18.0, 4.4, wall_brick, trim)
	add_wall("ALong_BackN", -30.5, -22.5, -18.5, -21.5, 5.2, wall_stucco, trim)
	add_archway("Arch_ALong", Vector3(-25.0, 0.0, 5.5), 7.8, 1.4, 4.6, wall_sand, trim, false)

	# --- Mid Double Doors (iconic sniper duel peek!) ---
	add_wall("MidDoor_L", -7.8, -1.5, -2.0, -0.5, 5.4, wall_sand, trim)
	add_wall("MidDoor_R", 2.0, -1.5, 7.8, -0.5, 5.4, wall_sand, trim)
	# Lintel above doors + ajar wooden double doors
	add_box("MidDoor_Lintel", Vector3(0.0, 4.55, -1.0), Vector3(4.6, 1.9, 1.2), trim, true, false)
	var dl := add_box("Door_L", Vector3(-1.35, 1.75, -0.85), Vector3(1.5, 3.5, 0.22), wood_door, true, false)
	dl.rotation_degrees = Vector3(0, 14, 0)
	var dr := add_box("Door_R", Vector3(1.35, 1.75, -1.2), Vector3(1.5, 3.5, 0.22), wood_door, true, false)
	dr.rotation_degrees = Vector3(0, -22, 0)

	# --- Lane dividers: B-Tunnels (East) ---
	add_wall("MidE_North", 7.8, -19.5, 8.8, -6.5, 4.8, wall_stucco, trim)
	add_wall("MidE_South", 7.8, 3.5, 8.8, 18.5, 5.0, cool_tunnel, trim)
	add_wall("BTun_RoofBlock", 19.0, 12.0, 30.5, 13.0, 5.0, cool_tunnel, trim)
	# Tunnel ceiling + cyan industrial lamps for dramatic warm/cool contrast!
	add_box("BTun_Roof", Vector3(19.5, 4.6, 10.5), Vector3(21.5, 0.5, 9.0), cool_tunnel, true, false, true)
	add_lamp("BTun_Lamp1", Vector3(13.5, 3.9, 10.5), Color("#6fd7f0"), 2.9, 13.0, true)
	add_lamp("BTun_Lamp2", Vector3(23.5, 3.9, 10.5), Color("#6fd7f0"), 2.9, 13.0, true)
	add_archway("Arch_BSite", Vector3(19.5, 0.0, -3.5), 9.0, 1.3, 4.8, wall_brick, trim, false)

	# CT spawn archway + warm courtyard lanterns
	add_archway("Arch_CT", Vector3(0.0, 0.0, -19.0), 10.5, 1.2, 5.0, wall_stucco, trim, false)
	add_lamp("Lantern_A", Vector3(-19.5, 3.8, -14.5), Color("#ffbc62"), 2.2, 12.0, false)
	add_lamp("Lantern_B", Vector3(19.5, 3.8, -14.5), Color("#ffbc62"), 2.2, 12.0, false)

	# Mediterranean terracotta & teal awnings casting sharp stylish shadows!
	add_awning("Awning_A1", Vector3(-28.2, 3.8, -11.0), Vector3(4.2, 0.14, 7.5), Color("#b34e32"), 0.0)
	add_awning("Awning_MidW", Vector3(-5.8, 3.9, 11.0), Vector3(3.6, 0.14, 7.0), Color("#2c6c7a"), 0.0)
	add_awning("Awning_MidE", Vector3(5.8, 3.9, -13.0), Vector3(3.6, 0.14, 6.2), Color("#c28a38"), 0.0)
	add_awning("Awning_S", Vector3(0.0, 4.1, 28.0), Vector3(12.0, 0.14, 4.2), Color("#a64432"), 0.25)

	# A & B Bombsite painted decals & beacons
	add_site_decal("A", site_a + Vector3(0, 0.16, 0), Color("#ffab38"))
	add_site_decal("B", site_b + Vector3(0, 0.16, 0), Color("#3fd2e8"))

func _build_cover_and_props() -> void:
	var wood_mat := make_pbr("wood_crate", Color("#c6a072"), 0.45, 0.86)
	var conc_mat := make_pbr("concrete_wall", Color("#b8b3aa"), 0.35, 0.9)

	# A Site iconic tactical box stacks
	add_crate_cover("ACrate_Main", Vector3(-19.5, 0.16, -11.5), Vector3(2.2, 1.5, 2.2), wood_mat)
	add_crate_cover("ACrate_Top", Vector3(-19.8, 1.66, -11.5), Vector3(1.15, 1.05, 1.15), wood_mat, false)
	add_crate_cover("ACrate_Back", Vector3(-24.2, 0.16, -17.0), Vector3(2.4, 1.35, 1.6), wood_mat)
	place_prop("concrete_road_barrier", Vector3(-15.0, 0.16, -16.5), 25.0, 0.95)
	place_prop("barrel_03", Vector3(-25.8, 0.16, -11.0), 12.0, 1.05)
	place_prop("ammo_box", Vector3(-17.8, 0.16, -12.8), -18.0, 0.48)

	# B Site tactical cover
	add_crate_cover("BCrate_Main", Vector3(19.5, 0.16, -11.2), Vector3(2.2, 1.5, 2.2), wood_mat)
	add_crate_cover("BCrate_Side", Vector3(24.0, 0.16, -16.5), Vector3(2.0, 1.25, 2.0), wood_mat)
	place_prop("concrete_road_barrier", Vector3(14.8, 0.16, -16.2), -28.0, 0.95)
	place_prop("wooden_crate_01", Vector3(22.5, 0.16, -10.5), 18.0, 1.05)
	place_prop("barrel_03", Vector3(26.5, 0.16, -12.0), 40.0, 1.05)
	place_prop("cement_bag", Vector3(17.2, 0.16, -18.2), 14.0, 0.55)

	# Mid & Xbox tactical cover
	add_crate_cover("Mid_Xbox", Vector3(-2.6, 0.0, 6.2), Vector3(1.85, 1.35, 1.85), wood_mat)
	add_crate_cover("Mid_NorthBox", Vector3(3.2, 0.0, -10.5), Vector3(1.9, 1.25, 1.6), conc_mat)
	place_prop("concrete_road_barrier", Vector3(-3.8, 0.0, 15.2), 6.0, 0.95)
	place_prop("barrel_03", Vector3(5.6, 0.0, 14.5), 22.0, 1.05)
	place_prop("wooden_crate_02", Vector3(-24.5, 0.0, 16.5), 8.0, 1.0)
	place_prop("barrel_03", Vector3(-16.0, 0.0, 21.0), -30.0, 1.05)
	place_prop("ammo_box", Vector3(11.5, 0.0, 21.0), 30.0, 0.48)
	place_prop("concrete_road_barrier", Vector3(0.0, 0.0, -14.8), 0.0, 0.92)
	place_prop("cement_bag", Vector3(-11.5, 0.0, -24.5), -15.0, 0.55)
	place_prop("wooden_crate_01", Vector3(12.0, 0.0, -24.0), 20.0, 1.0)
