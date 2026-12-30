extends Node
## Pooled 2D & 3D spatial audio engine with pitch/gain variation.

const SOUND_PATHS := {
	# Weapons
	"ak47": "res://assets/audio/weapons/cc0/ak47.mp3",
	"m4a4": "res://assets/audio/weapons/cc0/ak47.mp3",
	"m4a1_s": "res://assets/audio/weapons/cc0/ak47.mp3",
	"famas": "res://assets/audio/weapons/cc0/ak47.mp3",
	"awp": "res://assets/audio/weapons/cc0/awp.mp3",
	"ssg08": "res://assets/audio/weapons/cc0/awp.mp3",
	"desert_eagle": "res://assets/audio/weapons/cc0/deagle.mp3",
	"glock_18": "res://assets/audio/weapons/cc0/deagle.mp3",
	"usp_s": "res://assets/audio/weapons/cc0/usp_s.mp3",
	"mp9": "res://assets/audio/weapons/cc0/smg.mp3",
	"p90": "res://assets/audio/weapons/cc0/smg.mp3",
	"nova": "res://assets/audio/weapons/cc0/nova.mp3",
	"knife_swing": "res://assets/audio/weapons/knife_swing.wav",
	"knife_hit": "res://assets/audio/weapons/knife_hit.wav",
	"mag_out": "res://assets/audio/weapons/mag_out.wav",
	"mag_in": "res://assets/audio/weapons/mag_in.wav",
	"bolt_rack": "res://assets/audio/weapons/bolt_rack.wav",
	"awp_bolt": "res://assets/audio/weapons/awp_bolt.wav",
	"shotgun_pump": "res://assets/audio/weapons/shotgun_pump.wav",
	"pistol_mag_out": "res://assets/audio/weapons/pistol_mag_out.wav",
	"pistol_mag_in": "res://assets/audio/weapons/pistol_mag_in.wav",
	"pistol_slide": "res://assets/audio/weapons/pistol_slide.wav",
	"smg_mag_out": "res://assets/audio/weapons/smg_mag_out.wav",
	"smg_mag_in": "res://assets/audio/weapons/smg_mag_in.wav",
	"smg_bolt": "res://assets/audio/weapons/smg_bolt.wav",
	"sniper_mag_out": "res://assets/audio/weapons/sniper_mag_out.wav",
	"sniper_mag_in": "res://assets/audio/weapons/sniper_mag_in.wav",
	"shell_insert": "res://assets/audio/weapons/shell_insert.wav",
	"weapon_draw": "res://assets/audio/weapons/weapon_draw.wav",
	"weapon_drop": "res://assets/audio/weapons/weapon_drop.wav",
	"scope_zoom": "res://assets/audio/weapons/scope_zoom.wav",
	"dry_fire": "res://assets/audio/weapons/dry_fire.wav",
	# Combat feedback
	"headshot_dink": "res://assets/audio/combat/headshot_dink.wav",
	"hit_body": "res://assets/audio/combat/hit_body.wav",
	"kill_confirm": "res://assets/audio/combat/kill_confirm.wav",
	"player_hurt": "res://assets/audio/combat/player_hurt.wav",
	"footstep_0": "res://assets/audio/combat/footstep_0.wav",
	"footstep_1": "res://assets/audio/combat/footstep_1.wav",
	"footstep_2": "res://assets/audio/combat/footstep_2.wav",
	"footstep_3": "res://assets/audio/combat/footstep_3.wav",
	"land_thud": "res://assets/audio/combat/land_thud.wav",
	"grenade_pin": "res://assets/audio/combat/grenade_pin.wav",
	"grenade_bounce": "res://assets/audio/combat/grenade_bounce.wav",
	"explosion": "res://assets/audio/combat/explosion.wav",
	"flashbang": "res://assets/audio/combat/flashbang.wav",
	"smoke_pop": "res://assets/audio/combat/smoke_pop.wav",
	"molotov_break": "res://assets/audio/combat/molotov_break.wav",
	"molotov_burn": "res://assets/audio/combat/molotov_burn.wav",
	"smoke_extinguish": "res://assets/audio/combat/smoke_extinguish.wav",
	"step_sand": "res://assets/audio/combat/step_sand.wav",
	"step_metal": "res://assets/audio/combat/step_metal.wav",
	"step_wood": "res://assets/audio/combat/step_wood.wav",
	"step_tile": "res://assets/audio/combat/step_tile.wav",
	"impact_metal": "res://assets/audio/combat/impact_metal.wav",
	"impact_wood": "res://assets/audio/combat/impact_wood.wav",
	"impact_stone": "res://assets/audio/combat/impact_stone.wav",
	"c4_beep": "res://assets/audio/combat/c4_beep.wav",
	"c4_plant": "res://assets/audio/combat/c4_plant.wav",
	"c4_drop": "res://assets/audio/combat/c4_drop.wav",
	"c4_pickup": "res://assets/audio/combat/c4_pickup.wav",
	"c4_defuse_start": "res://assets/audio/combat/c4_defuse_start.wav",
	"c4_defused": "res://assets/audio/combat/c4_defused.wav",
	"kill_double": "res://assets/audio/combat/kill_double.wav",
	"kill_triple": "res://assets/audio/combat/kill_triple.wav",
	"kill_quad": "res://assets/audio/combat/kill_quad.wav",
	"kill_ace": "res://assets/audio/combat/kill_ace.wav",
	"round_win": "res://assets/audio/combat/round_win.wav",
	"round_lose": "res://assets/audio/combat/round_lose.wav",
	# UI (Kenney CC0)
	"ui_click": "res://assets/audio/ui/ui_click.wav",
	"ui_select": "res://assets/audio/ui/ui_select.wav",
	"ui_confirm": "res://assets/audio/ui/ui_confirm.wav",
	"ui_back": "res://assets/audio/ui/ui_back.wav",
	"ui_error": "res://assets/audio/ui/ui_error.wav",
	"ui_switch": "res://assets/audio/ui/ui_switch.wav",
	"ui_buy": "res://assets/audio/ui/ui_buy.wav",
	"ui_hover": "res://assets/audio/ui/ui_hover.wav",
}

