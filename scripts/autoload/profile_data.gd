extends Node
## Persistent player profile: equipped skins, unlocked skins, credits, stats, and match selection.

const SAVE_PATH := "user://profile.cfg"

signal profile_changed

var credits := 2500
var total_kills := 0
var total_headshots := 0
var total_wins := 0
var matches_played := 0

var selected_mode: String = "5v5" # "5v5", "2v2", "tdm"
var selected_map: String = "dust2" # "dust2", "inferno", "vertigo"
var showcase_weapon := "ak47"

# Unlocked skin IDs per weapon ("all" starts with default + desert_camo + carbon unlocked for immediate fun!)
var unlocked_skins: Array[String] = ["default", "desert_camo", "carbon", "cyber_ice"]
var equipped_skins: Dictionary = {
	"ak47": "carbon",
	"m4a1_s": "cyber_ice",
	"m4a4": "default",
	"awp": "desert_camo",
	"mp9": "default",
	"nova": "default",
	"desert_eagle": "carbon",
	"usp_s": "default",
	"glock_18": "default",
	"knife": "cyber_ice",
}

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	credits = int(cfg.get_value("stats", "credits", credits))
	total_kills = int(cfg.get_value("stats", "kills", total_kills))
	total_headshots = int(cfg.get_value("stats", "headshots", total_headshots))
	total_wins = int(cfg.get_value("stats", "wins", total_wins))
	matches_played = int(cfg.get_value("stats", "matches", matches_played))
	selected_mode = str(cfg.get_value("selection", "mode", selected_mode))
	selected_map = str(cfg.get_value("selection", "map", selected_map))
	if not (selected_mode in ["5v5", "2v2", "tdm"]):
		selected_mode = "5v5"
	if not (selected_map in ["dust2", "inferno", "vertigo"]):
		selected_map = "dust2"
	showcase_weapon = str(cfg.get_value("selection", "showcase_weapon", showcase_weapon))
	var saved_unlocked: Variant = cfg.get_value("skins", "unlocked", unlocked_skins)
	if saved_unlocked is Array:
		unlocked_skins.clear()
		for s in saved_unlocked:
			unlocked_skins.append(str(s))
	var saved_eq: Variant = cfg.get_value("skins", "equipped", equipped_skins)
	if saved_eq is Dictionary:
		for k in saved_eq:
			equipped_skins[str(k)] = str(saved_eq[k])

func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "credits", credits)
	cfg.set_value("stats", "kills", total_kills)
	cfg.set_value("stats", "headshots", total_headshots)
	cfg.set_value("stats", "wins", total_wins)
	cfg.set_value("stats", "matches", matches_played)
	cfg.set_value("selection", "mode", selected_mode)
	cfg.set_value("selection", "map", selected_map)
	cfg.set_value("selection", "showcase_weapon", showcase_weapon)
	cfg.set_value("skins", "unlocked", unlocked_skins)
	cfg.set_value("skins", "equipped", equipped_skins)
	cfg.save(SAVE_PATH)
	profile_changed.emit()

func get_equipped_skin(weapon_id: String) -> String:
	return str(equipped_skins.get(weapon_id, "default"))

func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)

func buy_or_equip_skin(weapon_id: String, skin_id: String) -> bool:
	if not WeaponDB.SKINS.has(skin_id):
		return false
	if not is_skin_unlocked(skin_id):
		var price := int(WeaponDB.SKINS[skin_id].get("price", 0))
		if credits < price:
			return false
		credits -= price
		unlocked_skins.append(skin_id)
	equipped_skins[weapon_id] = skin_id
	save_profile()
	return true

func record_kill(is_headshot: bool) -> void:
	total_kills += 1
	credits += 40 if is_headshot else 25
	if is_headshot:
		total_headshots += 1
	save_profile()

func record_match_result(won: bool) -> void:
	matches_played += 1
	if won:
		total_wins += 1
		credits += 250
	else:
		credits += 90
	save_profile()
