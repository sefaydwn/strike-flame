extends MapBuilder
class_name Dust2Map
## DUST 2 — Classic sunlit 3-lane desert sandstone defuse map (original geometry + CC0 PBR).
## Lanes: Long A (West, Doors/Pit/Ramp), Mid (Double Doors/Xbox/Catwalk Short), B Tunnels (East).

func _ready() -> void:
	map_id = "dust2"
	map_bounds = Rect2(-34.0, -34.0, 68.0, 68.0)
	site_a = Vector3(-20.0, 0.0, -15.5)
	site_b = Vector3(20.0, 0.0, -15.5)
	alpha_spawns = [
		Vector3(-2.0, 0.1, -26.0), Vector3(2.0, 0.1, -26.0),
		Vector3(-5.0, 0.1, -27.5), Vector3(0.0, 0.1, -27.5), Vector3(5.0, 0.1, -27.5),
	]
	bravo_spawns = [
		Vector3(-2.0, 0.1, 26.0), Vector3(2.0, 0.1, 26.0),
		Vector3(-5.0, 0.1, 27.5), Vector3(0.0, 0.1, 27.5), Vector3(5.0, 0.1, 27.5),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#245282"), Color("#a6b4bc"), Color("#8a775b"),
		Vector3(-42.0, -34.0, 0.0), Color("#ffedd0"), 0.96,
		Color("#8fa4b8"), 0.36, Color("#a89a82"), 0.0042
	)

	var sand_floor: StandardMaterial3D = make_pbr("pavers", Color("#938065"), 0.28, 0.94)
	var mid_road: StandardMaterial3D = make_pbr("asphalt", Color("#6a6258"), 0.22, 0.96)
	var wall_sand: StandardMaterial3D = make_pbr("sandstone_wall", Color("#a28d70"), 0.26, 0.90, 0.0, 1.0)
	var wall_stucco: StandardMaterial3D = make_pbr("stucco_wall", Color("#ab9a80"), 0.25, 0.92, 0.0, 0.75)
	var wall_brick: StandardMaterial3D = make_pbr("sand_bricks", Color("#957758"), 0.30, 0.90, 0.0, 0.9)
	var trim: StandardMaterial3D = make_pbr("sand_bricks", Color("#765c40"), 0.35, 0.92)
	var wood_door: StandardMaterial3D = make_pbr("wood_planks", Color("#6f4b2d"), 0.40, 0.84)
	var wood_crate: StandardMaterial3D = make_pbr("wood_crate", Color("#8c6c4a"), 0.42, 0.86)
	var tunnel: StandardMaterial3D = make_pbr("concrete_wall", Color("#5f6870"), 0.30, 0.90)
	var site_tile: StandardMaterial3D = make_pbr("tile_floor", Color("#8c7c63"), 0.35, 0.86)

	# Ground + Mid road + A/B site pads
	add_box("FloorMain", Vector3(0, -0.5, 0), Vector3(68, 1.0, 68), sand_floor, true, false, false)
	add_box("MidRoad", Vector3(0, 0.01, 0), Vector3(11.5, 0.02, 58.0), mid_road, false, false, false)
	add_box("SiteA_Pad", Vector3(-20.0, 0.08, -15.5), Vector3(13.0, 0.16, 13.0), site_tile, true, false, false)
	add_box("SiteB_Pad", Vector3(20.0, 0.08, -15.5), Vector3(13.0, 0.16, 13.0), site_tile, true, false, false)

	# Bold CS2 site decals + floating beacons (sitting cleanly on top of 0.16m site pads)
	add_site_decal("A", site_a + Vector3(0.0, 0.16, 0.0), Color("#ffab38"))
	add_site_decal("B", site_b + Vector3(0.0, 0.16, 0.0), Color("#3cd3e6"))

	# Outer perimeter walls
	add_wall("Perim_N", -33.5, -33.5, 33.5, -32.5, 7.6, wall_sand, trim)
	add_wall("Perim_S", -33.5, 32.5, 33.5, 33.5, 7.6, wall_sand, trim)
	add_wall("Perim_W", -33.5, -32.5, -32.5, 32.5, 8.2, wall_stucco, trim)
	add_wall("Perim_E", 32.5, -32.5, 33.5, 32.5, 7.4, wall_brick, trim)

	# Distant skyline silhouettes for Dust 2 depth
	add_box("Sky_Tower_NW", Vector3(-39, 8.0, -24), Vector3(10, 16, 11), wall_stucco, false, false, true)
	add_box("Sky_Block_NE", Vector3(40, 6.5, -20), Vector3(12, 13, 14), wall_sand, false, false, true)
	add_box("Sky_Mosque_N", Vector3(0, 9.0, -40), Vector3(20, 18, 10), wall_stucco, false, false, true)

	# MID — Double Doors, Suicide divider, Xbox crate & Catwalk archway
	add_wall("Mid_Div_L", -12.5, 16.0, -11.2, -16.0, 4.6, wall_sand, trim)
	add_wall("Mid_Div_R", 11.2, 16.0, 12.5, -16.0, 4.6, wall_sand, trim)
	add_box("Mid_Door_L", Vector3(-2.6, 1.9, -6.5), Vector3(3.4, 3.8, 0.35), wood_door, true, true, true)
	add_box("Mid_Door_R", Vector3(2.6, 1.9, -6.5), Vector3(3.4, 3.8, 0.35), wood_door, true, true, true)
	add_box("Mid_Door_Top", Vector3(0.0, 4.3, -6.5), Vector3(12.0, 1.2, 0.5), wall_sand, true, false, true)
	add_archway("Catwalk_Arch", Vector3(-11.8, 0.0, -19.5), 4.6, 1.4, 3.8, wall_sand, trim, true)
	add_crate_cover("Mid_Xbox", Vector3(-3.4, 0.0, 3.2), Vector3(2.0, 1.45, 2.0), wood_crate)
	add_crate_cover("Mid_Suicide_L", Vector3(-6.2, 0.0, 19.5), Vector3(2.6, 1.5, 1.4), wall_brick)
	add_crate_cover("Mid_Suicide_R", Vector3(6.2, 0.0, 19.5), Vector3(2.6, 1.5, 1.4), wall_brick)

	# LONG A (West) — Long Doors archway, Pit cover, A Ramp & Goose crates
	add_wall("Long_Doors_L", -32.5, 11.0, -23.0, 11.0, 4.8, wall_brick, trim)
	add_wall("Long_Doors_R", -18.5, 11.0, -12.5, 11.0, 4.8, wall_brick, trim)
	add_archway("Long_Entry_Arch", Vector3(-20.8, 0.0, 11.0), 4.4, 1.2, 3.8, wall_brick, trim, false)
	add_box("Long_Door_Panel", Vector3(-21.6, 1.9, 10.6), Vector3(1.6, 3.8, 0.35), wood_door, true, true, true)
	add_crate_cover("Long_Pit_Cover", Vector3(-28.5, 0.0, 2.0), Vector3(2.4, 1.2, 3.2), wall_brick)
	add_crate_cover("SiteA_Boxes_1", Vector3(-19.5, 0.0, -15.5), Vector3(2.4, 1.55, 2.4), wood_crate)
	add_crate_cover("SiteA_Boxes_2", Vector3(-24.2, 0.0, -19.5), Vector3(2.2, 1.35, 1.8), wood_crate)
	add_wall("SiteA_Goose", -30.5, -26.0, -24.5, -26.0, 3.2, wall_stucco, trim)

	# B TUNNELS (East) — Dark concrete tunnel + warm interior lamps + Site crates
	add_wall("B_Tun_Outer", 12.5, 12.0, 24.0, 12.0, 4.8, tunnel, trim)
	add_wall("B_Tun_Inner", 12.5, -2.5, 21.0, -2.5, 4.6, tunnel, trim)
	add_box("B_Tun_Roof", Vector3(21.5, 4.6, 4.8), Vector3(18.0, 0.6, 14.5), tunnel, true, false, true)
	add_lamp("B_Tun_Lamp1", Vector3(17.5, 3.85, 5.0), Color("#ffbe78"), 1.9, 10.0, true)
	add_lamp("B_Tun_Lamp2", Vector3(25.5, 3.85, 2.0), Color("#ffbe78"), 1.8, 9.5, true)
	add_wall("B_Door_L", 12.5, -16.5, 12.5, -22.5, 4.6, wall_sand, trim)
	add_crate_cover("SiteB_Triple", Vector3(20.5, 0.0, -15.0), Vector3(2.5, 1.65, 2.2), wood_crate)
	add_crate_cover("SiteB_BackPlat", Vector3(26.2, 0.0, -21.0), Vector3(2.8, 1.3, 2.0), wall_brick)
	add_crate_cover("SiteB_Car", Vector3(15.5, 0.0, -9.5), Vector3(2.2, 1.15, 3.4), tunnel)

	# Colorful Mediterranean market fabric awnings for depth & vibrant contrast
	add_awning("Awning_Long", Vector3(-25.8, 3.6, 8.8), Vector3(5.2, 0.14, 2.6), Color("#c26438"), 0.24)
	add_awning("Awning_Mid", Vector3(-9.8, 3.7, 2.0), Vector3(2.8, 0.14, 6.2), Color("#3c7d86"), 0.18)
	add_awning("Awning_B", Vector3(27.0, 3.6, -15.5), Vector3(4.6, 0.14, 3.2), Color("#b88e3e"), -0.22)

	# Directional tactical callout signs
	for sign_info in [
		["← A LONG", Vector3(-7.0, 3.1, 19.0), 0.0, Color("#ffab38")],
		["MID", Vector3(0.0, 3.4, 15.0), 0.0, Color("#f2f7fb")],
		["B TÜNEL →", Vector3(7.0, 3.1, 19.0), 0.0, Color("#3cd3e6")],
	]:
		var sl := Label3D.new()
		sl.text = str(sign_info[0])
		sl.font_size = 56
		sl.pixel_size = 0.008
		sl.modulate = sign_info[3]
		sl.outline_size = 12
		sl.outline_modulate = Color(0.04, 0.05, 0.07, 0.9)
		sl.position = sign_info[1]
		sl.rotation_degrees = Vector3(0.0, float(sign_info[2]), 0.0)
		decor_root.add_child(sl)

	# CC0 Poly Haven tactical props (low-poly decimated)
	place_prop("barrel_03", Vector3(-27.0, 0.0, -15.0), 15.0, 1.05)
	place_prop("barrel_03", Vector3(-25.8, 0.0, -14.2), 70.0, 1.0)
	place_prop("barrel_03", Vector3(26.8, 0.0, -12.0), 25.0, 1.05)
	place_prop("concrete_road_barrier", Vector3(-16.5, 0.0, -4.5), 14.0, 0.92)
	place_prop("concrete_road_barrier", Vector3(16.0, 0.0, -18.5), -18.0, 0.92)
	place_prop("concrete_road_barrier", Vector3(0.0, 0.0, -17.5), 0.0, 0.95)
	bake_navigation()
