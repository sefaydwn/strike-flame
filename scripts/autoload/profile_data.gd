extends Node
## Persistent player profile: credits, XP/rank tiers, K/D/plant/defuse stats,
## claimable tactical missions, weapon skin case roulette, and match selections.

const SAVE_PATH := "user://profile.cfg"

signal profile_changed

var credits: int = 2500
var total_kills: int = 0
var total_deaths: int = 0
var total_headshots: int = 0
var total_plants: int = 0
var total_defuses: int = 0
var total_wins: int = 0
var matches_played: int = 0
var cases_opened: int = 0
var claimed_missions: Array[String] = []

const MODE_MAPS := {
	"5v5": ["sandstone", "sakura", "nuke", "office"],
	"2v2": ["dust2_short", "stornig"],
	"tdm": ["sandstone", "sakura", "office", "dust2_short", "stornig"],
	"arms_race": ["sandstone", "sakura", "office", "dust2_short", "stornig"],
	"training": ["polygon"],
}

var selected_mode: String = "5v5" # "5v5", "2v2", "tdm", "arms_race", "training"
var selected_map: String = "sandstone" # category-filtered 3D GLB maps
var showcase_weapon: String = "ak47"
var training_best_30s: int = 0
var training_best_60s: int = 0
var training_best_hs: int = 0

# Unlocked skin IDs (starts with default + desert_camo + carbon + cyber_ice unlocked)
var unlocked_skins: Array[String] = ["default", "desert_camo", "carbon", "cyber_ice"]
var equipped_skins: Dictionary = {
	"ak47": "carbon",
	"m4a1_s": "cyber_ice",
	"m4a4": "default",
	"famas": "default",
	"awp": "desert_camo",
	"ssg08": "cyber_ice",
	"mp9": "default",
	"p90": "carbon",
	"nova": "default",
	"desert_eagle": "carbon",
	"usp_s": "default",
	"glock_18": "default",
	"knife": "cyber_ice",
}

const MISSIONS := [
	{"id": "k10", "title": "Keskin Başlangıç", "desc": "Toplam 10 rakip ele", "stat": "kills", "goal": 10, "reward": 350},
	{"id": "hs5", "title": "Kafadan Avcı", "desc": "Toplam 5 kafadan vuruş yap", "stat": "hs", "goal": 5, "reward": 400},
	{"id": "win2", "title": "Takım Kaptanı", "desc": "2 maç kazan", "stat": "wins", "goal": 2, "reward": 600},
	{"id": "plant2", "title": "Sabotajcı", "desc": "2 kez C4 kur", "stat": "plants", "goal": 2, "reward": 450},
	{"id": "def2", "title": "Bomba Uzmanı", "desc": "2 kez C4 imha et", "stat": "defuses", "goal": 2, "reward": 500},
	{"id": "k40", "title": "Usta Nişancı", "desc": "Toplam 40 rakip ele", "stat": "kills", "goal": 40, "reward": 950},
	{"id": "hs20", "title": "Cerrahi İsabet", "desc": "Toplam 20 kafadan vuruş yap", "stat": "hs", "goal": 20, "reward": 1000},
	{"id": "win8", "title": "Efsane Seri", "desc": "8 maç kazan", "stat": "wins", "goal": 8, "reward": 1400},
]

const RANK_TIERS := [
	{"id": "silver_1", "name": "Silver I", "min_xp": 0, "color": Color("#8fa6b8")},
	{"id": "silver_2", "name": "Silver II", "min_xp": 900, "color": Color("#9eafc0")},
	{"id": "silver_3", "name": "Silver III", "min_xp": 2100, "color": Color("#aebdce")},
	{"id": "silver_4", "name": "Silver IV", "min_xp": 4000, "color": Color("#c0ccda")},
	{"id": "silver_elite", "name": "Silver Elite", "min_xp": 6500, "color": Color("#d0d9e4")},
	{"id": "silver_elite_master", "name": "Silver Elite Master", "min_xp": 10000, "color": Color("#e0e7ef")},
	{"id": "gold_nova_1", "name": "Gold Nova I", "min_xp": 15000, "color": Color("#e5c45c")},
	{"id": "gold_nova_2", "name": "Gold Nova II", "min_xp": 21500, "color": Color("#e9b94d")},
	{"id": "gold_nova_3", "name": "Gold Nova III", "min_xp": 29500, "color": Color("#f0aa3d")},
	{"id": "gold_nova_master", "name": "Gold Nova Master", "min_xp": 39000, "color": Color("#f59b36")},
	{"id": "master_guardian_1", "name": "Master Guardian I", "min_xp": 50000, "color": Color("#53c9c2")},
	{"id": "master_guardian_2", "name": "Master Guardian II", "min_xp": 63000, "color": Color("#42bdb8")},
	{"id": "master_guardian_elite", "name": "Master Guardian Elite", "min_xp": 78000, "color": Color("#32aaa9")},
	{"id": "distinguished_master_guardian", "name": "Distinguished Master Guardian", "min_xp": 95000, "color": Color("#4a9edb")},
	{"id": "legendary_eagle", "name": "Legendary Eagle", "min_xp": 115000, "color": Color("#6388e6")},
	{"id": "legendary_eagle_master", "name": "Legendary Eagle Master", "min_xp": 138000, "color": Color("#806fe0")},
	{"id": "supreme_master_first_class", "name": "Supreme Master First Class", "min_xp": 164000, "color": Color("#a46ad9")},
	{"id": "global_elite", "name": "Global Elite", "min_xp": 195000, "color": Color("#e3a34b")},
]

