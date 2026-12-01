extends Node3D
## Runtime wrapper for the imported Dust II GLB.
## The source asset is normalized to the game's 68 m play-space and receives
## static triangle collision. Keep gameplay spawn/objective data in TacticalMap.

const MODEL_PATH := "res://assets/production/maps/dust_ii.glb"
const TARGET_SPAN := 68.0

func _ready() -> void:
	if not ResourceLoader.exists(MODEL_PATH):
		push_warning("Dust II model is missing: " + MODEL_PATH)
		return
	var packed := ResourceLoader.load(MODEL_PATH) as PackedScene
	if packed == null:
		push_warning("Dust II GLB could not be loaded as a scene.")
		return
	var source := packed.instantiate()
	source.name = "DustII_Imported"
	add_child(source)
	var bounds := _calculate_bounds(source)
	if bounds.size.length_squared() <= 0.0001:
		push_warning("Dust II GLB contains no usable mesh bounds.")
		source.queue_free()
		return
	var horizontal_span := maxf(bounds.size.x, bounds.size.z)
	if horizontal_span <= 0.001:
		push_warning("Dust II GLB has invalid horizontal dimensions.")
		source.queue_free()
		return
	var uniform_scale := TARGET_SPAN / horizontal_span
	source.scale = Vector3.ONE * uniform_scale
	source.position = Vector3(
		-bounds.get_center().x * uniform_scale,
		-bounds.position.y * uniform_scale,
		-bounds.get_center().z * uniform_scale
	)
	# Generate collision from imported mesh surfaces; visual-only detail remains
	# part of the same mesh, avoiding a separate, mismatched greybox collision.
	var mesh_nodes := source.find_children("*", "MeshInstance3D", true, false)
	for candidate in mesh_nodes:
		var mesh_instance := candidate as MeshInstance3D
		if mesh_instance != null and mesh_instance.mesh != null:
			mesh_instance.create_trimesh_collision()
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	set_meta("model_loaded", true)
	set_meta("model_scale", uniform_scale)

func _calculate_bounds(root: Node3D) -> AABB:
	var found := false
	var combined := AABB()
	for candidate in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := candidate as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var mesh_bounds: AABB = mesh_instance.transform * mesh_instance.get_aabb()
		if not found:
			combined = mesh_bounds
			found = true
		else:
			combined = combined.merge(mesh_bounds)
	return combined if found else AABB()
