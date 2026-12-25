extends MapBuilder
class_name RangeMap
## POLİGON — Crisp sunlit tactical aim & warmup range with distance markers and cover peeks.

func _ready() -> void:
	map_id = "range"
	map_bounds = Rect2(-22.0, -28.0, 44.0, 46.0)
	site_a = Vector3(-8.0, 0.0, -16.0)
	site_b = Vector3(8.0, 0.0, -16.0)
	alpha_spawns = [Vector3(0.0, 0.1, 10.0), Vector3(-3.0, 0.1, 10.0), Vector3(3.0, 0.1, 10.0)]
	bravo_spawns = [
		Vector3(-9.0, 0.1, -6.0), Vector3(0.0, 0.1, -10.0),
		Vector3(9.0, 0.1, -12.0), Vector3(-5.0, 0.1, -18.0), Vector3(5.0, 0.1, -20.0),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#316ca8"), Color("#dae0d9"), Color("#baa68a"),
		Vector3(-44.0, -28.0, 0.0), Color("#fff4dc"), 1.6,
		Color("#c0d0e0"), 0.72, Color("#d4cab4"), 0.0045
	)
	var floor_mat := make_pbr("concrete_floor", Color("#b8b4aa"), 0.28, 0.90)
	var wall_mat := make_pbr("sandstone_wall", Color("#dcc6a4"), 0.28, 0.88)
	var dark_mat := make_pbr("concrete_wall", Color("#55626d"), 0.30, 0.84)
	var wood_mat := make_pbr("wood_crate", Color("#c6a072"), 0.45, 0.85)
	var accent := make_solid(Color("#3cd3e6"), 0.45, 0.2, Color("#3cd3e6"), 0.45)

	add_box("Floor", Vector3(0, -0.5, -5), Vector3(44, 1.0, 46), floor_mat, true, false, false)
	add_wall("Perim_N", -21.5, -27.5, 21.5, -26.5, 6.2, wall_mat, dark_mat)
	add_wall("Perim_S", -21.5, 16.5, 21.5, 17.5, 5.2, wall_mat, dark_mat)
	add_wall("Perim_W", -21.5, -26.5, -20.5, 16.5, 5.8, dark_mat, wall_mat)
	add_wall("Perim_E", 20.5, -26.5, 21.5, 16.5, 5.8, dark_mat, wall_mat)

	# Distance lane stripes (10m, 20m, 30m)
	for dist in [10, 20, 30]:
		var z := 10.0 - float(dist)
		add_box("Stripe_%d" % dist, Vector3(0, 0.015, z), Vector3(36, 0.03, 0.22), accent, false, false, false)
		var lbl := Label3D.new()
		lbl.text = "%dM" % dist
		lbl.font_size = 72
		lbl.pixel_size = 0.008
		lbl.modulate = Color("#dff8ff")
		lbl.outline_size = 10
		lbl.position = Vector3(-16.5, 0.8, z)
		decor_root.add_child(lbl)

	# Peek cover walls & wooden crates
	add_crate_cover("Peek_L", Vector3(-6.5, 0, -2.0), Vector3(2.2, 1.35, 1.4), wood_mat)
	add_crate_cover("Peek_R", Vector3(6.5, 0, -7.0), Vector3(2.2, 1.35, 1.4), wood_mat)
	add_crate_cover("Peek_Back", Vector3(0.0, 0, -15.0), Vector3(2.8, 1.25, 1.4), dark_mat)
	place_prop("concrete_road_barrier", Vector3(-12.0, 0, -11.0), 10.0, 0.95)
	place_prop("concrete_road_barrier", Vector3(12.0, 0, -4.0), -10.0, 0.95)
	place_prop("barrel_03", Vector3(-14.5, 0, -20.0), 0.0, 1.05)
	place_prop("barrel_03", Vector3(14.5, 0, -20.0), 40.0, 1.05)
	bake_navigation()