func _ready() -> void:
	load_profile()

func get_maps_for_mode(mode_id: String) -> Array[String]:
	var out: Array[String] = []
	var list_var: Variant = MODE_MAPS.get(mode_id, MODE_MAPS["5v5"])
	if list_var is Array:
		for item in (list_var as Array):
			out.append(str(item))
	if out.is_empty():
		out.append("sandstone")
	return out

func ensure_valid_selection() -> void:
	if not MODE_MAPS.has(selected_mode):
		selected_mode = "5v5"
	var allowed: Array[String] = get_maps_for_mode(selected_mode)
	if not allowed.has(selected_map):
		selected_map = allowed[0]

func get_training_best(drill_id: String) -> int:
	match drill_id:
		"timed_30":
			return training_best_30s
		"timed_60":
			return training_best_60s
		"hs_only":
			return training_best_hs
		_:
			return 0

func record_training_score(drill_id: String, score: int, save_now: bool = true) -> bool:
	var updated: bool = false
	match drill_id:
		"timed_30":
			if score > training_best_30s:
				training_best_30s = score
				updated = true
		"timed_60":
			if score > training_best_60s:
				training_best_60s = score
				updated = true
		"hs_only":
			if score > training_best_hs:
				training_best_hs = score
				updated = true
	if updated and save_now:
		save_profile()
	return updated

func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	credits = int(cfg.get_value("stats", "credits", credits))
	total_kills = int(cfg.get_value("stats", "kills", total_kills))
	total_deaths = int(cfg.get_value("stats", "deaths", total_deaths))
	total_headshots = int(cfg.get_value("stats", "headshots", total_headshots))
	total_plants = int(cfg.get_value("stats", "plants", total_plants))
	total_defuses = int(cfg.get_value("stats", "defuses", total_defuses))
	total_wins = int(cfg.get_value("stats", "wins", total_wins))
	matches_played = int(cfg.get_value("stats", "matches", matches_played))
	cases_opened = int(cfg.get_value("stats", "cases_opened", cases_opened))
	selected_mode = str(cfg.get_value("selection", "mode", selected_mode))
	selected_map = str(cfg.get_value("selection", "map", selected_map))
	ensure_valid_selection()
	showcase_weapon = str(cfg.get_value("selection", "showcase_weapon", showcase_weapon))
	training_best_30s = int(cfg.get_value("training", "best_30s", training_best_30s))
	training_best_60s = int(cfg.get_value("training", "best_60s", training_best_60s))
	training_best_hs = int(cfg.get_value("training", "best_hs", training_best_hs))
	var saved_claimed: Variant = cfg.get_value("missions", "claimed", claimed_missions)
	if saved_claimed is Array:
		claimed_missions.clear()
		for m in saved_claimed:
			claimed_missions.append(str(m))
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
	cfg.set_value("stats", "deaths", total_deaths)
	cfg.set_value("stats", "headshots", total_headshots)
	cfg.set_value("stats", "plants", total_plants)
	cfg.set_value("stats", "defuses", total_defuses)
	cfg.set_value("stats", "wins", total_wins)
	cfg.set_value("stats", "matches", matches_played)
	cfg.set_value("stats", "cases_opened", cases_opened)
	cfg.set_value("missions", "claimed", claimed_missions)
	cfg.set_value("selection", "mode", selected_mode)
	cfg.set_value("selection", "map", selected_map)
	cfg.set_value("selection", "showcase_weapon", showcase_weapon)
	cfg.set_value("training", "best_30s", training_best_30s)
	cfg.set_value("training", "best_60s", training_best_60s)
	cfg.set_value("training", "best_hs", training_best_hs)
	cfg.set_value("skins", "unlocked", unlocked_skins)
	cfg.set_value("skins", "equipped", equipped_skins)
	cfg.save(SAVE_PATH)
	profile_changed.emit()

