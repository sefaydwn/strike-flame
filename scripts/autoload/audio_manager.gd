extends Node
## Pooled 2D & 3D spatial audio engine with pitch/gain variation.

const SOUND_PATHS := {
	# Weapons
	"ak47": "res://assets/audio/weapons/ak47.wav",
	"m4a4": "res://assets/audio/weapons/m4a4.wav",
	"m4a1_s": "res://assets/audio/weapons/m4a1_s.wav",
	"famas": "res://assets/audio/weapons/famas.wav",
	"awp": "res://assets/audio/weapons/awp.wav",
	"ssg08": "res://assets/audio/weapons/ssg08.wav",
	"desert_eagle": "res://assets/audio/weapons/desert_eagle.wav",
	"glock_18": "res://assets/audio/weapons/glock_18.wav",
	"usp_s": "res://assets/audio/weapons/usp_s.wav",
	"mp9": "res://assets/audio/weapons/mp9.wav",
	"p90": "res://assets/audio/weapons/p90.wav",
	"nova": "res://assets/audio/weapons/nova.wav",
	"knife_swing": "res://assets/audio/weapons/knife_swing.wav",
	"knife_hit": "res://assets/audio/weapons/knife_hit.wav",
	"mag_out": "res://assets/audio/weapons/mag_out.wav",
	"mag_in": "res://assets/audio/weapons/mag_in.wav",
	"bolt_rack": "res://assets/audio/weapons/bolt_rack.wav",
	"awp_bolt": "res://assets/audio/weapons/awp_bolt.wav",
	"shotgun_pump": "res://assets/audio/weapons/shotgun_pump.wav",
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

var _streams: Dictionary = {}
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _idx_2d := 0
var _idx_3d := 0

func _ready() -> void:
	for key in SOUND_PATHS:
		var p: String = SOUND_PATHS[key]
		if ResourceLoader.exists(p):
			_streams[key] = ResourceLoader.load(p)
	for i in range(14):
		var p2 := AudioStreamPlayer.new()
		add_child(p2)
		_pool_2d.append(p2)
	for i in range(18):
		var p3 := AudioStreamPlayer3D.new()
		p3.max_distance = 68.0
		p3.unit_size = 9.0
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p3)
		_pool_3d.append(p3)

func play_2d(key: String, volume_db: float = 0.0, pitch_jitter: float = 0.03) -> void:
	if key in ["mag_out", "mag_in", "bolt_rack", "awp_bolt", "shotgun_pump"]:
		volume_db -= 4.0
		pitch_jitter = minf(pitch_jitter, 0.015)
	if not _streams.has(key) or _pool_2d.is_empty():
		return
	var sfx_vol := float(GameSettings.sfx_volume) if is_instance_valid(GameSettings) else 0.9
	if sfx_vol <= 0.005:
		return
	var p := _pool_2d[_idx_2d]
	_idx_2d = (_idx_2d + 1) % _pool_2d.size()
	p.stream = _streams[key]
	p.volume_db = volume_db + linear_to_db(maxf(sfx_vol, 0.001))
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.play()

func play_3d(key: String, world_pos: Vector3, volume_db: float = 0.0, pitch_jitter: float = 0.05, max_dist: float = 62.0, pitch_base: float = 1.0) -> void:
	if not _streams.has(key) or _pool_3d.is_empty():
		return
	if not is_inside_tree():
		return
	var sfx_vol := float(GameSettings.sfx_volume) if is_instance_valid(GameSettings) else 0.9
	if sfx_vol <= 0.005:
		return
	var p := _pool_3d[_idx_3d]
	_idx_3d = (_idx_3d + 1) % _pool_3d.size()
	p.stream = _streams[key]
	p.global_position = world_pos
	p.max_distance = max_dist
	p.volume_db = volume_db + linear_to_db(maxf(sfx_vol, 0.001))
	p.pitch_scale = pitch_base * (randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0)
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
	var vol := -15.0 if crouching else (-7.5 if is_local else -9.0)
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
	for p in _pool_3d:
		if is_instance_valid(p) and p.playing:
			p.stop()

func play_ui(key: String = "ui_click") -> void:
	play_2d(key, -6.0, 0.015)
