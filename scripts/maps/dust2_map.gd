extends MapBuilder
class_name Dust2Map
## DUST II — Faithful full-scale CS2 layout (96m x 92m, multi-elevation, angled walls).
## Zones: T Spawn (y=2.0) -> Suicide slope -> Top Mid / Mid / Xbox / Mid Doors -> CT Mid ->
## CT Spawn; Long Doors / Blue / Pit (y=-1.0) / Long A / A Car -> A Ramp -> A Site (y=2.0) /
## Goose / Catwalk Short; Outside Tunnels / T Ramp -> Upper Tunnels -> Tunnel Stairs ->
## Lower Tunnels -> Mid; B Site / B Plat (y=1.2) / B Car / Window / B Doors.

func _ready() -> void:
	map_id = "dust2"
	map_bounds = Rect2(-46.0, -44.0, 94.0, 92.0)
	site_a = Vector3(23.5, 2.0, -23.0)
	site_b = Vector3(-25.5, 1.2, -25.5)
	alpha_yaw = PI # CT spawns North facing South toward Mid/Short/B
	bravo_yaw = 0.0 # T spawns South facing North down Suicide toward Mid Doors
	alpha_spawns = [
		Vector3(6.5, 0.15, -28.0), Vector3(10.0, 0.15, -28.0),
		Vector3(8.2, 0.15, -31.0), Vector3(4.5, 0.15, -30.5), Vector3(12.2, 0.15, -30.5),
	]
	bravo_spawns = [
		Vector3(-2.0, 2.15, 36.5), Vector3(1.5, 2.15, 36.5),
		Vector3(5.0, 2.15, 37.5), Vector3(-5.5, 2.15, 38.0), Vector3(0.0, 2.15, 39.5),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#21538a"), Color("#b2bec4"), Color("#947c5d"),
		Vector3(-42.0, -32.0, 0.0), Color("#ffecd0"), 0.98,
		Color("#92a6bc"), 0.36, Color("#b2a084"), 0.0036
	)

	# Rich CC0 PBR material palette matching iconic CS2 Dust II desert tones
	var sand_floor: StandardMaterial3D = make_pbr("pavers", Color("#a69072"), 0.24, 0.95)
	var mid_road: StandardMaterial3D = make_pbr("asphalt", Color("#736a5e"), 0.22, 0.96)
	var desert_sand: StandardMaterial3D = make_pbr("sandstone_wall", Color("#b49a74"), 0.22, 0.96, 0.0, 0.65)
	var wall_plaster: StandardMaterial3D = make_pbr("desert_plaster", Color("#bfa98b"), 0.24, 0.92, 0.0, 0.92)
	var wall_sand: StandardMaterial3D = make_pbr("sandstone_wall", Color("#b39b78"), 0.24, 0.90, 0.0, 0.98)
	var wall_stucco: StandardMaterial3D = make_pbr("stucco_wall", Color("#c2b198"), 0.24, 0.92, 0.0, 0.78)
	var wall_brick: StandardMaterial3D = make_pbr("sand_bricks", Color("#9f805f"), 0.30, 0.90, 0.0, 0.92)
	var blue_wall: StandardMaterial3D = make_pbr("blue_plaster", Color("#9ab0bd"), 0.28, 0.88, 0.0, 0.90)
	var trim: StandardMaterial3D = make_pbr("sand_bricks", Color("#7a6045"), 0.36, 0.92)
	var wood_door: StandardMaterial3D = make_pbr("wood_planks", Color("#6d4626"), 0.42, 0.84)
	var wood_crate: StandardMaterial3D = make_pbr("wood_crate", Color("#987650"), 0.42, 0.86)
	var tunnel_mat: StandardMaterial3D = make_pbr("concrete_wall", Color("#6c6f70"), 0.28, 0.90)
	var site_tile: StandardMaterial3D = make_pbr("tile_floor", Color("#98866c"), 0.34, 0.86)

	# ---------------------------------------------------------
	# 1. BASE FLOORS & MULTI-ELEVATION TIERS
	# ---------------------------------------------------------
	# Main base floor y=0 (cut out Pit recess at SE Long via raised Long floor segments or simple Pit floor y=-1.0)
	add_box("FloorBase", Vector3(1.0, -0.5, 1.0), Vector3(92.0, 1.0, 90.0), sand_floor, true, false, false)
	add_box("MidAsphalt", Vector3(1.0, 0.012, -2.0), Vector3(11.0, 0.024, 54.0), mid_road, false, false, false)
	add_radar_floor_rect(Vector2(1.0, -2.0), Vector2(11.0, 54.0), Color(0.42, 0.38, 0.33, 0.32))

	# T Spawn elevated terrace (y=2.0, South)
	add_platform("TSpawn_Deck", Vector2(0.0, 36.5), Vector2(36.0, 12.0), 2.0, 2.0, sand_floor, Color(0.68, 0.56, 0.40, 0.36))
	add_box("TSpawn_Trim", Vector3(0.0, 2.01, 30.8), Vector3(36.0, 0.06, 0.5), trim, false, false, false)

	# Suicide sloped lane connecting T Spawn (y=2.0) straight down to Top Mid (y=0.0)
	add_ramp("Suicide_Slope", Vector3(0.8, 2.0, 30.5), Vector3(0.8, 0.0, 16.5), 5.2, mid_road, trim)
	# T-Ramp connecting T Spawn West down to Outside Tunnels (y=0.0)
	add_ramp("T_Ramp_West", Vector3(-16.0, 2.0, 30.5), Vector3(-24.0, 0.0, 19.0), 6.2, sand_floor, trim)
	# Outside Long slope down from T Spawn East to Long Doors courtyard (y=0.0)
	add_ramp("T_Slope_Long", Vector3(14.5, 2.0, 30.5), Vector3(18.5, 0.0, 20.0), 6.4, sand_floor, trim)

	# A Site raised platform (NE, y=2.0) + A Ramp + Catwalk / Short A (y=2.0)
	add_platform("SiteA_Deck", Vector2(24.5, -24.5), Vector2(18.0, 16.0), 2.0, 2.0, site_tile, Color(0.80, 0.62, 0.34, 0.38))
	add_ramp("A_Ramp", Vector3(33.5, 0.0, -9.0), Vector3(28.5, 2.0, -17.0), 7.6, sand_floor, trim)
	add_platform("A_Short_Deck", Vector2(13.0, -13.0), Vector2(6.4, 21.0), 2.0, 2.0, sand_floor, Color(0.68, 0.58, 0.44, 0.34))
	# Catwalk stair link from Mid (right beside Xbox!) up to Short A
	add_platform("Catwalk_Landing", Vector2(10.5, -2.5), Vector2(5.4, 6.2), 1.35, 1.35, sand_floor, Color(0.66, 0.56, 0.42, 0.32))
	add_stairs("Mid_Xbox_Stairs", Vector3(7.0, 0.0, 0.0), Vector3(10.5, 1.35, -2.2), 3.6, 6, sand_floor, trim)
	add_stairs("Short_Upper_Stairs", Vector3(11.8, 1.35, -5.4), Vector3(13.0, 2.0, -8.5), 4.6, 4, sand_floor, trim)
	# Elevator drop ledge / step-down from A Site to CT Spawn
	add_stairs("A_Elevator_Stairs", Vector3(16.0, 2.0, -24.5), Vector3(12.2, 0.0, -24.5), 4.2, 8, site_tile, trim)

	# B Site & raised B Platform (NW, y=1.2) + ramps
	add_platform("SiteB_BackPlat", Vector2(-26.5, -28.0), Vector2(18.0, 12.0), 1.2, 1.2, site_tile, Color(0.32, 0.68, 0.78, 0.38))
	add_ramp("B_Plat_Ramp_E", Vector3(-16.0, 0.0, -22.5), Vector3(-19.5, 1.2, -25.0), 4.4, site_tile, trim)
	add_ramp("B_Plat_Ramp_W", Vector3(-31.5, 0.0, -18.5), Vector3(-31.5, 1.2, -22.5), 4.8, site_tile, trim)
	add_box("SiteB_GroundPad", Vector3(-25.5, 0.04, -18.0), Vector3(19.0, 0.08, 10.0), site_tile, true, false, false)

	# Pit tactical sunken curb + raised lip in SE Long A (visual desert sand floor + sloped curb)
	add_box("Long_Pit_Sand", Vector3(36.0, 0.015, 7.5), Vector3(11.0, 0.03, 12.0), desert_sand, false, false, false)
	add_ramp("Pit_Back_Slope", Vector3(36.0, 0.0, 2.0), Vector3(36.0, 0.65, 11.5), 8.2, desert_sand, null)
	add_platform("SidePit_Deck", Vector2(40.5, 11.0), Vector2(5.2, 8.0), 0.75, 0.75, wall_brick, Color(0.62, 0.48, 0.34, 0.35))

	# Site decals + beacons
	add_site_decal("A", site_a + Vector3(0.0, 0.02, 0.0), Color("#ffab38"))
	add_site_decal("B", site_b + Vector3(0.0, 0.02, 0.0), Color("#3cd3e6"))

	# ---------------------------------------------------------
	# 2. ARCHITECTURAL BUILDINGS & NON-SQUARE PERIMETER
	# ---------------------------------------------------------
	# Outer stepped desert city perimeter (broken up by tall buildings & skyline silhouettes!)
	add_building("Bldg_TSpawn_S", Vector2(0.0, 46.5), Vector3(44.0, 9.0, 7.0), wall_stucco, trim, desert_sand, 0.0, false, Color("#406073"))
	add_building("Bldg_T_West", Vector2(-38.0, 32.0), Vector3(15.0, 8.5, 22.0), wall_plaster, trim, desert_sand, 0.0, false, Color("#315b78"))
	add_building("Bldg_T_East", Vector2(36.0, 34.0), Vector3(20.0, 9.0, 18.0), wall_sand, trim, desert_sand, 0.0, false, Color("#5c4430"))
	add_building("Bldg_CT_North", Vector2(10.0, -39.5), Vector3(34.0, 8.5, 8.0), wall_stucco, trim, desert_sand, 0.0, false, Color("#315b78"))
	add_building("Bldg_B_North", Vector2(-28.0, -39.5), Vector3(28.0, 9.2, 8.5), wall_sand, trim, desert_sand, 0.0, false, Color("#5c4430"))
	add_building("Bldg_B_West", Vector2(-42.5, -18.0), Vector3(7.5, 8.2, 38.0), wall_plaster, trim, desert_sand, 0.0, false, Color("#315b78"))
	add_building("Bldg_A_East", Vector2(45.5, -10.0), Vector3(7.0, 9.5, 58.0), wall_sand, trim, desert_sand, 0.0, false, Color("#315b78"))
	add_building("Bldg_A_North", Vector2(31.0, -38.5), Vector3(18.0, 10.0, 8.0), wall_stucco, trim, desert_sand, 0.0, false, Color("#5c4430"))
	add_building("Bldg_Tunnels_W", Vector2(-41.5, 10.0), Vector3(8.5, 7.6, 28.0), wall_brick, trim, desert_sand, 0.0, false, Color("#5c4430"))

	# Distant skyline minarets & apartment blocks for authentic Moroccan desert horizon
	add_box("Sky_Tower_NW", Vector3(-52.0, 10.0, -38.0), Vector3(11.0, 20.0, 11.0), wall_stucco, false, false, false)
	add_box("Sky_Minaret_N", Vector3(-4.0, 14.0, -52.0), Vector3(4.5, 28.0, 4.5), wall_plaster, false, false, false)
	add_box("Sky_Dome_N", Vector3(-4.0, 28.5, -52.0), Vector3(5.6, 3.2, 5.6), blue_wall, false, false, false)
	add_box("Sky_Block_NE", Vector3(54.0, 9.0, -28.0), Vector3(13.0, 18.0, 18.0), wall_sand, false, false, false)
	add_box("Sky_Block_SE", Vector3(56.0, 8.0, 24.0), Vector3(12.0, 16.0, 16.0), wall_plaster, false, false, false)

	# ---------------------------------------------------------
	# 3. MID, SUICIDE, XBOX, DOUBLE DOORS & CT MID
	# ---------------------------------------------------------
	# Suicide flanking walls + archway framing T-spawn sniper alley
	add_wall("Suicide_W", -3.2, 16.5, -2.2, 31.0, 5.0, wall_sand, trim)
	add_wall("Suicide_E", 4.6, 16.5, 5.6, 31.0, 5.0, wall_sand, trim)
	add_archway("Suicide_Arch", Vector3(1.2, 2.0, 29.5), 5.6, 1.3, 4.0, wall_stucco, trim, false)

	# Central Mid buildings (separating Mid from Long A on East & Tunnels on West!)
	add_building("Bldg_Mid_East", Vector2(18.5, 5.5), Vector3(10.5, 6.2, 16.0), wall_stucco, trim, desert_sand, 0.0, false, Color("#315b78"))
	add_building("Bldg_Mid_West", Vector2(-10.5, 11.0), Vector3(9.5, 5.8, 17.0), wall_plaster, trim, desert_sand, 0.0, false, Color("#5c4430"))
	add_angled_wall("TopMid_Bend", Vector2(-6.0, 19.0), Vector2(-14.0, 23.0), 1.4, 4.8, wall_sand, trim)
	add_wall("Mid_Short_Spine", 9.0, -21.0, 9.0, -7.2, 5.6, wall_stucco, trim)
	add_railing("Short_Parapet", Vector3(9.8, 2.0, -21.0), Vector3(9.8, 2.0, -8.5), 1.05, trim)

	# Iconic Mid Double Doors (with authentic 1.15m narrow AWP sniper gap!)
	add_wall("MidDoor_WingW", -11.5, -14.2, -3.5, -14.2, 4.8, wall_sand, trim)
	add_wall("MidDoor_WingE", 3.5, -14.2, 9.2, -14.2, 4.8, wall_sand, trim)
	add_box("MidDoor_LeafL", Vector3(-1.85, 1.95, -14.2), Vector3(2.55, 3.9, 0.36), wood_door, true, true, true, Vector3(0.0, 6.0, 0.0))
	add_box("MidDoor_LeafR", Vector3(1.85, 1.95, -14.2), Vector3(2.55, 3.9, 0.36), wood_door, true, true, true, Vector3(0.0, -6.0, 0.0))
	add_box("MidDoor_Lintel", Vector3(0.0, 4.45, -14.2), Vector3(7.4, 1.1, 0.65), wall_stucco, true, false, true)
	add_archway("Mid_Top_Arch", Vector3(0.0, 0.0, -14.2), 7.4, 1.2, 4.5, wall_sand, trim, false)

	# Iconic XBOX crate + boost step right under Catwalk!
	add_crate_cover("Mid_Xbox", Vector3(4.6, 0.0, -1.6), Vector3(2.2, 1.32, 2.2), wood_crate)
	add_crate_cover("Mid_TopMid_Box", Vector3(-4.0, 0.0, 11.5), Vector3(2.0, 1.25, 1.8), wood_crate, true, 12.0)

	# CT Mid divider building between B Doors & CT Spawn
	add_building("Bldg_CT_Mid_S", Vector2(-7.0, -24.5), Vector3(8.5, 5.4, 6.2), blue_wall, trim, desert_sand, 0.0, false, Color("#5c4430"))
	add_crate_cover("CT_Mid_Box", Vector3(-1.5, 0.0, -23.0), Vector3(1.9, 1.35, 1.9), wood_crate)
	add_archway("CT_Spawn_Arch", Vector3(6.5, 0.0, -21.0), 6.2, 1.3, 4.0, wall_stucco, trim, true)

	# ---------------------------------------------------------
	# 4. LONG A (EAST): BLUE, LONG DOORS, CORNER, PIT, A CAR, A SITE
	# ---------------------------------------------------------
	# Blue building flanking Outside Long East + clear Long Doors choke opening North to Long A
	add_building("Bldg_Long_Blue", Vector2(39.0, 22.5), Vector3(7.2, 6.4, 12.0), blue_wall, trim, desert_sand, 0.0, false, Color("#f2e4cc"))
	add_wall("LongDoors_W", 23.0, 14.2, 23.0, 23.0, 4.6, wall_brick, trim)
	add_wall("LongDoors_S", 16.0, 24.0, 22.0, 24.0, 4.6, wall_brick, trim)
	add_box("LongDoors_Roof", Vector3(29.0, 4.7, 19.2), Vector3(12.8, 0.55, 9.6), wall_brick, true, false, true)
	add_lamp("LongDoors_Lamp", Vector3(29.0, 4.0, 19.2), Color("#ffcb84"), 2.0, 10.5, true)
	add_box("Long_Door_Leaf", Vector3(26.8, 1.9, 16.6), Vector3(2.2, 3.8, 0.34), wood_door, true, true, true, Vector3(0.0, -18.0, 0.0))
	add_archway("Long_Entry_Arch", Vector3(31.2, 0.0, 14.2), 6.2, 1.2, 3.9, wall_brick, trim, false)

	# Long corner angled wall facing A Site & Pit
	add_angled_wall("Long_Corner_Wall", Vector2(24.0, -3.5), Vector2(24.0, 10.0), 1.4, 5.2, wall_sand, trim)
	add_angled_wall("Long_Corner_Diag", Vector2(24.0, -3.5), Vector2(18.5, -9.5), 1.4, 5.2, wall_sand, trim)
	add_crate_cover("Long_Corner_Crate", Vector3(26.5, 0.0, 3.5), Vector3(1.9, 1.35, 1.9), wood_crate, true, 16.0)

	# Long A Pit cover + real covered_car.glb at A Car!
	add_crate_cover("Pit_Wall_Cover", Vector3(33.2, 0.0, 4.5), Vector3(1.1, 1.2, 4.0), wall_brick)
	place_prop("covered_car", Vector3(38.0, 0.0, -8.5), 12.0, 1.48)
	add_box("A_Car_ColliderHint", Vector3(38.0, 0.65, -8.5), Vector3(1.9, 1.3, 4.1), trim, false, true, false, Vector3(0.0, 12.0, 0.0))

	# A Site iconic Default, Triple boxes & Goose corner
	add_crate_cover("SiteA_Default", Vector3(22.5, 2.0, -21.0), Vector3(2.2, 1.55, 2.2), wood_crate)
	add_crate_cover("SiteA_Triple_Base", Vector3(26.0, 2.0, -24.5), Vector3(2.4, 1.45, 2.4), wood_crate)
	add_crate_cover("SiteA_Triple_Top", Vector3(26.0, 3.45, -24.5), Vector3(1.5, 1.25, 1.5), wood_crate, false, 8.0)
	add_crate_cover("SiteA_Ninja", Vector3(28.0, 2.0, -18.5), Vector3(1.7, 1.25, 1.7), wood_crate)
	add_wall("SiteA_Goose_L", 29.0, -32.0, 34.5, -32.0, 3.6, wall_stucco, trim, 2.0)
	add_wall("SiteA_Goose_R", 34.5, -32.0, 34.5, -26.0, 3.6, wall_stucco, trim, 2.0)
	add_callout_sign("A GOOSE", Vector3(31.8, 4.4, -31.7), Color("#f2d08b"), 0.0)

	# ---------------------------------------------------------
	# 5. UPPER & LOWER TUNNELS + B SITE (WEST)
	# ---------------------------------------------------------
	# Upper Tunnels concrete enclosed vaulted room (East wall split for open Tunnel Stairs doorway!)
	add_wall("Tun_West", -36.5, 12.0, -36.5, -13.0, 5.2, tunnel_mat, trim)
	add_wall("Tun_East_S", -16.5, 12.0, -16.5, -0.5, 5.2, tunnel_mat, trim)
	add_wall("Tun_East_N", -16.5, -6.5, -16.5, -11.5, 5.2, tunnel_mat, trim)
	add_wall("Tun_South_L", -36.5, 12.0, -30.0, 12.0, 5.2, wall_plaster, trim)
	add_wall("Tun_South_R", -23.0, 12.0, -16.5, 12.0, 5.2, wall_plaster, trim)
	add_box("Tun_Roof", Vector3(-26.5, 5.0, -0.5), Vector3(21.0, 0.7, 25.0), tunnel_mat, true, false, true)
	add_archway("Tun_Entry_Arch", Vector3(-26.5, 0.0, 12.0), 6.2, 1.3, 4.0, wall_brick, trim, false)
	add_archway("Tun_B_Exit", Vector3(-26.5, 0.0, -12.0), 6.2, 1.3, 4.0, tunnel_mat, trim, false)
	add_crate_cover("Tun_Center_Pillar", Vector3(-27.0, 0.0, -0.5), Vector3(2.8, 4.6, 2.8), tunnel_mat)
	add_lamp("Tun_Lamp_1", Vector3(-26.5, 4.2, 6.0), Color("#ffbc72"), 2.1, 11.5, true)
	add_lamp("Tun_Lamp_2", Vector3(-26.5, 4.2, -6.5), Color("#ffbc72"), 2.1, 11.5, true)

	# Tunnel Stairs -> Lower Tunnels connecting straight into Mid!
	add_stairs("Tunnel_Stairs", Vector3(-20.0, 0.0, -3.5), Vector3(-13.5, -0.35, -3.5), 4.8, 4, tunnel_mat, trim)
	add_archway("LowerTun_MidExit", Vector3(-11.0, 0.0, -3.5), 5.0, 1.2, 3.8, wall_sand, trim, true)
	add_lamp("LowerTun_Lamp", Vector3(-15.0, 3.8, -3.5), Color("#ffc480"), 1.8, 9.5, true)

	# B Site walls, B Doors (1.4m walkable gap!), Window, Back Plat crates, Closet & B Car
	add_wall("B_East_WallN", -13.5, -35.0, -13.5, -25.2, 5.2, wall_sand, trim)
	add_wall("B_East_WallS", -13.5, -17.8, -13.5, -11.0, 5.2, wall_sand, trim)
	add_box("B_Door_L", Vector3(-13.5, 1.9, -23.4), Vector3(0.36, 3.8, 2.2), wood_door, true, true, true, Vector3(0.0, 8.0, 0.0))
	add_box("B_Door_R", Vector3(-13.5, 1.9, -19.6), Vector3(0.36, 3.8, 2.2), wood_door, true, true, true, Vector3(0.0, -8.0, 0.0))
	add_box("B_Door_Top", Vector3(-13.5, 4.3, -21.5), Vector3(0.6, 1.2, 7.6), wall_stucco, true, false, true)
	# Iconic B Window opening on NE B wall above B Doors (lintel + jambs frame true breached window)
	add_wall("B_Window_Ledge", -18.0, -28.0, -13.5, -28.0, 1.35, wall_brick, trim, 1.2)
	add_wall("B_Window_Lintel", -18.0, -28.0, -13.5, -28.0, 1.30, wall_brick, trim, 3.9)
	add_box("B_Window_JambW", Vector3(-17.85, 3.25, -28.0), Vector3(0.55, 1.4, 0.55), wall_brick, true, false, true)
	add_box("B_Window_JambE", Vector3(-13.65, 3.25, -28.0), Vector3(0.55, 1.4, 0.55), wall_brick, true, false, true)
	# CT Spawn visual overpass bridge & Short A timber pergola rafters casting sun stripes
	add_box("CT_Overpass_Bridge", Vector3(11.5, 4.85, -21.0), Vector3(5.6, 0.72, 5.2), wall_stucco, false, false, true)
	add_box("CT_Overpass_Trim", Vector3(11.5, 5.24, -21.0), Vector3(5.8, 0.14, 5.4), trim, false, false, false)
	for ry in range(5):
		add_box("Short_Rafter_%d" % ry, Vector3(13.0, 5.25, -18.0 + float(ry) * 2.3), Vector3(6.2, 0.20, 0.24), wood_door, false, false, true)
	add_crate_cover("B_DoubleStack", Vector3(-25.5, 1.2, -26.0), Vector3(2.4, 1.55, 2.4), wood_crate)
	add_crate_cover("B_BigBox", Vector3(-20.2, 0.0, -18.2), Vector3(2.2, 1.55, 2.0), wood_crate)
	add_crate_cover("B_BackBox", Vector3(-31.2, 1.2, -29.0), Vector3(2.2, 1.45, 2.0), wood_crate)
	place_prop("covered_car", Vector3(-34.8, 0.0, -15.5), 96.0, 1.45)

	# ---------------------------------------------------------
	# 6. ICONIC LANDMARKS, PALMS, AWNINGS, PROPS & CALLOUTS
	# ---------------------------------------------------------
	# Mediterranean desert palm trees peeking over walls for unmistakable Dust II silhouette!
	place_prop("dust2_palm", Vector3(-14.0, 0.0, 29.0), 20.0, 8.4, false)
	place_prop("dust2_palm", Vector3(22.0, 0.0, 29.5), -35.0, 8.8, false)
	place_prop("dust2_palm", Vector3(36.5, 0.0, -28.0), 110.0, 9.2, false)
	place_prop("dust2_palm", Vector3(-36.5, 0.0, -32.0), 60.0, 8.6, false)
	place_prop("dust2_palm", Vector3(-10.0, 0.0, -33.5), 145.0, 8.0, false)

	# Colorful market awnings casting cool desert shadows
	add_awning("Awning_Long", Vector3(29.8, 3.8, 12.2), Vector3(5.6, 0.14, 2.8), Color("#c26438"), 0.24)
	add_awning("Awning_Mid", Vector3(-5.0, 3.9, 5.0), Vector3(2.8, 0.14, 6.4), Color("#3c7d86"), 0.20)
	add_awning("Awning_B", Vector3(-32.5, 3.8, -23.5), Vector3(4.6, 0.14, 3.2), Color("#b88e3e"), -0.22)
	add_awning("Awning_TSpawn", Vector3(-10.0, 5.4, 32.5), Vector3(6.2, 0.14, 2.6), Color("#9d4030"), 0.24)

	# CC0 Poly Haven tactical props
	place_prop("military_crate", Vector3(20.0, 2.0, -24.5), 12.0, 1.05)
	place_prop("military_crate", Vector3(-22.5, 1.2, -29.5), -20.0, 1.05)
	place_prop("barrel_03", Vector3(33.2, 2.0, -22.0), 15.0, 1.02)
	place_prop("barrel_03", Vector3(32.0, 2.0, -21.0), 75.0, 0.98)
	place_prop("barrel_03", Vector3(-17.0, 0.0, -16.5), 25.0, 1.02)
	place_prop("trash_can", Vector3(24.5, 0.0, 11.2), 0.0, 0.95)
	place_prop("power_box", Vector3(13.2, 0.0, 10.0), 90.0, 1.55)
	place_prop("concrete_road_barrier", Vector3(30.0, 0.0, -2.5), 12.0, 0.92)
	place_prop("concrete_road_barrier", Vector3(2.2, 0.0, -26.5), 0.0, 0.92)

	# Crisp callout signage visible from spawn routes
	add_callout_sign("← B TÜNEL", Vector3(-10.5, 4.4, 30.2), Color("#3cd3e6"), 0.0)
	add_callout_sign("MID", Vector3(0.8, 5.2, 29.0), Color("#f2f7fb"), 0.0)
	add_callout_sign("LONG A →", Vector3(12.0, 4.4, 30.2), Color("#ffab38"), 0.0)
	add_callout_sign("SHORT A ↑", Vector3(11.5, 4.2, -1.0), Color("#ffab38"), 0.0)
	add_callout_sign("← B", Vector3(-12.5, 4.1, -21.5), Color("#3cd3e6"), 90.0)

	# Environmental storytelling props (v0.6.0) + subtle drifting desert sand dust
	place_prop("ac_unit", Vector3(16.0, 2.7, 13.8), 180.0, 1.15, false)
	place_prop("ac_unit", Vector3(-12.0, 2.9, -11.6), 0.0, 1.15, false)
	place_prop("oil_barrel", Vector3(31.8, 2.0, -24.2), 18.0, 1.0, false)
	place_prop("oil_barrel", Vector3(-28.0, 0.0, -14.8), 64.0, 1.0, false)
	place_prop("floodlight_tripod", Vector3(-25.8, 0.0, -31.8), 35.0, 2.15, false)
	place_prop("dust2_minaret", Vector3(28.0, 0.0, -49.0), 18.0, 28.0, false)
	place_prop("dust2_minaret", Vector3(-38.0, 0.0, -46.0), 42.0, 24.0, false)
	add_atmosphere(Color(0.96, 0.86, 0.66, 0.24), 24, Vector3(44, 10, 44), Vector3(0.85, -0.10, 0.35))

	bake_navigation()

