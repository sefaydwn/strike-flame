extends MapBuilder
class_name BastionMap
## BASTION — Dusk industrial stone courtyard & steel warehouse tactical map.

func _ready() -> void:
	map_id = "bastion"
	map_bounds = Rect2(-30.0, -30.0, 60.0, 60.0)
	site_a = Vector3(-18.0, 0.0, -12.0)
	site_b = Vector3(18.0, 0.0, -12.0)
	alpha_spawns = [
		Vector3(-3.0, 0.1, -23.0), Vector3(0.0, 0.1, -24.5),
		Vector3(3.0, 0.1, -23.0), Vector3(-5.5, 0.1, -24.5), Vector3(5.5, 0.1, -24.5),
	]
	bravo_spawns = [
		Vector3(-3.0, 0.1, 23.0), Vector3(0.0, 0.1, 24.5),
		Vector3(3.0, 0.1, 23.0), Vector3(-5.5, 0.1, 24.5), Vector3(5.5, 0.1, 24.5),
	]
	setup_roots()
	_build_atmosphere()
	_build_architecture()
	_build_cover_and_props()
	bake_navigation()

func _build_atmosphere() -> void:
	build_sky_and_sun(
		Color("#1e2e47"), # crisp blue dusk sky
		Color("#6d7b8c"), # cool steel horizon
		Color("#404850"),
		Vector3(-28.0, 48.0, 0.0),
		Color("#ffbe78"), 1.28, # golden-amber late sun
		Color("#7b96b8"), 0.68, # cool blue fill shadow contrast!
		Color("#505f70"), 0.008
	)

func _build_architecture() -> void:
	var asphalt := make_pbr("asphalt", Color("#93989e"), 0.25, 0.88)
	var conc := make_pbr("concrete_wall", Color("#9ba3aa"), 0.28, 0.86, 0.0, 0.9)
	var conc_dark := make_pbr("concrete_floor", Color("#646d75"), 0.30, 0.82)
	var metal := make_pbr("corrugated_metal", Color("#516c7e"), 0.38, 0.50, 0.72, 1.0)
	var rust := make_pbr("rusty_metal", Color("#b86b42"), 0.42, 0.65, 0.55)
	var hazard := make_solid(Color("#e8a630"), 0.65)
	var tile := make_pbr("tile_floor", Color("#7c8792"), 0.35, 0.78)

	add_box("Floor", Vector3(0, -0.5, 0), Vector3(60, 1.0, 60), asphalt, true, false, false)
	add_box("SiteA_Pad", Vector3(-18.0, 0.08, -12.0), Vector3(12.0, 0.16, 12.0), tile, true, false, false)
	add_box("SiteB_Pad", Vector3(18.0, 0.08, -12.0), Vector3(12.0, 0.16, 12.0), tile, true, false, false)

	# Perimeter industrial walls
	add_wall("Perim_N", -29.5, -29.5, 29.5, -28.5, 7.2, conc, conc_dark)
	add_wall("Perim_S", -29.5, 28.5, 29.5, 29.5, 7.2, conc, conc_dark)
	add_wall("Perim_W", -29.5, -28.5, -28.5, 28.5, 7.6, conc, conc_dark)
	add_wall("Perim_E", 28.5, -28.5, 29.5, 28.5, 7.6, conc, conc_dark)

	# Warehouse skyline silos & towers
	add_box("Sky_WH1", Vector3(-35, 8.5, -14), Vector3(12, 17, 22), conc_dark, false, false, true)
	add_box("Sky_WH2", Vector3(36, 9.5, 6), Vector3(13, 19, 18), metal, false, false, true)
	add_box("Sky_Stack", Vector3(0, 11.0, -37), Vector3(24, 22, 10), conc_dark, false, false, true)

	# Corrugated steel shipping containers creating tight tactical angles!
	add_wall("Container_MidL", -7.5, -5.0, -5.0, 6.5, 3.0, metal, hazard)
	add_wall("Container_MidR", 5.0, -10.0, 7.5, 2.0, 3.0, rust, conc_dark)
	add_wall("Wall_AWing", -22.5, 2.5, -10.5, 3.5, 4.6, conc, conc_dark)
	add_wall("Wall_BWing", 10.5, 2.5, 22.5, 3.5, 4.6, conc, conc_dark)
	add_wall("Wall_MidN", -6.5, -16.0, 6.5, -15.0, 4.2, conc_dark, hazard)

	# Dramatic overhead industrial catwalk / gantry spanning mid
	add_box("Overpass", Vector3(0, 4.6, -2.0), Vector3(22.0, 0.45, 3.2), conc_dark, true, false, true)
	add_lamp("Gantry_L", Vector3(-9.5, 4.1, -2.0), Color("#ffad48"), 3.2, 15.0, false)
	add_lamp("Gantry_R", Vector3(9.5, 4.1, -2.0), Color("#46d6ea"), 3.2, 15.0, false)
	add_lamp("Lamp_A", Vector3(-18.0, 4.6, -12.0), Color("#ffbc62"), 3.0, 14.0, false)
	add_lamp("Lamp_B", Vector3(18.0, 4.6, -12.0), Color("#58d6ea"), 3.0, 14.0, false)
	add_lamp("Lamp_S", Vector3(0.0, 4.6, 20.0), Color("#ffbe78"), 2.5, 13.0, false)

	add_site_decal("A", site_a + Vector3(0, 0.16, 0), Color("#ff9c2e"))
	add_site_decal("B", site_b + Vector3(0, 0.16, 0), Color("#3cd3e6"))

func _build_cover_and_props() -> void:
	var wood_mat := make_pbr("wood_crate", Color("#b8956a"), 0.45, 0.85)
	var metal_mat := make_pbr("rusty_metal", Color("#70808c"), 0.45, 0.55, 0.65)

	add_crate_cover("BA_Box1", Vector3(-18.0, 0.16, -9.5), Vector3(2.4, 1.55, 2.0), metal_mat)
	add_crate_cover("BA_Box2", Vector3(-23.0, 0.16, -15.5), Vector3(2.0, 1.35, 2.0), wood_mat)
	add_crate_cover("BB_Box1", Vector3(18.0, 0.16, -9.5), Vector3(2.4, 1.55, 2.0), metal_mat)
	add_crate_cover("BB_Box2", Vector3(23.0, 0.16, -15.5), Vector3(2.0, 1.35, 2.0), wood_mat)

	place_prop("concrete_road_barrier", Vector3(0.0, 0.0, 11.5), 0.0, 0.95)
	place_prop("concrete_road_barrier", Vector3(-13.5, 0.16, -14.0), 30.0, 0.95)
	place_prop("concrete_road_barrier", Vector3(13.5, 0.16, -14.0), -30.0, 0.95)
	place_prop("barrel_03", Vector3(-9.5, 0.0, 10.5), 0.0, 1.05)
	place_prop("barrel_03", Vector3(10.0, 0.0, 14.0), 45.0, 1.05)
	place_prop("wooden_crate_01", Vector3(-18.0, 0.0, 14.5), 10.0, 1.1)
	place_prop("wooden_crate_02", Vector3(19.0, 0.0, 14.0), -12.0, 1.1)
	place_prop("ammo_box", Vector3(-2.0, 0.0, 10.0), 15.0, 0.48)
	place_prop("cement_bag", Vector3(2.4, 0.0, -13.0), 20.0, 0.55)
