extends SceneTree
## Headless diagnostic for authored production assets.
## Run: godot --headless --path . --script res://scripts/assets/validate_production_assets.gd

const Catalog = preload("res://scripts/weapons/weapon_catalog.gd")
const ROOT := "res://assets/production/"

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	var required: Array[String] = [
		"characters/alpha",
		"characters/bravo"
	]
	for weapon_id in Catalog.WEAPONS:
		var weapon: Dictionary = Catalog.WEAPONS[weapon_id]
		var slot := str(weapon.get("slot", ""))
		if slot == "primary" or slot == "secondary":
			required.append("weapons/" + str(weapon_id))

	var missing: Array[String] = []
	var found := 0
	for map_key in ["dust_ii", "office"]:
		if ResourceLoader.exists(ROOT + "maps/" + map_key + ".tscn"):
			found += 1
		else:
			missing.append("maps/" + map_key + ".tscn (complete map wrapper required)")
	for asset_key in required:
		var tscn_path := ROOT + asset_key + ".tscn"
		var glb_path := ROOT + asset_key + ".glb"
		if ResourceLoader.exists(tscn_path) or ResourceLoader.exists(glb_path):
			found += 1
		else:
			missing.append(asset_key)

	print("Strike Flame production asset audit")
	print("Available authored scenes: %d / %d" % [found, required.size() + 1])
	if missing.is_empty():
		print("All required map, team-character and firearm scene paths are present.")
	else:
		print("Missing authored assets (%d):" % missing.size())
		for asset_key in missing:
			print("  - " + asset_key)
		print("Missing files use the existing prototype fallback; this audit does not imply model quality or runtime correctness.")
	quit(0)