func get_callout_name(pos: Vector3) -> String:
	if pos.z > 24.0:
		return "T BAŞLANGIÇ"
	if pos.z < -26.0 and pos.x > -8.0 and pos.x < 14.0:
		return "CT BAŞLANGIÇ"
	if pos.x > 16.0 and pos.z < -14.0:
		return "A BÖLGESİ"
	if pos.x > 30.0 and pos.z > 0.0 and pos.z < 14.0:
		return "ÇUKUR (PIT)"
	if pos.x > 18.0 and pos.z >= 12.0 and pos.z <= 24.0:
		return "UZUN KAPILAR"
	if pos.x > 18.0 and pos.z >= -14.0 and pos.z < 12.0:
		return "UZUN A (LONG)"
	if pos.x > 10.0 and pos.x <= 18.0 and pos.z < -6.0:
		return "KISA A (SHORT)"
	if pos.x <= -14.0 and pos.z < -12.0:
		return "B BÖLGESİ"
	if pos.x > -20.0 and pos.x <= -9.0 and pos.z >= -8.0 and pos.z <= 2.0:
		return "ALT TÜNEL"
	if pos.x <= -14.0 and pos.z >= -12.0 and pos.z <= 24.0:
		return "B TÜNEL"
	if pos.x > -6.0 and pos.x <= 8.0 and pos.z >= -26.0 and pos.z <= -8.0:
		return "ORTA KAPILAR"
	if pos.x >= -2.0 and pos.x <= 10.0 and pos.z >= -7.0 and pos.z <= 5.0:
		return "XBOX / ORTA"
	return "ORTA (MID)"
