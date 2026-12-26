extends MapBuilder
class_name SandstoneMap
## SANDSTONE — User-provided full 3D desert map (`assets/maps/sandstone.glb`).
## Uses exact trimesh physics collision for solid architecture, non-collidable
## alpha-cutout foliage & decals, pre-extracted radar walls, and baked NavMesh.

const GLB_PATH := "res://assets/maps/sandstone.glb"
const RADAR_PATH := "res://assets/maps/sandstone_radar.json"

func _ready() -> void:
	map_id = "sandstone"
	map_bounds = Rect2(-44.0, -42.0, 88.0, 84.0)
	site_a = Vector3(31.5, -0.86, -6.0)
	site_b = Vector3(-17.5, 0.08, -28.0)
	alpha_yaw = PI # CT spawns North facing South toward Mid & Sites
	bravo_yaw = 0.0 # T spawns South Fountain Plaza facing North
	alpha_spawns = [
		Vector3(16.2, 0.18, -19.0),
		Vector3(18.4, 0.18, -19.0),
		Vector3(15.0, 0.18, -16.8),
		Vector3(17.5, 0.18, -16.8),
		Vector3(19.6, 0.18, -18.2),
	]
	bravo_spawns = [
		Vector3(-4.5, 0.18, 25.5),
		Vector3(-2.0, 0.18, 24.8),
		Vector3(2.2, 0.18, 24.8),
		Vector3(0.0, 0.18, 23.8),
		Vector3(-4.5, 0.18, 34.0),
	]
	setup_roots()
	build_sky_and_sun(
		Color("#1f548c"), Color("#d2c0a8"), Color("#9a8062"),
		Vector3(-46.0, -34.0, 0.0), Color("#fff0d6"), 1.05,
		Color("#9eb0c4"), 0.44, Color("#bfa98c"), 0.0028
	)

	_load_sandstone_geometry()
	_load_radar_walls()

	add_site_decal("A", site_a + Vector3(0.0, 0.03, 0.0), Color("#ffab38"))
	add_site_decal("B", site_b + Vector3(0.0, 0.03, 0.0), Color("#3cd3e6"))
	add_atmosphere(Color(0.96, 0.86, 0.68, 0.22), 22, Vector3(42.0, 10.0, 42.0), Vector3(0.75, -0.10, 0.30))

	bake_navigation()

func _load_sandstone_geometry() -> void:
	if not ResourceLoader.exists(GLB_PATH):
		push_warning("SandstoneMap: missing " + GLB_PATH)
		return
	var packed: PackedScene = ResourceLoader.load(GLB_PATH) as PackedScene
	if packed == null:
		return
	var inst: Node3D = packed.instantiate() as Node3D
	if inst == null:
		return
	add_child(inst)

	var root_inv: Transform3D = inst.global_transform.affine_inverse()
	var found_meshes: Array = inst.find_children("*", "MeshInstance3D", true, false)
	for raw in found_meshes:
		var mi: MeshInstance3D = raw as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var nm: String = mi.name
		var low: String = nm.to_lower()
		var local_xf: Transform3D = root_inv * mi.global_transform

		var dup := MeshInstance3D.new()
		dup.name = nm
		dup.mesh = mi.mesh
		dup.transform = local_xf
		for si in range(mi.mesh.get_surface_count()):
			var ov: Material = mi.get_surface_override_material(si)
			if ov != null:
				dup.set_surface_override_material(si, ov)

		if low.contains("cutout") or low.contains("decal"):
			dup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if low.contains("cutout") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			decor_root.add_child(dup)
		else:
			dup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var body := StaticBody3D.new()
			body.name = nm + "_Body"
			body.collision_layer = 1
			body.collision_mask = 1
			body.transform = local_xf
			dup.transform = Transform3D.IDENTITY
			body.add_child(dup)

			var shape: ConcavePolygonShape3D = mi.mesh.create_trimesh_shape()
			if shape != null:
				shape.backface_collision = true
				var col := CollisionShape3D.new()
				col.shape = shape
				body.add_child(col)
			body.set_meta("surface", "sand" if low.contains("solid_0") else "stone")
			geometry_root.add_child(body)

	inst.free()

func _load_radar_walls() -> void:
	if not FileAccess.file_exists(RADAR_PATH):
		return
	var txt: String = FileAccess.get_file_as_string(RADAR_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	var arr: Variant = d.get("walls", [])
	if arr is Array:
		for item in (arr as Array):
			if item is Array and (item as Array).size() >= 4:
				var r: Array = item as Array
				radar_walls.append(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])))

func get_callout_name(pos: Vector3) -> String:
	if pos.z > 20.0 and pos.x < 8.0:
		return "T MEYDANI (ÇEŞME)"
	if pos.z > 16.0 and pos.x >= 8.0 and pos.x < 23.0:
		return "SÜTUNLU GEÇİT"
	if pos.x >= 23.0 and pos.z > 6.0:
		return "UZUN A (LONG)"
	if pos.x >= 24.0 and pos.y > 1.8:
		return "DAİRELER / BALKON"
	if pos.x >= 22.0 and pos.z <= 6.0:
		return "A BÖLGESİ"
	if pos.x >= 8.0 and pos.x < 23.0 and pos.z < -13.0:
		return "CT BAŞLANGIÇ"
	if pos.x < -8.0 and pos.z < -18.0:
		return "B BÖLGESİ"
	if pos.x < -14.0 and pos.z >= -18.0 and pos.z <= 18.0:
		return "B KORİDORU / MERDİVEN"
	return "ORTA (MID)"