func get_total_xp() -> int:
	return total_kills * 22 + total_headshots * 14 + total_plants * 30 + total_defuses * 40 + total_wins * 140 + matches_played * 35

func get_rank_info() -> Dictionary:
	return get_rank_info_for_xp(get_total_xp())

func get_rank_info_for_xp(xp: int) -> Dictionary:
	var safe_xp: int = maxi(xp, 0)
	var idx: int = 0
	for i in range(RANK_TIERS.size()):
		var tier: Dictionary = RANK_TIERS[i]
		if safe_xp >= int(tier["min_xp"]):
			idx = i
	var current: Dictionary = RANK_TIERS[idx]
	var next_tier: Dictionary = RANK_TIERS[mini(idx + 1, RANK_TIERS.size() - 1)]
	var next_xp: int = int(next_tier["min_xp"])
	var previous_xp: int = int(current["min_xp"])
	var is_maxed: bool = idx == RANK_TIERS.size() - 1
	var progress: float = 1.0 if is_maxed else clampf(float(safe_xp - previous_xp) / maxf(float(next_xp - previous_xp), 1.0), 0.0, 1.0)
	return {
		"id": str(current["id"]),
		"name": str(current["name"]),
		"color": current["color"],
		"xp": safe_xp,
		"next_xp": next_xp,
		"progress": progress,
		"maxed": is_maxed,
	}

func get_mission_progress(stat_key: String) -> int:
	match stat_key:
		"kills": return total_kills
		"hs": return total_headshots
		"wins": return total_wins
		"plants": return total_plants
		"defuses": return total_defuses
	return 0

func claim_mission(m_id: String) -> int:
	if claimed_missions.has(m_id):
		return 0
	for m in MISSIONS:
		var md: Dictionary = m
		if str(md["id"]) == m_id:
			if get_mission_progress(str(md["stat"])) >= int(md["goal"]):
				var rew: int = int(md["reward"])
				claimed_missions.append(m_id)
				credits += rew
				save_profile()
				return rew
	return 0

func get_unclaimed_mission_count() -> int:
	var n: int = 0
	for m in MISSIONS:
		var md: Dictionary = m
		if not claimed_missions.has(str(md["id"])) and get_mission_progress(str(md["stat"])) >= int(md["goal"]):
			n += 1
	return n

func get_equipped_skin(weapon_id: String) -> String:
	return str(equipped_skins.get(weapon_id, "default"))

func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)

func buy_or_equip_skin(weapon_id: String, skin_id: String) -> bool:
	if not WeaponDB.SKINS.has(skin_id):
		return false
	if not is_skin_unlocked(skin_id):
		var price: int = int(WeaponDB.SKINS[skin_id].get("price", 0))
		if credits < price:
			return false
		credits -= price
		unlocked_skins.append(skin_id)
	equipped_skins[weapon_id] = skin_id
	save_profile()
	return true

func open_skin_case(cost: int = 500) -> Dictionary:
	if credits < cost:
		return {"ok": false}
	credits -= cost
	cases_opened += 1
	# Weighted CS2/Standoff 2 case drop probabilities
	var roll: float = randf()
	var pool: Array[String] = []
	if roll < 0.09:
		pool = ["gold", "vector_white"]
	elif roll < 0.36:
		pool = ["crimson", "emerald", "cyber_ice"]
	else:
		pool = ["carbon", "desert_camo"]
	var skin_id: String = pool[randi() % pool.size()]
	var is_dup: bool = unlocked_skins.has(skin_id)
	var refund: int = 0
	if is_dup:
		var base_p: int = int(WeaponDB.SKINS[skin_id].get("price", 300))
		refund = maxi(int(round(float(base_p) * 0.42)), 180)
		credits += refund
	else:
		unlocked_skins.append(skin_id)
	save_profile()
	return {"ok": true, "skin_id": skin_id, "duplicate": is_dup, "refund": refund}

func record_kill(is_headshot: bool) -> void:
	total_kills += 1
	credits += 40 if is_headshot else 25
	if is_headshot:
		total_headshots += 1
	save_profile()

func record_death() -> void:
	total_deaths += 1
	save_profile()

func record_plant() -> void:
	total_plants += 1
	credits += 35
	save_profile()

func record_defuse() -> void:
	total_defuses += 1
	credits += 50
	save_profile()

func record_match_result(won: bool) -> void:
	matches_played += 1
	if won:
		total_wins += 1
		credits += 250
	else:
		credits += 90
	save_profile()
