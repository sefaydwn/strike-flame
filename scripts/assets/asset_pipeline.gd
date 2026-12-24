extends Node
## Central asset resolver for production-quality imported scenes and optional PCK content.
## Runtime code uses stable keys; visual assets can be replaced without rewriting gameplay.

const OPTIONAL_PACK_PATH := "user://content/strike_flame_assets.pck"
const ASSET_ROOT := "res://assets/production/"
const DUST_II_MODEL_PATH := ASSET_ROOT + "maps/de_dust2_-_cs_map.glb"

var _mounted_pack := false
var _scene_cache: Dictionary = {}

func _ready() -> void:
	_mount_optional_pack()

func _mount_optional_pack() -> void:
	if not FileAccess.file_exists(OPTIONAL_PACK_PATH):
		return
	var mounted := ProjectSettings.load_resource_pack(OPTIONAL_PACK_PATH, false)
	if mounted:
		_mounted_pack = true
		print("Strike Flame: optional production asset pack mounted.")
	else:
		push_warning("Strike Flame: asset pack could not be mounted: %s" % OPTIONAL_PACK_PATH)

func is_external_pack_mounted() -> bool:
	return _mounted_pack

func load_scene(asset_key: String) -> PackedScene:
	var normalized := asset_key.strip_edges().to_lower()
	if normalized.is_empty() or normalized.contains("..") or normalized.begins_with("/"):
		return null
	if _scene_cache.has(normalized):
		return _scene_cache[normalized] as PackedScene
	var candidates := [
		ASSET_ROOT + normalized + ".tscn",
		ASSET_ROOT + normalized + ".glb"
	]
	for path in candidates:
		if not ResourceLoader.exists(path):
			continue
		var resource := ResourceLoader.load(path)
		if resource is PackedScene:
			_scene_cache[normalized] = resource
			return resource as PackedScene
	return null

func instantiate_scene(asset_key: String) -> Node3D:
	var packed := load_scene(asset_key)
	if packed == null:
		return null
	var instance := packed.instantiate()
	if instance is Node3D:
		return instance as Node3D
	instance.free()
	return null

func instantiate_character(team_key: String) -> Node3D:
	return instantiate_scene("characters/" + team_key)

func instantiate_weapon(weapon_key: String) -> Node3D:
	var safe_key := weapon_key.to_lower().strip_edges().replace(" ", "_").replace("-", "_")
	var aliases := {
		"ak_47": "ak47",
		"galil_ar": "galil_ar",
		"dual_berettas": "dual_berettas",
		"cz75_auto": "cz75",
		"zeus_x27": "zeus"
	}
	safe_key = str(aliases.get(safe_key, safe_key))
	return instantiate_scene("weapons/" + safe_key)

func instantiate_map(map_key: String) -> Node3D:
	var safe_key := map_key.strip_edges().to_lower().replace(" ", "_")
	var path := ASSET_ROOT + "maps/" + safe_key + ".tscn"
	if not ResourceLoader.exists(path):
		return null
	if safe_key == "dust_ii" and not ResourceLoader.exists(DUST_II_MODEL_PATH):
		push_error("Dust II wrapper exists but its canonical production GLB is missing: " + DUST_II_MODEL_PATH)
		return null
	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		push_error("Production map wrapper could not be loaded: " + path)
		return null
	var instance := packed.instantiate()
	if instance is Node3D:
		return instance as Node3D
	instance.free()
	return null

func clear_scene_cache() -> void:
	_scene_cache.clear()
