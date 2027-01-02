extends SceneTree
## Quiet-pass headless smoke test for Strike Flame v0.12.1:
## Uses runtime load() after autoload startup (zero static class_name refs) so
## SceneTree -s never hits pre-autoload compile errors or hangs CI.

const REQUIRED_BONES: Array[String] = [
	"Hips", "Spine02", "Spine01", "Spine", "neck", "Head",
	"RightArm", "RightForeArm", "RightHand",
	"LeftArm", "LeftForeArm", "LeftHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot",
	"RightUpLeg", "RightLeg", "RightFoot",
]

const EXPECTED_PROPS: Array[String] = [
	"barrel_03", "concrete_road_barrier", "ammo_box",
	"military_crate", "sandbag_stack", "oil_barrel",
]

const DELETED_MAP_SCRIPTS: Array[String] = [
	"res://scripts/maps/dust2_map.gd",
	"res://scripts/maps/inferno_map.gd",
	"res://scripts/maps/vertigo_map.gd",
]

const ALL_MAPS: Array[String] = [
	"sandstone", "sakura",
	"dust2_short", "stornig", "polygon",
]

var _checks: int = 0
var _fails: int = 0
var _done: bool = false

var _be_scr: GDScript
var _im_scr: GDScript
var _mm_scr: GDScript
var _pc_scr: GDScript
var _cb_scr: GDScript
var _tc_scr: GDScript
var _mb_scr: GDScript

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		push_error("FAIL: " + msg)
		_fails += 1

func _init() -> void:
	create_timer(45.0).timeout.connect(_on_watchdog_timeout)
	call_deferred("_run")

func _on_watchdog_timeout() -> void:
	if not _done:
		push_error("FAIL: smoke_test.gd watchdog timeout (45s)")
		quit(1)

func _wait_match_ready(expected_state: String = "TEAM_SELECT") -> Node:
	var mm_found: Node = null
	for _i in range(180):
		await process_frame
		mm_found = get_first_node_in_group("match_manager")
		if mm_found != null and bool(mm_found.get("_match_ready")) and is_instance_valid(mm_found.get("map_node")) and is_instance_valid(mm_found.get("player")) and str(mm_found.get("state")) == expected_state:
			return mm_found
	return mm_found

func _wait_nav_sync(world_node: Node3D) -> void:
	if not is_instance_valid(world_node) or world_node.get_world_3d() == null:
		await physics_frame
		return
	var nav_map: RID = world_node.get_world_3d().navigation_map
	for _i in range(8):
		await physics_frame
		if nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > 0 and NavigationServer3D.map_get_closest_point_owner(nav_map, Vector3.ZERO).is_valid():
			break

func _check_rig(path: String, label: String) -> void:
	var exists: bool = ResourceLoader.exists(path)
	_check(exists, label + " GLB exists")
	if not exists:
		return
	var ps: PackedScene = ResourceLoader.load(path) as PackedScene
	_check(ps != null, label + " GLB loads")
	if ps == null:
		return
	var inst: Node = ps.instantiate()
	var skel: Skeleton3D = null
	for ch in inst.find_children("*", "Skeleton3D", true, false):
		skel = ch as Skeleton3D
		break
	_check(skel != null, label + " has Skeleton3D")
	if skel != null:
		var missing: Array[String] = []
		for bname in REQUIRED_BONES:
			if skel.find_bone(bname) < 0:
				missing.append(bname)
		_check(missing.is_empty(), label + " missing bones: " + str(missing))
	var textured_surfs: int = 0
	for ch in inst.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for si in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_surface_override_material(si)
			if mat == null:
				mat = mi.mesh.surface_get_material(si)
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null:
				textured_surfs += 1
	_check(textured_surfs > 0, label + " has textured PBR surfaces")
	inst.free()

func _check_tactical_arms(path: String) -> void:
	var arm_asset_bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	_check(arm_asset_bytes.size() > 300000 and arm_asset_bytes.size() < 850000, "Phoenix FPS arm asset stays mobile-lean (bytes=%d)" % arm_asset_bytes.size())
	var packed: PackedScene = ResourceLoader.load(path) as PackedScene
	_check(packed != null, "Tactical first-person arm model loads")
	if packed == null:
		return
	var inst: Node = packed.instantiate()
	var meshes: Array[Node] = inst.find_children("*", "MeshInstance3D", true, false)
	var sleeves_found: bool = false
	var gloves_found: bool = false
	var skeleton: Skeleton3D = null
	var sleeves_surfaces: int = 0
	var textured_sleeve_surfaces: int = 0
	var sleeve_vertices: int = 0
	var glove_surfaces: int = 0
	var textured_glove_surfaces: int = 0
	for child in meshes:
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh_name: String = mesh_instance.name.to_lower()
		sleeves_found = sleeves_found or mesh_name.contains("phoenixtacticalsleeves")
		gloves_found = gloves_found or mesh_name.contains("phoenixtacticalgloves")
		if mesh_name.contains("phoenixtacticalsleeves"):
			sleeves_surfaces = mesh_instance.mesh.get_surface_count()
			for surface_index in range(sleeves_surfaces):
				var surface_arrays: Array = mesh_instance.mesh.surface_get_arrays(surface_index)
				if surface_arrays.size() > Mesh.ARRAY_VERTEX:
					var surface_vertices: PackedVector3Array = surface_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
					sleeve_vertices += surface_vertices.size()
				var surface_material: Material = mesh_instance.mesh.surface_get_material(surface_index)
				if surface_material is StandardMaterial3D and (surface_material as StandardMaterial3D).albedo_texture != null:
					textured_sleeve_surfaces += 1
		if mesh_name.contains("phoenixtacticalgloves"):
			glove_surfaces = mesh_instance.mesh.get_surface_count()
			for surface_index in range(glove_surfaces):
				var glove_material: Material = mesh_instance.mesh.surface_get_material(surface_index)
				if glove_material is StandardMaterial3D and (glove_material as StandardMaterial3D).albedo_texture != null:
					textured_glove_surfaces += 1
	for child in inst.find_children("*", "Skeleton3D", true, false):
		skeleton = child as Skeleton3D
		break
	_check(meshes.size() == 2, "Tactical first-person rig contains only sleeve and glove meshes (got %d)" % meshes.size())
	_check(sleeves_found and gloves_found, "Tactical first-person rig keeps named sleeves and gloves")
	_check(sleeves_surfaces >= 2 and textured_sleeve_surfaces >= 2 and sleeve_vertices > 525, "Phoenix viewmodel uses real textured sleeves and forearm geometry (surfaces=%d, textured=%d, verts=%d)" % [sleeves_surfaces, textured_sleeve_surfaces, sleeve_vertices])
	_check(glove_surfaces >= 1 and textured_glove_surfaces >= 1, "Phoenix viewmodel keeps textured full-finger gloves (surfaces=%d, textured=%d)" % [glove_surfaces, textured_glove_surfaces])
	_check(skeleton != null and skeleton.find_bone("LeftArm") >= 0 and skeleton.find_bone("RightArm") >= 0 and skeleton.find_bone("LeftHand") >= 0 and skeleton.find_bone("RightHand") >= 0, "Tactical first-person rig preserves both arm and hand bones")
	inst.free()

func _check_c4_assets() -> void:
	var c4_path: String = "res://assets/weapons/c4.glb"
	var exists: bool = ResourceLoader.exists(c4_path)
	_check(exists, "c4.glb exists")
	if exists:
		var ps: PackedScene = ResourceLoader.load(c4_path) as PackedScene
		_check(ps != null, "c4.glb loads")
		if ps != null:
			var inst: Node = ps.instantiate()
			var meshes: Array = inst.find_children("*", "MeshInstance3D", true, false)
			_check(meshes.size() >= 10, "c4.glb detailed mesh count >= 10 (got %d)" % meshes.size())
			var lp: Node = inst.find_child("LEDPoint", true, false)
			_check(lp != null, "c4.glb exposes LEDPoint node")
			inst.free()
	var be: Node = _be_scr.new() as Node
	root.add_child(be)
	await process_frame
	var radius: float = 999.0
	var led_mi: MeshInstance3D = be.get("led_mesh") as MeshInstance3D
	if is_instance_valid(led_mi) and led_mi.mesh is SphereMesh:
		radius = (led_mi.mesh as SphereMesh).radius
	_check(radius <= 0.02, "BombEntity LED sphere radius <= 0.02 (got %.4f)" % radius)
	be.queue_free()
	await process_frame

func _check_point_physics_clear(sp: PhysicsDirectSpaceState3D, cap: CapsuleShape3D, pt: Vector3, lbl: String) -> void:
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = cap
	sq.transform = Transform3D(Basis.IDENTITY, pt + Vector3(0.0, 0.92, 0.0))
	sq.collision_mask = 1
	var cap_hits: Array[Dictionary] = sp.intersect_shape(sq, 2)
	_check(cap_hits.is_empty(), lbl + " capsule clear (hits=%d)" % cap_hits.size())

	var fq := PhysicsRayQueryParameters3D.create(pt + Vector3(0.0, 1.0, 0.0), pt - Vector3(0.0, 1.2, 0.0))
	fq.collision_mask = 1
	var fh: Dictionary = sp.intersect_ray(fq)
	_check(not fh.is_empty(), lbl + " hits solid floor")

	var max_r: float = 0.0
	var origin_r: Vector3 = pt + Vector3(0.0, 1.0, 0.0)
	for d4 in [Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, -1.0)]:
		var wq := PhysicsRayQueryParameters3D.create(origin_r, origin_r + d4 * 5.0)
		wq.collision_mask = 1
		var wh: Dictionary = sp.intersect_ray(wq)
		var dist_r: float = 5.0 if wh.is_empty() else origin_r.distance_to(wh["position"] as Vector3)
		max_r = maxf(max_r, dist_r)
	_check(max_r >= 2.5, lbl + " not trapped in box/container (max_r=%.2f)" % max_r)

func _check_map_spawn_points(m: Node3D, label: String) -> void:
	await _wait_nav_sync(m)
	var nav_map: RID = m.get_world_3d().navigation_map
	var sp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var map_bounds: Rect2 = m.get("map_bounds") as Rect2
	var bounds_pad: Rect2 = map_bounds.grow(2.0)
	var geometry_root: Node3D = m.get("geometry_root") as Node3D
	var decor_root: Node3D = m.get("decor_root") as Node3D
	for side_name in ["West", "East", "North", "South"]:
		var boundary: StaticBody3D = geometry_root.get_node_or_null("PlayBoundary_" + side_name) as StaticBody3D if is_instance_valid(geometry_root) else null
		_check(is_instance_valid(boundary), label + " " + str(side_name) + " perimeter collider exists")
		if is_instance_valid(boundary):
			_check(boundary.get_node_or_null("CollisionShape3D") is CollisionShape3D, label + " " + str(side_name) + " perimeter collision shape exists")
		var boundary_visual: MeshInstance3D = decor_root.get_node_or_null("PlayBoundaryVisual_" + side_name) as MeshInstance3D if is_instance_valid(decor_root) else null
		_check(is_instance_valid(boundary_visual), label + " " + str(side_name) + " visible perimeter marker exists")
	var alpha_raw: Array = m.get("alpha_spawns") as Array
	var bravo_raw: Array = m.get("bravo_spawns") as Array

	var anchor: Vector3 = m.call("_get_spawn_anchor", nav_map) as Vector3
	_check(anchor != Vector3.INF and NavigationServer3D.map_get_closest_point_owner(nav_map, anchor).is_valid(), label + " has navigation anchor")

	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.72

	# Audit every authored spawn coordinate directly (capsule, floor, anti-container 4-ray, bounds)
	_check(alpha_raw.size() >= 5, label + " authored alpha_spawns >= 5")
	_check(bravo_raw.size() >= 5, label + " authored bravo_spawns >= 5")
	for i in range(alpha_raw.size()):
		var apt: Vector3 = alpha_raw[i] as Vector3
		_check(bounds_pad.has_point(Vector2(apt.x, apt.z)), label + " authored CT[%d] inside bounds" % i)
		_check_point_physics_clear(sp, cap, apt, label + " authored CT[%d]" % i)
	for i in range(bravo_raw.size()):
		var bpt: Vector3 = bravo_raw[i] as Vector3
		_check(bounds_pad.has_point(Vector2(bpt.x, bpt.z)), label + " authored T[%d] inside bounds" % i)
		_check_point_physics_clear(sp, cap, bpt, label + " authored T[%d]" % i)

	# Audit bombsites: floor/capsule/anti-trap + NavMesh + route to map anchor
	var sites: Dictionary = m.call("get_bombsite_positions") as Dictionary
	var site_keys: Array = sites.keys()
	var site_floors: Dictionary = {}
	for site_key in site_keys:
		var site_pos: Vector3 = sites[site_key] as Vector3
		var slbl: String = label + " site " + str(site_key)
		_check(bounds_pad.has_point(Vector2(site_pos.x, site_pos.z)), slbl + " inside bounds")
		_check_point_physics_clear(sp, cap, site_pos, slbl)
		var site_floor: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, site_pos + Vector3.UP * 0.4)
		site_floors[site_key] = site_floor
		_check(NavigationServer3D.map_get_closest_point_owner(nav_map, site_floor).is_valid(), slbl + " is on playable NavMesh")
		_check(Vector2(site_floor.x - site_pos.x, site_floor.z - site_pos.z).length() <= 1.5 and absf(site_floor.y - site_pos.y) <= 1.0, slbl + " is near walkable floor")
		if anchor != Vector3.INF:
			var spath: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, site_floor, anchor, true)
			_check(not spath.is_empty() and spath[spath.size() - 1].distance_to(anchor) <= 1.5, slbl + " route connects to anchor")
	if sites.size() == 2:
		_check((sites["A"] as Vector3).distance_to(sites["B"] as Vector3) >= 8.0, label + " A/B sites are distinct")

	# Audit resolved runtime spawns returned by MapBuilder.get_spawns()
	var team_centers: Array[Vector2] = []
	var team_nav0: Array[Vector3] = []
	for team_i in [0, 1]:
		var spawns: Array = m.call("get_spawns", team_i, 5) as Array
		var raw_src: Array = alpha_raw if team_i == 0 else bravo_raw
		_check(spawns.size() == 5, label + " team %d returns five spawn points" % team_i)
		var team_center := Vector2.ZERO
		for spawn_pos_v in spawns:
			var sp_v: Vector3 = spawn_pos_v as Vector3
			team_center += Vector2(sp_v.x, sp_v.z)
		team_centers.append(team_center / float(maxi(spawns.size(), 1)))
		for i in range(spawns.size()):
			var p: Vector3 = spawns[i] as Vector3
			var raw_p: Vector3 = raw_src[i % raw_src.size()] as Vector3
			_check(map_bounds.grow(-0.75).has_point(Vector2(p.x, p.z)), label + " team %d spawn %d inside playable bounds" % [team_i, i])
			_check(Vector2(p.x - raw_p.x, p.z - raw_p.z).length() <= 1.2 and absf(p.y - raw_p.y) <= 0.8, label + " team %d spawn %d stayed near authored pos" % [team_i, i])
			var nearest: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, p - Vector3.UP * 0.08)
			if i == 0:
				team_nav0.append(nearest)
			_check(NavigationServer3D.map_get_closest_point_owner(nav_map, nearest).is_valid(), label + " team %d spawn %d on NavMesh" % [team_i, i])
			_check(Vector2(nearest.x - p.x, nearest.z - p.z).length() <= 0.25, label + " team %d spawn %d grounded" % [team_i, i])
			_check(bool(m.call("_spawn_has_clearance", p - Vector3.UP * 0.08)), label + " team %d spawn %d has standing clearance" % [team_i, i])
			if anchor != Vector3.INF:
				var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, nearest, anchor, true)
				_check(not path.is_empty() and path[path.size() - 1].distance_to(anchor) <= 1.5, label + " team %d spawn %d connected to map" % [team_i, i])
			if i > 0:
				var prev_p: Vector3 = spawns[i - 1] as Vector3
				_check(Vector2(prev_p.x - p.x, prev_p.z - p.z).length() >= 0.85, label + " team %d spawns do not overlap" % team_i)
	_check(team_centers[0].distance_to(team_centers[1]) >= 6.0, label + " CT/T spawn regions remain separated")

	# Verify mutual reachability: CT0 <-> T0 and both teams <-> every bombsite
	if team_nav0.size() == 2:
		var ct0_nav: Vector3 = team_nav0[0]
		var t0_nav: Vector3 = team_nav0[1]
		var ct_valid: bool = NavigationServer3D.map_get_closest_point_owner(nav_map, ct0_nav).is_valid()
		var t_valid: bool = NavigationServer3D.map_get_closest_point_owner(nav_map, t0_nav).is_valid()
		_check(ct_valid and t_valid, label + " CT0/T0 NavMesh owners valid")
		if ct_valid and t_valid:
			var ct_to_t: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, ct0_nav, t0_nav, true)
			_check(not ct_to_t.is_empty() and ct_to_t[ct_to_t.size() - 1].distance_to(t0_nav) <= 1.5, label + " CT0 route reaches T0")
			for sf_key in site_floors.keys():
				var sf_pos: Vector3 = site_floors[sf_key] as Vector3
				if NavigationServer3D.map_get_closest_point_owner(nav_map, sf_pos).is_valid():
					var ct_to_s: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, ct0_nav, sf_pos, true)
					var t_to_s: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, t0_nav, sf_pos, true)
					_check(not ct_to_s.is_empty() and ct_to_s[ct_to_s.size() - 1].distance_to(sf_pos) <= 1.5, label + " CT0 route reaches site " + str(sf_key))
					_check(not t_to_s.is_empty() and t_to_s[t_to_s.size() - 1].distance_to(sf_pos) <= 1.5, label + " T0 route reaches site " + str(sf_key))

	var mid: String = str(m.get("map_id"))
	if mid == "sandstone" and sites.size() == 2:
		var sa: Vector3 = sites["A"] as Vector3
		var sb: Vector3 = sites["B"] as Vector3
		var ct0_ss: Vector3 = alpha_raw[0] as Vector3
		var t0_ss: Vector3 = bravo_raw[0] as Vector3
		_check(ct0_ss.x < -30.0 and ct0_ss.y > 1.5, "sandstone CT spawn on elevated West terrace")
		_check(t0_ss.x > 36.0 and absf(t0_ss.z) < 8.0, "sandstone T spawn in East protruding courtyard")
		_check(sa.x < -14.0 and sa.z > 16.0, "sandstone site A in SW Apartments/Fountain courtyard")
		_check(sb.x < -6.0 and sb.z < -20.0, "sandstone site B in NW Skull Crate courtyard")
		_check(str(m.call("get_callout_name", sa)) == "A BÖLGESİ", "sandstone site A callout")
		_check(str(m.call("get_callout_name", sb)) == "B BÖLGESİ", "sandstone site B callout")
		_check(str(m.call("get_callout_name", ct0_ss)) == "CT ÜSSÜ", "sandstone CT callout")
		_check(str(m.call("get_callout_name", t0_ss)) == "T BAŞLANGIÇ", "sandstone T callout")
		if nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > 0:
			var ct_n: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, ct0_ss + Vector3.UP * 0.35)
			var t_n: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, t0_ss + Vector3.UP * 0.35)
			var a_n: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, sa + Vector3.UP * 0.35)
			var b_n: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, sb + Vector3.UP * 0.35)
			var len_fn := func(pts: PackedVector3Array) -> float:
				var acc: float = 0.0
				for pi in range(1, pts.size()):
					acc += pts[pi - 1].distance_to(pts[pi])
				return acc
			var ct_a_d: float = float(len_fn.call(NavigationServer3D.map_get_path(nav_map, ct_n, a_n, true)))
			var t_a_d: float = float(len_fn.call(NavigationServer3D.map_get_path(nav_map, t_n, a_n, true)))
			var ct_b_d: float = float(len_fn.call(NavigationServer3D.map_get_path(nav_map, ct_n, b_n, true)))
			var t_b_d: float = float(len_fn.call(NavigationServer3D.map_get_path(nav_map, t_n, b_n, true)))
			_check(ct_a_d > 0.0 and ct_a_d < t_a_d, "sandstone CT reaches Site A before T (%.1f < %.1f)" % [ct_a_d, t_a_d])
			_check(ct_b_d > 0.0 and ct_b_d < t_b_d, "sandstone CT reaches Site B before T (%.1f < %.1f)" % [ct_b_d, t_b_d])
	elif mid == "sakura" and sites.size() == 2:
		var sa_sk: Vector3 = sites["A"] as Vector3
		var sb_sk: Vector3 = sites["B"] as Vector3
		var ct0_sk: Vector3 = alpha_raw[0] as Vector3
		_check(ct0_sk.x > 10.0, "sakura CT spawn in NE quadrant")
		_check(sb_sk.x > 25.0 and sb_sk.z > 10.0, "sakura site B in East Stone Garden")
		_check(str(m.call("get_callout_name", sa_sk)) == "A BÖLGESİ", "sakura site A callout")
		_check(str(m.call("get_callout_name", sb_sk)).begins_with("B BÖLGESİ"), "sakura site B callout")
		_check(str(m.call("get_callout_name", ct0_sk)) == "CT BAŞLANGIÇ", "sakura CT callout")
		_check(str(m.call("get_callout_name", bravo_raw[0] as Vector3)) == "T BAŞLANGIÇ", "sakura T callout")

	if mid == "stornig":
		var fence_body: StaticBody3D = geometry_root.get_node_or_null("stornig_Cutout_Fence_MAT_BaseColor_Body") as StaticBody3D if is_instance_valid(geometry_root) else null
		_check(is_instance_valid(fence_body), "stornig alpha-masked wire fence has collision")

	if mid == "polygon":
		_check(map_bounds.has_point(Vector2(30.0, 46.5)), "polygon playable bounds include the far target lane")

	if mid == "polygon" and not alpha_raw.is_empty() and not bravo_raw.is_empty():
		var eye_p: Vector3 = (alpha_raw[0] as Vector3) + Vector3(0.0, 1.4, 0.0)
		var tgt_p: Vector3 = (bravo_raw[0] as Vector3) + Vector3(0.0, 1.3, 0.0)
		var los_q := PhysicsRayQueryParameters3D.create(eye_p, tgt_p)
		los_q.collision_mask = 1
		var los_h: Dictionary = sp.intersect_ray(los_q)
		_check(los_h.is_empty(), "polygon shooter->target LOS clear")

func _check_imported_map(map_id: String, min_walls: int) -> void:
	var m: Node3D = _im_scr.new(map_id) as Node3D
	root.add_child(m)
	await process_frame
	var walls: Array = m.get("radar_walls") as Array
	_check(walls.size() >= min_walls, map_id + " radar walls >= %d (got %d)" % [min_walls, walls.size()])
	var callout: String = str(m.call("get_callout_name", Vector3.ZERO))
	_check(not callout.is_empty(), map_id + " callout non-empty")
	var poly_count: int = 0
	var nr: NavigationRegion3D = m.get("nav_region") as NavigationRegion3D
	if is_instance_valid(nr) and nr.navigation_mesh != null:
		poly_count = nr.navigation_mesh.get_polygon_count()
	_check(poly_count > 0, map_id + " NavMesh polygons > 0 (got %d)" % poly_count)
	await _check_map_spawn_points(m, map_id)
	m.queue_free()
	await process_frame