const GUNFIRE_KEYS: Array[String] = [
	"ak47", "m4a4", "m4a1_s", "famas", "awp", "ssg08",
	"desert_eagle", "glock_18", "usp_s", "mp9", "p90", "nova",
]

var _streams: Dictionary = {}
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_2d_prio: Array[int] = []
var _pool_2d_time: Array[int] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_3d_prio: Array[int] = []
var _pool_3d_time: Array[int] = []
var _pool_3d_key: Array[String] = []
var _last_play_ms: Dictionary = {}
var _has_sfx_bus: bool = false
var _has_ui_bus: bool = false

func _ready() -> void:
	_has_sfx_bus = AudioServer.get_bus_index("SFX") >= 0
	_has_ui_bus = AudioServer.get_bus_index("UI") >= 0
	for key in SOUND_PATHS:
		var p: String = SOUND_PATHS[key]
		if ResourceLoader.exists(p):
			_streams[key] = ResourceLoader.load(p)
	for i in range(14):
		var p2 := AudioStreamPlayer.new()
		p2.bus = &"SFX" if _has_sfx_bus else &"Master"
		add_child(p2)
		_pool_2d.append(p2)
		_pool_2d_prio.append(-1)
		_pool_2d_time.append(0)
	for i in range(18):
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = &"SFX" if _has_sfx_bus else &"Master"
		p3.max_distance = 68.0
		p3.unit_size = 9.0
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p3)
		_pool_3d.append(p3)
		_pool_3d_prio.append(-1)
		_pool_3d_time.append(0)
		_pool_3d_key.append("")

func _get_key_priority(key: String) -> int:
	if key.begins_with("footstep_") or key.begins_with("step_") or key.begins_with("impact_") or key == "grenade_bounce":
		return 0
	if key.begins_with("c4_") or key.begins_with("kill_") or key.begins_with("round_") or key in [
		"explosion", "flashbang", "headshot_dink", "player_hurt",
		"mag_out", "mag_in", "bolt_rack", "awp_bolt", "shotgun_pump",
		"pistol_mag_out", "pistol_mag_in", "pistol_slide",
		"smg_mag_out", "smg_mag_in", "smg_bolt",
		"sniper_mag_out", "sniper_mag_in", "shell_insert",
	]:
		return 2
	return 1

func _get_3d_cooldown_ms(key: String) -> int:
	if key.begins_with("impact_"):
		return 35
	if key.begins_with("step_") or key.begins_with("footstep_"):
		return 45
	if key == "grenade_bounce":
		return 60
	if key in GUNFIRE_KEYS:
		return 35
	return 0

func _get_3d_active_cap(key: String) -> int:
	if key.begins_with("impact_"):
		return 2
	if key.begins_with("step_") or key.begins_with("footstep_"):
		return 3
	if key in GUNFIRE_KEYS:
		return 4
	return 6

func _pick_2d_slot(incoming_prio: int) -> int:
	var best_idx: int = -1
	var best_prio: int = 99
	var oldest_ms: int = 2147483647
	for i in range(_pool_2d.size()):
		var p: AudioStreamPlayer = _pool_2d[i]
		if not p.playing:
			return i
		var pr: int = _pool_2d_prio[i]
		var tm: int = _pool_2d_time[i]
		if pr <= incoming_prio and (pr < best_prio or (pr == best_prio and tm < oldest_ms)):
			best_prio = pr
			oldest_ms = tm
			best_idx = i
	return best_idx

