extends Node
## Local offline profile and career statistics. No account/network dependency.

const SAVE_PATH := "user://strike_flame_profile.cfg"

var player_name := "FRAG"
var matches_played := 0
var wins := 0
var losses := 0
var kills := 0
var deaths := 0
var experience := 0
var level := 1
var credits := 102
var gold := 121.88

func _ready() -> void:
	_load_profile()

func _load_profile() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	player_name = str(config.get_value("profile", "player_name", player_name))
	matches_played = int(config.get_value("stats", "matches_played", 0))
	wins = int(config.get_value("stats", "wins", 0))
	losses = int(config.get_value("stats", "losses", 0))
	kills = int(config.get_value("stats", "kills", 0))
	deaths = int(config.get_value("stats", "deaths", 0))
	experience = int(config.get_value("profile", "experience", 0))
	level = maxi(1, int(config.get_value("profile", "level", 1)))
	credits = int(config.get_value("wallet", "credits", credits))
	gold = float(config.get_value("wallet", "gold", gold))

func save_profile() -> void:
	var config := ConfigFile.new()
	config.set_value("profile", "player_name", player_name)
	config.set_value("profile", "experience", experience)
	config.set_value("profile", "level", level)
	config.set_value("stats", "matches_played", matches_played)
	config.set_value("stats", "wins", wins)
	config.set_value("stats", "losses", losses)
	config.set_value("stats", "kills", kills)
	config.set_value("stats", "deaths", deaths)
	config.set_value("wallet", "credits", credits)
	config.set_value("wallet", "gold", gold)
	config.save(SAVE_PATH)

func record_match(won: bool, match_kills: int, match_deaths: int) -> void:
	matches_played += 1
	if won:
		wins += 1
	else:
		losses += 1
	kills += maxi(match_kills, 0)
	deaths += maxi(match_deaths, 0)
	experience += 250 + maxi(match_kills, 0) * 25 + (150 if won else 0)
	level = 1 + int(experience / 1000)
	save_profile()

func get_kd_ratio() -> float:
	return float(kills) / float(maxi(deaths, 1))

func get_win_rate() -> float:
	return 100.0 * float(wins) / float(maxi(matches_played, 1))