func _make_box_body(parent: Node3D, pos: Vector3, size: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 1
	sb.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	sb.add_child(cs)
	parent.add_child(sb)
	return sb

func _check_stair_climbing() -> void:
	var rig := Node3D.new()
	rig.name = "StairTestRig"
	rig.position = Vector3(0.0, 200.0, 0.0) # isolated from stray nodes
	root.add_child(rig)
	_make_box_body(rig, Vector3(0.0, -0.2, 0.0), Vector3(12.0, 0.4, 6.0))
	# 4-step staircase (0.22m rise, 0.45m tread depth reaching Y=0.88m)
	for i in range(4):
		var h: float = 0.22 * float(i + 1)
		var zc: float = -1.0 - 0.45 * float(i)
		_make_box_body(rig, Vector3(0.0, h * 0.5, zc), Vector3(4.0, h, 0.45))
	# Top landing platform covering Z=-2.55..-9.65 so 90-frame walk (7.5m) stays on the 0.88m deck
	_make_box_body(rig, Vector3(0.0, 0.44, -6.10), Vector3(4.0, 0.88, 7.1))
	# Also verify a single 0.38m high step on a parallel lane (x=3.5)
	_make_box_body(rig, Vector3(3.5, 0.19, -1.2), Vector3(2.0, 0.38, 1.8))

	await physics_frame
	await physics_frame

	var p: CharacterBody3D = _pc_scr.new() as CharacterBody3D
	p.set_physics_process(false)
	p.set_process(false)
	rig.add_child(p)
	p.global_position = rig.global_position + Vector3(0.0, 0.05, 0.2)
	await physics_frame
	for _s in range(90):
		var dt_p: float = maxf(p.get_physics_process_delta_time(), 1.0 / 60.0)
		if not p.is_on_floor():
			p.velocity.y -= 18.0 * dt_p
		else:
			p.velocity.y = maxf(p.velocity.y, 0.0)
		p.velocity.x = 0.0
		p.velocity.z = -5.0
		p.call("_move_and_step", dt_p, 0.48)
		await physics_frame
		if (p.global_position.z - rig.global_position.z) < -4.2:
			break
	var p_rise: float = p.global_position.y - rig.global_position.y
	_check(p_rise > 0.75 and p_rise < 1.15, "Player climbs stairs without jump onto deck (y=%.2f)" % p_rise)
	p.queue_free()

	var bot: CharacterBody3D = _cb_scr.new() as CharacterBody3D
	bot.set_physics_process(false)
	bot.set_process(false)
	rig.add_child(bot)
	bot.global_position = rig.global_position + Vector3(0.0, 0.05, 0.2)
	await physics_frame
	for _s in range(90):
		var dt_b: float = maxf(bot.get_physics_process_delta_time(), 1.0 / 60.0)
		if not bot.is_on_floor():
			bot.velocity.y -= 18.0 * dt_b
		else:
			bot.velocity.y = maxf(bot.velocity.y, 0.0)
		bot.velocity.x = 0.0
		bot.velocity.z = -5.0
		bot.call("_move_and_step", dt_b, 0.48)
		await physics_frame
		if (bot.global_position.z - rig.global_position.z) < -4.2:
			break
	var b_rise: float = bot.global_position.y - rig.global_position.y
	_check(b_rise > 0.75 and b_rise < 1.15, "CombatBot climbs stairs without jump onto deck (y=%.2f)" % b_rise)
	bot.queue_free()

	rig.queue_free()
	await process_frame

func _check_bot_parkour_and_crouch() -> void:
	var rig := Node3D.new()
	rig.name = "BotParkourTestRig"
	rig.position = Vector3(0.0, 260.0, 0.0)
	root.add_child(rig)
	_make_box_body(rig, Vector3(2.5, -0.2, -1.8), Vector3(14.0, 0.4, 12.0))
	# Subtest A: low ceiling leaving 1.22m vertical gap (blocks 1.76m stand, fits 1.05m crouch)
	_make_box_body(rig, Vector3(0.0, 1.47, -2.1), Vector3(4.0, 0.50, 1.8))
	# Subtest B: waist-high 0.82m platform on parallel lane x=5.0 (taller than 0.48m auto-step)
	_make_box_body(rig, Vector3(5.0, 0.41, -2.8), Vector3(4.0, 0.82, 3.4))

	await physics_frame
	await physics_frame

	var bot_c: CharacterBody3D = _cb_scr.new() as CharacterBody3D
	bot_c.set_physics_process(false)
	bot_c.set_process(false)
	rig.add_child(bot_c)
	bot_c.global_position = rig.global_position + Vector3(0.0, 0.05, 0.4)
	await physics_frame
	var min_cap_h: float = 9.0
	var cap_c: CapsuleShape3D = bot_c.get("_cap_shape") as CapsuleShape3D
	for _sc in range(150):
		var dt_c: float = maxf(bot_c.get_physics_process_delta_time(), 1.0 / 60.0)
		if not bot_c.is_on_floor():
			bot_c.velocity.y -= 20.0 * dt_c
		bot_c.call("_probe_traversal_obstacles", Vector3.FORWARD, 4.5)
		var cb_c: float = float(bot_c.get("_crouch_blend"))
		var spd_c: float = 4.5 * (0.76 if cb_c > 0.55 else 1.0)
		bot_c.velocity.x = 0.0
		bot_c.velocity.z = -spd_c
		bot_c.call("_sync_crouch_state", dt_c, false)
		bot_c.call("_move_and_step", dt_c, 0.48)
		if is_instance_valid(cap_c):
			min_cap_h = minf(min_cap_h, cap_c.height)
		await physics_frame
		if (bot_c.global_position.z - rig.global_position.z) < -4.4 and is_instance_valid(cap_c) and cap_c.height >= 1.68:
			break
	var local_zc: float = bot_c.global_position.z - rig.global_position.z
	var final_cap_h: float = cap_c.height if is_instance_valid(cap_c) else 0.0
	_check(min_cap_h <= 1.08 and local_zc < -3.4 and final_cap_h >= 1.68, "CombatBot crouches under 1.22m ceiling and stands up clear (minH=%.2f z=%.2f endH=%.2f)" % [min_cap_h, local_zc, final_cap_h])
	bot_c.queue_free()

	var bot_j: CharacterBody3D = _cb_scr.new() as CharacterBody3D
	bot_j.set_physics_process(false)
	bot_j.set_process(false)
	rig.add_child(bot_j)
	bot_j.global_position = rig.global_position + Vector3(5.0, 0.05, 0.4)
	await physics_frame
	var max_local_y: float = 0.0
	for _sj in range(110):
		var dt_j: float = maxf(bot_j.get_physics_process_delta_time(), 1.0 / 60.0)
		if not bot_j.is_on_floor():
			bot_j.velocity.y -= 20.0 * dt_j
		bot_j.call("_probe_traversal_obstacles", Vector3.FORWARD, 4.5)
		if bot_j.is_on_floor() and bot_j.velocity.y <= 0.25:
			bot_j.velocity.x = 0.0
			bot_j.velocity.z = -4.5
		bot_j.call("_sync_crouch_state", dt_j, false)
		bot_j.call("_move_and_step", dt_j, 0.48)
		max_local_y = maxf(max_local_y, bot_j.global_position.y - rig.global_position.y)
		await physics_frame
		if (bot_j.global_position.z - rig.global_position.z) < -3.2 and (bot_j.global_position.y - rig.global_position.y) >= 0.78:
			break
	var final_local_z: float = bot_j.global_position.z - rig.global_position.z
	var final_local_y: float = bot_j.global_position.y - rig.global_position.y
	_check(max_local_y >= 0.80 and final_local_z < -2.4 and final_local_y >= 0.78, "CombatBot vault-jumps onto 0.82m platform (maxY=%.2f endZ=%.2f endY=%.2f)" % [max_local_y, final_local_z, final_local_y])
	bot_j.queue_free()

	rig.queue_free()
	await process_frame

func _count_team_members(mm: Node, team_i: int) -> int:
	var n: int = 0
	var p: Node = mm.get("player") as Node
	if is_instance_valid(p) and int(p.get("team")) == team_i:
		n += 1
	var bots: Array = mm.get("bots") as Array
	for b in bots:
		if is_instance_valid(b) and int((b as Node).get("team")) == team_i:
			n += 1
	return n

func _run() -> void:
	var wdb: Node = root.get_node_or_null("WeaponDB")
	var audio: Node = root.get_node_or_null("AudioManager")
	var gs: Node = root.get_node_or_null("GameSettings")
	var pd: Node = root.get_node_or_null("ProfileData")
	_check(wdb != null and audio != null and gs != null and pd != null, "All 4 autoloads registered")
	if wdb == null or audio == null or gs == null or pd == null:
		_done = true
		quit(1)
		return

	# Load scripts dynamically after autoloads are registered (prevents SceneTree -s parse errors)
	_be_scr = load("res://scripts/gameplay/bomb_entity.gd") as GDScript
	_im_scr = load("res://scripts/maps/imported_map.gd") as GDScript
	_mm_scr = load("res://scripts/gameplay/match_manager.gd") as GDScript
	_pc_scr = load("res://scripts/player/player_controller.gd") as GDScript
	_cb_scr = load("res://scripts/ai/combat_bot.gd") as GDScript
	_tc_scr = load("res://scripts/ui/touch_controls.gd") as GDScript
	_mb_scr = load("res://scripts/maps/map_builder.gd") as GDScript
	_check(_be_scr != null and _im_scr != null and _mm_scr != null and _pc_scr != null and _cb_scr != null and _tc_scr != null and _mb_scr != null, "Core gameplay scripts load cleanly")
	var loading_script: GDScript = load("res://scripts/ui/loading_screen.gd") as GDScript
	_check(loading_script != null and ResourceLoader.exists("res://scenes/loading.tscn"), "Custom match loading screen scene and script exist")
	var warmup_paths: Array = _mm_scr.call("get_match_warmup_paths", "sandstone")
	var warmup_assets_valid: bool = warmup_paths.size() >= 20 and warmup_paths.has("res://assets/maps/sandstone.glb") and warmup_paths.has("res://assets/weapons/ak47.glb") and warmup_paths.has("res://assets/characters/alpha_swat.glb") and warmup_paths.has("res://assets/characters/fps_arms_ct.glb")
	for warm_path in warmup_paths:
		if not ResourceLoader.exists(str(warm_path)):
			warmup_assets_valid = false
	_check(warmup_assets_valid, "Match warmup includes all required map, character, arm and weapon GLBs")
	_check(ResourceLoader.exists("res://assets/icons/boot_splash.png"), "Custom STRIKE FLAME boot splash asset exists")
	_check(str(ProjectSettings.get_setting("application/boot_splash/image", "")) == "res://assets/icons/boot_splash.png", "Godot boot splash uses the STRIKE FLAME branding")

	# Match rules and combat-state regression checks.
	var rules_probe: Node = _mm_scr.new() as Node
	rules_probe.set("mode", "5v5")
	_check(int(rules_probe.call("_half_round")) == 12, "5v5 MR12 switches sides after 12 rounds")
	_check(int(rules_probe.call("_win_score")) == 13, "5v5 MR12 is first to 13 rounds")
	_check(bool(_mm_scr.call("should_keep_player_gear", true, false, false, false)), "Surviving players retain purchased weapons between normal rounds")
	_check(not bool(_mm_scr.call("should_keep_player_gear", false, false, false, false)), "Eliminated players restart the next round with their team pistol")
	_check(not bool(_mm_scr.call("should_keep_player_gear", true, false, true, false)), "Pistol rounds reset purchased primary weapons")
	_check(not bool(_mm_scr.call("should_keep_player_gear", true, false, false, true)), "Halftime resets player gear after side swap")
	rules_probe.set("mode", "2v2")
	_check(int(rules_probe.call("_half_round")) == 4, "2v2 MR8 switches sides after 4 rounds")
	_check(int(rules_probe.call("_win_score")) == 5, "2v2 MR8 is first to 5 rounds")
	rules_probe.set("mode", "tdm")
	_check(int(rules_probe.call("_win_score")) == 30, "TDM remains first to 30")
	rules_probe.set("state", "LIVE")
	_check(bool(rules_probe.call("can_buy_now")), "TDM allows purchases while LIVE")
	rules_probe.set("state", "MATCH_END")
	_check(not bool(rules_probe.call("can_buy_now")), "TDM closes purchases after match end")
	rules_probe.set("mode", "training")
	rules_probe.set("state", "LIVE")
	_check(bool(rules_probe.call("can_buy_now")), "Training keeps its live buy menu")
	for locked_state in ["TEAM_SELECT", "BUY", "ROUND_END", "MATCH_END"]:
		rules_probe.set("state", str(locked_state))
		_check(bool(rules_probe.call("is_combat_locked")), "Combat locked during " + str(locked_state))
		_check(bool(rules_probe.call("is_buy_frozen")), "Legacy input-freeze API locks " + str(locked_state))
	rules_probe.set("state", "LIVE")
	_check(not bool(rules_probe.call("is_combat_locked")), "Combat enabled during LIVE")
	_check(not bool(rules_probe.call("is_buy_frozen")), "Legacy input-freeze API permits LIVE")
	rules_probe.free()

	# Weapons, icons, and SFX
	var weapons: Dictionary = wdb.get("WEAPONS") as Dictionary
	var sound_paths: Dictionary = audio.get("SOUND_PATHS") as Dictionary
	for wid in weapons:
		var w: Dictionary = weapons[wid] as Dictionary
		_check(ResourceLoader.exists(str(w["model"])), "Weapon GLB exists: " + str(wid))
		_check(ResourceLoader.exists(str(w["icon"])), "Weapon SVG exists: " + str(wid))
		_check(sound_paths.has(str(w["sfx"])), "Weapon SFX registered: " + str(wid))

	# Tactical movement tuning: preserve weapon speed tiers while reducing
	# the previous oversized traversal speed and excessive air steering.
	var rifle_speed: float = float(_pc_scr.call("get_effective_move_speed", weapons["ak47"]))
	var knife_speed: float = float(_pc_scr.call("get_effective_move_speed", weapons["knife"]))
	var walk_speed: float = float(_pc_scr.call("get_effective_move_speed", weapons["ak47"], true))
	var crouch_speed: float = float(_pc_scr.call("get_effective_move_speed", weapons["ak47"], false, true))
	_check(rifle_speed < 4.7 and rifle_speed > 4.3, "AK movement speed tuned to tactical pace (%.2f m/s)" % rifle_speed)
	_check(knife_speed > rifle_speed and knife_speed < 5.8, "Knife retains a controlled movement advantage (%.2f m/s)" % knife_speed)
	_check(walk_speed < rifle_speed and crouch_speed < rifle_speed, "Walk and crouch remain slower than rifle movement")
	_check(float(_pc_scr.get("AIR_ACCELERATION")) < float(_pc_scr.get("GROUND_ACCELERATION")), "Air steering is weaker than grounded counter-strafe acceleration")
	var gyro_delta: Vector2 = _pc_scr.call("compute_gyro_look_delta", Vector3(0.5, -0.25, 0.0), 2.0, false) as Vector2
	_check(is_equal_approx(gyro_delta.x, -0.5) and is_equal_approx(gyro_delta.y, 1.0), "Gyroscope maps sensor axes into expected FPS look direction")
	var scoped_gyro_delta: Vector2 = _pc_scr.call("compute_gyro_look_delta", Vector3(0.5, -0.25, 0.0), 2.0, true) as Vector2
	_check(is_equal_approx(scoped_gyro_delta.x, -0.275) and is_equal_approx(scoped_gyro_delta.y, 0.55), "Gyroscope sensitivity is reduced while scoped")
	var assist_near: Vector2 = _pc_scr.call("compute_aim_assist_factor", 0.997, 12.0) as Vector2
	var assist_edge: Vector2 = _pc_scr.call("compute_aim_assist_factor", 0.980, 18.0) as Vector2
	var assist_outside: Vector2 = _pc_scr.call("compute_aim_assist_factor", 0.90, 12.0) as Vector2
	var assist_blocked: Vector2 = _pc_scr.call("compute_aim_assist_factor", 0.997, 12.0, false) as Vector2
	_check(assist_near.x < 1.0 and assist_near.y > 0.0, "Aim assist magnetism only activates inside the tight target cone")
	_check(assist_edge.x < 1.0 and assist_edge.y == 0.0, "Aim assist slowdown works without pulling at the cone edge")
	_check(assist_outside == Vector2.ONE, "Aim assist does not affect targets outside its cone")
	_check(assist_blocked == Vector2.ONE, "Aim assist never slows or pulls toward enemies hidden behind world geometry")
	var smoke_crosses: bool = bool(_cb_scr.call("segment_intersects_smoke", Vector3(0, 1, 0), Vector3(0, 1, 10), Vector3(0, 1, 5), 2.0))
	var smoke_misses: bool = bool(_cb_scr.call("segment_intersects_smoke", Vector3(0, 1, 0), Vector3(0, 1, 10), Vector3(5, 1, 5), 2.0))
	var smoke_endpoint: bool = bool(_cb_scr.call("segment_intersects_smoke", Vector3.ZERO, Vector3.ZERO, Vector3(0.5, 0, 0), 1.0))
	_check(smoke_crosses and not smoke_misses and smoke_endpoint, "Bot vision is blocked only when the sight segment intersects a smoke volume, including degenerate segments")
	_check(bool(_cb_scr.call("should_investigate_alert", 1.0, 6.0)) and not bool(_cb_scr.call("should_investigate_alert", 1.0, 1.5)), "Bots investigate recent enemy callouts then stop at the last-known position")
	var normal_target_score: float = float(_cb_scr.call("compute_target_score", 10.0, 0.98, false, false))
	var objective_target_score: float = float(_cb_scr.call("compute_target_score", 14.0, 0.96, false, true))
	var retained_target_score: float = float(_cb_scr.call("compute_target_score", 10.0, 0.98, true, false))
	var focused_target_score: float = float(_cb_scr.call("compute_target_score", 14.0, 0.96, false, false, 2))
	var unfocused_target_score: float = float(_cb_scr.call("compute_target_score", 14.0, 0.96, false, false))
	_check(focused_target_score < unfocused_target_score, "Bots prioritize a teammate's active target to coordinate focus fire")
	_check(objective_target_score < normal_target_score, "Bots prioritize enemies carrying or interacting with the objective")
	_check(retained_target_score < normal_target_score, "Bots avoid unnecessary target switching when threat levels are similar")
	var stationary_spread: float = float(_cb_scr.call("compute_bot_shot_spread", 1, 18.0, 0.0, 0.0))
	var moving_spread: float = float(_cb_scr.call("compute_bot_shot_spread", 1, 18.0, 4.4, 0.0))
	var crouched_spread: float = float(_cb_scr.call("compute_bot_shot_spread", 1, 18.0, 0.0, 1.0))
	_check(moving_spread > stationary_spread and crouched_spread < stationary_spread, "Bot fire accuracy reflects movement and crouched stance")
	_check(bool(_cb_scr.call("should_seek_combat_cover", 35, 12.0, false, false)), "Wounded bots seek cover when an enemy is nearby")
	_check(not bool(_cb_scr.call("should_seek_combat_cover", 80, 12.0, false, false)), "Healthy bots do not abandon a fight to seek cover")
	_check(not bool(_cb_scr.call("should_seek_combat_cover", 35, 12.0, true, false)), "C4 carriers do not abandon the objective to seek cover")
	_check(not bool(_cb_scr.call("should_seek_combat_cover", 35, 12.0, false, true)), "Defusers are not diverted by cover-seeking behavior")
	_check(bool(_cb_scr.call("should_flank_enemy", 1, 20.0, 1, 90, false, false, false)), "Odd squad slots flank medium-range threats")
	_check(not bool(_cb_scr.call("should_flank_enemy", 0, 20.0, 1, 90, false, false, false)), "Entry bots stay on the direct assault lane")
	_check(not bool(_cb_scr.call("should_flank_enemy", 1, 20.0, 1, 30, false, false, false)), "Wounded bots use cover instead of flanking")
	_check(not bool(_cb_scr.call("should_flank_enemy", 1, 20.0, 1, 90, true, false, false)), "C4 carriers stay on the objective route")
	_check(bool(_cb_scr.call("should_throw_tactical_grenade", 1, 16.0, 0.02, 10.0, true)), "Bots use tactical grenades against visible mid-range threats")
	_check(not bool(_cb_scr.call("should_throw_tactical_grenade", 1, 16.0, 0.02, 4.0, true)), "Bots hold grenades when a teammate is near the blast target")
	_check(not bool(_cb_scr.call("should_throw_tactical_grenade", 1, 16.0, 0.02, 10.0, false)), "Bots do not throw tactical grenades without target line of sight")
	_check(not bool(_cb_scr.call("should_throw_tactical_grenade", 0, 16.0, 0.01, 10.0, true)), "Easy bots conserve tactical grenades")
	var flank_a: Vector3 = _cb_scr.call("compute_flank_goal", Vector3(10.0, 0.0, 10.0), Vector3.ZERO, 1) as Vector3
	var flank_b: Vector3 = _cb_scr.call("compute_flank_goal", Vector3(10.0, 0.0, 10.0), Vector3.ZERO, 3) as Vector3
	_check(Vector2(flank_a.x - flank_b.x, flank_a.z - flank_b.z).length() > 8.5, "Flank roles select opposite lateral approach lanes")
	var carrier_left: Vector3 = _cb_scr.call("compute_carrier_support_offset", 0, Vector3(0.0, 0.0, -1.0)) as Vector3
	var carrier_right: Vector3 = _cb_scr.call("compute_carrier_support_offset", 1, Vector3(0.0, 0.0, -1.0)) as Vector3
	_check(carrier_left.distance_to(carrier_right) > 4.5 and carrier_left.z > 0.0 and carrier_right.z > 0.0, "Carrier support bots form a spaced trailing line")
	var site_choice: String = str(_cb_scr.call("select_nearest_site", {"A": Vector3(0.0, 0.0, 0.0), "B": Vector3(10.0, 0.0, 10.0)}, Vector3(8.5, 0.0, 9.0), "A"))
	_check(site_choice == "B", "Support formation follows the carrier's nearest bombsite")
	var fallback_site: String = str(_cb_scr.call("select_nearest_site", {}, Vector3.ZERO, "A"))
	_check(fallback_site == "", "Nearest-site selection safely handles maps without bombsite data")
	var player_followed: bool = false
	for slot_i in range(4):
		if bool(_cb_scr.call("should_follow_bomb_carrier", true, slot_i, -1, "A", "A", 20.0)):
			player_followed = true
	_check(not player_followed, "Bots never stalk human player carrying C4 on Terrorist side")
	_check(bool(_cb_scr.call("should_follow_bomb_carrier", false, 1, 0, "A", "A", 18.0)) and not bool(_cb_scr.call("should_follow_bomb_carrier", false, 1, 0, "A", "A", 8.0)) and not bool(_cb_scr.call("should_follow_bomb_carrier", false, 1, 0, "B", "A", 18.0)), "Bot C4 escort is limited to one matching teammate while far from site")
	_check(bool(_cb_scr.call("should_crouch_for_passage", true, false)) and not bool(_cb_scr.call("should_crouch_for_passage", true, true)) and not bool(_cb_scr.call("should_crouch_for_passage", false, false)), "Bots crouch only for low-ceiling passages blocked above and clear below")
	_check(bool(_cb_scr.call("should_jump_for_obstacle", true, 0.0, true, true, true, true)) and not bool(_cb_scr.call("should_jump_for_obstacle", true, 0.4, true, true, true, true)) and not bool(_cb_scr.call("should_jump_for_obstacle", true, 0.0, true, true, false, true)) and not bool(_cb_scr.call("should_jump_for_obstacle", true, 0.0, true, true, true, false)), "Bots vault-jump only when grounded, off cooldown, clear overhead, and with valid landing")
	var roam_p0: Vector3 = _cb_scr.call("compute_patrol_anchor_offset", 0, 0, false) as Vector3
	var roam_p1: Vector3 = _cb_scr.call("compute_patrol_anchor_offset", 0, 1, false) as Vector3
	_check(roam_p0.distance_to(roam_p1) >= 3.0, "Consecutive patrol anchor offsets remain >= 3.0m apart")
	_check(str(_cb_scr.call("choose_locomotion_animation", 0.0, "Walk", "Run", "Idle")) == "Idle", "Bot uses embedded idle animation while stationary")
	_check(str(_cb_scr.call("choose_locomotion_animation", 1.6, "Walk", "Run", "Idle")) == "Walk", "Bot uses embedded walk animation at patrol speed")
	_check(str(_cb_scr.call("choose_locomotion_animation", 3.8, "Walk", "Run", "Idle")) == "Run", "Bot uses embedded run animation at high speed")
	_check(str(_cb_scr.call("choose_locomotion_animation", 0.0, "Walk", "Run", "")) == "", "Bots retain procedural idle fallback when the model has no idle clip")
	_check(str(_cb_scr.call("choose_tactical_grenade", 7.0)) == "molotov", "Bots choose area denial at close range")
	_check(str(_cb_scr.call("choose_tactical_grenade", 12.0)) == "he_grenade", "Bots choose explosive pressure at medium-close range")
	_check(str(_cb_scr.call("choose_tactical_grenade", 18.0)) == "flashbang", "Bots choose flash entry at medium range")
	_check(str(_cb_scr.call("choose_tactical_grenade", 24.0)) == "smoke_grenade", "Bots choose smoke for long-range lane denial")
	_check(is_equal_approx(float(_pc_scr.call("compute_crosshair_bloom", 0.8, 0.6)), 1.4), "Dynamic crosshair combines movement and recent firing bloom")
	var diagonal_velocity: Vector2 = _pc_scr.call("compute_horizontal_velocity", Vector2.ZERO, Vector2(1.0, 1.0), 6.0, 30.0, 1.0) as Vector2
	_check(is_equal_approx(diagonal_velocity.length(), 6.0), "Diagonal player movement is capped to the same speed as straight movement")
	var reverse_velocity: Vector2 = _pc_scr.call("compute_horizontal_velocity", Vector2(6.0, 0.0), Vector2(-1.0, 0.0), 6.0, 30.0, 0.1) as Vector2
	_check(reverse_velocity.x < 6.0 and reverse_velocity.x > 2.9, "Counter-strafe decelerates and reverses through a controlled acceleration limit")
	var released_velocity: Vector2 = _pc_scr.call("compute_horizontal_velocity", Vector2(3.0, 4.0), Vector2.ZERO, 6.0, 30.0, 0.1) as Vector2
	_check(is_equal_approx(released_velocity.length(), 2.0), "Movement release applies consistent vector deceleration")
	var shader_warmup_script: GDScript = load("res://scripts/autoload/shader_warmup.gd") as GDScript
	_check(shader_warmup_script != null and ResourceLoader.exists("res://assets/shaders/frosted_glass.gdshader"), "Shader warm-up script and frosted-glass shader exist")
	if shader_warmup_script != null:
		var shader_warmup_probe: Node = shader_warmup_script.new() as Node
		root.add_child(shader_warmup_probe)
		var viewport_probe := SubViewport.new()
		viewport_probe.size = Vector2i(32, 32)
		shader_warmup_probe.add_child(viewport_probe)
		var texture_consumer: TextureRect = shader_warmup_probe.call("_create_texture_consumer", viewport_probe) as TextureRect
		_check(is_instance_valid(texture_consumer) and texture_consumer.is_inside_tree() and texture_consumer.texture == viewport_probe.get_texture(), "Shader warm-up viewport is connected to a visible texture consumer")
		shader_warmup_probe.queue_free()
		await process_frame

	var wr_test: GDScript = load("res://scripts/player/weapon_rig.gd") as GDScript
	var run_pose: float = float(wr_test.call("compute_sprint_factor", 4.4, false, false, false, false))
	var ads_pose: float = float(wr_test.call("compute_sprint_factor", 4.4, false, true, false, false))
	var crouch_pose: float = float(wr_test.call("compute_sprint_factor", 4.4, false, false, true, false))
	_check(run_pose > 0.0 and ads_pose == 0.0 and crouch_pose == 0.0, "Weapon viewmodel lowers only for unscoped running, not ADS or crouch")
	_check(str(wr_test.call("get_reload_style", "nova")) == "shell", "Nova uses a shell-by-shell reload animation")
	_check(int(wr_test.call("get_shell_reload_count", 4, 1.8)) == 4, "Nova schedules one insertion cycle per missing shell")
	_check(int(wr_test.call("get_shell_reload_count", 12, 4.0)) == 8, "Nova shell insertion count is capped to tube capacity")
	_check(str(wr_test.call("get_reload_style", "ak47")) == "magazine" and str(wr_test.call("get_reload_style", "awp")) == "magazine", "Rifles and sniper rifles retain magazine reload animations")
	var awp_kick: float = float(wr_test.call("compute_recoil_kick_scale", 4.6, false))
	var silenced_kick: float = float(wr_test.call("compute_recoil_kick_scale", 1.15, true))
	_check(awp_kick > silenced_kick, "Viewmodel recoil animation scales from each weapon's recoil data")
	var peek_left: Vector3 = _cb_scr.call("compute_cover_peek_offset", Vector3(0.0, 0.0, -1.0), -1.0, 1.6) as Vector3
	var peek_right: Vector3 = _cb_scr.call("compute_cover_peek_offset", Vector3(0.0, 0.0, -1.0), 1.0, 1.6) as Vector3
	_check(peek_left.distance_to(peek_right) > 3.1 and is_equal_approx(Vector2(peek_left.x, peek_left.z).length(), Vector2(peek_right.x, peek_right.z).length()), "Cover peek candidates are symmetric left/right angles")
	_check(bool(_cb_scr.call("should_start_cover_peek", 0.0, true)) and not bool(_cb_scr.call("should_start_cover_peek", 0.4, true)) and not bool(_cb_scr.call("should_start_cover_peek", 0.0, false)), "Cover peek waits for hold expiry and a confirmed enemy position")
	var fx_script: GDScript = load("res://scripts/gameplay/fx_pool.gd") as GDScript
	_check(fx_script != null, "FXPool script loads for pooled tracer checks")
	if fx_script != null:
		var tracer_short: float = float(fx_script.call("compute_tracer_length", 2.0))
		var tracer_long: float = float(fx_script.call("compute_tracer_length", 40.0))
		var tracer_near_time: float = float(fx_script.call("compute_tracer_duration", 2.0))
		var tracer_far_time: float = float(fx_script.call("compute_tracer_duration", 40.0))
		_check(is_equal_approx(tracer_short, 0.96) and is_equal_approx(tracer_long, 8.8), "Tracer geometry remains distance-scaled and capped")
		_check(tracer_near_time >= 0.038 and tracer_far_time <= 0.11 and tracer_far_time > tracer_near_time, "Tracer travel timing remains in the original visual range")

	# CS2 PBR operator rigs (18 bones + textures)
	_check_rig("res://assets/characters/alpha_swat.glb", "Alpha SAS")
	_check_rig("res://assets/characters/bravo_soldier.glb", "Bravo Phoenix")
	_check_tactical_arms("res://assets/characters/fps_arms_t.glb")

	# Deleted procedural maps must stay removed
	for old_scr in DELETED_MAP_SCRIPTS:
		_check(not FileAccess.file_exists(old_scr), "Deleted procedural map absent: " + old_scr)

	# Current shared props & all 7 imported maps
	for p in EXPECTED_PROPS:
		_check(ResourceLoader.exists("res://assets/props/%s.glb" % p), "Prop GLB exists: " + p)
	for mid in ALL_MAPS:
		_check(ResourceLoader.exists("res://assets/maps/%s.glb" % mid), "Map GLB exists: " + mid)
		_check(FileAccess.file_exists("res://assets/maps/%s_radar.json" % mid), "Map radar JSON exists: " + mid)
		_check(ResourceLoader.exists("res://assets/ui/map_%s.jpg" % mid), "Map preview JPG exists: " + mid)

	# Mode-map categorization
	_check((pd.call("get_maps_for_mode", "5v5") as Array).size() == 2, "5v5 has 2 maps")
	_check((pd.call("get_maps_for_mode", "2v2") as Array).size() == 2, "2v2 has 2 maps")
	_check((pd.call("get_maps_for_mode", "tdm") as Array).size() == 4, "tdm has 4 maps")
	_check((pd.call("get_maps_for_mode", "training") as Array).size() == 1, "training has 1 map")

	await _check_c4_assets()

	# Main Menu boot
	var menu_ps: PackedScene = ResourceLoader.load("res://scenes/main_menu.tscn") as PackedScene
	_check(menu_ps != null, "Main menu scene loads")
	if menu_ps != null:
		var m: Node = menu_ps.instantiate()
		root.add_child(m)
		await process_frame
		await process_frame
		m.queue_free()
		await process_frame

	# 5v5 Match on Sandstone: TEAM_SELECT -> T (1) -> plant -> CT (0) -> buy/helmet/touch/HUD
	pd.set("selected_mode", "5v5")
	pd.set("selected_map", "sandstone")
	var match_ps: PackedScene = ResourceLoader.load("res://scenes/match.tscn") as PackedScene
	_check(match_ps != null, "Match scene loads")
	if match_ps != null:
		var ms: Node = match_ps.instantiate()
		root.add_child(ms)
		var mm: Node = await _wait_match_ready("TEAM_SELECT")
		_check(mm != null, "MatchManager active on sandstone")
		if mm != null:
			_check(str(mm.get("state")) == "TEAM_SELECT", "5v5 starts in TEAM_SELECT")
			var map_node: Node3D = mm.get("map_node") as Node3D
			if is_instance_valid(map_node):
				await _check_map_spawn_points(map_node, "sandstone")
			var player: Node = mm.get("player") as Node
			_check(is_instance_valid(player), "Local player spawned")
			_check(map_node != null and (map_node.get("radar_walls") as Array).size() > 50, "Sandstone radar walls > 50")

			# Choose T • PHOENIX (1)
			mm.call("select_player_team", 1)
			await process_frame
			var bots_t: Array = mm.get("bots") as Array
			_check(str(mm.get("state")) == "BUY", "After T pick state is BUY")
			_check(is_instance_valid(player) and int(player.get("team")) == 1, "Player switched to T (team 1)")
			_check(bots_t.size() == 9, "5v5 spawned 9 bots for T pick (got %d)" % bots_t.size())
			_check(_count_team_members(mm, 0) == 5 and _count_team_members(mm, 1) == 5, "Strict 5v5 balance after T pick")
			_check(str(player.call("active_weapon_id")) == "glock_18", "T pistol round equips glock_18")
			_check(mm.get("bomb_carrier") == player, "Player carries C4 as T")
			var ppos: Vector3 = (player as Node3D).global_position
			_check(ppos.x > 36.0 and absf(ppos.z) < 8.0, "T spawns at Sandstone East courtyard (got %s)" % str(ppos))

			# Bomb plant snaps to floor
			mm.set("state", "LIVE")
			var site_a: Vector3 = map_node.get("site_a") as Vector3
			_check(bool(mm.call("plant_bomb", 1, site_a)), "Bomb planted on site A")
			_check(bool(mm.get("bomb_planted")), "Bomb planted flag true")
			var bpos: Vector3 = mm.get("bomb_pos") as Vector3
			_check(absf(bpos.y - site_a.y) < 0.35, "Planted C4 snapped to floor (dy=%.2f)" % absf(bpos.y - site_a.y))
			_check(bool(mm.call("begin_defuse", 0, true)), "Defuse started with kit")
			mm.call("cancel_defuse", 0)

			# Switch to CT • SAS (0)
			mm.call("select_player_team", 0)
			await process_frame
			var bots_ct: Array = mm.get("bots") as Array
			_check(int(player.get("team")) == 0, "Player switched to CT (team 0)")
			_check(bots_ct.size() == 9, "5v5 spawned 9 bots for CT pick (got %d)" % bots_ct.size())
			_check(_count_team_members(mm, 0) == 5 and _count_team_members(mm, 1) == 5, "Strict 5v5 balance after CT pick")
			var carrier: Node = mm.get("bomb_carrier") as Node
			_check(is_instance_valid(carrier) and carrier.get_script() == _cb_scr and int(carrier.get("team")) == 1, "T bot carries C4 when player is CT")
			if not bots_ct.is_empty():
				var b0: Node = bots_ct[0] as Node
				_check(b0.has_method("get_headshot_height"), "Bot exposes get_headshot_height()")
				var hs_h: float = float(b0.call("get_headshot_height"))
				_check(hs_h >= 0.9 and hs_h <= 1.45, "Bot headshot height in bounds: %.2f" % hs_h)

			# Buy, armor absorption, spray
			mm.set("money", 5000)
			_check(bool(mm.call("buy_weapon", "ak47")), "Bought AK-47 during buy phase")
			_check(str(player.call("active_weapon_id")) == "ak47", "Player equipped AK-47")
			_check(bool(mm.call("buy_gear", "vesthelm")), "Bought armor + helmet")
			_check(bool(player.get("has_helmet")) and int(player.get("armor")) == 100, "Player armor + helmet applied")
			_check(bool(mm.call("buy_gear", "he_grenade")), "Bought HE grenade")
			var hp_before: int = int(player.get("health"))
			player.call("apply_damage", 40, 1, null, true, "ak47")
			var hp_after: int = int(player.get("health"))
			var arm_after: int = int(player.get("armor"))
			_check(hp_after == 69 and arm_after == 95, "AK-47 helmeted HS uses armor_pen=0.775 (hp=%d armor=%d)" % [hp_after, arm_after])
			player.call("grant_spawn_protection", 1.2)
			var protected_hp: int = int(player.get("health"))
			player.call("apply_damage", 35, 1, null, true, "ak47")
			_check(int(player.get("health")) == protected_hp, "Player TDM spawn protection blocks damage during its short grace window")
			player.set("_spawn_protection_timer", 0.0)
			var sp_off: Vector2 = wdb.call("get_spray_offset", "ak47", 5) as Vector2
			_check(sp_off.y > 1.0, "AK-47 spray rises vertically")

			# Touch-fire isolation check (before round-2 reset test)
			mm.set("state", "LIVE")
			player.set("_cooldown", 0.0)
			player.set("_reloading", false)
			player.call("set_touch_firing", false)
			var ak_arr_b: Array = (player.get("ammo_map") as Dictionary).get("ak47", [0, 0]) as Array
			var ammo_before: int = int(ak_arr_b[0])
			Input.action_press("fire")
			player.call("_process", 0.016)
			Input.action_release("fire")
			var ak_arr_a: Array = (player.get("ammo_map") as Dictionary).get("ak47", [0, 0]) as Array
			_check(int(ak_arr_a[0]) == ammo_before, "Uncaptured fire action does not shoot when _touch_firing is false")
			var tc_node: Node = null
			for ch in ms.find_children("*", "Control", true, false):
				if ch.get_script() == _tc_scr:
					tc_node = ch
					break
			_check(tc_node != null, "TouchControls present in match scene")
			if tc_node != null:
				player.call("set_touch_firing", true)
				tc_node.call("_release_all")
				_check(not bool(player.get("_touch_firing")), "TouchControls._release_all() resets _touch_firing")

			# Competitive round carryover: survivors retain gear, eliminated players reset to starter pistol.
			mm.set("round_num", 2)
			player.set("health", 65)
			mm.call("_begin_round", false, false)
			_check(str(player.call("active_weapon_id")) == "ak47", "Surviving player keeps primary weapon between normal rounds")
			_check(int(player.get("armor")) > 0 and bool(player.get("has_helmet")), "Surviving player keeps purchased armor and helmet")
			_check(int((player.get("grenades") as Dictionary).get("he_grenade", 0)) == 1, "Surviving player keeps purchased grenade")
			player.set("health", 0)
			mm.call("_begin_round", false, false)
			_check(str(player.call("active_weapon_id")) == "usp_s", "Dead player resets to team starter pistol between normal rounds")
			_check(int(player.get("armor")) == 0 and not bool(player.get("has_helmet")), "Dead player resets armor and helmet between normal rounds")
			_check(int((player.get("grenades") as Dictionary).get("he_grenade", 0)) == 0, "Dead player resets purchased grenades between normal rounds")

			# HUD slot strip non-inflation check
			var max_slot_h: float = 0.0
			for ch in ms.find_children("*", "Control", true, false):
				var btns_var: Variant = ch.get("_slot_btns")
				if btns_var is Dictionary:
					var btns: Dictionary = btns_var as Dictionary
					for k in btns:
						var btn: Button = btns[k] as Button
						if btn != null:
							max_slot_h = maxf(max_slot_h, btn.get_combined_minimum_size().y)
			_check(max_slot_h > 0.0 and max_slot_h <= 64.0, "HUD slot strip min height <= 64px (got %.1f)" % max_slot_h)
		ms.queue_free()
		await process_frame

		# 2v2 Match on Dust2 Short (auto-balance + single site)
		pd.set("selected_mode", "2v2")
		pd.set("selected_map", "dust2_short")
		var ms2: Node = match_ps.instantiate()
		root.add_child(ms2)
		var mm2: Node = await _wait_match_ready("TEAM_SELECT")
		_check(mm2 != null and str(mm2.get("state")) == "TEAM_SELECT", "2v2 starts in TEAM_SELECT")
		if mm2 != null:
			mm2.call("select_player_team", -1)
			await process_frame
			var map2: Node3D = mm2.get("map_node") as Node3D
			_check((mm2.get("bots") as Array).size() == 3, "2v2 spawned 3 bots")
			_check(_count_team_members(mm2, 0) == 2 and _count_team_members(mm2, 1) == 2, "Strict 2v2 auto-balance")
			if map2 != null:
				_check((map2.get("radar_walls") as Array).size() >= 15, "dust2_short radar walls >= 15")
				await _check_map_spawn_points(map2, "dust2_short")
			_check(map2 != null and bool(map2.get("single_site")), "dust2_short single_site true")
			_check(map2 != null and (map2.call("get_bombsite_positions") as Dictionary).size() == 1, "dust2_short has 1 bombsite")
		ms2.queue_free()
		await process_frame

		# Stornig 2v2 — regression for the old CT container spawn.
		pd.set("selected_mode", "2v2")
		pd.set("selected_map", "stornig")
		var ms_stornig: Node = match_ps.instantiate()
		root.add_child(ms_stornig)
		var mm_stornig: Node = await _wait_match_ready("TEAM_SELECT")
		_check(mm_stornig != null and str(mm_stornig.get("state")) == "TEAM_SELECT", "Stornig 2v2 starts in TEAM_SELECT")
		if mm_stornig != null:
			mm_stornig.call("select_player_team", 0)
			await process_frame
			await physics_frame
			var stornig_map: Node3D = mm_stornig.get("map_node") as Node3D
			var stornig_player: Node3D = mm_stornig.get("player") as Node3D
			_check(stornig_map != null, "Stornig map loaded in 2v2")
			_check(_count_team_members(mm_stornig, 0) == 2 and _count_team_members(mm_stornig, 1) == 2, "Stornig 2v2 team balance")
			if stornig_map != null:
				await _check_map_spawn_points(stornig_map, "stornig 2v2")
			if stornig_map != null and is_instance_valid(stornig_player):
				_check(bool(stornig_map.call("_spawn_has_clearance", stornig_player.global_position - Vector3.UP * 0.08)), "Stornig player spawn has standing clearance")
				_check(Vector2(stornig_player.global_position.x - 3.5, stornig_player.global_position.z + 31.5).length() <= 3.0, "Stornig CT player no longer spawns inside the container")
		ms_stornig.queue_free()
		await process_frame

		# Training mode on Polygon
		pd.set("selected_mode", "training")
		pd.set("selected_map", "polygon")
		var ms3: Node = match_ps.instantiate()
		root.add_child(ms3)
		var mm3: Node = await _wait_match_ready("LIVE")
		_check(mm3 != null, "MatchManager active on polygon training")
		if mm3 != null:
			var map3: Node3D = mm3.get("map_node") as Node3D
			if is_instance_valid(map3):
				_check((map3.get("radar_walls") as Array).size() >= 15, "polygon radar walls >= 15")
				await _check_map_spawn_points(map3, "polygon")
			_check(str(mm3.get("state")) == "LIVE", "Training skips TEAM_SELECT straight to LIVE")
			_check(int(mm3.get("money")) == 16000, "Training starts with $16000")
			_check(bool(mm3.call("buy_weapon", "awp")), "Training allows buying AWP")
			_check(int(mm3.get("money")) == 16000, "Training keeps $16000 locked")
			var t_bots: Array = mm3.get("bots") as Array
			_check(t_bots.size() == 5, "Training spawns 5 targets")
			if not t_bots.is_empty():
				_check(bool((t_bots[0] as Node).get("passive_target")), "Training bots are passive targets")
		ms3.queue_free()
		await process_frame

	# Verify remaining 2 imported maps instantiate with radar walls + NavMesh polygons
	await _check_imported_map("sakura", 20)
	await _check_imported_map("stornig", 20)

	# Automated stair-climbing verification (zero jump)
	await _check_stair_climbing()
	await _check_bot_parkour_and_crouch()

	# v0.13.0 armor/helmet ballistics & weapon swap/AI contracts
	var ak_hs: Vector2i = wdb.call("calc_armored_damage", int(round(36.0 * 4.0)), 100, true, true, "ak47")
	_check(ak_hs.x >= 100 and ak_hs.y > 0, "AK-47 helmet HS 1-taps and strips armor")
	var m4_hs: Vector2i = wdb.call("calc_armored_damage", int(round(33.0 * 3.5)), 100, true, true, "m4a4")
	_check(m4_hs.x > 70 and m4_hs.x < 100 and m4_hs.y > 0, "M4A4 helmet HS dinks (<100, >70)")
	var usp_unh: Vector2i = wdb.call("calc_armored_damage", int(round(33.0 * 4.0)), 100, false, true, "usp_s")
	_check(usp_unh.x >= 100 and usp_unh.y == 0, "USP-S unhelmeted HS ignores body vest")
	var usp_helm: Vector2i = wdb.call("calc_armored_damage", int(round(33.0 * 4.0)), 100, true, true, "usp_s")
	_check(usp_helm.x < 100 and usp_helm.y > 0, "USP-S helmeted HS is reduced by helmet")
	var awp_body: Vector2i = wdb.call("calc_armored_damage", 115, 100, true, false, "awp")
	_check(awp_body.x >= 100, "AWP armored body shot kills")
	var mol_dmg: Vector2i = wdb.call("calc_armored_damage", 12, 100, true, false, "molotov")
	_check(mol_dmg.x == 12 and mol_dmg.y == 0, "Molotov bypasses armor cleanly")

	var dw_test: Node = (load("res://scripts/gameplay/dropped_weapon.gd") as GDScript).new()
	dw_test.set("pickup_lock", 0.5)
	_check(not bool(dw_test.call("can_be_picked_up")), "DroppedWeapon pickup_lock blocks pickup")
	dw_test.set("pickup_lock", 0.0)
	_check(bool(dw_test.call("can_be_picked_up")), "DroppedWeapon unlocks at pickup_lock == 0")
	dw_test.free()

	var bot_test: Node3D = (load("res://scripts/ai/combat_bot.gd") as GDScript).new() as Node3D
	bot_test.set("team", 0)
	bot_test.set("stationary_target", false)
	root.add_child(bot_test)
	bot_test.global_position = Vector3.ZERO
	bot_test.rotation = Vector3.ZERO
	_check(not bool(bot_test.call("_is_in_vision_cone", Vector3(0.0, 0.0, 15.0), 15.0, null)), "Bot cannot see 15m behind")
	_check(bool(bot_test.call("_is_in_vision_cone", Vector3(0.0, 0.0, -15.0), 15.0, null)), "Bot sees 15m straight ahead")
	_check(bool(bot_test.call("_is_in_vision_cone", Vector3(0.0, 0.0, 2.5), 2.5, null)), "Bot senses close enemy 2.5m behind")
	bot_test.call("notify_sound", Vector3(0.0, 0.0, 20.0), 10.0, 1, null)
	_check(float(bot_test.get("_alert_timer")) == 0.0, "Bot ignores out-of-radius sound")
	bot_test.call("notify_sound", Vector3(0.0, 0.0, 5.0), 10.0, 0, null)
	_check(float(bot_test.get("_alert_timer")) == 0.0, "Bot ignores friendly sound")
	bot_test.call("notify_sound", Vector3(0.0, 0.0, 5.0), 10.0, 1, null)
	_check(float(bot_test.get("_alert_timer")) > 0.0, "Bot alerts on enemy sound within radius")
	bot_test.queue_free()
	await process_frame

	var pl_test: Node = (load("res://scripts/player/player_controller.gd") as GDScript).new()
	var stand_hs_h: float = float(pl_test.call("get_headshot_height"))
	pl_test.set("_crouching", true)
	var crouch_hs_h: float = float(pl_test.call("get_headshot_height"))
	_check(crouch_hs_h < stand_hs_h, "Player crouch lowers get_headshot_height()")
	pl_test.free()

	var mm_test: Node = (load("res://scripts/gameplay/match_manager.gd") as GDScript).new()
	_check(mm_test.has_method("broadcast_sound"), "MatchManager has broadcast_sound()")
	_check("_bomb_planted_this_round" in mm_test, "MatchManager tracks _bomb_planted_this_round")
	_check(mm_test.has_method("begin_plant") and mm_test.has_method("cancel_plant") and mm_test.has_method("get_bombsite_name_at"), "MatchManager has timed C4 plant & site API")
	_check(mm_test.has_method("record_damage") and mm_test.has_method("get_player_damage_report"), "MatchManager has damage report API")
	# Overtime math checks (5v5 MR12 -> OT at 12-12, win=16; 2v2 MR8 -> OT at 4-4, win=7)
	mm_test.set("mode", "5v5")
	mm_test.set("overtime_level", 0)
	mm_test.set("score_alpha", 11)
	mm_test.set("score_bravo", 12)
	mm_test.set("state", "LIVE")
	var dummy_p: Node = (load("res://scripts/player/player_controller.gd") as GDScript).new()
	dummy_p.set("team", 0)
	mm_test.set("player", dummy_p)
	mm_test.set("stats", {
		"SEN": {"team": 0, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0},
		"KARTAL": {"team": 0, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0},
		"KOBRA": {"team": 1, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0},
	})
	# Assist & Damage report check (SEN deals 45 dmg, KARTAL finishes KOBRA -> SEN gets assist)
	var bot_k: Node = (load("res://scripts/ai/combat_bot.gd") as GDScript).new()
	bot_k.set("bot_name", "KARTAL")
	bot_k.set("team", 0)
	var bot_v: Node = (load("res://scripts/ai/combat_bot.gd") as GDScript).new()
	bot_v.set("bot_name", "KOBRA")
	bot_v.set("team", 1)
	mm_test.call("record_damage", dummy_p, bot_v, 45)
	var rep_t: Dictionary = mm_test.call("get_player_damage_report") as Dictionary
	_check((rep_t["given"] as Array).size() == 1 and int((rep_t["given"] as Array)[0]["dmg"]) == 45, "Damage report records given dmg=45")
	mm_test.call("on_elimination", bot_k, bot_v, false, "ak47")
	var st_sen: Dictionary = (mm_test.get("stats") as Dictionary)["SEN"] as Dictionary
	_check(int(st_sen["assists"]) == 1, "Dealing >=40 dmg awards assist on ally kill")
	mm_test.call("_end_round", 0, "CT • SAS EKİBİ KAZANDI")
	_check(int(mm_test.get("overtime_level")) == 1 and int(mm_test.call("_win_score")) == 16, "5v5 12-12 triggers OT1 with win_score=16")
	var mvp_r: Dictionary = mm_test.get("last_round_mvp") as Dictionary
	_check(str(mvp_r.get("name", "")) == "KARTAL", "Round MVP awarded to round fragger")
	# 2v2 OT check
	mm_test.set("mode", "2v2")
	mm_test.set("overtime_level", 0)
	mm_test.set("score_alpha", 3)
	mm_test.set("score_bravo", 4)
	mm_test.set("state", "LIVE")
	mm_test.call("_end_round", 0, "CT • SAS EKİBİ KAZANDI")
	_check(int(mm_test.get("overtime_level")) == 1 and int(mm_test.call("_win_score")) == 7, "2v2 4-4 triggers OT1 with win_score=7")
	# Backstab & Quick-switch checks
	var pl_script: GDScript = load("res://scripts/player/player_controller.gd") as GDScript
	_check(bool(pl_script.call("is_knife_backstab", Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, -1.0))), "Knife backstab detects attack from behind")
	_check(not bool(pl_script.call("is_knife_backstab", Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, 1.0))), "Knife backstab rejects frontal attack")
	var grenade_counts: Dictionary = {"he_grenade": 0, "flashbang": 1, "smoke_grenade": 1, "molotov": 0}
	_check(str(pl_script.call("resolve_grenade_throw_id", "he_grenade", grenade_counts)).is_empty(), "Grenade throw never silently switches to another owned grenade")
	_check(str(pl_script.call("resolve_grenade_throw_id", "flashbang", grenade_counts)) == "flashbang", "Grenade throw keeps the explicitly selected type")
	var touch_script: GDScript = load("res://scripts/ui/touch_controls.gd") as GDScript
	var available_nades: Array[String] = ["he_grenade", "flashbang", "smoke_grenade", "molotov"]
	_check(str(touch_script.call("get_grenade_wheel_choice", Vector2.RIGHT, available_nades)) == "flashbang", "Grenade wheel right swipe selects flashbang")
	_check(str(touch_script.call("get_grenade_wheel_choice", Vector2.DOWN, available_nades)) == "smoke_grenade", "Grenade wheel down swipe selects smoke")
	_check(str(touch_script.call("get_grenade_wheel_choice", Vector2.LEFT, available_nades)) == "molotov", "Grenade wheel left swipe selects molotov")
	_check(str(touch_script.call("get_grenade_wheel_choice", Vector2.UP, available_nades)) == "he_grenade", "Grenade wheel up swipe selects HE")
	var sparse_nades: Array[String] = ["he_grenade", "molotov"]
	_check(str(touch_script.call("get_grenade_wheel_choice", Vector2.RIGHT, sparse_nades)) == "he_grenade", "Grenade wheel never selects an unowned grenade")

	_check(dummy_p.has_method("quick_switch") and dummy_p.has_method("drop_primary_weapon") and dummy_p.has_method("set_grenade_aiming"), "PlayerController exposes Q-switch, drop, and grenade arc API")
	# v0.15.0: Bot economy, post-plant coordination, scavenging & callout relay
	var wdb_s: GDScript = load("res://scripts/autoload/weapon_db.gd") as GDScript
	var t_knife: int = int(wdb_s.call("get_weapon_tier", "knife"))
	var t_usp: int = int(wdb_s.call("get_weapon_tier", "usp_s"))
	var t_deagle: int = int(wdb_s.call("get_weapon_tier", "desert_eagle"))
	var t_mp9: int = int(wdb_s.call("get_weapon_tier", "mp9"))
	var t_famas: int = int(wdb_s.call("get_weapon_tier", "famas"))
	var t_ak: int = int(wdb_s.call("get_weapon_tier", "ak47"))
	var t_awp: int = int(wdb_s.call("get_weapon_tier", "awp"))
	_check(t_knife < t_usp and t_usp < t_deagle and t_deagle < t_mp9 and t_mp9 < t_famas and t_famas < t_ak and t_ak < t_awp, "WeaponDB.get_weapon_tier strictly orders tiers")

	mm_test.set("mode", "5v5")
	mm_test.set("attacking_team", 1)
	mm_test.set("overtime_level", 0)
	mm_test.set("round_num", 1)
	var b_econ: Node = (load("res://scripts/ai/combat_bot.gd") as GDScript).new()
	b_econ.set("team", 1)
	b_econ.set("squad_slot", 0)
	b_econ.set("bot_money", 800)
	var cfg_pistol: Dictionary = mm_test.call("_plan_bot_buy", b_econ, true, false, 800, false) as Dictionary
	_check(str(cfg_pistol.get("weapon", "")) == "glock_18" and int(cfg_pistol.get("armor", 0)) == 100 and int(b_econ.get("bot_money")) == 150, "Bot pistol round buys armor and leaves $150")
	b_econ.set("bot_money", 1400)
	b_econ.set("survived_last_round", false)
	var cfg_eco: Dictionary = mm_test.call("_plan_bot_buy", b_econ, false, false, 1400, false) as Dictionary
	_check(str(cfg_eco.get("weapon", "")) == "glock_18" and int(cfg_eco.get("armor", 0)) == 0 and int(b_econ.get("bot_money")) == 1400, "Bot eco round saves $1400 and keeps starter pistol")
	b_econ.set("bot_money", 4800)
	var cfg_full: Dictionary = mm_test.call("_plan_bot_buy", b_econ, false, false, 4800, true) as Dictionary
	_check(int(wdb_s.call("get_weapon_tier", str(cfg_full.get("weapon", "")))) >= 4 and int(cfg_full.get("armor", 0)) == 100 and bool(cfg_full.get("has_helmet", false)), "Bot full-buy purchases tier>=4 weapon + vesthelm")
	b_econ.set("survived_last_round", true)
	b_econ.set("weapon_id", "ak47")
	b_econ.set("armor", 80)
	b_econ.set("has_helmet", true)
	b_econ.set("bot_money", 2000)
	var cfg_keep: Dictionary = mm_test.call("_plan_bot_buy", b_econ, false, true, 2000, false) as Dictionary
	_check(str(cfg_keep.get("weapon", "")) == "ak47" and int(cfg_keep.get("armor", 0)) == 80, "Surviving rifle bot retains AK-47 and armor")

	mm_test.set("state", "LIVE")
	mm_test.set("score_alpha", 0)
	mm_test.set("score_bravo", 0)
	mm_test.set("_bomb_planted_this_round", true)
	var tls: Array = mm_test.get("_team_loss_streak") as Array
	tls[0] = 0
	tls[1] = 0
	b_econ.set("bot_money", 1000)
	b_econ.set("_alive", true)
	bot_k.set("bot_money", 1000)
	bot_k.set("_alive", true)
	var mm_bots: Array = mm_test.get("bots") as Array
	mm_bots.clear()
	mm_bots.append(bot_k)
	mm_bots.append(b_econ)
	mm_test.call("on_elimination", bot_k, bot_v, false, "mp9")
	_check(int(bot_k.get("bot_money")) == 1600, "Bot kill awards MP9 $600 kill_reward")
	mm_test.call("_end_round", 0, "CT • SAS EKİBİ KAZANDI")
	_check(int(bot_k.get("bot_money")) == 4850 and bool(bot_k.get("survived_last_round")), "Winning bot receives $3250 and survived_last_round=true")
	_check(int(b_econ.get("bot_money")) == 3200, "Losing T bot after plant receives $1400+$800 loss bonus")
	mm_bots.clear()

	var cb_script: GDScript = load("res://scripts/ai/combat_bot.gd") as GDScript
	var phase_first: float = float(cb_script.call("get_retarget_stagger", 0, 0))
	var phase_second: float = float(cb_script.call("get_retarget_stagger", 0, 1))
	var phase_other_team: float = float(cb_script.call("get_retarget_stagger", 1, 0))
	_check(phase_first < phase_second and phase_second < phase_other_team and phase_other_team <= 0.315, "Bot perception scans start staggered across team slots")
	var scan_interval: float = float(cb_script.call("get_retarget_interval", 1, 2))
	_check(scan_interval >= 0.42 and scan_interval <= 0.495, "Bot target retarget interval stays inside the mobile CPU budget")
	_check(not bool(cb_script.call("should_refresh_los", false, 0.08)) and bool(cb_script.call("should_refresh_los", true, 0.08)) and bool(cb_script.call("should_refresh_los", false, 0.0)), "Bot LOS raycasts refresh only on target change or cache expiry")
	_check(not bool(cb_script.call("should_refresh_nav_goal", Vector3(1, 0, 1), Vector3(1, 0, 1), 0.20)), "Stable bot objective reuses cached NavMesh snap")
	_check(bool(cb_script.call("should_refresh_nav_goal", Vector3(1, 0, 1), Vector3(1, 0, 1), 0.0)) and bool(cb_script.call("should_refresh_nav_goal", Vector3(1.6, 0, 1), Vector3(1, 0, 1), 0.20)), "Bot NavMesh snap refreshes on timer expiry or meaningful goal movement")
	_check(bool(cb_script.call("should_fallback_to_direct_goal", 0.01, true, 16.0)), "Bot keeps moving when NavigationAgent returns a finished path far from goal")
	_check(not bool(cb_script.call("should_fallback_to_direct_goal", 0.01, true, 0.04)) and not bool(cb_script.call("should_fallback_to_direct_goal", 0.20, false, 16.0)), "Direct-goal fallback stays disabled near destination or while a valid path is active")
	var patrol_a0: Vector3 = cb_script.call("compute_post_plant_patrol_offset", 0, true, 0) as Vector3
	var patrol_a1: Vector3 = cb_script.call("compute_post_plant_patrol_offset", 0, true, 1) as Vector3
	var patrol_d0: Vector3 = cb_script.call("compute_post_plant_patrol_offset", 0, false, 0) as Vector3
	_check(patrol_a0.distance_to(patrol_a1) > 3.0 and Vector2(patrol_a0.x, patrol_a0.z).length() > 4.5, "Post-plant attacker changes to a distinct cover angle while maintaining bomb spacing")
	_check(Vector2(patrol_d0.x, patrol_d0.z).length() > 4.5 and patrol_d0.distance_to(patrol_a0) > 0.5, "Post-plant defender support uses its own shared tactical cover ring")
	var ring_atk_ok: bool = true
	var ring_def_ok: bool = true
	var seen_atk: Array[Vector3] = []
	for s_i in range(4):
		var oa: Vector3 = cb_script.call("compute_tactical_ring_offset", s_i, true) as Vector3
		var od: Vector3 = cb_script.call("compute_tactical_ring_offset", s_i, false) as Vector3
		if Vector2(oa.x, oa.z).length() < 4.5:
			ring_atk_ok = false
		if Vector2(od.x, od.z).length() < 4.5:
			ring_def_ok = false
		for prev_o in seen_atk:
			if prev_o.distance_to(oa) < 1.0:
				ring_atk_ok = false
		seen_atk.append(oa)
	_check(ring_atk_ok and ring_def_ok, "Post-plant ring offsets are distinct and >=4.5m from bomb")

	var bot_ct_nokit: Node3D = cb_script.new() as Node3D
	var bot_ct_kit: Node3D = cb_script.new() as Node3D
	var dw_script: GDScript = load("res://scripts/gameplay/dropped_weapon.gd") as GDScript
	var dw_ak: Node3D = dw_script.new() as Node3D
	var dw_mp9: Node3D = dw_script.new() as Node3D
	root.add_child(bot_ct_nokit)
	root.add_child(bot_ct_kit)
	root.add_child(dw_ak)
	root.add_child(dw_mp9)
	bot_ct_nokit.set("team", 0)
	bot_ct_nokit.set("squad_slot", 0)
	bot_ct_nokit.set("_alive", true)
	bot_ct_nokit.set("has_defuse_kit", false)
	bot_ct_nokit.set("weapon_id", "usp_s")
	bot_ct_nokit.global_position = Vector3(7.0, 0.0, 0.0)
	bot_ct_kit.set("team", 0)
	bot_ct_kit.set("squad_slot", 1)
	bot_ct_kit.set("_alive", true)
	bot_ct_kit.set("has_defuse_kit", true)
	bot_ct_kit.set("weapon_id", "usp_s")
	bot_ct_kit.global_position = Vector3(10.0, 0.0, 0.0)
	mm_test.set("bomb_pos", Vector3.ZERO)
	mm_bots.append(bot_ct_nokit)
	mm_bots.append(bot_ct_kit)
	var chosen_defuser: Variant = bot_ct_nokit.call("_pick_designated_defuser", mm_test)
	_check(chosen_defuser == bot_ct_kit, "Designated defuser prefers defuse kit holder")
	mm_bots.clear()

	dw_ak.set("weapon_id", "ak47")
	dw_ak.set("pickup_lock", 0.0)
	dw_mp9.set("weapon_id", "mp9")
	dw_mp9.set("pickup_lock", 0.0)
	var picked_up: bool = bool(dw_ak.call("pickup_by_bot", bot_ct_nokit))
	_check(picked_up and str(bot_ct_nokit.get("weapon_id")) == "ak47", "Bot with usp_s scavenges AK-47 upgrade")
	var picked_down: bool = bool(dw_mp9.call("pickup_by_bot", bot_ct_nokit))
	_check(not picked_down and str(bot_ct_nokit.get("weapon_id")) == "ak47", "Bot with AK-47 rejects MP9 downgrade")

	bot_ct_kit.set("passive_target", false)
	bot_ct_kit.set("stationary_target", false)
	bot_ct_kit.set("_alert_timer", 0.0)
	bot_ct_kit.call("notify_ally_callout", Vector3(12.0, 0.0, 4.0), bot_v)
	_check(float(bot_ct_kit.get("_alert_timer")) > 0.0, "notify_ally_callout sets _alert_timer > 0")
	bot_ct_kit.call("assign_tactical_order", "B", 24.0)
	_check(str(bot_ct_kit.get("assigned_site")) == "B" and float(bot_ct_kit.get("_order_lock_timer")) > 20.0, "Radio tactical order assigns site and locks rotation timer")
	bot_ct_kit.set("_cover_goal", Vector3(4.0, 0.0, 0.0))
	bot_ct_kit.set("_cover_goal_valid", true)
	bot_ct_kit.set("_cover_phase", 1)
	bot_ct_kit.set("_cover_hold_timer", 2.05)
	bot_ct_kit.set("_cover_phase_timer", 0.5)
	var cov_active: bool = bool(bot_ct_kit.call("_tick_combat_cover", Vector3(20.0, 0.0, 0.0), false, false, 4.4, 0.05))
	_check(not cov_active and not bool(bot_ct_kit.get("_cover_goal_valid")), "CombatBot exits COVER_HOLD cleanly after hold timeout without valid peek")

	if is_instance_valid(dw_ak):
		dw_ak.queue_free()
	if is_instance_valid(dw_mp9):
		dw_mp9.queue_free()
	bot_ct_nokit.queue_free()
	bot_ct_kit.queue_free()
	await process_frame

	b_econ.free()
	bot_k.free()
	bot_v.free()
	dummy_p.free()
	mm_test.free()

	# v0.16.0: Custom mobile HUD layout editor & tactical spectator card
	var gs_h: Node = root.get_node_or_null("GameSettings")
	_check(gs_h != null, "GameSettings autoload accessible for HUD layout tests")
	if gs_h != null:
		var prev_lh: bool = bool(gs_h.get("left_handed"))
		var prev_sc: float = float(gs_h.get("btn_scale"))
		var prev_op: float = float(gs_h.get("btn_opacity"))
		gs_h.set("left_handed", false)
		gs_h.set("btn_scale", 1.0)
		gs_h.set("btn_opacity", 0.90)
		gs_h.call("apply_hud_preset", "claw_4", false)
		var fl_ov: Dictionary = gs_h.call("get_hud_button_override", "fire_l") as Dictionary
		_check(not fl_ov.is_empty() and is_equal_approx(float(fl_ov["x"]), 0.13) and is_equal_approx(float(fl_ov["scale"]), 1.28), "claw_4 preset sets fire_l override")
		gs_h.call("set_hud_button_override", "fire", Vector2(2.0, -1.0), 3.0, 0.05)
		var clamp_ov: Dictionary = gs_h.call("get_hud_button_override", "fire") as Dictionary
		_check(is_equal_approx(float(clamp_ov["x"]), 0.94) and is_equal_approx(float(clamp_ov["y"]), 0.12) and is_equal_approx(float(clamp_ov["scale"]), 1.50) and is_equal_approx(float(clamp_ov["alpha"]), 0.25), "set_hud_button_override clamps pos/scale/alpha bounds")

		var tc_script: GDScript = load("res://scripts/ui/touch_controls.gd") as GDScript
		var tc_h: Control = tc_script.new() as Control
		var test_sr := Rect2(Vector2(20.0, 10.0), Vector2(1240.0, 700.0))
		var tc_c: Vector2 = tc_h.call("_btn_center", "fire", test_sr) as Vector2
		var exp_c: Vector2 = test_sr.position + Vector2(0.94, 0.12) * test_sr.size
		_check(tc_c.distance_to(exp_c) < 0.5, "TouchControls._btn_center applies custom override position")
		var tc_r_ov: float = float(tc_h.call("_btn_rad", "fire", test_sr))
		var tc_a_ov: float = float(tc_h.call("_btn_alpha", "fire"))
		gs_h.call("reset_hud_layout", false)
		_check((gs_h.get("custom_hud_layout") as Dictionary).is_empty(), "reset_hud_layout empties custom_hud_layout")
		var tc_r_def: float = float(tc_h.call("_btn_rad", "fire", test_sr))
		_check(is_equal_approx(tc_r_ov, tc_r_def * 1.50) and is_equal_approx(tc_a_ov, 0.90 * 0.25), "TouchControls applies custom scale & alpha multipliers")
		tc_h.free()

		var ed_script: GDScript = load("res://scripts/ui/hud_editor_overlay.gd") as GDScript
		var ed_h: Control = ed_script.new() as Control
		root.add_child(ed_h)
		ed_h.call("open_editor")
		ed_h.call("apply_preset_draft", "claw_3")
		var draft_fl: Dictionary = ed_h.call("get_draft_entry", "fire_l") as Dictionary
		_check(not draft_fl.is_empty() and is_equal_approx(float(draft_fl.get("scale", 0.0)), 1.22), "HudEditorOverlay applies claw_3 draft preset")
		ed_h.call("select_button", "aim")
		_check(str(ed_h.get("_selected_key")) == "aim", "HudEditorOverlay.select_button updates _selected_key")
		ed_h.call("close_editor", false)
		_check((gs_h.get("custom_hud_layout") as Dictionary).is_empty(), "HudEditorOverlay cancel leaves GameSettings unchanged")
		ed_h.queue_free()

		gs_h.set("left_handed", prev_lh)
		gs_h.set("btn_scale", prev_sc)
		gs_h.set("btn_opacity", prev_op)

	var spec_bot: Node3D = (load("res://scripts/ai/combat_bot.gd") as GDScript).new() as Node3D
	_check(spec_bot.has_method("set_spectator_first_person_view") and spec_bot.has_method("get_spectator_forward"), "CombatBot exposes first-person spectator head and aim hooks")
	spec_bot.set("bot_name", "ŞAHİN")
	spec_bot.set("team", 0)
	spec_bot.set("health", 74)
	spec_bot.set("armor", 85)
	spec_bot.set("has_helmet", true)
	spec_bot.set("has_defuse_kit", true)
	spec_bot.set("weapon_id", "m4a1_s")
	spec_bot.set("bot_money", 4200)
	spec_bot.set_physics_process(false)
	spec_bot.set_process(false)
	root.add_child(spec_bot)
	await process_frame
	var spec_visual: Node3D = spec_bot.get("_visual_root") as Node3D
	var spec_weapon: Node3D = spec_bot.get("_weapon_node") as Node3D
	_check(is_instance_valid(spec_visual) and is_instance_valid(spec_weapon) and spec_visual.visible and spec_weapon.is_visible_in_tree(), "Spectator target has a visible third-person body and weapon before POV switch")
	if is_instance_valid(spec_visual) and is_instance_valid(spec_weapon):
		spec_bot.set_spectator_first_person_view(true)
		_check(not spec_visual.visible and not spec_weapon.is_visible_in_tree(), "First-person spectator hides the full third-person body and duplicate weapon")
		spec_bot.set_spectator_first_person_view(false)
		_check(spec_visual.visible and spec_weapon.is_visible_in_tree(), "Third-person spectator restores the complete character and weapon")
	var sp_pl: Node = (load("res://scripts/player/player_controller.gd") as GDScript).new()
	sp_pl.set("_spectating", true)
	sp_pl.set("_spec_target", spec_bot)
	_check(not bool(sp_pl.call("is_spectator_first_person")), "Manual spectator POV defaults to 3rd person")
	_check(bool(sp_pl.call("toggle_spectator_pov")) and bool(sp_pl.call("is_spectator_first_person")), "toggle_spectator_pov switches to 1st person")
	_check(not bool(sp_pl.call("toggle_spectator_pov")), "toggle_spectator_pov switches back to 3rd person")
	var death_blend_mid: float = float((load("res://scripts/player/player_controller.gd") as GDScript).call("get_death_camera_blend", 0.5))
	_check(death_blend_mid > 0.45 and death_blend_mid < 0.55, "Death camera blend uses a smooth midpoint")
	var spec_score_script: GDScript = load("res://scripts/player/player_controller.gd") as GDScript
	var active_focus_score: float = float(spec_score_script.call("compute_spectator_focus_score", 7.0, 12.0, true))
	var idle_focus_score: float = float(spec_score_script.call("compute_spectator_focus_score", 42.0, 3.0, false))
	_check(active_focus_score < idle_focus_score, "Spectator focus scoring prefers an active, spotted engagement over an idle teammate")
	var s_inf: Dictionary = sp_pl.call("get_spectator_info") as Dictionary
	_check(str(s_inf.get("name", "")) == "ŞAHİN" and int(s_inf.get("health", 0)) == 74 and int(s_inf.get("armor", 0)) == 85 and bool(s_inf.get("has_helmet", false)) and bool(s_inf.get("has_defuse_kit", false)) and str(s_inf.get("weapon_id", "")) == "m4a1_s" and int(s_inf.get("money", 0)) == 4200, "PlayerController.get_spectator_info reports full bot telemetry")
	sp_pl.free()
	spec_bot.free()

	var hud_h: Control = (load("res://scripts/ui/hud_controller.gd") as GDScript).new() as Control
	var pm_h: Control = (load("res://scripts/ui/pause_menu.gd") as GDScript).new() as Control
	root.add_child(hud_h)
	root.add_child(pm_h)
	var sw_tex: TextureRect = hud_h.get("_spec_wpn_tex") as TextureRect
	_check(is_instance_valid(hud_h.get("_spec_bar") as Node) and is_instance_valid(hud_h.get("_spec_hp_bar") as Node) and is_instance_valid(hud_h.get("_spec_pov_btn") as Node) and is_instance_valid(hud_h.get("_hud_editor") as Node), "HUDController builds upgraded spectator card & HudEditorOverlay")
	_check(is_instance_valid(sw_tex) and sw_tex.expand_mode == TextureRect.EXPAND_IGNORE_SIZE, "Spectator weapon card TextureRect uses EXPAND_IGNORE_SIZE")
	_check(pm_h.has_signal("hud_editor_requested"), "PauseMenu exposes hud_editor_requested signal")
	_check(is_instance_valid(pm_h.get("_exit_dialog") as ConfirmationDialog), "PauseMenu builds a native exit confirmation dialog")
	pm_h.call("request_exit_confirmation")
	_check(bool((pm_h.get("_exit_dialog") as ConfirmationDialog).visible), "Second back request opens exit confirmation instead of quitting")
	(pm_h.get("_exit_dialog") as ConfirmationDialog).hide()
	hud_h.queue_free()
	pm_h.queue_free()
	await process_frame

	# v0.17.0: Buy menu close fix, Poligon aim drills, and Arms Race mode
	var hud_b: Control = (load("res://scripts/ui/hud_controller.gd") as GDScript).new() as Control
	_check(not bool(root.get_node("GameSettings").get("show_perf_overlay")), "FPS/ms overlay is opt-in by default")
	var mm_b: Node = (load("res://scripts/gameplay/match_manager.gd") as GDScript).new() as Node
	var pl_b: Node3D = (load("res://scripts/player/player_controller.gd") as GDScript).new() as Node3D
	var pm_b: Control = (load("res://scripts/ui/pause_menu.gd") as GDScript).new() as Control
	root.add_child(mm_b)
	root.add_child(pl_b)
	root.add_child(hud_b)
	_check(is_instance_valid(hud_b.get("_perf_lbl") as Label), "HUDController creates compact FPS/ms telemetry label")
	root.add_child(pm_b)
	pl_b.set("team", 0)
	pl_b.set("health", 100)
	pl_b.set("_spectating", false)
	mm_b.set("mode", "5v5")
	mm_b.set("state", "BUY")
	mm_b.set("attacking_team", 1)
	mm_b.set("player", pl_b)
	mm_b.set("stats", {"SEN": {"team": 0, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}, "KOBRA": {"team": 1, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}})
	hud_b.call("bind_match", mm_b, pl_b, pm_b)
	_check(is_instance_valid(hud_b.get("_train_bar") as Node) and is_instance_valid(hud_b.get("_money_panel") as Node), "HUDController builds _train_bar & _money_panel")

	var buy_ov: Control = hud_b.get("_buy_overlay") as Control
	hud_b.call("_toggle_buy")
	_check(buy_ov.visible, "Buy menu opens while BUY phase is active")
	mm_b.set("state", "LIVE")
	_check(not bool(mm_b.call("can_buy_now")), "5v5 can_buy_now() becomes false in LIVE")
	mm_b.call("_emit_hud")
	_check(not buy_ov.visible, "Buy menu auto-closes when buy timer expires")
	buy_ov.visible = true
	hud_b.call("_toggle_buy")
	_check(not buy_ov.visible, "Buy menu always closes manually even after buy phase ends")

	# Poligon drills & headshot-only target
	mm_b.set("mode", "training")
	mm_b.set("state", "LIVE")
	var t_bot: Node3D = (load("res://scripts/ai/combat_bot.gd") as GDScript).new() as Node3D
	root.add_child(t_bot)
	t_bot.set("team", 1)
	t_bot.set("bot_name", "HEDEF 1")
	t_bot.set("health", 100)
	t_bot.set("armor", 0)
	t_bot.set("_alive", true)
	t_bot.set("passive_target", true)
	var b_arr: Array = mm_b.get("bots") as Array
	b_arr.clear()
	b_arr.append(t_bot)
	mm_b.call("start_training_drill", "timed_30")
	_check(bool(mm_b.get("training_drill_active")) and is_equal_approx(float(mm_b.get("training_drill_timer")), 30.0) and not bool(t_bot.get("hs_only_target")), "start_training_drill(timed_30) activates 30s drill")
	mm_b.call("set_training_moving", false)
	_check(bool(t_bot.get("stationary_target")), "set_training_moving(false) freezes range bots")
	mm_b.call("start_training_drill", "hs_only")
	_check(bool(t_bot.get("hs_only_target")), "hs_only drill marks targets as headshot-only")
	t_bot.call("apply_damage", 40, 0, pl_b, false, "ak47")
	_check(int(t_bot.get("health")) == 100, "hs_only target ignores non-headshot body damage")
	t_bot.call("apply_damage", 100, 0, pl_b, true, "ak47")
	_check(int(t_bot.get("health")) == 0, "hs_only target takes lethal headshot damage")
	b_arr.clear()

	var pd_v17: Node = root.get_node_or_null("ProfileData")
	_check(pd_v17 != null, "ProfileData autoload accessible for v0.17.0 tests")
	if pd_v17 != null:
		var prev_b30: int = int(pd_v17.get("training_best_30s"))
		var rec_ok: bool = bool(pd_v17.call("record_training_score", "timed_30", prev_b30 + 5, false))
		_check(rec_ok and int(pd_v17.call("get_training_best", "timed_30")) == prev_b30 + 5, "ProfileData records new training personal best")
		pd_v17.set("training_best_30s", prev_b30)
		_check((pd_v17.call("get_maps_for_mode", "arms_race") as Array).size() == 4, "arms_race supports 4 maps")
		var rank_start: Dictionary = pd_v17.call("get_rank_info_for_xp", 0) as Dictionary
		var rank_second: Dictionary = pd_v17.call("get_rank_info_for_xp", 900) as Dictionary
		var rank_near_top: Dictionary = pd_v17.call("get_rank_info_for_xp", 194999) as Dictionary
		var rank_top: Dictionary = pd_v17.call("get_rank_info_for_xp", 195000) as Dictionary
		_check(str(rank_start.get("name", "")) == "Silver I", "Competitive rank progression starts at CS2 Silver I")
		_check(str(rank_second.get("name", "")) == "Silver II", "CS2 rank advances only after its XP threshold")
		_check(str(rank_near_top.get("name", "")) == "Supreme Master First Class", "Global Elite remains locked below its high XP threshold")
		_check(str(rank_top.get("name", "")) == "Global Elite" and bool(rank_top.get("maxed", false)), "Global Elite is the final CS2 rank tier")

	# Arms Race mode: ladder promotion, +25 HP boost, and knife demotion
	mm_b.set("mode", "arms_race")
	mm_b.set("state", "LIVE")
	_check(not bool(mm_b.call("can_buy_now")) and int(mm_b.call("_win_score")) == 13, "Arms Race disables buy menu and targets 13 tiers")
	var ar_bot: Node3D = (load("res://scripts/ai/combat_bot.gd") as GDScript).new() as Node3D
	root.add_child(ar_bot)
	ar_bot.set("team", 1)
	ar_bot.set("bot_name", "KOBRA")
	ar_bot.set("weapon_id", "mp9")
	ar_bot.set("_alive", true)
	ar_bot.set("health", 100)
	b_arr.append(ar_bot)
	mm_b.call("_init_arms_race_roster")
	pl_b.set("health", 80)
	pl_b.set("_spectating", false)
	mm_b.call("on_elimination", pl_b, ar_bot, false, "mp9")
	mm_b.call("on_elimination", pl_b, ar_bot, false, "mp9")
	var ar_lvls: Dictionary = mm_b.get("_arms_race_lvl") as Dictionary
	var pl_slots: Dictionary = pl_b.get("owned_slots") as Dictionary
	_check(int(ar_lvls.get("SEN", -1)) == 1 and str(pl_slots.get("primary", "")) == "p90" and int(pl_b.get("health")) == 100, "Arms Race promotes player to p90 after 2 kills with +25 HP boost")
	mm_b.call("on_elimination", ar_bot, pl_b, false, "knife")
	_check(int(ar_lvls.get("SEN", -1)) == 0, "Arms Race knife kill demotes victim by 1 tier")
	b_arr.clear()

	ar_bot.queue_free()
	t_bot.queue_free()
	pm_b.queue_free()
	hud_b.queue_free()
	pl_b.queue_free()
	mm_b.queue_free()
	await process_frame

	# v0.18.0: Addable/hideable touch buttons, HudEditorOverlay catalog, and 4-tab PauseMenu
	var gs_v18: Node = root.get_node_or_null("GameSettings")
	if gs_v18 != null:
		gs_v18.call("reset_hud_layout", false)
		var keys_18: Array = gs_v18.get("HUD_BUTTON_KEYS") as Array
		_check(keys_18.has("quick_switch") and keys_18.has("knife") and keys_18.has("drop") and keys_18.has("nade_next"), "GameSettings exposes 4 addable optional buttons")
		_check(not bool(gs_v18.call("is_hud_button_visible", "quick_switch")) and not bool(gs_v18.call("is_hud_button_visible", "knife")), "Optional buttons default to hidden")
		_check(bool(gs_v18.call("is_hud_button_visible", "fire")) and bool(gs_v18.call("is_hud_button_visible", "joy")), "Required buttons default to visible")
		gs_v18.call("set_hud_button_override", "quick_switch", Vector2(0.65, 0.50), 1.1, 0.9, true)
		_check(bool(gs_v18.call("is_hud_button_visible", "quick_switch")), "Adding quick_switch makes it visible")
		gs_v18.call("set_hud_button_override", "fire", Vector2(0.86, 0.68), 1.0, 1.0, false)
		_check(bool(gs_v18.call("is_hud_button_visible", "fire")), "Required fire button cannot be hidden")
		var tc_v18: Control = (load("res://scripts/ui/touch_controls.gd") as GDScript).new() as Control
		_check(bool(tc_v18.call("_is_btn_enabled", "quick_switch")), "TouchControls enables quick_switch when visible")
		_check(bool(tc_v18.call("_is_fire_button", "fire")) and bool(tc_v18.call("_is_fire_button", "fire_l")) and not bool(tc_v18.call("_is_fire_button", "aim")), "Both primary and left fire controls support drag-aim")
		gs_v18.set("fire_drag_aim", true)
		tc_v18.set("_btn_touches", {7: "fire_l"})
		tc_v18.set("_fire_drag_touch", -1)
		tc_v18.call("_promote_fire_drag_touch")
		_check(int(tc_v18.get("_fire_drag_touch")) == 7, "Remaining left-fire finger inherits drag-aim after the active finger is released")
		gs_v18.call("reset_hud_layout", false)
		_check(not bool(tc_v18.call("_is_btn_enabled", "quick_switch")), "TouchControls hides quick_switch after reset")
		tc_v18.free()

		var ed_v18: Control = (load("res://scripts/ui/hud_editor_overlay.gd") as GDScript).new() as Control
		root.add_child(ed_v18)
		ed_v18.call("open_editor")
		var add_k: bool = bool(ed_v18.call("set_draft_button_visible", "knife", true))
		var draft_k: Dictionary = ed_v18.call("get_draft_entry", "knife") as Dictionary
		_check(add_k and bool(draft_k.get("visible", false)), "HudEditorOverlay adds optional knife button to draft")
		var hide_req: bool = bool(ed_v18.call("set_draft_button_visible", "fire", false))
		_check(not hide_req, "HudEditorOverlay blocks hiding required fire button")
		var hide_opt: bool = bool(ed_v18.call("set_draft_button_visible", "inspect", false))
		var draft_i: Dictionary = ed_v18.call("get_draft_entry", "inspect") as Dictionary
		_check(hide_opt and not bool(draft_i.get("visible", true)), "HudEditorOverlay hides optional inspect button")
		ed_v18.call("close_editor", false)
		ed_v18.queue_free()
		gs_v18.call("reset_hud_layout", false)

	var pm_v18: Control = (load("res://scripts/ui/pause_menu.gd") as GDScript).new() as Control
	root.add_child(pm_v18)
	var p_tabs: Dictionary = pm_v18.get("_tab_btns") as Dictionary
	_check(p_tabs.has("menu") and p_tabs.has("controls") and p_tabs.has("crosshair") and p_tabs.has("av") and pm_v18.has_signal("hud_editor_requested"), "PauseMenu builds 4 settings tabs & editor signal")
	pm_v18.call("_switch_tab", "controls")
	pm_v18.call("_switch_tab", "crosshair")
	pm_v18.call("_switch_tab", "av")
	_check(str(pm_v18.get("_active_tab")) == "av", "PauseMenu switches cleanly across settings tabs")
	pm_v18.queue_free()
	await process_frame

	# Audio overhaul integrity checks: buses, limiter, weapon/reload mappings, and files
	var master_idx: int = AudioServer.get_bus_index("Master")
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	var ui_idx: int = AudioServer.get_bus_index("UI")
	_check(master_idx >= 0 and sfx_idx >= 0 and ui_idx >= 0, "Audio buses Master, SFX, and UI exist")
	var has_limiter: bool = false
	if master_idx >= 0:
		for ei in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, ei) is AudioEffectLimiter:
				has_limiter = true
				break
	_check(has_limiter, "Master bus includes AudioEffectLimiter")

	var am_node: Node = root.get_node_or_null("AudioManager")
	_check(am_node != null, "AudioManager autoload accessible")
	if am_node != null:
		var sp_dict: Dictionary = am_node.get("SOUND_PATHS") as Dictionary
		var missing_files: int = 0
		for skey in sp_dict:
			var spath: String = str(sp_dict[skey])
			if not ResourceLoader.exists(spath):
				missing_files += 1
				push_error("Missing audio resource: %s -> %s" % [str(skey), spath])
		_check(missing_files == 0, "All AudioManager.SOUND_PATHS exist on disk (%d keys)" % sp_dict.size())
		var required_keys: Array[String] = [
			"knife_swing", "knife_hit", "weapon_draw", "weapon_drop", "scope_zoom",
			"shell_insert", "shotgun_pump", "awp_bolt", "bolt_rack",
			"pistol_mag_out", "pistol_mag_in", "pistol_slide",
			"smg_mag_out", "smg_mag_in", "smg_bolt",
			"sniper_mag_out", "sniper_mag_in",
		]
		var missing_req: int = 0
		for rk in required_keys:
			if not sp_dict.has(rk):
				missing_req += 1
		_check(missing_req == 0, "Required weapon/reload/handling audio keys present")
		var wr_cls: GDScript = load("res://scripts/player/weapon_rig.gd") as GDScript
		var bad_prof: int = 0
		for wid in weapons:
			var w_s: String = str(wid)
			var wdata: Dictionary = wdb_s.call("get_weapon", w_s) as Dictionary
			var wsfx: String = str(wdata.get("sfx", ""))
			if wsfx.is_empty() or not sp_dict.has(wsfx):
				bad_prof += 1
			var prof: Dictionary = wr_cls.call("get_reload_sound_profile", w_s) as Dictionary
			for pk in ["mag_out", "mag_in", "shell_in", "rack"]:
				if prof.has(pk) and not sp_dict.has(str(prof[pk])):
					bad_prof += 1
		_check(bad_prof == 0, "All WeaponDB sfx and reload sound profile keys exist in AudioManager")
		var ssg_prof: Dictionary = wr_cls.call("get_reload_sound_profile", "ssg08") as Dictionary
		_check(str(ssg_prof.get("rack", "")) == "awp_bolt", "SSG 08 uses sniper bolt-action cycle")
		var nova_prof: Dictionary = wr_cls.call("get_reload_sound_profile", "nova") as Dictionary
		_check(str(nova_prof.get("style", "")) == "shell" and str(nova_prof.get("shell_in", "")) == "shell_insert", "Nova uses tube shell_insert reload")

	# TDM respawn scoring prefers cover and penalizes spawn points visible to enemies.
	var mm_spawn_script: GDScript = load("res://scripts/gameplay/match_manager.gd") as GDScript
	var covered_spawn_score: float = float(mm_spawn_script.call("score_tdm_spawn_candidate", 14.0, 0, 0.0))
	var exposed_spawn_score: float = float(mm_spawn_script.call("score_tdm_spawn_candidate", 20.0, 1, 0.0))
	_check(covered_spawn_score > exposed_spawn_score, "TDM spawn scoring prefers covered positions over visible spawn-camp lanes")
	_check(float(mm_spawn_script.call("score_tdm_spawn_candidate", 18.0, 0, 0.0)) > float(mm_spawn_script.call("score_tdm_spawn_candidate", 10.0, 0, 0.0)), "TDM spawn scoring prefers greater enemy separation when cover is equal")

	# Multi-round & TDM stability regression checks
	var bot_leak_test: Node3D = cb_script.new() as Node3D
	bot_leak_test.set("team", 0)
	bot_leak_test.set("weapon_id", "ak47")
	root.add_child(bot_leak_test)
	await process_frame
	bot_leak_test.call("grant_spawn_protection", 1.2)
	var bot_protected_hp: int = int(bot_leak_test.get("health"))
	bot_leak_test.call("apply_damage", 35, 1, null, true, "ak47")
	_check(int(bot_leak_test.get("health")) == bot_protected_hp, "Bot TDM spawn protection blocks damage during its short grace window")
	bot_leak_test.set("_spawn_protection_timer", 0.0)
	var vroot: Node3D = bot_leak_test.get("_visual_root") as Node3D
	var mf_before: Node = bot_leak_test.get("_muzzle_flash") as Node
	var count_before: int = vroot.get_child_count() if is_instance_valid(vroot) else 0
	for _r in range(6):
		bot_leak_test.call("reset_bot", Vector3.ZERO, 0.0, "m4a4")
		bot_leak_test.call("reset_bot", Vector3.ZERO, 0.0, "ak47")
	await process_frame
	var mf_after: Node = bot_leak_test.get("_muzzle_flash") as Node
	var count_after: int = vroot.get_child_count() if is_instance_valid(vroot) else 0
	_check(is_instance_valid(mf_before) and mf_after == mf_before and count_before > 0 and count_after == count_before, "CombatBot _muzzle_flash reused across resets (%d == %d)" % [count_after, count_before])
	bot_leak_test.queue_free()

	var fx_cls: GDScript = load("res://scripts/gameplay/fx_pool.gd") as GDScript
	var fx_t: Node3D = fx_cls.new() as Node3D
	root.add_child(fx_t)
	await process_frame
	fx_t.call("spawn_impact_sparks", Vector3.ZERO, Vector3.UP, false, false, "sand")
	fx_t.call("spawn_explosion", Vector3(2.0, 0.0, 2.0), 4.0, false)
	fx_t.call("clear_holes")
	await process_frame
	var t_root: Node3D = fx_t.get("_transient_root") as Node3D
	_check(int(fx_t.get("_active_impact_particles")) == 0 and is_instance_valid(t_root) and t_root.get_child_count() == 0, "FXPool.clear_holes() clears transients and resets particle counter")
	fx_t.queue_free()

	var ss_nav: RID = root.get_world_3d().navigation_map if root.get_world_3d() != null else RID()
	var ss_pre_iter: int = NavigationServer3D.map_get_iteration_id(ss_nav) if ss_nav.is_valid() else 0
	var ss_cache_m: Node3D = (load("res://scripts/maps/sandstone_map.gd") as GDScript).new() as Node3D
	root.add_child(ss_cache_m)
	var ss_nr: NavigationRegion3D = ss_cache_m.get("nav_region") as NavigationRegion3D
	for _i in range(16):
		await physics_frame
		if ss_nav.is_valid() and ss_nr != null and NavigationServer3D.map_get_iteration_id(ss_nav) > ss_pre_iter:
			if NavigationServer3D.map_get_closest_point_owner(ss_nav, Vector3.ZERO) == ss_nr.get_rid():
				break
	var sp_a5: Array = ss_cache_m.call("get_spawns", 0, 5) as Array
	var sp_b6: Array = ss_cache_m.call("get_spawns", 1, 6) as Array
	var sp_b5: Array = ss_cache_m.call("get_spawns", 1, 5) as Array
	_check(sp_a5.size() == 5 and sp_b6.size() == 6 and sp_b5.size() == 5, "MapBuilder.get_spawns() returns valid slices across counts (0:5, 1:6, 1:5)")
	ss_cache_m.queue_free()
	await process_frame

	# Visual overhaul regression checks: CS2 FPS arms, weapon attachment empties, WeaponRig IK, CombatBot locomotion, FX textures
	for arm_p in ["res://assets/characters/fps_arms_ct.glb", "res://assets/characters/fps_arms_t.glb"]:
		var arm_ps: PackedScene = load(arm_p) as PackedScene
		_check(arm_ps != null, "FPS arm asset loads: " + arm_p.get_file())
		if arm_ps != null:
			var arm_i: Node3D = arm_ps.instantiate() as Node3D
			var arm_sk: Skeleton3D = null
			for ch in arm_i.find_children("*", "Skeleton3D", true, false):
				arm_sk = ch as Skeleton3D
				break
			_check(is_instance_valid(arm_sk) and arm_sk.find_bone("LeftHand") >= 0 and arm_sk.find_bone("RightHand") >= 0 and arm_sk.get_bone_children(arm_sk.find_bone("RightHand")).size() >= 5, "FPS arm rig has hands & 5 fingers: " + arm_p.get_file())
			var has_pbr: bool = false
			for mi_r in arm_i.find_children("*", "MeshInstance3D", true, false):
				var mi_a := mi_r as MeshInstance3D
				if mi_a.mesh != null and mi_a.mesh.get_surface_count() > 0:
					var m_a: Material = mi_a.mesh.surface_get_material(0)
					if m_a is StandardMaterial3D and (m_a as StandardMaterial3D).albedo_texture != null:
						has_pbr = true
			_check(has_pbr, "FPS arm preserves CS2 PBR textures: " + arm_p.get_file())
			arm_i.free()

	var missing_wpn_pts: int = 0
	var legacy_hands_found: int = 0
	for wid_v in weapons:
		var wid_s: String = str(wid_v)
		var wd_v: Dictionary = wdb_s.call("get_weapon", wid_s) as Dictionary
		var w_path: String = str(wd_v.get("model", ""))
		var w_ps: PackedScene = load(w_path) as PackedScene
		if w_ps == null:
			missing_wpn_pts += 1
			continue
		var wi: Node3D = w_ps.instantiate() as Node3D
		for req_pt in ["MuzzlePoint", "RightGripPoint"]:
			if wi.find_child(req_pt, true, false) == null:
				missing_wpn_pts += 1
		if wid_s != "knife":
			for req_pt2 in ["EjectionPoint", "LeftGripPoint", "BoltGrabPoint"]:
				if wi.find_child(req_pt2, true, false) == null:
					missing_wpn_pts += 1
		for bad_h in ["RHandPalm", "LHandPalm", "RForearmSleeve", "LForearmSleeve"]:
			if wi.find_child(bad_h, true, false) != null:
				legacy_hands_found += 1
		wi.free()
	_check(missing_wpn_pts == 0, "All %d weapon GLBs expose grip/muzzle/ejection/bolt points" % weapons.size())
	_check(legacy_hands_found == 0, "No legacy baked cube-hand meshes remain in weapon GLBs")

	var wr_test_scr: GDScript = load("res://scripts/player/weapon_rig.gd") as GDScript
	var wr_t: Node3D = wr_test_scr.new() as Node3D
	root.add_child(wr_t)
	await process_frame
	wr_t.call("set_team", 0)
	wr_t.call("equip", "ak47")
	wr_t.call("update_motion", 0.016, 4.5, 0.0, true, false, false, false)
	var wr_sk: Skeleton3D = wr_t.get("_arms_skel") as Skeleton3D
	var wr_nan: bool = false
	if is_instance_valid(wr_sk):
		for bi in ["RightArm", "RightForeArm", "LeftArm", "LeftForeArm"]:
			var bidx: int = wr_sk.find_bone(bi)
			if bidx >= 0 and not wr_sk.get_bone_pose_rotation(bidx).is_finite():
				wr_nan = true
	_check(is_instance_valid(wr_sk) and not wr_nan, "WeaponRig CT FPS arms 2-bone IK pose finite")
	wr_t.call("set_team", 1)
	wr_t.call("equip", "awp")
	wr_t.call("play_bolt_cycle", 0.25)
	wr_t.call("update_motion", 0.05, 0.0, 0.0, true, false, false, false)
	_check(int(wr_t.get("_arms_team_loaded")) == 1 and is_instance_valid(wr_t.get("_arms_skel")), "WeaponRig swaps to T Phoenix FPS arms cleanly")
	wr_t.call("play_fire", false, false)
	wr_t.call("play_reload", 0.4, "ak47", 10, true)
	wr_t.call("cancel_reload")
	wr_t.queue_free()

	var bot_anim_t: Node3D = cb_script.new() as Node3D
	bot_anim_t.set("team", 1)
	bot_anim_t.set("weapon_id", "ak47")
	root.add_child(bot_anim_t)
	await process_frame
	var b_sk: Skeleton3D = bot_anim_t.get("_skeleton") as Skeleton3D
	var l_thigh_i: int = b_sk.find_bone("LeftUpLeg") if is_instance_valid(b_sk) else -1
	var l_shin_i: int = b_sk.find_bone("LeftLeg") if is_instance_valid(b_sk) else -1
	var l_foot_i: int = b_sk.find_bone("LeftFoot") if is_instance_valid(b_sk) else -1
	var hips_i: int = b_sk.find_bone("Hips") if is_instance_valid(b_sk) else -1
	var max_thigh_delta: float = 0.0
	var max_knee_delta: float = 0.0
	var max_ankle_delta: float = 0.0
	var hip_y_min: float = 999.0
	var hip_y_max: float = -999.0
	var b_nan: bool = false
	var t_rest: Quaternion = b_sk.get_bone_rest(l_thigh_i).basis.get_rotation_quaternion() if l_thigh_i >= 0 else Quaternion.IDENTITY
	var s_rest: Quaternion = b_sk.get_bone_rest(l_shin_i).basis.get_rotation_quaternion() if l_shin_i >= 0 else Quaternion.IDENTITY
	var f_rest: Quaternion = b_sk.get_bone_rest(l_foot_i).basis.get_rotation_quaternion() if l_foot_i >= 0 else Quaternion.IDENTITY
	bot_anim_t.set("velocity", Vector3(0.0, 0.0, -4.5))
	for step_i in range(24):
		bot_anim_t.call("_animate_skeleton", 0.05)
		if is_instance_valid(b_sk):
			var tq: Quaternion = b_sk.get_bone_pose_rotation(l_thigh_i)
			var sq: Quaternion = b_sk.get_bone_pose_rotation(l_shin_i)
			var fq: Quaternion = b_sk.get_bone_pose_rotation(l_foot_i)
			if not tq.is_finite() or not sq.is_finite() or not fq.is_finite():
				b_nan = true
			max_thigh_delta = maxf(max_thigh_delta, rad_to_deg(tq.angle_to(t_rest)))
			max_knee_delta = maxf(max_knee_delta, rad_to_deg(sq.angle_to(s_rest)))
			max_ankle_delta = maxf(max_ankle_delta, rad_to_deg(fq.angle_to(f_rest)))
			var hy: float = b_sk.get_bone_pose_position(hips_i).y
			hip_y_min = minf(hip_y_min, hy)
			hip_y_max = maxf(hip_y_max, hy)
	_check(not b_nan and max_thigh_delta > 22.0 and max_knee_delta > 20.0, "CombatBot walking locomotion drives thighs (%.1f deg) and knees (%.1f deg)" % [max_thigh_delta, max_knee_delta])
	_check(max_ankle_delta > 5.0 and (hip_y_max - hip_y_min) > 0.015, "CombatBot locomotion animates ankles (%.1f deg) and Hips bounce (%.3fm)" % [max_ankle_delta, hip_y_max - hip_y_min])
	bot_anim_t.queue_free()

	_check(fx_cls.call("get_flame_texture") != null and fx_cls.call("get_tracer_texture") != null and fx_cls.call("get_bullet_hole_texture") != null and fx_cls.call("get_spark_texture") != null, "FXPool procedural VFX textures generated cleanly")

	# Killfeed burst non-freeze regression test (10 kills in a single frame must trim to 4 synchronously)
	var hud_kf_scr: GDScript = load("res://scripts/ui/hud_controller.gd") as GDScript
	var hud_kf: Node = hud_kf_scr.new() as Node
	root.add_child(hud_kf)
	await process_frame
	for k_i in range(10):
		hud_kf.call("_on_killfeed", "SEN", 0, "BOT_%d" % k_i, 1, "ak47", (k_i % 2) == 0)
	var kf_box: VBoxContainer = hud_kf.get("_killfeed_box") as VBoxContainer
	_check(is_instance_valid(kf_box) and kf_box.get_child_count() == 4, "HUDController killfeed 10-kill same-frame burst trims synchronously to 4 pills")
	hud_kf.queue_free()
	await process_frame

	# FXPool pooled explosion OmniLight3D regression test (no transient OmniLight3D spawned)
	var fx_pool_light_t: Node3D = fx_cls.new() as Node3D
	root.add_child(fx_pool_light_t)
	await process_frame
	_check(is_instance_valid(fx_pool_light_t.get("_explosion_light")), "FXPool pre-allocates pooled explosion OmniLight3D")
	fx_pool_light_t.call("spawn_explosion", Vector3.ZERO, 4.5, false)
	fx_pool_light_t.call("spawn_explosion", Vector3(2.0, 0.0, 2.0), 4.5, false)
	var tr_root: Node3D = fx_pool_light_t.get("_transient_root") as Node3D
	var spawned_lights: int = 0
	if is_instance_valid(tr_root):
		for tc in tr_root.get_children():
			if tc is OmniLight3D:
				spawned_lights += 1
	_check(spawned_lights == 0, "FXPool spawn_explosion creates 0 transient OmniLight3D nodes")
	fx_pool_light_t.call("clear_holes")
	fx_pool_light_t.queue_free()
	await process_frame

	# v0.23.0 Removed maps (office & nuke) contract
	_check(not ResourceLoader.exists("res://assets/maps/nuke.glb"), "Removed map nuke.glb absent")
	_check(not ResourceLoader.exists("res://assets/maps/office.glb"), "Removed map office.glb absent")
	_check(not ResourceLoader.exists("res://assets/ui/map_nuke.jpg"), "Removed map preview map_nuke.jpg absent")
	_check(not ResourceLoader.exists("res://assets/ui/map_office.jpg"), "Removed map preview map_office.jpg absent")
	var im_ids: Array = _im_scr.get("MAP_IDS") as Array
	_check(not ("nuke" in im_ids) and not ("office" in im_ids), "ImportedMap.MAP_IDS excludes nuke and office")
	var prev_mode: String = str(pd.get("selected_mode"))
	var prev_map: String = str(pd.get("selected_map"))
	pd.set("selected_mode", "5v5")
	pd.set("selected_map", "nuke")
	pd.call("ensure_valid_selection")
	_check(str(pd.get("selected_map")) == "sandstone", "ProfileData falls back from stale nuke to sandstone")
	pd.set("selected_map", "office")
	pd.call("ensure_valid_selection")
	_check(str(pd.get("selected_map")) == "sandstone", "ProfileData falls back from stale office to sandstone")
	pd.set("selected_mode", prev_mode)
	pd.set("selected_map", prev_map)
	var nuke_warm: Array = _mm_scr.call("get_match_warmup_paths", "nuke") as Array
	_check(not nuke_warm.is_empty() and str(nuke_warm[0]) == "res://assets/maps/sandstone.glb", "MatchManager warmup falls back from nuke to sandstone")

	# v0.23.0 Utility viewmodel (grenades & C4) contract
	var wr_util_scr: GDScript = load("res://scripts/player/weapon_rig.gd") as GDScript
	for uid in ["he_grenade", "flashbang", "smoke_grenade", "molotov", "c4_plant", "c4_defuse"]:
		var uspec: Dictionary = wr_util_scr.call("get_utility_visual_spec", uid) as Dictionary
		_check(not uspec.is_empty() and ResourceLoader.exists(str(uspec.get("model", ""))), "WeaponRig utility spec & GLB valid: " + uid)
	var wr_util_t: Node3D = wr_util_scr.new() as Node3D
	root.add_child(wr_util_t)
	await process_frame
	wr_util_t.call("equip", "ak47")
	wr_util_t.call("show_utility", "he_grenade")
	var m_root: Node3D = wr_util_t.get("model_root") as Node3D
	_check(bool(wr_util_t.call("is_showing_utility")) and is_instance_valid(wr_util_t.get("_utility_root")), "WeaponRig show_utility(he_grenade) activates utility node")
	_check(is_instance_valid(m_root) and not m_root.visible, "WeaponRig hides primary weapon during grenade hold")
	wr_util_t.call("update_motion", 0.05, 0.0, 0.0, true, false)
	wr_util_t.call("show_utility", "c4_plant")
	_check(str(wr_util_t.call("get_utility_mode")) == "c4_plant", "WeaponRig switches cleanly to c4_plant mode")
	wr_util_t.call("update_motion", 0.05, 0.0, 0.0, true, false)
	wr_util_t.call("clear_utility", false)
	_check(not bool(wr_util_t.call("is_showing_utility")) and wr_util_t.get("_utility_root") == null and is_instance_valid(m_root) and m_root.visible, "WeaponRig clear_utility restores weapon visibility")
	wr_util_t.queue_free()
	await process_frame

	# v0.23.0 World-tracked multi-source directional damage indicator contract
	var hud_dmg_scr: GDScript = load("res://scripts/ui/hud_controller.gd") as GDScript
	var ang_f: float = float(hud_dmg_scr.call("compute_damage_arc_angle", Vector3.ZERO, Basis.IDENTITY, Vector3(0.0, 0.0, -10.0)))
	var ang_r: float = float(hud_dmg_scr.call("compute_damage_arc_angle", Vector3.ZERO, Basis.IDENTITY, Vector3(10.0, 0.0, 0.0)))
	var ang_l: float = float(hud_dmg_scr.call("compute_damage_arc_angle", Vector3.ZERO, Basis.IDENTITY, Vector3(-10.0, 0.0, 0.0)))
	var ang_rot: float = float(hud_dmg_scr.call("compute_damage_arc_angle", Vector3.ZERO, Basis(Vector3.UP, -PI * 0.5), Vector3(10.0, 0.0, 0.0)))
	_check(absf(ang_f) < 0.02, "Damage arc front angle ~0 rad")
	_check(absf(ang_r - PI * 0.5) < 0.02 and absf(ang_l + PI * 0.5) < 0.02, "Damage arc right/left angles +-PI/2")
	_check(absf(ang_rot) < 0.02, "Damage arc tracks world position when player turns right")
	var hud_dmg_t: Node = hud_dmg_scr.new() as Node
	var dmg_dummy_p: CharacterBody3D = _pc_scr.new() as CharacterBody3D
	root.add_child(dmg_dummy_p)
	root.add_child(hud_dmg_t)
	await process_frame
	hud_dmg_t.set("player", dmg_dummy_p)
	for hit_i in range(5):
		hud_dmg_t.call("_on_damaged", Vector3(float(hit_i) * 10.0, 0.0, -5.0), 25)
	var inds_a: Array = hud_dmg_t.get("_dmg_indicators") as Array
	_check(inds_a.size() == 4, "HUDController caps simultaneous damage indicators at 4")
	var last_pos: Vector3 = Vector3(40.0, 0.0, -5.0)
	hud_dmg_t.call("_on_damaged", last_pos + Vector3(1.0, 0.0, 0.0), 30)
	var inds_b: Array = hud_dmg_t.get("_dmg_indicators") as Array
	_check(inds_b.size() == 4, "HUDController merges nearby damage hit within 2.5m instead of duplicating")
	hud_dmg_t.queue_free()
	dmg_dummy_p.queue_free()
	await process_frame

	# v0.23.0 Haptic feedback contract
	_check(int(gs.call("get_haptic_duration_ms", "fire")) > 0, "GameSettings fire haptic duration > 0")
	_check(int(gs.call("get_haptic_duration_ms", "headshot")) > int(gs.call("get_haptic_duration_ms", "fire")), "GameSettings headshot haptic > fire haptic")
	_check(int(gs.call("get_haptic_duration_ms", "bomb")) > 0 and int(gs.call("get_haptic_duration_ms", "unknown")) == 0, "GameSettings bomb haptic > 0 and unknown == 0")
	_check(bool(gs.get("haptics_enabled")), "GameSettings haptics_enabled defaults to true")
	gs.set("haptics_enabled", false)
	_check(not bool(gs.call("trigger_haptic", "headshot", 0)), "GameSettings trigger_haptic returns false when disabled")
	gs.set("haptics_enabled", true)

	# v0.24.0 Audio buses, music, ambience & VHF radio contract
	var music_idx: int = AudioServer.get_bus_index("Music")
	var amb_idx: int = AudioServer.get_bus_index("Ambience")
	_check(music_idx >= 0 and amb_idx >= 0, "Audio buses Music and Ambience exist")
	if am_node != null:
		var m_paths: Dictionary = am_node.get("MUSIC_PATHS") as Dictionary
		var m_streams: Dictionary = am_node.get("_music_streams") as Dictionary
		var a_paths: Dictionary = am_node.get("AMBIENCE_PATHS") as Dictionary
		var a_streams: Dictionary = am_node.get("_ambience_streams") as Dictionary
		var s_paths: Dictionary = am_node.get("SOUND_PATHS") as Dictionary
		for mk in m_paths:
			_check(FileAccess.file_exists(str(m_paths[mk])) and m_streams.has(mk), "Music track present & loaded: " + str(mk))
		for ak in a_paths:
			_check(FileAccess.file_exists(str(a_paths[ak])) and a_streams.has(ak), "Ambience loop present & loaded: " + str(ak))
		_check(s_paths.has("radio_roger") and s_paths.has("radio_alert"), "Radio SFX keys registered in AudioManager")
		_check(str(am_node.call("get_ambience_for_map", "polygon")) == "amb_indoor", "Polygon uses indoor ambience")
		_check(str(am_node.call("get_ambience_for_map", "sandstone")) == "amb_outdoor", "Sandstone uses outdoor ambience")
		_check(bool(am_node.call("play_music", "lobby_theme", -8.0, true, 0.0)), "AudioManager.play_music(lobby_theme) succeeds")
		_check(str(am_node.call("get_current_music")) == "lobby_theme", "AudioManager tracks active music key")
		am_node.call("stop_music", 0.0)
		_check(str(am_node.call("get_current_music")) == "", "AudioManager.stop_music clears active music key")
		_check(bool(am_node.call("play_ambience", "amb_outdoor", -18.0, 0.0)), "AudioManager.play_ambience(amb_outdoor) succeeds")
		_check(str(am_node.call("get_current_ambience")) == "amb_outdoor", "AudioManager tracks active ambience key")
		am_node.call("stop_ambience", 0.0)
		_check(str(am_node.call("get_current_ambience")) == "", "AudioManager.stop_ambience clears active ambience key")
	var prev_mvol: float = float(gs.get("music_volume"))
	_check(prev_mvol >= 0.0 and prev_mvol <= 1.0, "GameSettings.music_volume in [0, 1]")
	gs.set("music_volume", 0.0)
	gs.call("apply_audio")
	if music_idx >= 0:
		_check(AudioServer.is_bus_mute(music_idx), "Music bus mutes when music_volume is 0")
	gs.set("music_volume", prev_mvol)
	gs.call("apply_audio")

	# v0.24.0 Procedural Molotov viewmodel contract
	var wr_mol_scr: GDScript = load("res://scripts/player/weapon_rig.gd") as GDScript
	var wr_mol_t: Node3D = wr_mol_scr.new() as Node3D
	root.add_child(wr_mol_t)
	await process_frame
	wr_mol_t.call("show_utility", "molotov")
	_check(is_instance_valid(wr_mol_t.get("_molotov_wick")), "WeaponRig show_utility(molotov) builds flame wick")
	wr_mol_t.call("update_motion", 0.05, 0.0, 0.0, true, false)
	wr_mol_t.call("clear_utility", false)
	_check(wr_mol_t.get("_molotov_wick") == null, "WeaponRig clear_utility clears Molotov flame wick")
	wr_mol_t.queue_free()
	await process_frame

	# v0.24.0 Tactical 3-round burst fire mode contract
	_check(bool(wdb.call("supports_burst", "glock_18")) and bool(wdb.call("supports_burst", "famas")), "WeaponDB supports burst on Glock-18 and FAMAS")
	_check(not bool(wdb.call("supports_burst", "ak47")), "WeaponDB AK-47 is not burst-mode capable")
	var burst_p: CharacterBody3D = _pc_scr.new() as CharacterBody3D
	root.add_child(burst_p)
	await process_frame
	burst_p.call("reset_for_round", Vector3.ZERO, 0.0, false, "glock_18", "famas")
	_check(not bool(burst_p.call("is_burst_enabled")) and str(burst_p.call("get_fire_mode_label")) == "OTO", "FAMAS starts in OTO fire mode")
	burst_p.call("toggle_scope")
	_check(bool(burst_p.call("is_burst_enabled")) and str(burst_p.call("get_fire_mode_label")) == "3'LÜ SERİ", "FAMAS toggles to 3'LÜ SERİ via toggle_scope")
	burst_p.call("switch_to_slot", "secondary")
	_check(not bool(burst_p.call("is_burst_enabled")) and str(burst_p.call("get_fire_mode_label")) == "TEK", "Glock-18 starts in TEK fire mode")
	burst_p.call("toggle_scope")
	_check(bool(burst_p.call("is_burst_enabled")) and str(burst_p.call("get_fire_mode_label")) == "3'LÜ SERİ", "Glock-18 toggles to 3'LÜ SERİ via toggle_scope")
	burst_p.queue_free()
	await process_frame

	# v0.25.0 Equipped-in-hand grenades, dual-throw & detachable suppressor contract
	var ov_vel: Vector3 = _pc_scr.call("compute_grenade_throw_velocity", Basis.IDENTITY, Vector3.ZERO, false) as Vector3
	var un_vel: Vector3 = _pc_scr.call("compute_grenade_throw_velocity", Basis.IDENTITY, Vector3.ZERO, true) as Vector3
	var ov_h: float = Vector2(ov_vel.x, ov_vel.z).length()
	var un_h: float = Vector2(un_vel.x, un_vel.z).length()
	_check(ov_h >= 20.0 and ov_vel.y > 4.0 and ov_h > un_h, "Overhand grenade throw velocity (%.1f) exceeds underhand (%.1f)" % [ov_h, un_h])
	_check(bool(wdb.call("has_detachable_suppressor", "m4a1_s")) and bool(wdb.call("has_detachable_suppressor", "usp_s")), "WeaponDB marks M4A1-S and USP-S detachable suppressors")
	_check(not bool(wdb.call("has_detachable_suppressor", "ak47")), "WeaponDB AK-47 has no detachable suppressor")

	var util_p: CharacterBody3D = _pc_scr.new() as CharacterBody3D
	root.add_child(util_p)
	await process_frame
	util_p.call("reset_for_round", Vector3.ZERO, 0.0, false, "usp_s", "m4a1_s")
	var wr_u: Node3D = util_p.get("weapon_rig") as Node3D
	# Suppressor toggle on M4A1-S
	_check(bool(util_p.call("is_weapon_suppressed")) and str(util_p.call("get_fire_mode_label")) == "SUSTURUCULU", "M4A1-S starts suppressed")
	var sup_nodes: Array = wr_u.get("suppressor_nodes") as Array
	_check(sup_nodes.size() >= 1 and (sup_nodes[0] as Node3D).visible, "M4A1-S exposes visible Suppressor* nodes")
	util_p.call("toggle_scope")
	_check(not bool(util_p.call("is_weapon_suppressed")) and str(util_p.call("get_fire_mode_label")) == "SUSTURUCUSUZ", "M4A1-S detaches suppressor via toggle_scope")
	_check(not (sup_nodes[0] as Node3D).visible, "M4A1-S hides Suppressor* mesh when detached")
	util_p.call("toggle_scope")
	_check(bool(util_p.call("is_weapon_suppressed")) and (sup_nodes[0] as Node3D).visible, "M4A1-S re-attaches suppressor cleanly")
	# Suppressor node check on USP-S
	util_p.call("switch_to_slot", "secondary")
	var usp_sup: Array = wr_u.get("suppressor_nodes") as Array
	_check(usp_sup.size() >= 1 and bool(util_p.call("is_weapon_suppressed")), "USP-S exposes Suppressor* nodes and starts suppressed")
	util_p.call("switch_to_slot", "primary")
	# Equipped-in-hand grenade flow
	var g_dict: Dictionary = util_p.get("grenades") as Dictionary
	g_dict["he_grenade"] = 1
	g_dict["molotov"] = 1
	_check(bool(util_p.call("arm_grenade", "he_grenade")), "arm_grenade(he_grenade) equips grenade")
	_check(bool(util_p.call("is_holding_grenade")) and str(wr_u.call("get_utility_mode")) == "he_grenade", "Player holds HE grenade in viewmodel")
	_check(is_instance_valid(wr_u.get("model_root")) and not (wr_u.get("model_root") as Node3D).visible, "Primary weapon hides when grenade is equipped")
	util_p.call("cycle_grenade")
	_check(str(wr_u.call("get_utility_mode")) == "molotov" and is_instance_valid(wr_u.get("_molotov_wick")), "cycle_grenade swaps in-hand model to Molotov")
	util_p.call("switch_to_slot", "primary")
	_check(not bool(util_p.call("is_holding_grenade")) and not bool(wr_u.call("is_showing_utility")) and (wr_u.get("model_root") as Node3D).visible, "Tapping active primary slot holsters grenade and restores gun")
	util_p.call("arm_grenade", "he_grenade")
	_check(bool(util_p.call("begin_grenade_throw", false)) and bool(util_p.get("_grenade_pullback")) and bool(util_p.get("_cooking_grenade")), "begin_grenade_throw starts pullback and preview arc")
	_check(bool(util_p.call("release_grenade_throw")), "release_grenade_throw throws armed grenade")
	_check(int((util_p.get("grenades") as Dictionary)["he_grenade"]) == 0 and not bool(util_p.call("is_holding_grenade")), "Throwing HE decrements count and leaves grenade hold state")
	_check(str(util_p.get("selected_grenade")) == "molotov", "selected_grenade advances to remaining owned Molotov")
	util_p.queue_free()
	await process_frame

	# v0.26.0: Tactical UI overhaul (obsidian theme, home mode strip, 5-tab settings, centered buy bar)
	var uit_scr: GDScript = load("res://scripts/ui/ui_theme.gd") as GDScript
	_check(uit_scr.call("get_slider_grabber", false) != null and uit_scr.call("get_slider_grabber", true) != null, "UITheme generates normal and highlighted slider grabbers")
	var mm_scr_26: GDScript = load("res://scripts/ui/main_menu.gd") as GDScript
	var mm_consts: Dictionary = mm_scr_26.get_script_constant_map()
	_check(float(mm_consts.get("SIDEBAR_W", 999.0)) <= 80.0, "MainMenu sidebar width <= 80px")
	var menu_ps26: PackedScene = ResourceLoader.load("res://scenes/main_menu.tscn") as PackedScene
	if menu_ps26 != null:
		var m26: Node = menu_ps26.instantiate()
		root.add_child(m26)
		await process_frame
		var h_modes: Dictionary = m26.get("_home_mode_btns") as Dictionary
		var s_tabs: Dictionary = m26.get("_set_main_btns") as Dictionary
		_check(h_modes.size() == 5 and h_modes.has("5v5") and h_modes.has("2v2") and h_modes.has("tdm") and h_modes.has("arms_race") and h_modes.has("training"), "Home lobby exposes all 5 instant mode buttons")
		_check(s_tabs.size() == 5 and s_tabs.has("game") and s_tabs.has("video") and s_tabs.has("controls") and s_tabs.has("crosshair") and s_tabs.has("audio"), "Settings studio exposes 5 top-level tabs")
		_check(m26.get("_stage_glow_mat") != null, "3D hangar stage builds soft radial floor glow material")
		m26.queue_free()
		await process_frame

	var hud26: Control = (load("res://scripts/ui/hud_controller.gd") as GDScript).new() as Control
	var mm26_m: Node = (load("res://scripts/gameplay/match_manager.gd") as GDScript).new() as Node
	var pl26: Node3D = (load("res://scripts/player/player_controller.gd") as GDScript).new() as Node3D
	var pm26: Control = (load("res://scripts/ui/pause_menu.gd") as GDScript).new() as Control
	root.add_child(mm26_m)
	root.add_child(pl26)
	root.add_child(hud26)
	root.add_child(pm26)
	pl26.set("team", 0)
	pl26.set("health", 100)
	pl26.set("_spectating", false)
	mm26_m.set("mode", "5v5")
	mm26_m.set("state", "BUY")
	mm26_m.set("attacking_team", 1)
	mm26_m.set("player", pl26)
	mm26_m.set("stats", {"SEN": {"team": 0, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}, "KOBRA": {"team": 1, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}})
	hud26.call("bind_match", mm26_m, pl26, pm26)
	var bp26: HBoxContainer = hud26.get("_buy_prompt_bar") as HBoxContainer
	var bb26: Button = hud26.get("_buy_btn") as Button
	var qb26: Button = hud26.get("_quick_buy_btn") as Button
	_check(is_instance_valid(bp26) and is_equal_approx(bp26.anchor_left, 0.5) and is_equal_approx(bp26.anchor_top, 1.0), "Buy prompt bar is anchored bottom-center")
	_check(is_instance_valid(bb26) and is_instance_valid(qb26), "Buy prompt bar exposes SATIN AL and HIZLI SET buttons")
	mm26_m.call("_emit_hud")
	_check(bp26.visible and bb26.visible and qb26.visible, "Buy prompt buttons visible in BUY phase")
	mm26_m.set("state", "LIVE")
	mm26_m.call("_emit_hud")
	_check(not bp26.visible and not bb26.visible and not qb26.visible, "Buy prompt buttons hide when buy phase closes")
	var slot_btns26: Dictionary = hud26.get("_slot_btns") as Dictionary
	var max_h26: float = 0.0
	for sk26 in slot_btns26:
		var sb26: Button = slot_btns26[sk26] as Button
		if sb26 != null:
			max_h26 = maxf(max_h26, sb26.get_combined_minimum_size().y)
	_check(max_h26 > 0.0 and max_h26 <= 64.0, "Compacted HUD slot strip min height <= 64px (got %.1f)" % max_h26)
	var ins_pos: Vector2 = ((load("res://scripts/ui/touch_controls.gd") as GDScript).call("get_default_norm_pos", "inspect")) as Vector2
	_check(ins_pos.x < 0.40, "TouchControls inspect button stays clear of bottom-center Buy bar (x=%.2f)" % ins_pos.x)
	hud26.queue_free()
	pm26.queue_free()
	pl26.queue_free()
	mm26_m.queue_free()
	await process_frame

	# v0.27.0 checks: PR #18-#20 fixes, RadarCanvas & projection, spotting, multikill callouts
	var mm27_scr: GDScript = load("res://scripts/gameplay/match_manager.gd") as GDScript
	var bot27_scr: GDScript = load("res://scripts/ai/combat_bot.gd") as GDScript
	var tc27_scr: GDScript = load("res://scripts/ui/touch_controls.gd") as GDScript
	var hud27_scr: GDScript = load("res://scripts/ui/hud_controller.gd") as GDScript
	var pl27_scr: GDScript = load("res://scripts/player/player_controller.gd") as GDScript

	# 1. C4 same-frame expiry vs defuse race (PR #19)
	var race_mm: Node = mm27_scr.new() as Node
	var race_pl: Node3D = pl27_scr.new() as Node3D
	race_pl.set("team", 0)
	race_mm.set("mode", "5v5")
	race_mm.set("player", race_pl)
	race_mm.set("attacking_team", 1)
	race_mm.set("state", "LIVE")
	race_mm.set("bomb_planted", true)
	race_mm.set("bomb_timer", 0.01)
	race_mm.set("defusing", true)
	race_mm.set("defuse_team", 0)
	race_mm.set("defuse_duration", 0.01)
	race_mm.set("defuse_progress", 0.99)
	root.add_child(race_mm)
	root.add_child(race_pl)
	race_mm.call("_process", 0.02)
	_check(str(race_mm.get("state")) == "ROUND_END", "Expired C4 resolves before same-frame defuse completion")
	_check(int(race_mm.get("score_bravo")) == 1, "C4 detonation awards round to attacking team")
	_check(not bool(race_mm.get("defusing")), "C4 detonation clears defusing flag")
	race_mm.queue_free()
	race_pl.queue_free()
	await process_frame

	# 2. Bot fuse-window check (PR #18) & spotting transition
	var spot_bot: CharacterBody3D = bot27_scr.new() as CharacterBody3D
	spot_bot.set("team", 1)
	root.add_child(spot_bot)
	spot_bot.set("has_defuse_kit", true)
	_check(bool(spot_bot.call("has_enough_defuse_time", 5.4)), "Defuse-kit bot accepts safe 5s fuse window")
	_check(not bool(spot_bot.call("has_enough_defuse_time", 5.3)), "Defuse-kit bot rejects unsafe 5s fuse window")
	spot_bot.set("has_defuse_kit", false)
	_check(bool(spot_bot.call("has_enough_defuse_time", 10.4)), "No-kit bot accepts safe 10s fuse window")
	_check(not bool(spot_bot.call("has_enough_defuse_time", 10.3)), "No-kit bot rejects unsafe 10s fuse window")
	spot_bot.global_position = Vector3(12.0, 0.0, -8.0)
	spot_bot.call("mark_spotted", 1.0)
	_check(bool(spot_bot.call("is_spotted")), "mark_spotted activates live radar blip")
	spot_bot.set("_spotted_timer", 0.0)
	_check(bool(spot_bot.call("has_last_spotted_marker")), "Expired spotted blip transitions to last-known marker")
	_check((spot_bot.call("get_last_spotted_pos") as Vector3).distance_to(Vector3(12.0, 0.0, -8.0)) < 0.05, "Last-known marker retains spotted world position")
	spot_bot.queue_free()
	await process_frame

	# 3. Simultaneous multi-touch use release guard (PR #20)
	var mt_mm: Node = mm27_scr.new() as Node
	var mt_pl: Node3D = pl27_scr.new() as Node3D
	var mt_tc: Control = tc27_scr.new() as Control
	mt_pl.set("team", 0)
	mt_pl.set("_defusing", true)
	mt_mm.set("player", mt_pl)
	mt_mm.set("state", "LIVE")
	mt_mm.set("bomb_planted", true)
	mt_mm.set("attacking_team", 1)
	mt_mm.set("defusing", true)
	mt_mm.set("defuse_team", 0)
	root.add_child(mt_mm)
	mt_mm.add_to_group("match_manager")
	root.add_child(mt_pl)
	mt_tc.set("player", mt_pl)
	root.add_child(mt_tc)
	var bt_map: Dictionary = mt_tc.get("_btn_touches") as Dictionary
	bt_map[1] = "use"
	bt_map[2] = "use"
	bt_map.erase(1)
	mt_tc.call("_handle_btn", "use", false)
	_check(bool(mt_mm.get("defusing")), "First released use touch preserves active defuse channel")
	bt_map.erase(2)
	mt_tc.call("_handle_btn", "use", false)
	_check(not bool(mt_mm.get("defusing")), "Final released use touch cancels defuse channel")
	mt_tc.queue_free()
	mt_pl.queue_free()
	mt_mm.queue_free()
	await process_frame

	# 4. Radar settings, RadarCanvas hierarchy, projection math, baking & JSON coverage
	_check(bool(gs.get("radar_rotate")), "GameSettings.radar_rotate defaults to true")
	var fwd_proj: Dictionary = hud27_scr.call("project_world_to_radar", Vector3(0.0, 0.0, -10.0), Vector3.ZERO, Basis.IDENTITY, Vector2(142.0, 142.0), Vector2(-46.0, -46.0), 92.0, true, 26.0, 7.0) as Dictionary
	var right_proj: Dictionary = hud27_scr.call("project_world_to_radar", Vector3(10.0, 0.0, 0.0), Vector3.ZERO, Basis.IDENTITY, Vector2(142.0, 142.0), Vector2(-46.0, -46.0), 92.0, true, 26.0, 7.0) as Dictionary
	var far_proj: Dictionary = hud27_scr.call("project_world_to_radar", Vector3(200.0, 0.0, 0.0), Vector3.ZERO, Basis.IDENTITY, Vector2(142.0, 142.0), Vector2(-46.0, -46.0), 92.0, true, 26.0, 7.0) as Dictionary
	_check((fwd_proj["pos"] as Vector2).y < 71.0 and not bool(fwd_proj["clamped"]), "Rotating radar maps forward target upward")
	_check((right_proj["pos"] as Vector2).x > 71.0 and not bool(right_proj["clamped"]), "Rotating radar maps right target to right")
	_check(bool(far_proj["clamped"]), "Rotating radar clamps distant target to perimeter")
	var stat_p1: Dictionary = hud27_scr.call("project_world_to_radar", Vector3(0.0, 0.0, 0.0), Vector3.ZERO, Basis.IDENTITY, Vector2(140.0, 140.0), Vector2(-50.0, -50.0), 100.0, false, 26.0, 4.0) as Dictionary
	var stat_p2: Dictionary = hud27_scr.call("project_world_to_radar", Vector3(20.0, 0.0, 20.0), Vector3.ZERO, Basis.IDENTITY, Vector2(140.0, 140.0), Vector2(-50.0, -50.0), 100.0, false, 26.0, 4.0) as Dictionary
	var sdiff: Vector2 = (stat_p2["pos"] as Vector2) - (stat_p1["pos"] as Vector2)
	_check(is_equal_approx(sdiff.x, sdiff.y), "Static radar overview preserves uniform aspect ratio")

	var hud27: Control = hud27_scr.new() as Control
	root.add_child(hud27)
	var rbg27: PanelContainer = hud27.get("_radar_bg_panel") as PanelContainer
	var rc27: Control = hud27.get("_radar_canvas") as Control
	_check(is_instance_valid(rbg27) and is_instance_valid(rc27) and rc27.get_parent() == rbg27, "RadarCanvas sits as child inside _radar_bg_panel (renders above dark bg)")
	_check(is_instance_valid(rc27) and rc27.clip_contents, "RadarCanvas clips rotated content cleanly inside frame")
	for m_id in ALL_MAPS:
		var rpath: String = "res://assets/maps/%s_radar.json" % m_id
		var rparsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(rpath)) if FileAccess.file_exists(rpath) else null
		var rwalls: Array = (rparsed as Dictionary).get("walls", []) as Array if rparsed is Dictionary else []
		_check(rwalls.size() > 0, "Radar JSON has wall geometry for map %s (%d walls)" % [m_id, rwalls.size()])
	var ss_parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/sandstone_radar.json"))
	var ss_walls: Array[Rect2] = []
	for wi in ((ss_parsed as Dictionary).get("walls", []) as Array):
		var wa: Array = wi as Array
		ss_walls.append(Rect2(float(wa[0]), float(wa[1]), float(wa[2]), float(wa[3])))
	hud27.set("_radar_data", {"bounds": Rect2(-44.0, -42.0, 92.5, 85.0), "walls": ss_walls, "polys": [], "floors": [], "sites": {"A": Vector3(-22.5, 0.0, 23.0), "B": Vector3(-13.5, 0.0, -28.0)}})
	hud27.call("_build_radar_static_cache")
	var rtex27: ImageTexture = hud27.get("_radar_static_texture") as ImageTexture
	var rimg27: Image = rtex27.get_image() if rtex27 != null else null
	var bright_px: int = 0
	if rimg27 != null:
		for ry in range(0, rimg27.get_height(), 4):
			for rx in range(0, rimg27.get_width(), 4):
				if rimg27.get_pixel(rx, ry).r > 0.65:
					bright_px += 1
	_check(bright_px > 25, "Sandstone radar texture bakes outlined bright wall pixels (%d sampled)" % bright_px)
	hud27.queue_free()
	await process_frame

	# 5. Multikill / Ace Turkish callout mapping
	_check(str((mm27_scr.call("get_multikill_callout", 2) as Dictionary).get("title", "")) == "İKİLİ ÖLDÜRME", "Multikill 2 returns Turkish title")
	_check(str((mm27_scr.call("get_multikill_callout", 3) as Dictionary).get("title", "")) == "ÜÇLÜ ÖLDÜRME", "Multikill 3 returns Turkish title")
	_check(str((mm27_scr.call("get_multikill_callout", 4) as Dictionary).get("title", "")) == "DÖRTLÜ ÖLDÜRME", "Multikill 4 returns Turkish title")
	_check(str((mm27_scr.call("get_multikill_callout", 5) as Dictionary).get("title", "")).begins_with("ACE"), "Multikill 5 returns ACE title")

	# v0.28.0 checks: smart buy, rebuy, team economy snapshot, killfeed tags, Armory 4-stat UI
	var mm28: Node = mm27_scr.new() as Node
	var pl28: Node3D = pl27_scr.new() as Node3D
	var bot28: CharacterBody3D = bot27_scr.new() as CharacterBody3D
	pl28.set("team", 0)
	bot28.set("team", 0)
	bot28.set("bot_name", "VANGUARD")
	bot28.set("weapon_id", "m4a1_s")
	bot28.set("bot_money", 4200)
	mm28.set("mode", "5v5")
	mm28.set("state", "BUY")
	mm28.set("attacking_team", 1)
	mm28.set("player", pl28)
	mm28.set("money", 800)
	mm28.set("stats", {"SEN": {"team": 0, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}, "VANGUARD": {"team": 0, "kills": 0, "deaths": 0, "hs": 0, "assists": 0, "mvp": 0}})
	var b_arr28: Array = mm28.get("bots") as Array
	b_arr28.append(bot28)
	root.add_child(mm28)
	root.add_child(pl28)
	root.add_child(bot28)
	pl28.set("armor", 0)
	pl28.set("has_helmet", false)
	pl28.set("has_defuse_kit", false)
	pl28.set("owned_slots", {"primary": "", "secondary": "usp_s", "knife": "knife"})
	var eco_bought: int = int(mm28.call("buy_smart_quick_loadout"))
	_check(eco_bought >= 1 and int(pl28.get("armor")) == 100, "Smart quick buy purchases kevlar on $800 CT pistol round")

	# Full buy ($5200 CT)
	pl28.set("armor", 0)
	pl28.set("has_helmet", false)
	pl28.set("has_defuse_kit", false)
	pl28.set("owned_slots", {"primary": "", "secondary": "usp_s", "knife": "knife"})
	pl28.set("grenades", {"he_grenade": 0, "flashbang": 0, "smoke_grenade": 0, "molotov": 0})
	mm28.set("money", 5200)
	var full_bought: int = int(mm28.call("buy_smart_quick_loadout"))
	var n28: Dictionary = pl28.get("grenades") as Dictionary
	var n_sum28: int = int(n28.get("he_grenade", 0)) + int(n28.get("flashbang", 0)) + int(n28.get("smoke_grenade", 0)) + int(n28.get("molotov", 0))
	_check(full_bought >= 4 and str((pl28.get("owned_slots") as Dictionary).get("primary", "")) == "m4a1_s", "Smart quick buy purchases m4a1_s on $5200 CT full buy")
	_check(bool(pl28.get("has_helmet")) and bool(pl28.get("has_defuse_kit")) and n_sum28 >= 2, "Smart quick buy equips vesthelm, kit, and >=2 grenades")
	_check(bool(mm28.call("has_rebuy_loadout")), "Purchases populate rebuy snapshot")

	# Rebuy after losing gear
	pl28.set("armor", 0)
	pl28.set("has_helmet", false)
	pl28.set("has_defuse_kit", false)
	pl28.set("owned_slots", {"primary": "", "secondary": "usp_s", "knife": "knife"})
	pl28.set("grenades", {"he_grenade": 0, "flashbang": 0, "smoke_grenade": 0, "molotov": 0})
	mm28.set("money", 6000)
	var re_cnt: int = int(mm28.call("rebuy_last_loadout"))
	_check(re_cnt >= 3 and str((pl28.get("owned_slots") as Dictionary).get("primary", "")) == "m4a1_s" and int(pl28.get("armor")) == 100, "rebuy_last_loadout restores primary and armor")

	var econ_snap: Array = mm28.call("get_team_economy_snapshot") as Array
	_check(econ_snap.size() == 2 and str((econ_snap[0] as Dictionary).get("name", "")) == "SEN" and str((econ_snap[1] as Dictionary).get("name", "")) == "VANGUARD", "Team economy snapshot includes player and teammate bot")

	# Killfeed tactical tags
	_check(str((mm27_scr.call("format_kill_tag_badge", "wallbang") as Dictionary).get("text", "")) == "DUVAR", "Kill tag wallbang maps to DUVAR")
	_check(str((mm27_scr.call("format_kill_tag_badge", "smoke") as Dictionary).get("text", "")) == "SİS", "Kill tag smoke maps to SİS")
	_check(str((mm27_scr.call("format_kill_tag_badge", "noscope") as Dictionary).get("text", "")) == "DÜRBÜNSÜZ", "Kill tag noscope maps to DÜRBÜNSÜZ")
	_check(str((mm27_scr.call("format_kill_tag_badge", "blind") as Dictionary).get("text", "")) == "KÖR", "Kill tag blind maps to KÖR")
	mm28.set("state", "LIVE")
	var sample_tags: Array[String] = ["wallbang", "noscope"]
	mm28.call("on_elimination", pl28, bot28, true, "awp", sample_tags)
	var saved_tags: Array = mm28.get("last_kill_tags") as Array
	_check(saved_tags.size() == 2 and str(saved_tags[0]) == "wallbang" and str(saved_tags[1]) == "noscope", "on_elimination records last_kill_tags")
	mm28.queue_free()
	pl28.queue_free()
	bot28.queue_free()
	await process_frame

	# Armory 4-stat detail + no stale ALPHA (SWAT) / BRAVO (SAHA) strings
	var mm_src: String = FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	_check(not mm_src.contains("ALPHA (SWAT)") and not mm_src.contains("BRAVO (SAHA)"), "main_menu.gd contains no stale ALPHA/BRAVO operator strings")
	var menu28: Node = (load("res://scripts/ui/main_menu.gd") as GDScript).new() as Node
	root.add_child(menu28)
	await process_frame
	var bars28: Dictionary = menu28.get("_inv_stat_bars") as Dictionary
	var vals28: Dictionary = menu28.get("_inv_stat_vals") as Dictionary
	_check(bars28.has("dmg") and bars28.has("rpm") and bars28.has("ap") and bars28.has("mag"), "Armory exposes 4 stat bars (dmg/rpm/ap/mag)")
	_check(vals28.has("dmg") and vals28.has("rpm") and vals28.has("ap") and vals28.has("mag"), "Armory exposes 4 numeric stat labels")
	menu28.queue_free()
	await process_frame

	# v0.29.0 checks: CS2-grade volumetric smoke wall, billboard_keep_scale, dense texture, immersion & LOS
	var fx29_scr: GDScript = load("res://scripts/gameplay/fx_pool.gd") as GDScript
	var dense_tex: ImageTexture = fx29_scr.call("get_dense_smoke_texture") as ImageTexture
	var d_img: Image = dense_tex.get_image() if dense_tex != null else null
	_check(d_img != null and d_img.get_pixel(64, 64).a >= 0.98, "Dense smoke texture center pixel is opaque (>= 0.98)")
	_check(d_img != null and d_img.get_pixel(0, 0).a <= 0.05, "Dense smoke texture corner pixel is transparent (<= 0.05)")

	var sg_scr: GDScript = load("res://scripts/gameplay/grenade_entity.gd") as GDScript
	var sg: RigidBody3D = sg_scr.new() as RigidBody3D
	sg.set("kind", "smoke_grenade")
	root.add_child(sg)
	sg.call("_spawn_smoke_cloud", Vector3.ZERO)
	await process_frame
	var smoke_nodes29: Array[Node] = get_nodes_in_group("smoke_clouds")
	_check(smoke_nodes29.size() >= 1, "Smoke grenade spawns ActiveSmokeCloud in smoke_clouds group")
	if not smoke_nodes29.is_empty():
		var sc29: Node3D = smoke_nodes29[smoke_nodes29.size() - 1] as Node3D
		_check(float(sc29.get_meta("radius", 0.0)) >= 4.5, "Smoke cloud radius >= 4.5m")
		var sphere_cnt: int = 0
		var quad_cnt: int = 0
		var all_keep_scale: bool = true
		for ch in sc29.get_children():
			if ch is MeshInstance3D:
				var mi: MeshInstance3D = ch as MeshInstance3D
				if mi.mesh is SphereMesh:
					sphere_cnt += 1
				elif mi.mesh is QuadMesh:
					quad_cnt += 1
					var smat: StandardMaterial3D = mi.material_override as StandardMaterial3D
					if smat == null or smat.billboard_mode != BaseMaterial3D.BILLBOARD_ENABLED or not smat.billboard_keep_scale or mi.scale.x < 4.0:
						all_keep_scale = false
		_check(sphere_cnt >= 4, "Smoke cloud includes >= 4 volumetric core spheres (got %d)" % sphere_cnt)
		_check(quad_cnt >= 14, "Smoke cloud includes >= 14 outer billboard quads (got %d)" % quad_cnt)
		_check(all_keep_scale, "All smoke billboard quads enable BILLBOARD_ENABLED + billboard_keep_scale with scale >= 4.0")
		sc29.remove_from_group("smoke_clouds")
		sc29.queue_free()
	sg.queue_free()
	await process_frame

	var imm_in: float = float(hud27_scr.call("compute_smoke_immersion", Vector3(0.0, 1.5, 0.0), [Vector3.ZERO], [4.6], [1.0]))
	var imm_out: float = float(hud27_scr.call("compute_smoke_immersion", Vector3(6.5, 1.5, 0.0), [Vector3.ZERO], [4.6], [1.0]))
	var imm_fade: float = float(hud27_scr.call("compute_smoke_immersion", Vector3(0.0, 1.5, 0.0), [Vector3.ZERO], [4.6], [0.0]))
	_check(imm_in >= 0.90, "compute_smoke_immersion returns dense fog inside smoke core (got %.2f)" % imm_in)
	_check(is_zero_approx(imm_out), "compute_smoke_immersion returns 0 outside smoke radius")
	_check(is_zero_approx(imm_fade), "compute_smoke_immersion returns 0 when smoke opacity is 0")
	_check(bool(bot27_scr.call("segment_intersects_smoke", Vector3(-8.0, 1.5, 0.0), Vector3(8.0, 1.5, 0.0), Vector3(0.0, 1.65, 0.0), 4.6)), "CombatBot LOS blocked across 4.6m volumetric smoke cloud")

	# v0.30.0 checks: 5-tap frosted shader, UITheme acrylic primitives, 3-zone Buy Menu, CT/T scoreboard, PauseMenu
	var sh30: String = FileAccess.get_file_as_string("res://assets/shaders/frosted_glass.gdshader")
	_check(sh30.contains("SCREEN_PIXEL_SIZE"), "frosted_glass.gdshader uses multi-tap SCREEN_PIXEL_SIZE blur")
	var ui30_scr: GDScript = load("res://scripts/ui/ui_theme.gd") as GDScript
	_check((ui30_scr.get("SO2_HUD_BG") as Color).a >= 0.78, "UITheme.SO2_HUD_BG keeps readable combat HUD opacity (>= 0.78)")
	var ui30_methods: Array = ui30_scr.get_script_method_list()
	var has_fc: bool = false
	var has_rb: bool = false
	for md30 in ui30_methods:
		var mn30: String = str((md30 as Dictionary).get("name", ""))
		if mn30 == "apply_frosted_card":
			has_fc = true
		elif mn30 == "style_rail_btn":
			has_rb = true
	_check(has_fc and has_rb, "UITheme exposes static apply_frosted_card and style_rail_btn")

	var hud30: Control = hud27_scr.new() as Control
	var mm30: Node = (load("res://scripts/gameplay/match_manager.gd") as GDScript).new() as Node
	var pl30: Node3D = (load("res://scripts/player/player_controller.gd") as GDScript).new() as Node3D
	var pm30: Control = (load("res://scripts/ui/pause_menu.gd") as GDScript).new() as Control
	root.add_child(mm30)
	root.add_child(pl30)
	root.add_child(hud30)
	root.add_child(pm30)
	pl30.set("team", 0)
	pl30.set("health", 100)
	pl30.set("armor", 100)
	pl30.set("has_helmet", true)
	pl30.set("_spectating", false)
	mm30.set("mode", "5v5")
	mm30.set("state", "BUY")
	mm30.set("attacking_team", 1)
	mm30.set("money", 4800)
	mm30.set("player", pl30)
	mm30.set("stats", {"SEN": {"team": 0, "kills": 2, "deaths": 0, "hs": 1, "assists": 0, "mvp": 1}})
	hud30.call("bind_match", mm30, pl30, pm30)
	hud30.call("_toggle_buy")
	await process_frame
	var bg30: GridContainer = hud30.get("_buy_grid") as GridContainer
	var bt30: Dictionary = hud30.get("_buy_tab_btns") as Dictionary
	var lo30: VBoxContainer = hud30.get("_buy_loadout_box") as VBoxContainer
	var qg30: VBoxContainer = hud30.get("_buy_quick_gear_box") as VBoxContainer
	var tm30: Label = hud30.get("_buy_timer_lbl") as Label
	_check(is_instance_valid(bg30) and bg30.columns == 2, "3-zone Buy Menu uses 2-column grid")
	_check(bt30.size() == 6, "3-zone Buy Menu rail exposes all 6 WeaponDB categories")
	_check(is_instance_valid(lo30) and lo30.get_child_count() > 0, "Buy Menu active loadout sidebar populated")
	_check(is_instance_valid(qg30) and qg30.get_child_count() > 0, "Buy Menu 1-tap quick gear sidebar populated")
	_check(is_instance_valid(tm30), "Buy Menu exposes live _buy_timer_lbl")
	var slot_btns30: Dictionary = hud30.get("_slot_btns") as Dictionary
	var no_inflated_slots: bool = true
	for sk30 in slot_btns30:
		var sb30: Button = slot_btns30[sk30] as Button
		if is_instance_valid(sb30) and (sb30.icon != null or sb30.custom_minimum_size.y > 64.0):
			no_inflated_slots = false
	_check(no_inflated_slots, "HUD slot strip keeps zero Button.icon inflation")
	hud30.call("_refresh_scoreboard", {"score_a": 3, "score_b": 2, "mode": "5v5", "stats": mm30.get("stats")})
	var sub30: Label = hud30.get("_score_sub_lbl") as Label
	_check(is_instance_valid(sub30) and sub30.text.contains("CT • SAS") and sub30.text.contains("T • PHOENIX"), "Scoreboard subtitle displays CT • SAS / T • PHOENIX")
	_check(is_instance_valid(pm30.get("_exit_dialog") as ConfirmationDialog), "PauseMenu keeps exit confirmation dialog intact")
	hud30.queue_free()
	pm30.queue_free()
	mm30.queue_free()
	pl30.queue_free()
	await process_frame

	# --- v0.31.0: Audio, GameSettings (11 new fields), ProfileData Social/Clan CRUD, Live Lobby & Gear Polish ---
	var am31: Node = root.get_node_or_null("AudioManager")
	_check(am31 != null and am31.has_method("play_ui_hover"), "AudioManager exposes play_ui_hover()")
	_check(ResourceLoader.exists("res://assets/audio/weapons/ak47.wav") and ResourceLoader.exists("res://assets/audio/ui/ui_hover.wav") and ResourceLoader.exists("res://assets/audio/music/lobby_theme.wav"), "Regenerated v0.31.0 audio WAVs load cleanly")

	var gs31: Node = root.get_node_or_null("GameSettings")
	if gs31 != null:
		var gs_keys31 := ["crosshair_outline", "crosshair_alpha", "ui_volume", "ambience_volume", "audio_profile", "viewmodel_preset", "blur_quality", "radar_zoom", "show_damage_numbers", "auto_equip_pickup", "gyro_mode"]
		var all_gs_ok: bool = true
		for gk31 in gs_keys31:
			if gs31.get(gk31) == null:
				all_gs_ok = false
		_check(all_gs_ok, "GameSettings exposes all 11 new v0.31.0 settings")
		var old_bq: int = int(gs31.get("blur_quality"))
		gs31.set("blur_quality", 0)
		var lod0: float = float(ui30_scr.call("get_effective_blur_lod", 2.0))
		gs31.set("blur_quality", 1)
		var lod1: float = float(ui30_scr.call("get_effective_blur_lod", 2.0))
		gs31.set("blur_quality", 2)
		var lod2: float = float(ui30_scr.call("get_effective_blur_lod", 2.0))
		gs31.set("blur_quality", old_bq)
		_check(lod0 == 0.0 and lod1 > 0.0 and lod1 < lod2 and is_equal_approx(lod2, 2.0), "UITheme.get_effective_blur_lod() scales with GameSettings.blur_quality")

	# ProfileData social/clan CRUD with clean save/restore
	var orig_name31: String = str(pd.get("player_name"))
	var orig_stat31: String = str(pd.get("online_status"))
	var orig_friends31: Array = (pd.get("friends") as Array).duplicate(true)
	var orig_reqs31: Array = (pd.get("friend_requests") as Array).duplicate(true)
	var orig_party31: Array = (pd.get("party_members") as Array).duplicate(true)
	var orig_clan31: Dictionary = (pd.get("clan") as Dictionary).duplicate(true)

	_check(bool(pd.call("set_player_name", "TEST_OP31")) and str(pd.get("player_name")) == "TEST_OP31", "ProfileData.set_player_name() updates valid nickname")
	_check(not bool(pd.call("set_player_name", "ab")), "ProfileData.set_player_name() rejects short nickname")
	var req_res31: Dictionary = pd.call("send_friend_request", "SmokeArkadas31") as Dictionary
	_check(bool(req_res31.get("ok", false)), "ProfileData.send_friend_request() records local request")
	var req_id31: String = str((req_res31.get("request", {}) as Dictionary).get("id", ""))
	_check(bool(pd.call("accept_friend_request", req_id31)), "ProfileData.accept_friend_request() promotes request to friend")
	_check(bool(pd.call("toggle_party_member", req_id31)) and (pd.get("party_members") as Array).has(req_id31), "ProfileData.toggle_party_member() adds friend to party")
	var cl_res31: Dictionary = pd.call("create_clan", "Test Klan", "TST", "Smoke Desc", "brand_mark", "#5ec8e5", "ONAYLI", "TR") as Dictionary
	_check(bool(cl_res31.get("ok", false)) and bool(pd.call("has_clan")), "ProfileData.create_clan() creates local clan")
	pd.call("update_clan_announcement", "Yeni duyuru 31")
	_check(str((pd.get("clan") as Dictionary).get("announcement", "")) == "Yeni duyuru 31", "ProfileData.update_clan_announcement() persists announcement")
	pd.call("leave_clan")
	_check(not bool(pd.call("has_clan")), "ProfileData.leave_clan() clears clan")
	_check(bool(pd.call("remove_friend", req_id31)), "ProfileData.remove_friend() removes friend and clears party slot")

	# Restore clean ProfileData state
	pd.set("player_name", orig_name31)
	pd.set("online_status", orig_stat31)
	pd.set("friends", orig_friends31)
	pd.set("friend_requests", orig_reqs31)
	pd.set("party_members", orig_party31)
	pd.set("clan", orig_clan31)
	pd.call("save_profile")

	# MainMenu v0.31.0 widgets & tabs
	if menu_ps != null:
		var m31: Node = menu_ps.instantiate()
		root.add_child(m31)
		await process_frame
		await process_frame
		_check(is_instance_valid(m31.get("_friends_drawer") as Control), "MainMenu builds _friends_drawer")
		_check(is_instance_valid(m31.get("_profile_overlay") as Control), "MainMenu builds _profile_overlay")
		_check((m31.get("_clan_tab_btns") as Dictionary).size() == 4, "MainMenu Clan Hub exposes 4 tabs")
		_check((m31.get("_chat_tab_btns") as Dictionary).size() == 3, "MainMenu Chat exposes 3 tabs")
		m31.queue_free()
		await process_frame

	# Buy Menu gear tab Defuse Kit duplicate subtitle check
	var hud31: Control = hud27_scr.new() as Control
	var mm31: Node = (load("res://scripts/gameplay/match_manager.gd") as GDScript).new() as Node
	var pl31: Node3D = (load("res://scripts/player/player_controller.gd") as GDScript).new() as Node3D
	var pm31: Control = (load("res://scripts/ui/pause_menu.gd") as GDScript).new() as Control
	root.add_child(mm31)
	root.add_child(pl31)
	root.add_child(hud31)
	root.add_child(pm31)
	pl31.set("team", 0)
	pl31.set("has_defuse_kit", false)
	mm31.set("mode", "5v5")
	mm31.set("state", "BUY")
	mm31.set("attacking_team", 1)
	mm31.set("money", 4800)
	mm31.set("player", pl31)
	hud31.call("bind_match", mm31, pl31, pm31)
	hud31.set("_buy_cat", "EKİPMAN")
	hud31.call("_rebuild_buy_grid")
	await process_frame
	var bg31: GridContainer = hud31.get("_buy_grid") as GridContainer
	var kit_dup: bool = false
	if is_instance_valid(bg31):
		for child in bg31.get_children():
			var hits: int = 0
			for lbl in child.find_children("*", "Label", true, false):
				if (lbl as Label).text.contains("İMHA %50 HIZ"):
					hits += 1
			if hits > 1:
				kit_dup = true
	_check(not kit_dup, "Buy Menu Defuse Kit card has no duplicate İMHA %50 HIZ subtitle")
	hud31.queue_free()
	pm31.queue_free()
	mm31.queue_free()
	pl31.queue_free()
	await process_frame

	# v0.32.0 checks: HandPoseIK math, metacarpal skip, 13-weapon equip/reload/cancel, lobby IK
	var hp32: GDScript = load("res://scripts/player/hand_pose_ik.gd") as GDScript
	var rb32: Basis = hp32.call("local_hand_basis", true) as Basis
	var lb32: Basis = hp32.call("local_hand_basis", false) as Basis
	_check(rb32.determinant() > 0.99 and lb32.determinant() > 0.99, "HandPoseIK local hand bases are right-handed (det > 0.99)")
	var rq32: Quaternion = hp32.call("compute_hand_global_rot", true, Vector3.FORWARD, Vector3.LEFT) as Quaternion
	var wt32: Vector3 = hp32.call("compute_wrist_target", true, Vector3.ZERO, rq32) as Vector3
	_check(rq32.is_finite() and wt32.length() > 0.05, "HandPoseIK wrist target offsets behind grip point (%.3fm)" % wt32.length())

	var wr32: Node3D = wr_test_scr.new() as Node3D
	root.add_child(wr32)
	await process_frame
	wr32.call("set_team", 0)
	var wr32_sk: Skeleton3D = wr32.get("_arms_skel") as Skeleton3D
	var meta_found32: bool = false
	if is_instance_valid(wr32_sk):
		var meta_set32: Dictionary = {}
		for hn32 in ["LeftHand", "RightHand"]:
			var hi32: int = wr32_sk.find_bone(hn32)
			if hi32 >= 0:
				for mc32 in wr32_sk.get_bone_children(hi32):
					meta_set32[int(mc32)] = true
		for fd32_raw in [wr32.get("_fingers_l") as Dictionary, wr32.get("_fingers_r") as Dictionary]:
			for grp32 in ["thumb", "index", "other"]:
				for item32_raw in (fd32_raw.get(grp32, []) as Array):
					var bi32: int = int((item32_raw as Dictionary)["idx"])
					if meta_set32.has(bi32):
						meta_found32 = true
	_check(not meta_found32, "HandPoseIK.collect_hand_fingers skips all depth-0 metacarpals")

	var all_w32_ok: bool = true
	var ak_m4_mag_ok: bool = true
	for w_id32 in weapons.keys():
		wr32.call("equip", str(w_id32))
		wr32.call("update_motion", 0.016, 0.0, 0.0, true, false, false, false)
		if is_instance_valid(wr32_sk):
			for bn32 in ["RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]:
				var idx32: int = wr32_sk.find_bone(bn32)
				if idx32 < 0 or not wr32_sk.get_bone_pose_rotation(idx32).is_finite():
					all_w32_ok = false
		if str(w_id32) in ["ak47", "m4a4", "m4a1_s"]:
			var mc_v32: Vector3 = wr32.get("_mag_mesh_center_local") as Vector3
			if mc_v32.length() < 0.05:
				ak_m4_mag_ok = false
	_check(all_w32_ok, "WeaponRig equips all %d weapons with finite 6-bone arm/hand poses" % weapons.size())
	_check(ak_m4_mag_ok, "WeaponRig computes non-zero _mag_mesh_center_local for baked-origin mags (ak47/m4a4/m4a1_s)")

	var reload_restore_ok: bool = true
	for rw32 in ["ak47", "nova"]:
		wr32.call("equip", rw32)
		var mag32: Node3D = wr32.get("mag_node") as Node3D
		var sl32: Node3D = wr32.get("slide_node") as Node3D
		var sh32: Node3D = wr32.get("_reload_shell_node") as Node3D
		var m_base32: Vector3 = wr32.get("_mag_base") as Vector3
		var m_rot32: Vector3 = wr32.get("_mag_base_rot") as Vector3
		var s_base32: Vector3 = wr32.get("_slide_base") as Vector3
		wr32.call("play_reload", 1.8, rw32, 4, true)
		wr32.call("cancel_reload")
		if is_instance_valid(mag32):
			if (not mag32.visible) or (not mag32.position.is_equal_approx(m_base32)) or (not mag32.rotation.is_equal_approx(m_rot32)):
				reload_restore_ok = false
		if is_instance_valid(sl32) and (not sl32.position.is_equal_approx(s_base32)):
			reload_restore_ok = false
		if is_instance_valid(sh32) and sh32.visible:
			reload_restore_ok = false
	_check(reload_restore_ok, "WeaponRig cancel_reload cleanly restores mag visibility/pos/rot, slide, and hides reload shell")
	wr32.queue_free()
	await process_frame

	if menu_ps != null:
		var m32: Node = menu_ps.instantiate()
		root.add_child(m32)
		await process_frame
		await process_frame
		var m32_ok: bool = true
		var m32_sk: Skeleton3D = m32.get("_op_skel") as Skeleton3D
		for mw32 in ["ak47", "usp_s", "knife"]:
			m32.call("_attach_showcase_weapon", mw32)
			var op_w32: Node3D = m32.get("_op_weapon") as Node3D
			if not is_instance_valid(op_w32) or op_w32.position.z < 0.28:
				m32_ok = false
			if is_instance_valid(m32_sk):
				for mbn32 in ["RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]:
					var midx32: int = m32_sk.find_bone(mbn32)
					if midx32 < 0 or not m32_sk.get_bone_pose_rotation(midx32).is_finite():
						m32_ok = false
		_check(m32_ok, "MainMenu equips ak47/usp_s/knife clear of chest (z >= 0.28) with finite HandPoseIK arm poses")
		m32.queue_free()
		await process_frame

	# v0.33.0 checks: full-screen circular sniper scope geometry (16:9 + ultrawide 20:9)
	var sg1: Dictionary = hud27_scr.call("compute_scope_geometry", Vector2(1280.0, 720.0), 1) as Dictionary
	var sg2: Dictionary = hud27_scr.call("compute_scope_geometry", Vector2(1600.0, 720.0), 2) as Dictionary
	_check(
		float(sg1.get("radius", 0.0)) >= 720.0 * 0.48
		and (sg1.get("center", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(640.0, 360.0))
		and str(sg1.get("zoom_label", "")) == "2.2×"
		and float(sg1.get("left_w", 0.0)) > 280.0
		and float(sg1.get("right_x", 1280.0)) < 1000.0,
		"HUDController scope geometry fills 16:9 height with 2.2× label and full side masking"
	)
	_check(
		float(sg2.get("radius", 0.0)) >= 720.0 * 0.48
		and (sg2.get("center", Vector2.ZERO) as Vector2).is_equal_approx(Vector2(800.0, 360.0))
		and str(sg2.get("zoom_label", "")) == "4.5×"
		and float(sg2.get("left_w", 0.0)) > 440.0
		and float(sg2.get("right_x", 1600.0)) < 1160.0,
		"HUDController scope geometry fills 20:9 ultrawide height with 4.5× label and full side masking"
	)
	var hud33: Control = hud27_scr.new() as Control
	root.add_child(hud33)
	hud33.set("_scope_level", 1)
	hud33.queue_redraw()
	await process_frame
	hud33.set("_scope_level", 2)
	hud33.queue_redraw()
	await process_frame
	_check(int(hud33.get("_scope_level")) == 2, "HUDController draws scope levels 1 and 2 cleanly")
	hud33.queue_free()
	await process_frame

	_done = true
	if _fails > 0:
		push_error("Smoke tests finished with %d failure(s) out of %d checks." % [_fails, _checks])
		quit(1)
	else:
		print("SMOKE_OK: checks=%d weapons=%d rigs=2 maps=%d (0 failures)" % [_checks, weapons.size(), ALL_MAPS.size()])
		quit(0)