func _pick_3d_slot(incoming_prio: int) -> int:
	var best_idx: int = -1
	var best_prio: int = 99
	var oldest_ms: int = 2147483647
	for i in range(_pool_3d.size()):
		var p: AudioStreamPlayer3D = _pool_3d[i]
		if not p.playing:
			return i
		var pr: int = _pool_3d_prio[i]
		var tm: int = _pool_3d_time[i]
		if pr <= incoming_prio and (pr < best_prio or (pr == best_prio and tm < oldest_ms)):
			best_prio = pr
			oldest_ms = tm
			best_idx = i
	return best_idx

func _count_3d_active_category(key: String) -> int:
	var count: int = 0
	var is_imp: bool = key.begins_with("impact_")
	var is_step: bool = key.begins_with("step_") or key.begins_with("footstep_")
	for i in range(_pool_3d.size()):
		if not _pool_3d[i].playing:
			continue
		var k: String = _pool_3d_key[i]
		if is_imp and k.begins_with("impact_"):
			count += 1
		elif is_step and (k.begins_with("step_") or k.begins_with("footstep_")):
			count += 1
		elif k == key:
			count += 1
	return count

func _play_2d_on_bus(key: String, volume_db: float, pitch_jitter: float, target_bus: StringName, use_bus_vol: bool) -> void:
	if not _streams.has(key) or _pool_2d.is_empty():
		return
	var sfx_vol: float = float(GameSettings.sfx_volume) if is_instance_valid(GameSettings) else 0.9
	if sfx_vol <= 0.005:
		return
	var prio: int = _get_key_priority(key)
	var slot: int = _pick_2d_slot(prio)
	if slot < 0:
		return
	var p: AudioStreamPlayer = _pool_2d[slot]
	p.bus = target_bus
	p.stream = _streams[key]
	p.volume_db = volume_db if use_bus_vol else (volume_db + linear_to_db(maxf(sfx_vol, 0.001)))
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	_pool_2d_prio[slot] = prio
	_pool_2d_time[slot] = Time.get_ticks_msec()
	p.play()

func play_2d(key: String, volume_db: float = 0.0, pitch_jitter: float = 0.03) -> void:
	_play_2d_on_bus(key, volume_db, pitch_jitter, &"SFX" if _has_sfx_bus else &"Master", _has_sfx_bus)

func play_3d(key: String, world_pos: Vector3, volume_db: float = 0.0, pitch_jitter: float = 0.05, max_dist: float = 62.0, pitch_base: float = 1.0) -> void:
	if not _streams.has(key) or _pool_3d.is_empty():
		return
	if not is_inside_tree():
		return
	var sfx_vol: float = float(GameSettings.sfx_volume) if is_instance_valid(GameSettings) else 0.9
	if sfx_vol <= 0.005:
		return
	var now_ms: int = Time.get_ticks_msec()
	var cd_ms: int = _get_3d_cooldown_ms(key)
	if cd_ms > 0 and now_ms - int(_last_play_ms.get(key, -9999)) < cd_ms:
		return
	if _count_3d_active_category(key) >= _get_3d_active_cap(key):
		return
	var prio: int = _get_key_priority(key)
	var slot: int = _pick_3d_slot(prio)
	if slot < 0:
		return
	var p: AudioStreamPlayer3D = _pool_3d[slot]
	p.bus = &"SFX" if _has_sfx_bus else &"Master"
	p.stream = _streams[key]
	p.global_position = world_pos
	p.max_distance = max_dist
	p.volume_db = volume_db if _has_sfx_bus else (volume_db + linear_to_db(maxf(sfx_vol, 0.001)))
	p.pitch_scale = pitch_base * (randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0)
	_pool_3d_prio[slot] = prio
	_pool_3d_time[slot] = now_ms
	_pool_3d_key[slot] = key
	_last_play_ms[key] = now_ms
	p.play()

func play_footstep(world_pos: Vector3 = Vector3.ZERO, is_local: bool = true, crouching: bool = false, surface: String = "concrete") -> void:
	var key: String = "footstep_%d" % randi_range(0, 3)
	match surface:
		"sand":
			key = "step_sand"
		"metal":
			key = "step_metal"
		"wood":
			key = "step_wood"
		"tile":
			key = "step_tile"
	var vol: float = -15.0 if crouching else (-7.5 if is_local else -9.0)
	if is_local:
		play_2d(key, vol, 0.08)
	else:
		play_3d(key, world_pos, vol, 0.09, 28.0)

func play_surface_impact(world_pos: Vector3, surface: String = "stone") -> void:
	var key: String = "impact_stone"
	if surface == "metal":
		key = "impact_metal"
	elif surface == "wood":
		key = "impact_wood"
	play_3d(key, world_pos, -8.5, 0.09, 32.0)

func stop_all_3d() -> void:
	for i in range(_pool_3d.size()):
		var p: AudioStreamPlayer3D = _pool_3d[i]
		if is_instance_valid(p) and p.playing:
			p.stop()
		_pool_3d_prio[i] = -1
		_pool_3d_key[i] = ""

func play_ui(key: String = "ui_click") -> void:
	_play_2d_on_bus(key, -6.0, 0.015, &"UI" if _has_ui_bus else &"Master", _has_ui_bus)
