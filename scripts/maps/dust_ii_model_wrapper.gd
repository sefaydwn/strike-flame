extends Node3D
## Runtime wrapper for the canonical imported Dust II GLB.
## The source is normalized to the game's play-space and receives mesh collision.

const MODEL_PATH := "res://assets/production/maps/de_dust2_-_cs_map.glb"
const TARGET_SPAN := 68.0

func _ready() -> void:
	if not ResourceLoader.exists(MODEL_PATH):
		push_error("Dust II production model is missing: " + MODEL_PATH)
		return
	var packed := ResourceLoader.load(MODEL_PATH) as PackedScene
	if packed == null:
		push_error("Dust II production GLB failed to import as a PackedScene: " + MODEL_PATH)
		return
	var source := packed.instantiate()
	if not source is Node3D:
		source.free()
		push_error("Dust II root must be Node3D.")
		return
	source.name = "DustII_Imported"
	source.visible = true
	add_child(source)
	var bounds := _calculate_bounds(source)
	if bounds.size.length_squared() <= 0.0001:
		push_error("Dust II GLB contains no usable mesh bounds.")
		source.queue_free()
		return
	var horizontal_span := maxf(bounds.size.x, bounds.size.z)
	if horizontal_span <= 0.001:
		push_error("Dust II GLB has invalid horizontal dimensions.")
		source.queue_free()
		return
	var uniform_scale := TARGET_SPAN / horizontal_span
	source.scale = Vector3.ONE * uniform_scale
	source.position = Vector3(
		-bounds.get_center().x * uniform_scale,
		-bounds.position.y * uniform_scale,
		-bounds.get_center().z * uniform_scale
	)
	var mesh_nodes := source.find_children("*", "MeshInstance3D", true, false)
	var collision_count := 0
	var repaired_surface_count := 0
	var visible_mesh_count := 0
	var textured_surface_count := 0
	var fallback_material := _create_fallback_material()
	for candidate in mesh_nodes:
		var mesh_instance := candidate as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		mesh_instance.visible = true
		if mesh_instance.mesh.get_surface_count() > 0 and mesh_instance.get_aabb().size.length_squared() > 0.0001:
			visible_mesh_count += 1
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var source_material: Material = mesh_instance.get_surface_override_material(surface_index)
			if source_material == null:
				source_material = mesh_instance.mesh.surface_get_material(surface_index)
			if source_material is BaseMaterial3D and (source_material as BaseMaterial3D).get("albedo_texture") != null:
				textured_surface_count += 1
		repaired_surface_count += _repair_surface_materials(mesh_instance, fallback_material)
		mesh_instance.create_trimesh_collision()
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("mobile") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		collision_count += 1
	if collision_count == 0 or visible_mesh_count == 0:
		push_error("Dust II GLB imported but contains no visible MeshInstance3D surfaces.")
		source.queue_free()
		return

	# A hidden catch floor prevents a bad spawn coordinate or a tiny collision
	# seam in the imported GLB from dropping the player into the void. It sits
	# just below the normalized map floor and has no visible mesh.
	var safety_floor := StaticBody3D.new()
	safety_floor.name = "DustIISafetyFloor"
	safety_floor.collision_layer = 1
	safety_floor.collision_mask = 1
	var safety_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(TARGET_SPAN + 12.0, 1.0, TARGET_SPAN + 12.0)
	safety_shape.shape = floor_box
	safety_shape.position = Vector3(0.0, -0.62, 0.0)
	safety_floor.add_child(safety_shape)
	add_child(safety_floor)
	set_meta("safety_floor_ready", true)
	set_meta("model_loaded", true)
	set_meta("model_scale", uniform_scale)
	set_meta("collision_mesh_count", collision_count)
	set_meta("visible_mesh_count", visible_mesh_count)
	set_meta("textured_surface_count", textured_surface_count)
	set_meta("repaired_surface_count", repaired_surface_count)
	set_meta("model_bounds", bounds.size)
	print("Dust II production map loaded: %d collision meshes, %d visible meshes, %d textured surfaces, %d material repairs, scale %.5f" % [collision_count, visible_mesh_count, textured_surface_count, repaired_surface_count, uniform_scale])

func _create_fallback_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#b7a184")
	material.roughness = 0.94
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _repair_surface_materials(mesh_instance: MeshInstance3D, fallback: StandardMaterial3D) -> int:
	var repaired := 0
	var surface_count := mesh_instance.mesh.get_surface_count()
	for surface_index in range(surface_count):
		var material: Material = mesh_instance.get_surface_override_material(surface_index)
		if material == null:
			material = mesh_instance.mesh.surface_get_material(surface_index)
		var needs_repair := material == null
		# Imported GLB PBR textures can fail on some Android Compatibility drivers.
		# Use one deterministic fallback material on mobile so the actual map geometry
		# remains visible instead of rendering as black silhouettes.
		var preserve_source_texture := false
		var compatible_material: Material = fallback
		if material is StandardMaterial3D:
			var standard := material as StandardMaterial3D
			# A near-black tint multiplies imported textures into black
			# silhouettes/icons. Copy the source PBR material and correct only
			# that multiplier so stone, sand and prop textures remain intact.
			var black_tint := standard.albedo_color.r < 0.035 and standard.albedo_color.g < 0.035 and standard.albedo_color.b < 0.035
			if black_tint:
				if standard.albedo_texture != null:
					var repaired_standard := standard.duplicate() as StandardMaterial3D
					repaired_standard.albedo_color = Color.WHITE
					repaired_standard.cull_mode = BaseMaterial3D.CULL_DISABLED
					compatible_material = repaired_standard
					preserve_source_texture = true
				else:
					needs_repair = true
			if standard.albedo_texture == null and standard.albedo_color.a < 0.05:
				needs_repair = true
		elif material != null:
			# Custom shader materials from static GLBs may not be portable
			# to the Android Compatibility renderer.
			needs_repair = true
		if needs_repair:
			mesh_instance.set_surface_override_material(surface_index, compatible_material if preserve_source_texture else fallback)
			repaired += 1
	return repaired

func _calculate_bounds(root: Node3D) -> AABB:
	var found := false
	var combined := AABB()
	var root_inverse := root.global_transform.affine_inverse()
	for candidate in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := candidate as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var relative_transform := root_inverse * mesh_instance.global_transform
		var mesh_bounds: AABB = relative_transform * mesh_instance.get_aabb()
		if not found:
			combined = mesh_bounds
			found = true
		else:
			combined = combined.merge(mesh_bounds)
	return combined if found else AABB()
