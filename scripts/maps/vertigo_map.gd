extends MapBuilder
class_name VertigoMap
## VERTIGO — High-altitude skyscraper construction site defuse map (original geometry + CC0 PBR).
## Steel I-beam columns, concrete slab deck, yellow/black caution barriers, orange safety rails,
## elevator core, crane silhouettes & crisp high-altitude sky fog.

func _ready() -> void:
	map_id = "vertigo"
	map_bounds = Rect2(-29.0, -29.0, 58.0, 58.0)
	site_a = Vector3(-17.5, 0.0, -13.5)
	site_b = Vector3(17.5, 0.0, -13.5)
	alpha_spawns = [
		Vector3(-2.0, 0.1, -22.5), Vector3(2.0, 0.1, -22.5),
		Vector3(-5.0, 0.1, -24.0), Vector3(0.0, 0.1, -24.0), Vector3(5.0, 0.1, -24.0),
	]
	bravo_spawns = [
		Vector3(-2.0, 0.1, 22.5), Vector3(2.0, 0.1, 22.5),
		Vector3(-5.0, 0.1, 24.0), Vector3(0.0, 0.1, 24.0), Vector3(5.0, 0.1, 24.0),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#25629e"), Color("#a6c2d8"), Color("#6d8499"),
		Vector3(-38.0, -48.0, 0.0), Color("#f6f4ee"), 0.95,
		Color("#98b4cc"), 0.38, Color("#a0b9ce"), 0.0052
	)

	var slab: StandardMaterial3D = make_pbr("concrete_floor", Color("#6b7075"), 0.28, 0.92)
	var conc_wall: StandardMaterial3D = make_pbr("concrete_wall", Color("#727980"), 0.26, 0.88, 0.0, 0.85)
	var steel: StandardMaterial3D = make_pbr("corrugated_metal", Color("#3b4c5a"), 0.36, 0.48, 0.72)
	var caution_y: StandardMaterial3D = make_solid(Color("#dba228"), 0.62, 0.1)
	var safety_o: StandardMaterial3D = make_solid(Color("#d45c26"), 0.70, 0.0)
	var tarp_b: StandardMaterial3D = make_solid(Color("#2c5c82"), 0.78, 0.0)
	var plywood: StandardMaterial3D = make_pbr("wood_crate", Color("#91724d"), 0.42, 0.88)

	# Elevated concrete construction slab
	add_box("FloorDeck", Vector3(0, -0.5, 0), Vector3(58, 1.0, 58), slab, true, false, false)
	add_box("SiteA_Pad", Vector3(-17.5, 0.08, -13.5), Vector3(11.5, 0.16, 11.5), conc_wall, true, false, false)
	add_box("SiteB_Pad", Vector3(17.5, 0.08, -13.5), Vector3(11.5, 0.16, 11.5), conc_wall, true, false, false)

	# Bold site decals + floating beacons
	add_site_decal("A", site_a + Vector3(0.0, 0.16, 0.0), Color("#ffab38"))
	add_site_decal("B", site_b + Vector3(0.0, 0.16, 0.0), Color("#3cd3e6"))

	# High-visibility yellow/orange caution trim strips along slab edges
	add_box("Trim_N", Vector3(0, 0.02, -26.8), Vector3(54.0, 0.04, 0.36), caution_y, false, false, false)
	add_box("Trim_S", Vector3(0, 0.02, 26.8), Vector3(54.0, 0.04, 0.36), caution_y, false, false, false)
	add_box("Trim_W", Vector3(-26.8, 0.02, 0), Vector3(0.36, 0.04, 54.0), caution_y, false, false, false)
	add_box("Trim_E", Vector3(26.8, 0.02, 0), Vector3(0.36, 0.04, 54.0), caution_y, false, false, false)

	# Low perimeter parapet + orange safety mesh rails (keeps player safe while showing open sky!)
	add_wall("Rail_N", -28.5, -28.5, 28.5, -27.5, 1.35, conc_wall, safety_o)
	add_wall("Rail_S", -28.5, 27.5, 28.5, 28.5, 1.35, conc_wall, safety_o)
	add_wall("Rail_W", -28.5, -27.5, -27.5, 27.5, 1.35, conc_wall, safety_o)
	add_wall("Rail_E", 27.5, -27.5, 28.5, 27.5, 1.35, conc_wall, safety_o)

	# Exposed perimeter steel I-beam columns + overhead Mid steel gantry beam
	for px in [-26.0, -13.0, 0.0, 13.0, 26.0]:
		add_box("Col_N_%d" % int(px), Vector3(px, 4.5, -27.2), Vector3(0.7, 9.0, 0.7), steel, true, false, true)
		add_box("Col_S_%d" % int(px), Vector3(px, 4.5, 27.2), Vector3(0.7, 9.0, 0.7), steel, true, false, true)
	add_box("Overhead_Gantry_Mid", Vector3(0.0, 6.2, 0.5), Vector3(24.0, 0.85, 0.85), steel, false, false, true)
	add_box("Overhead_Gantry_Trim", Vector3(0.0, 6.68, 0.5), Vector3(24.2, 0.16, 0.92), caution_y, false, false, false)

	# Distant crane / skyscraper silhouettes below/beyond deck
	add_box("Crane_Tower", Vector3(-39, 10.0, -8), Vector3(2.4, 34.0, 2.4), caution_y, false, false, false)
	add_box("Crane_Boom", Vector3(-24, 24.0, -8), Vector3(36.0, 1.6, 1.8), caution_y, false, false, false)
	add_box("Sky_Tower_R", Vector3(44, -4.0, -18), Vector3(16, 44, 16), steel, false, false, false)

	# Center elevator / concrete core structure dividing Mid + industrial work light
	add_wall("Core_W", -5.5, -6.5, -4.2, 7.5, 5.2, conc_wall, caution_y)
	add_wall("Core_E", 4.2, -6.5, 5.5, 7.5, 5.2, conc_wall, caution_y)
	add_wall("Core_N", -4.2, -6.5, 4.2, -5.2, 5.2, conc_wall, caution_y)
	add_lamp("Core_WorkLight", Vector3(0.0, 4.3, 1.0), Color("#d8ecff"), 1.8, 10.5, true)
	add_crate_cover("Mid_Elevator_Cover", Vector3(0.0, 0.0, 13.5), Vector3(3.2, 1.35, 1.4), tarp_b)

	# A RAMP (West) — plywood stacks, blue tarp barriers, steel beams + work light
	add_wall("A_Ramp_Wall", -12.0, 14.0, -12.0, -4.0, 4.2, conc_wall, caution_y)
	add_lamp("A_Ramp_WorkLight", Vector3(-16.0, 3.8, 4.0), Color("#e6f2ff"), 1.8, 10.0, true)
	add_crate_cover("A_Ramp_Ply", Vector3(-20.5, 0.0, 5.5), Vector3(2.6, 1.35, 2.0), plywood)
	add_crate_cover("A_Site_Steel", Vector3(-17.5, 0.0, -13.5), Vector3(2.8, 1.65, 2.0), steel)
	add_crate_cover("A_Side_Tarp", Vector3(-23.2, 0.0, -16.8), Vector3(2.2, 1.4, 1.6), tarp_b)

	# B STAIRS (East) — construction crates, yellow barriers & generator box
	add_wall("B_Stairs_Wall", 12.0, 14.0, 12.0, -4.0, 4.2, conc_wall, caution_y)
	add_crate_cover("B_Gen_Box", Vector3(17.5, 0.0, -13.5), Vector3(2.6, 1.6, 2.4), caution_y)
	add_crate_cover("B_Stairs_Cover", Vector3(21.0, 0.0, 4.0), Vector3(2.4, 1.25, 2.2), plywood)
	add_crate_cover("B_Corner_Steel", Vector3(23.2, 0.0, -17.5), Vector3(2.4, 1.5, 1.8), steel)

	# Callout signage
	for sign_info in [
		["← A RAMP", Vector3(-7.0, 3.1, 17.5), 0.0, Color("#ffab38")],
		["ASANSÖR", Vector3(0.0, 3.4, 14.5), 0.0, Color("#f2f7fb")],
		["B MERDİVEN →", Vector3(7.0, 3.1, 17.5), 0.0, Color("#3cd3e6")],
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

	# Construction props
	place_prop("concrete_road_barrier", Vector3(-16.5, 0.0, -2.5), 10.0, 0.94)
	place_prop("concrete_road_barrier", Vector3(16.5, 0.0, -2.5), -10.0, 0.94)
	place_prop("concrete_road_barrier", Vector3(0.0, 0.0, -16.0), 0.0, 0.94)
	place_prop("barrel_03", Vector3(-23.0, 0.0, 15.0), 20.0, 1.05)
	place_prop("barrel_03", Vector3(23.0, 0.0, 15.0), 65.0, 1.05)
	bake_navigation()
