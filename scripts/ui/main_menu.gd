extends Node3D
## Standoff 2-inspired 7-screen frosted-glass Mobile Lobby for STRIKE FLAME (1280x720).
## Original branding, original procedural weapon finishes, blank currencies/prices ("—"),
## and realistic PBR Grab3D rigged operators on an atmospheric slate-indigo 3D studio stage.

class CrosshairPreview extends Control:
	var backdrop_mode: String = "sandstone"
	var _bg_cache: Dictionary = {}

	func _init() -> void:
		clip_contents = true

	func _get_bg_tex(bg_id: String) -> Texture2D:
		if _bg_cache.has(bg_id):
			return _bg_cache[bg_id] as Texture2D
		var path: String = "res://assets/ui/map_%s.jpg" % bg_id
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = ResourceLoader.load(path) as Texture2D
		_bg_cache[bg_id] = tex
		return tex

	func _draw() -> void:
		var sz: Vector2 = size
		var c: Vector2 = sz * 0.5
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.04, 0.052, 0.075, 0.96), true)
		if backdrop_mode != "dark":
			var bg_tex: Texture2D = _get_bg_tex(backdrop_mode)
			if bg_tex != null:
				var ts: Vector2 = bg_tex.get_size()
				if ts.x > 0.0 and ts.y > 0.0:
					var scale_f: float = maxf(sz.x / ts.x, sz.y / ts.y)
					var draw_sz: Vector2 = ts * scale_f
					var draw_pos: Vector2 = (sz - draw_sz) * 0.5
					draw_texture_rect(bg_tex, Rect2(draw_pos, draw_sz), false, Color(0.88, 0.92, 0.98, 0.92))
					draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.04, 0.07, 0.22), true)
		else:
			var gc: Color = Color(0.45, 0.58, 0.74, 0.12)
			for gx in range(20, int(sz.x), 24):
				draw_line(Vector2(float(gx), 0.0), Vector2(float(gx), sz.y), gc, 1.0)
			for gy in range(20, int(sz.y), 24):
				draw_line(Vector2(0.0, float(gy)), Vector2(sz.x, float(gy)), gc, 1.0)
		draw_rect(Rect2(Vector2.ONE * 0.5, sz - Vector2.ONE), Color(0.75, 0.86, 0.98, 0.22), false, 1.0)

		var raw_col: Color = GameSettings.crosshair_color if is_instance_valid(GameSettings) else Color("#3de89a")
		var alpha: float = GameSettings.crosshair_alpha if is_instance_valid(GameSettings) else 0.95
		var outline: bool = GameSettings.crosshair_outline if is_instance_valid(GameSettings) else true
		var col: Color = Color(raw_col.r, raw_col.g, raw_col.b, alpha)
		var csz: float = GameSettings.crosshair_size if is_instance_valid(GameSettings) else 7.0
		var gap: float = GameSettings.crosshair_gap if is_instance_valid(GameSettings) else 4.5
		var th: float = GameSettings.crosshair_thickness if is_instance_valid(GameSettings) else 2.0
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			if outline:
				draw_line(c + d * gap, c + d * (gap + csz), Color(0.0, 0.0, 0.0, 0.82 * alpha), th + 1.8)
			draw_line(c + d * gap, c + d * (gap + csz), col, th)
		if is_instance_valid(GameSettings) and GameSettings.crosshair_dot:
			if outline:
				draw_circle(c, 2.4, Color(0.0, 0.0, 0.0, 0.86 * alpha))
			draw_circle(c, 1.4, col)

const SIDEBAR_W := 74.0
const NAV_ORDER := ["play", "inv", "shop", "market", "clan", "set", "chat"]
const NAV_ICONS := {
	"play": "nav_play",
	"inv": "nav_inv",
	"shop": "nav_shop",
	"market": "nav_market",
	"clan": "nav_clan",
	"set": "nav_settings",
	"chat": "nav_chat",
}
const NAV_LABELS := {
	"play": "OYNA",
	"inv": "ENVANTER",
	"shop": "MAĞAZA",
	"market": "PAZAR",
	"clan": "KLAN",
	"set": "AYARLAR",
	"chat": "SOHBET",
}
const MODE_META := {
	"5v5": {"title": "5v5 REKABETÇİ", "sub": "C4 İmha • İlk 13 Raunt"},
	"2v2": {"title": "2v2 YOLDAŞ", "sub": "Tek Bölge • İlk 5 Raunt"},
	"tdm": {"title": "ÖLÜM MAÇI", "sub": "Hızlı Doğuş • 30 Skor"},
	"arms_race": {"title": "SİLAH YARIŞI", "sub": "13 Silah • Bıçak Finali"},
	"training": {"title": "ANTRENMAN", "sub": "Poligon • Egzersiz & Silah"},
}
const MAP_META := {
	"sandstone": {"title": "SANDSTONE", "sub": "3D Orijinal • Çeşme / Balkon"},
	"sakura": {"title": "SAKURA", "sub": "5v5 • Tapınak & Kiraz Bahçesi"},
	"dust2_short": {"title": "DUST II SHORT", "sub": "2v2 • Tek Bölge (A)"},
	"stornig": {"title": "STORNIG", "sub": "2v2 • Konteyner Avlusu"},
	"polygon": {"title": "POLİGON", "sub": "Antrenman • Atış & Hedefler"},
}
const RARITY_COLOR := {
	"COMMON": Color("#7c8ea8"),
	"RARE": Color("#4a8fd9"),
	"EPIC": Color("#9f6be0"),
	"LEGENDARY": Color("#e8a838"),
}
const SKIN_ORDER := ["default", "desert_camo", "carbon", "cyber_ice", "crimson", "emerald", "vector_white", "gold"]
const SHOP_DARK_CASES := [
	{"name": "Vanguard Kasası", "sub": "Koleksiyon I"},
	{"name": "Çöl Operasyon Kasası", "sub": "Saha Serisi"},
	{"name": "Gece Gölge Kasası", "sub": "Taktik Seri"},
	{"name": "Alev Çekirdeği Kasası", "sub": "Özel Seri"},
]
const SHOP_LIGHT_CRATES := [
	{"name": "Taktik İkmal Kutusu", "sub": "Standart Kutu"},
	{"name": "Kuzey Serisi Kutusu", "sub": "Soğuk Seri"},
	{"name": "Saha Destek Kutusu", "sub": "Ekipman"},
	{"name": "Koleksiyon Kutusu", "sub": "Özel Kutu"},
]

# 3D Stage
var _cam: Camera3D
var _op_pivot: Node3D
var _op_model: Node3D
var _op_weapon: Node3D
var _op_skel: Skeleton3D
var _breath_bones: Array = []
var _head_bone_idx: int = -1
var _head_bone_rest: Quaternion = Quaternion.IDENTITY
var _op_wpn_base_pos: Vector3 = Vector3.ZERO
var _op_arm_bones: Dictionary = {}
var _op_arm_rest_rots: Dictionary = {}
var _op_arm_lengths: Dictionary = {}
var _op_arm_child_dirs: Dictionary = {}
var _op_fingers_r: Dictionary = {}
var _op_fingers_l: Dictionary = {}
var _op_r_grip: Node3D = null
var _op_l_grip: Node3D = null
var _op_showcase_wid: String = "ak47"
var _stage_glow_mat: StandardMaterial3D
var _anim_time: float = 0.0
var _cam_fov_pulse: float = 0.0
var _showcase_team: int = 0
var _target_yaw: float = -0.26
var _current_yaw: float = -0.26
var _dragging: bool = false
var _last_x: float = 0.0
var _wpn_cache: Dictionary = {}
var _char_cache: Dictionary = {}

# UI State
var _ui: Control
var _active_page: String = "play"
var _nav_btns: Dictionary = {}
var _nav_bars: Dictionary = {}
var _pages: Dictionary = {}
var _mode_overlay: Control
var _missions_overlay: Control
var _friends_drawer: Control
var _friends_panel: PanelContainer
var _friends_tab: String = "friends"
var _friends_tab_btns: Dictionary = {}
var _friends_list_host: VBoxContainer
var _friends_status_btns: Dictionary = {}
var _profile_overlay: Control
var _profile_card: PanelContainer
var _profile_body_host: VBoxContainer
var _hud_editor: HudEditorOverlay
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_tween: Tween

# Home refs
var _stage_rim_light: OmniLight3D
var _home_name_lbl: Label
var _home_clan_tag_lbl: Label
var _home_status_dot: ColorRect
var _party_count_lbl: Label
var _party_slots_row: HBoxContainer
var _friends_badge_bg: PanelContainer
var _friends_badge_lbl: Label
var _rank_lbl: Label
var _home_stat_lbl: Label
var _xp_bar: ProgressBar
var _mission_badge: Label
var _map_banner_tex: TextureRect
var _map_banner_title: Label
var _map_banner_sub: Label
var _map_mode_lbl: Label
var _home_mode_btns: Dictionary = {}
var _home_ct_btn: Button
var _home_t_btn: Button
var _home_wpn_tex: TextureRect
var _home_wpn_name: Label
var _home_wpn_skin: Label
var _home_mission_lbl: Label
var _home_mission_prog: Label
var _home_mission_bar: ProgressBar
var _set_bg_mode: String = "sandstone"

# Inventory refs
var _inv_cat: String = "TÜMÜ"
var _inv_grid: GridContainer
var _inv_cat_btns: Dictionary = {}
var _inv_selected_wpn: String = "ak47"
var _inv_detail_tex: TextureRect
var _inv_detail_name: Label
var _inv_detail_cat: Label
var _inv_stat_bars: Dictionary = {}
var _inv_stat_vals: Dictionary = {}
var _inv_ct_btn: Button
var _inv_t_btn: Button
var _inv_finish_row: HBoxContainer
var _inv_equip_btn: Button

# Shop / Market / Clan / Chat / Settings refs
var _shop_tab: String = "store"
var _shop_tab_btns: Dictionary = {}
var _shop_grid_host: Control
var _mkt_tab: String = "market"
var _mkt_tab_btns: Dictionary = {}
var _mkt_content_lbl: Label
var _clan_tab: String = "create"
var _clan_tab_btns: Dictionary = {}
var _clan_body_host: Control
var _clan_search_query: String = ""
var _clan_region_filter: String = "TÜMÜ"
var _clan_form: Dictionary = {"name": "", "tag": "", "desc": "", "emblem": "brand_mark", "color": "#5ec8e5", "policy": "ONAYLI", "region": "TR"}
var _set_main_tab: String = "game"
var _set_sub_tab: String = "general"
var _set_main_btns: Dictionary = {}
var _set_sub_row: HBoxContainer
var _set_rows_host: VBoxContainer
var _crosshair_preview: CrosshairPreview
var _chat_tab: String = "friends"
var _chat_tab_btns: Dictionary = {}
var _chat_selected_id: String = ""
var _chat_list_host: VBoxContainer
var _chat_detail_host: VBoxContainer

# Overlay dynamic refs
var _mode_btns: Dictionary = {}
var _map_btns: Dictionary = {}
var _map_row: HBoxContainer
var _missions_list_host: VBoxContainer
var _career_stats_lbl: Label
var _missions_rank_lbl: Label
var _missions_xp_bar: ProgressBar

var _slider_style_bg: StyleBoxFlat
var _slider_style_fill: StyleBoxFlat

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(ProfileData):
		_inv_selected_wpn = ProfileData.showcase_weapon
		if not WeaponDB.WEAPONS.has(_inv_selected_wpn):
			_inv_selected_wpn = "ak47"
		_clan_tab = "my" if ProfileData.has_clan() else "create"
	_init_slider_styles()
	_build_3d_stage()
	_build_ui_root()
	if is_instance_valid(GameSettings):
		GameSettings.settings_changed.connect(func():
			if is_instance_valid(_ui):
				UITheme.refresh_blur_tree(_ui)
		)
	_show_page("play")
	_refresh_home_summary()
	if is_instance_valid(AudioManager):
		AudioManager.stop_ambience(0.25)
		AudioManager.play_music("lobby_theme", -12.5, true, 0.8)

func _process(delta: float) -> void:
	_anim_time += delta
	if is_instance_valid(_op_pivot):
		if not _dragging and _active_page == "play":
			_target_yaw += delta * 0.08
		_current_yaw = lerp_angle(_current_yaw, _target_yaw, 1.0 - exp(-10.0 * delta))
		_op_pivot.rotation.y = _current_yaw

	if is_instance_valid(_op_skel):
		var b_pitch: float = sin(_anim_time * 1.55) * 0.018
		for bd_raw in _breath_bones:
			var bd: Dictionary = bd_raw as Dictionary
			var b_idx: int = int(bd["idx"])
			var rest_q: Quaternion = bd["rest"] as Quaternion
			var bw: float = float(bd["w"])
			_op_skel.set_bone_pose_rotation(b_idx, rest_q * Quaternion(Vector3.RIGHT, b_pitch * bw))
		if _head_bone_idx >= 0:
			var h_q: Quaternion = Quaternion(Vector3.UP, sin(_anim_time * 0.55) * 0.045) * Quaternion(Vector3.RIGHT, cos(_anim_time * 0.42) * 0.018)
			_op_skel.set_bone_pose_rotation(_head_bone_idx, _head_bone_rest * h_q)

	if is_instance_valid(_op_weapon):
		_op_weapon.position = _op_wpn_base_pos + Vector3(0.0, sin(_anim_time * 1.55) * 0.0032, 0.0)
	_solve_lobby_hand_ik()

	if is_instance_valid(_cam):
		_cam_fov_pulse = lerpf(_cam_fov_pulse, 0.0, 1.0 - exp(-6.0 * delta))
		var tgt_fov: float = (35.0 + _cam_fov_pulse) if _active_page == "play" else 33.0
		_cam.fov = lerpf(_cam.fov, tgt_fov, 1.0 - exp(-5.0 * delta))
		var tgt_x: float = sin(_anim_time * 0.35) * 0.035 + (0.0 if _active_page == "play" else -0.18)
		var tgt_pos := Vector3(tgt_x, 1.12 + cos(_anim_time * 0.48) * 0.012, 3.35)
		_cam.position = _cam.position.lerp(tgt_pos, 1.0 - exp(-4.0 * delta))
		_cam.look_at(Vector3(0.0, 0.90, 0.0), Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if _active_page != "play":
		return
	if (is_instance_valid(_mode_overlay) and _mode_overlay.visible) or (is_instance_valid(_missions_overlay) and _missions_overlay.visible) or (is_instance_valid(_friends_drawer) and _friends_drawer.visible) or (is_instance_valid(_profile_overlay) and _profile_overlay.visible):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var inside: bool = event.position.x > SIDEBAR_W + 10.0 and event.position.x < 920.0
		if event.pressed and inside:
			_dragging = true
			_last_x = event.position.x
		elif not event.pressed:
			_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		_target_yaw += (event.position.x - _last_x) * 0.0085
		_last_x = event.position.x
	elif event is InputEventScreenTouch:
		var inside_t: bool = event.position.x > SIDEBAR_W + 10.0 and event.position.x < 920.0
		if event.pressed and inside_t:
			_dragging = true
			_last_x = event.position.x
		elif not event.pressed:
			_dragging = false
	elif event is InputEventScreenDrag and _dragging:
		_target_yaw += (event.position.x - _last_x) * 0.0085
		_last_x = event.position.x

func _init_slider_styles() -> void:
	_slider_style_bg = StyleBoxFlat.new()
	_slider_style_bg.bg_color = Color(0.14, 0.18, 0.25, 0.95)
	_slider_style_bg.set_corner_radius_all(3)
	_slider_style_bg.content_margin_top = 3.0
	_slider_style_bg.content_margin_bottom = 3.0
	_slider_style_fill = StyleBoxFlat.new()
	_slider_style_fill.bg_color = UITheme.SO2_ACCENT
	_slider_style_fill.set_corner_radius_all(3)
	_slider_style_fill.content_margin_top = 3.0
	_slider_style_fill.content_margin_bottom = 3.0

# ------------------------------------------------------------------------------
# 3D HANGAR STUDIO STAGE + CS2 PBR OPERATOR
# ------------------------------------------------------------------------------
func _build_3d_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b0e15")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#54647a")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color("#0c1119")
	env.fog_density = 0.020
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	_cam = Camera3D.new()
	_cam.fov = 36.0
	_cam.position = Vector3(0.0, 1.12, 3.35)
	_cam.look_at_from_position(Vector3(0.0, 1.12, 3.35), Vector3(0.0, 0.90, 0.0), Vector3.UP)
	add_child(_cam)

	# Photorealistic dark military hangar backdrop quad aligned with floor horizon
	var bg_quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(14.0, 7.88)
	bg_quad.mesh = qm
	bg_quad.position = Vector3(0.0, 1.18, -4.5)
	bg_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if ResourceLoader.exists("res://assets/ui/lobby_bg.jpg"):
		bg_mat.albedo_texture = ResourceLoader.load("res://assets/ui/lobby_bg.jpg") as Texture2D
	else:
		bg_mat.albedo_color = Color("#0e131d")
	bg_quad.material_override = bg_mat
	add_child(bg_quad)

	# Recessed brushed-gunmetal tactical stage pad seated flush on hangar floor
	var ped_mesh := MeshInstance3D.new()
	var ped_cyl := CylinderMesh.new()
	ped_cyl.top_radius = 0.72
	ped_cyl.bottom_radius = 0.78
	ped_cyl.height = 0.032
	ped_cyl.radial_segments = 48
	ped_mesh.mesh = ped_cyl
	ped_mesh.position = Vector3(0.06, -0.016, 0.0)
	ped_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color("#151a22")
	ped_mat.metallic = 0.58
	ped_mat.roughness = 0.48
	ped_mesh.material_override = ped_mat
	add_child(ped_mesh)

	# Subtle beveled inner steel deck ring (no neon hula-hoop)
	var inner_mesh := MeshInstance3D.new()
	var inner_cyl := CylinderMesh.new()
	inner_cyl.top_radius = 0.58
	inner_cyl.bottom_radius = 0.60
	inner_cyl.height = 0.006
	inner_cyl.radial_segments = 48
	inner_mesh.mesh = inner_cyl
	inner_mesh.position = Vector3(0.06, 0.001, 0.0)
	inner_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = Color("#1e2530")
	inner_mat.metallic = 0.70
	inner_mat.roughness = 0.36
	inner_mesh.material_override = inner_mat
	add_child(inner_mesh)

	# Soft low-alpha radial team-tinted floor glow beneath pad edge
	var gl_img: Image = Image.create(96, 96, false, Image.FORMAT_RGBA8)
	var gl_c := Vector2(47.5, 47.5)
	for gy in range(96):
		for gx in range(96):
			var dist: float = Vector2(float(gx), float(gy)).distance_to(gl_c) / 47.5
			var ring_fall: float = clampf(1.0 - absf(dist - 0.56) / 0.42, 0.0, 1.0)
			var ga: float = ring_fall * ring_fall * 0.24
			gl_img.set_pixel(gx, gy, Color(1.0, 1.0, 1.0, ga))
	var glow_quad := MeshInstance3D.new()
	var gq := QuadMesh.new()
	gq.size = Vector2(2.45, 2.45)
	glow_quad.mesh = gq
	glow_quad.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	glow_quad.position = Vector3(0.06, 0.002, 0.0)
	glow_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage_glow_mat = StandardMaterial3D.new()
	_stage_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stage_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stage_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_stage_glow_mat.albedo_color = Color(0.37, 0.78, 0.90, 0.85)
	_stage_glow_mat.albedo_texture = ImageTexture.create_from_image(gl_img)
	glow_quad.material_override = _stage_glow_mat
	add_child(glow_quad)

	# Soft radial contact shadow directly beneath operator boots
	var sh_img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var sh_c := Vector2(31.5, 31.5)
	for sy in range(64):
		for sx in range(64):
			var d: float = Vector2(float(sx), float(sy)).distance_to(sh_c) / 31.5
			var a: float = clampf((1.0 - d) * (1.0 - d) * 0.78, 0.0, 0.78)
			sh_img.set_pixel(sx, sy, Color(0.0, 0.0, 0.0, a))
	var sh_quad := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(1.08, 1.08)
	sh_quad.mesh = sq
	sh_quad.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	sh_quad.position = Vector3(0.06, 0.005, 0.0)
	sh_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh_mat := StandardMaterial3D.new()
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.albedo_texture = ImageTexture.create_from_image(sh_img)
	sh_quad.material_override = sh_mat
	add_child(sh_quad)

	# Crisp 3-point hangar studio lighting tailored to CS2 PBR textures
	var key := DirectionalLight3D.new()
	key.light_color = Color("#fff2e2")
	key.light_energy = 1.65
	key.rotation_degrees = Vector3(-24.0, 28.0, 0.0)
	key.shadow_enabled = false
	add_child(key)

	_stage_rim_light = OmniLight3D.new()
	_stage_rim_light.position = Vector3(-1.35, 1.85, -1.85)
	_stage_rim_light.light_color = Color("#5ec8e5")
	_stage_rim_light.light_energy = 2.1
	_stage_rim_light.omni_range = 8.0
	add_child(_stage_rim_light)

	var fill := OmniLight3D.new()
	fill.position = Vector3(1.6, 1.35, 1.6)
	fill.light_color = Color("#cddaf0")
	fill.light_energy = 1.15
	fill.omni_range = 8.0
	add_child(fill)

	# Subtle hangar dust motes
	var motes := CPUParticles3D.new()
	motes.amount = 18
	motes.lifetime = 8.5
	motes.preprocess = 4.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(3.2, 1.8, 0.8)
	motes.position = Vector3(0.0, 1.35, -1.6)
	motes.direction = Vector3(0.2, 1.0, 0.0)
	motes.spread = 45.0
	motes.initial_velocity_min = 0.04
	motes.initial_velocity_max = 0.12
	motes.gravity = Vector3.ZERO
	motes.scale_amount_min = 0.012
	motes.scale_amount_max = 0.026
	var pm := SphereMesh.new()
	pm.radius = 0.5
	pm.height = 1.0
	pm.radial_segments = 6
	pm.rings = 3
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.70, 0.84, 1.0, 0.18)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.material = pmat
	motes.mesh = pm
	add_child(motes)

	_op_pivot = Node3D.new()
	_op_pivot.position = Vector3(0.06, 0.0, 0.0)
	add_child(_op_pivot)
	_spawn_operator()

func _spawn_operator() -> void:
	if is_instance_valid(_op_model):
		_op_model.queue_free()
		_op_model = null
	if is_instance_valid(_op_weapon):
		_op_weapon.queue_free()
		_op_weapon = null
	_op_skel = null
	_breath_bones.clear()
	_head_bone_idx = -1
	_op_arm_bones.clear()
	_op_arm_rest_rots.clear()
	_op_arm_lengths.clear()
	_op_arm_child_dirs.clear()
	_op_fingers_r.clear()
	_op_fingers_l.clear()
	_op_r_grip = null
	_op_l_grip = null

	var accent_col: Color = Color("#5ec8e5") if _showcase_team == 0 else Color("#f0a43c")
	if _stage_glow_mat != null:
		_stage_glow_mat.albedo_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.85)
	if is_instance_valid(_stage_rim_light):
		_stage_rim_light.light_color = accent_col

	var path: String = "res://assets/characters/alpha_swat.glb" if _showcase_team == 0 else "res://assets/characters/bravo_soldier.glb"
	if not ResourceLoader.exists(path):
		return
	if not _char_cache.has(path):
		_char_cache[path] = ResourceLoader.load(path)
	var packed: PackedScene = _char_cache[path]
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	inst.scale = Vector3.ONE * 0.90
	_op_pivot.add_child(inst)
	_op_model = inst

	# Preserve authentic CS2 SAS / Phoenix PBR textures completely! Cache bones for HandPoseIK.
	var skel: Skeleton3D = null
	for ch in inst.find_children("*", "Skeleton3D", true, false):
		skel = ch as Skeleton3D
		break
	if is_instance_valid(skel):
		_op_skel = skel
		_cache_lobby_arm_ik(skel)
		for b_spec in [["Spine", 0.35], ["Spine1", 0.45], ["Spine2", 0.55], ["Neck", 0.25]]:
			var b_idx: int = skel.find_bone(str(b_spec[0]))
			if b_idx >= 0:
				_breath_bones.append({"idx": b_idx, "rest": skel.get_bone_pose_rotation(b_idx), "w": float(b_spec[1])})
		_head_bone_idx = skel.find_bone("Head")
		if _head_bone_idx >= 0:
			_head_bone_rest = skel.get_bone_pose_rotation(_head_bone_idx)

	_attach_showcase_weapon(ProfileData.showcase_weapon if is_instance_valid(ProfileData) else "ak47")

func _cache_lobby_arm_ik(skel: Skeleton3D) -> void:
	for bn in ["RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"]:
		var idx: int = skel.find_bone(bn)
		if idx >= 0:
			_op_arm_bones[bn] = idx
			_op_arm_rest_rots[bn] = skel.get_bone_rest(idx).basis.get_rotation_quaternion()
	for pair in [
		["L1", "LeftArm", "LeftForeArm"],
		["L2", "LeftForeArm", "LeftHand"],
		["R1", "RightArm", "RightForeArm"],
		["R2", "RightForeArm", "RightHand"],
	]:
		var key: String = str(pair[0])
		var b_a: String = str(pair[1])
		var b_b: String = str(pair[2])
		if _op_arm_bones.has(b_a) and _op_arm_bones.has(b_b):
			var p_b: Vector3 = skel.get_bone_rest(int(_op_arm_bones[b_b])).origin
			_op_arm_lengths[key] = maxf(p_b.length(), 0.08)
			if p_b.length_squared() > 0.0001:
				_op_arm_child_dirs[b_a] = p_b.normalized()
	if _op_arm_bones.has("RightHand"):
		_op_fingers_r = HandPoseIK.collect_hand_fingers(skel, int(_op_arm_bones["RightHand"]), true)
	if _op_arm_bones.has("LeftHand"):
		_op_fingers_l = HandPoseIK.collect_hand_fingers(skel, int(_op_arm_bones["LeftHand"]), false)

func _lobby_wpn_point_to_skel(node: Node3D, local_off: Vector3 = Vector3.ZERO) -> Vector3:
	if not is_instance_valid(node) or not is_instance_valid(_op_pivot) or not is_instance_valid(_op_model):
		return Vector3.ZERO
	var p: Vector3 = local_off
	var cur: Node = node
	while cur != null and cur != _op_pivot:
		if cur is Node3D:
			p = (cur as Node3D).transform * p
		cur = cur.get_parent()
	return _op_model.transform.affine_inverse() * p

func _lobby_wpn_dir_to_skel(dir_w: Vector3) -> Vector3:
	if not is_instance_valid(_op_weapon) or not is_instance_valid(_op_model):
		return dir_w.normalized()
	var d_pivot: Vector3 = (_op_weapon.basis.orthonormalized() * dir_w).normalized()
	return (_op_model.basis.orthonormalized().inverse() * d_pivot).normalized()

func _solve_lobby_hand_ik() -> void:
	if not is_instance_valid(_op_skel) or not is_instance_valid(_op_model) or not is_instance_valid(_op_weapon):
		return
	for bn in ["RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]:
		if not _op_arm_bones.has(bn):
			return
	var ru_idx: int = int(_op_arm_bones["RightArm"])
	var rf_idx: int = int(_op_arm_bones["RightForeArm"])
	var rh_idx: int = int(_op_arm_bones["RightHand"])
	var lu_idx: int = int(_op_arm_bones["LeftArm"])
	var lf_idx: int = int(_op_arm_bones["LeftForeArm"])
	var lh_idx: int = int(_op_arm_bones["LeftHand"])
	var rp_idx: int = _op_skel.get_bone_parent(ru_idx)
	var lp_idx: int = _op_skel.get_bone_parent(lu_idx)
	if rp_idx < 0 or lp_idx < 0:
		return

	var grip_spec: Dictionary = HandPoseIK.get_weapon_grip_spec(_op_showcase_wid)
	var show_spec: Dictionary = HandPoseIK.get_lobby_showcase_spec(_op_showcase_wid, _showcase_team)
	var two_hand: bool = bool(show_spec.get("two_hand", true))

	var r_off_w: Vector3 = grip_spec.get("r_offset", Vector3.ZERO) as Vector3
	var r_fwd_skel: Vector3 = _lobby_wpn_dir_to_skel(grip_spec.get("r_fwd", Vector3(-0.24, -0.22, -0.94)) as Vector3)
	var r_palm_skel: Vector3 = _lobby_wpn_dir_to_skel(grip_spec.get("r_palm", Vector3(-0.94, 0.08, -0.32)) as Vector3)
	var r_grip_skel: Vector3 = _lobby_wpn_point_to_skel(_op_r_grip, r_off_w) if is_instance_valid(_op_r_grip) else (_op_model.transform.affine_inverse() * _op_weapon.position)
	var r_want_rot: Quaternion = HandPoseIK.compute_hand_global_rot(true, r_fwd_skel, r_palm_skel)
	var r_wrist_skel: Vector3 = HandPoseIK.compute_wrist_target(true, r_grip_skel, r_want_rot)

	var l_want_rot: Quaternion
	var l_wrist_skel: Vector3
	if two_hand and is_instance_valid(_op_l_grip):
		var l_off_w: Vector3 = grip_spec.get("l_offset", Vector3.ZERO) as Vector3
		var l_fwd_skel: Vector3 = _lobby_wpn_dir_to_skel(grip_spec.get("l_fwd", Vector3(0.58, 0.14, -0.80)) as Vector3)
		var l_palm_skel: Vector3 = _lobby_wpn_dir_to_skel(grip_spec.get("l_palm", Vector3(0.46, 0.86, 0.22)) as Vector3)
		var l_grip_skel: Vector3 = _lobby_wpn_point_to_skel(_op_l_grip, l_off_w)
		l_want_rot = HandPoseIK.compute_hand_global_rot(false, l_fwd_skel, l_palm_skel)
		l_wrist_skel = HandPoseIK.compute_wrist_target(false, l_grip_skel, l_want_rot)
	else:
		l_want_rot = HandPoseIK.compute_hand_global_rot(false, Vector3(0.08, -0.96, 0.24), Vector3(-0.96, -0.10, 0.24))
		l_wrist_skel = Vector3(0.28, 0.96, 0.12)

	# Read parent/shoulder poses before writing either arm
	var r_p_rot: Quaternion = _op_skel.get_bone_global_pose(rp_idx).basis.get_rotation_quaternion().normalized()
	var r_sh_pos: Vector3 = _op_skel.get_bone_global_pose(ru_idx).origin
	var l_p_rot: Quaternion = _op_skel.get_bone_global_pose(lp_idx).basis.get_rotation_quaternion().normalized()
	var l_sh_pos: Vector3 = _op_skel.get_bone_global_pose(lu_idx).origin

	HandPoseIK.solve_arm_and_hand_ik(
		_op_skel, ru_idx, rf_idx, rh_idx, r_p_rot, r_sh_pos,
		float(_op_arm_lengths.get("R1", 0.29)), float(_op_arm_lengths.get("R2", 0.29)),
		_op_arm_rest_rots["RightArm"] as Quaternion, _op_arm_rest_rots["RightForeArm"] as Quaternion,
		_op_arm_child_dirs.get("RightArm", Vector3.UP) as Vector3, _op_arm_child_dirs.get("RightForeArm", Vector3.UP) as Vector3,
		r_wrist_skel, Vector3(-0.74, -0.66, -0.26), r_want_rot
	)
	HandPoseIK.solve_arm_and_hand_ik(
		_op_skel, lu_idx, lf_idx, lh_idx, l_p_rot, l_sh_pos,
		float(_op_arm_lengths.get("L1", 0.29)), float(_op_arm_lengths.get("L2", 0.29)),
		_op_arm_rest_rots["LeftArm"] as Quaternion, _op_arm_rest_rots["LeftForeArm"] as Quaternion,
		_op_arm_child_dirs.get("LeftArm", Vector3.UP) as Vector3, _op_arm_child_dirs.get("LeftForeArm", Vector3.UP) as Vector3,
		l_wrist_skel, Vector3(0.72, -0.66, -0.24), l_want_rot
	)

func _attach_showcase_weapon(w_id: String) -> void:
	if is_instance_valid(_op_weapon):
		_op_weapon.queue_free()
		_op_weapon = null
	_op_r_grip = null
	_op_l_grip = null
	_op_showcase_wid = w_id
	var wd: Dictionary = WeaponDB.get_weapon(w_id)
	var path: String = str(wd.get("model", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if not _wpn_cache.has(path):
		_wpn_cache[path] = ResourceLoader.load(path)
	var packed: PackedScene = _wpn_cache[path]
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	var skin_id: String = ProfileData.get_equipped_skin(w_id) if is_instance_valid(ProfileData) else "default"
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var n: String = mi.name.to_lower()
		var is_hand: bool = (not n.contains("handguard")) and (not n.contains("handle")) and (n.contains("hand") or n.contains("finger") or n.contains("wrist") or n.contains("forearm") or n.contains("thumb") or n.contains("glove") or n.contains("sleeve") or n.contains("knuckle") or n.contains("cuff"))
		if is_hand:
			mi.visible = false
			continue
		if mi.mesh == null:
			continue
		for si in range(mi.mesh.get_surface_count()):
			var src := mi.mesh.surface_get_material(si)
			var mat: StandardMaterial3D = (src.duplicate() as StandardMaterial3D) if (src is StandardMaterial3D) else StandardMaterial3D.new()
			if skin_id != "default":
				var is_body: bool = n.contains("receiver") or n.contains("dustcover") or n.contains("handguard") or n.contains("stock") or n.contains("chassis") or n.contains("frame") or n.contains("slide") or n.contains("blade")
				var is_acc: bool = n.contains("mag") or n.contains("suppressor") or n.contains("grip") or n.contains("scope")
				if is_body:
					SkinVisuals.apply_to_material(mat, skin_id, false)
				elif is_acc:
					SkinVisuals.apply_to_material(mat, skin_id, true)
			elif mat.albedo_texture == null:
				SkinVisuals.apply_surface_detail(mat, "gunmetal" if (n.contains("receiver") or n.contains("barrel") or n.contains("slide") or n.contains("blade")) else "polymer", 3.5)
			mi.set_surface_override_material(si, mat)
	var show_spec: Dictionary = HandPoseIK.get_lobby_showcase_spec(w_id, _showcase_team)
	var grip_spec: Dictionary = HandPoseIK.get_weapon_grip_spec(w_id)
	inst.position = show_spec.get("pos", Vector3(-0.02, 1.13, 0.34)) as Vector3
	inst.rotation_degrees = show_spec.get("rot_deg", Vector3(8.0, -98.0, -5.0)) as Vector3
	inst.scale = Vector3.ONE * float(show_spec.get("scale", 0.88))
	_op_wpn_base_pos = inst.position
	_op_pivot.add_child(inst)
	_op_weapon = inst
	_op_r_grip = inst.find_child("RightGripPoint", true, false) as Node3D
	_op_l_grip = inst.find_child("LeftGripPoint", true, false) as Node3D
	if is_instance_valid(_op_skel):
		var two_hand: bool = bool(show_spec.get("two_hand", true))
		HandPoseIK.apply_hand_fingers(_op_skel, _op_fingers_r, str(grip_spec.get("r_preset", "trigger_grip")))
		HandPoseIK.apply_hand_fingers(_op_skel, _op_fingers_l, str(grip_spec.get("l_preset", "cradle_grip")) if two_hand else "relaxed")
		_solve_lobby_hand_ik()

# ------------------------------------------------------------------------------
# UI ROOT, SIDEBAR & TOAST
# ------------------------------------------------------------------------------
func _build_ui_root() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_ui)

	_build_page_home()
	_build_page_inventory()
	_build_page_shop()
	_build_page_market()
	_build_page_clan()
	_build_page_settings()
	_build_page_chat()
	_build_sidebar()
	_build_mode_overlay()
	_build_missions_overlay()
	_build_friends_drawer()
	_build_profile_overlay()
	_hud_editor = HudEditorOverlay.new()
	_hud_editor.z_index = 60
	_hud_editor.editor_closed.connect(func(saved: bool):
		if saved:
			_show_toast("Özel HUD düzeni kaydedildi")
		_rebuild_settings_rows()
	)
	_ui.add_child(_hud_editor)
	_build_toast()

func _build_sidebar() -> void:
	var sb := PanelContainer.new()
	sb.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	sb.offset_left = 0.0
	sb.offset_right = SIDEBAR_W
	sb.offset_top = 0.0
	sb.offset_bottom = 0.0
	UITheme.apply_glass_panel(sb, UITheme.SO2_SIDEBAR, Color(0, 0, 0, 0), 0, 0, 0, 2.0, 0.05)
	_ui.add_child(sb)

	var edge := ColorRect.new()
	edge.color = UITheme.SO2_LINE
	edge.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	edge.offset_left = SIDEBAR_W - 1.0
	edge.offset_right = SIDEBAR_W
	edge.offset_top = 0.0
	edge.offset_bottom = 0.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(edge)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	sb.add_child(col)

	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, 18)
	col.add_child(top_pad)
	var logo := TextureRect.new()
	logo.texture = UITheme.load_icon("brand_mark")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(34, 34)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(logo)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)

	for raw_id in NAV_ORDER:
		var id: String = str(raw_id)
		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(SIDEBAR_W, 58)
		col.add_child(wrap)

		var btn := Button.new()
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.offset_bottom = -14.0
		btn.icon = UITheme.load_icon(str(NAV_ICONS[id]))
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.flat = false
		btn.focus_mode = Control.FOCUS_NONE
		var empty_sb := UITheme.panel(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 11)
		var hov_sb := UITheme.panel(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 0, 0, 11)
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("hover", hov_sb)
		btn.add_theme_stylebox_override("pressed", hov_sb)
		btn.pressed.connect(func():
			AudioManager.play_ui("ui_switch")
			_show_page(id)
		)
		wrap.add_child(btn)
		_nav_btns[id] = btn

		var lbl_txt: String = str(NAV_LABELS.get(id, id.to_upper()))
		var lbl: Label = UITheme.make_label(lbl_txt, 9, Color(0.84, 0.89, 0.96, 0.86), HORIZONTAL_ALIGNMENT_CENTER, false)
		lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lbl.offset_top = -15.0
		lbl.offset_bottom = -2.0
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(lbl)

		var bar := ColorRect.new()
		bar.color = UITheme.SO2_ACCENT
		bar.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		bar.offset_left = 0.0
		bar.offset_right = 3.0
		bar.offset_top = 8.0
		bar.offset_bottom = -8.0
		bar.visible = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(bar)
		_nav_bars[id] = bar

	var gap2 := Control.new()
	gap2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap2)

	var ver: Label = UITheme.make_label("v0.32", 10, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	ver.custom_minimum_size = Vector2(0, 24)
	col.add_child(ver)

func _show_page(id: String) -> void:
	var changed: bool = (_active_page != id)
	_active_page = id
	for k in _pages:
		var pg: Control = _pages[k] as Control
		var is_t: bool = (str(k) == id)
		pg.visible = is_t
		if is_t and changed:
			UITheme.animate_fade_slide(pg, 14.0, 0.16)
	for k in _nav_btns:
		var act: bool = (str(k) == id)
		var b: Button = _nav_btns[k]
		var bar: ColorRect = _nav_bars[k]
		bar.visible = act
		b.modulate = Color.WHITE if act else Color(0.68, 0.74, 0.84, 0.70)
		var bg: Color = Color(UITheme.SO2_ACCENT.r, UITheme.SO2_ACCENT.g, UITheme.SO2_ACCENT.b, 0.14) if act else Color(0, 0, 0, 0)
		b.add_theme_stylebox_override("normal", UITheme.panel(bg, Color(0, 0, 0, 0), 0, 0, 11))
	if id == "play":
		_refresh_home_summary()
	elif id == "inv":
		_refresh_inv_team_btns()
		_rebuild_inventory_grid()
		_refresh_inv_detail()
	elif id == "shop":
		_rebuild_shop_grid()
	elif id == "clan":
		_rebuild_clan_view()
	elif id == "set":
		_rebuild_settings_rows()
	elif id == "chat":
		_rebuild_chat_view()

func _make_page_root(id: String, with_backdrop: bool = true) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = SIDEBAR_W
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if with_backdrop:
		var bg := ColorRect.new()
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.material = UITheme.make_blur_material(Color(0.03, 0.042, 0.07, 0.56), Color(0, 0, 0, 0), 2.2, 0.0, 0.0, 0.05, Vector2(1206.0, 720.0))
		bg.mouse_filter = Control.MOUSE_FILTER_STOP
		root.add_child(bg)
	_ui.add_child(root)
	_pages[id] = root
	return root

func _make_currency_bar(include_c: bool = true) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	if include_c:
		h.add_child(_make_currency_pill("icon_currency_c", "—"))
	h.add_child(_make_currency_pill("icon_currency_g", "—"))
	return h

func _make_currency_pill(icon_name: String, value_text: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(76, 36)
	UITheme.apply_lite_glass(p, UITheme.SO2_PANEL, UITheme.SO2_LINE, 2, 1, 6)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(h)
	var tr := TextureRect.new()
	tr.texture = UITheme.load_icon(icon_name)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(18, 18)
	h.add_child(tr)
	var l: Label = UITheme.make_label(value_text, 14, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(28, 20)
	h.add_child(l)
	return p

func _make_divider() -> ColorRect:
	var d := ColorRect.new()
	d.color = UITheme.SO2_LINE
	d.custom_minimum_size = Vector2(0, 1)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d

func _make_free_card(bg: Color = UITheme.SO2_CARD, border: Color = UITheme.SO2_LINE, radius: int = 3, bw: int = 1) -> Panel:
	var p := Panel.new()
	var sb := UITheme.panel(bg, border, radius, bw, 0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.22)
	sb.shadow_size = 4
	p.add_theme_stylebox_override("panel", sb)
	p.clip_contents = true
	return p

# ------------------------------------------------------------------------------
# SCREEN 1: HOME / LOBBY ("play")
# ------------------------------------------------------------------------------
func _build_page_home() -> void:
	var root := _make_page_root("play", false)

	# Subtle top/bottom vignette scrims keeping the 3D hangar hero operator crisp
	var top_scrim: TextureRect = UITheme.make_gradient_scrim(Color(0.015, 0.025, 0.045, 0.56), Color(0.015, 0.025, 0.045, 0.0))
	top_scrim.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_scrim.offset_bottom = 104.0
	root.add_child(top_scrim)

	var bot_scrim: TextureRect = UITheme.make_gradient_scrim(Color(0.015, 0.025, 0.045, 0.0), Color(0.015, 0.025, 0.045, 0.78))
	bot_scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_scrim.offset_top = -170.0
	root.add_child(bot_scrim)

	# Unified 54px Top Frosted Glass Header (Identity | 5-Slot Party | Utilities)
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 16.0
	top_bar.offset_right = -16.0
	top_bar.offset_top = 12.0
	top_bar.offset_bottom = 66.0
	UITheme.apply_glass_panel(top_bar, Color(0.040, 0.054, 0.082, 0.62), UITheme.SO2_GLASS_BORDER, 4, 1, 0, 1.8, 0.07)
	UITheme.add_panel_grain(top_bar, 0.03)
	root.add_child(top_bar)

	var top_mg := MarginContainer.new()
	top_mg.add_theme_constant_override("margin_left", 7)
	top_mg.add_theme_constant_override("margin_right", 7)
	top_mg.add_theme_constant_override("margin_top", 7)
	top_mg.add_theme_constant_override("margin_bottom", 7)
	top_bar.add_child(top_mg)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	top_mg.add_child(th)

	# Left: Clickable Player Identity Pill -> Profile Modal
	var id_wrap := Control.new()
	id_wrap.custom_minimum_size = Vector2(286, 38)
	id_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(id_wrap)

	var ih := HBoxContainer.new()
	ih.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ih.add_theme_constant_override("separation", 9)
	ih.mouse_filter = Control.MOUSE_FILTER_IGNORE
	id_wrap.add_child(ih)

	var av_wrap := Control.new()
	av_wrap.custom_minimum_size = Vector2(36, 36)
	av_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ih.add_child(av_wrap)
	var av_frame := PanelContainer.new()
	av_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	av_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(av_frame, Color(0.08, 0.11, 0.16, 0.90), UITheme.SO2_GOLD, 3, 1, 5)
	var av_ico := TextureRect.new()
	av_ico.texture = UITheme.load_icon("icon_operator")
	av_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	av_ico.modulate = UITheme.SO2_GOLD
	av_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_frame.add_child(av_ico)
	av_wrap.add_child(av_frame)
	_home_status_dot = ColorRect.new()
	_home_status_dot.color = UITheme.GREEN
	_home_status_dot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_home_status_dot.offset_left = -9.0
	_home_status_dot.offset_top = -9.0
	_home_status_dot.offset_right = -1.0
	_home_status_dot.offset_bottom = -1.0
	_home_status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_wrap.add_child(_home_status_dot)

	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 1)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ih.add_child(pv)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 5)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(name_row)
	_home_clan_tag_lbl = UITheme.make_label("", 13, UITheme.SO2_ACCENT)
	_home_clan_tag_lbl.visible = false
	_home_clan_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(_home_clan_tag_lbl)
	_home_name_lbl = UITheme.make_label("STRIKE OYUNCUSU", 14, Color.WHITE)
	_home_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_name_lbl.clip_text = true
	_home_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(_home_name_lbl)
	_home_stat_lbl = UITheme.make_label("0 Z • K/D 0.00", 10, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_home_stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(_home_stat_lbl)

	var rk_row := HBoxContainer.new()
	rk_row.add_theme_constant_override("separation", 8)
	rk_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(rk_row)
	_rank_lbl = UITheme.make_label("Silver I  •  0 XP", 10, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_LEFT, false)
	_rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rk_row.add_child(_rank_lbl)
	_xp_bar = ProgressBar.new()
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.custom_minimum_size = Vector2(44, 3)
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_bar.add_theme_stylebox_override("background", UITheme.panel(Color(0.10, 0.14, 0.20, 0.90), Color(0, 0, 0, 0), 1, 0, 0))
	_xp_bar.add_theme_stylebox_override("fill", UITheme.panel(UITheme.SO2_GOLD, Color(0, 0, 0, 0), 1, 0, 0))
	rk_row.add_child(_xp_bar)

	var prof_btn := Button.new()
	prof_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prof_btn.flat = true
	prof_btn.focus_mode = Control.FOCUS_NONE
	prof_btn.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	prof_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_open_profile_overlay()
	)
	id_wrap.add_child(prof_btn)

	# Divider
	var vdiv1 := ColorRect.new()
	vdiv1.color = UITheme.SO2_LINE
	vdiv1.custom_minimum_size = Vector2(1, 28)
	vdiv1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vdiv1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	th.add_child(vdiv1)

	# Center: 5-Slot Party Strip
	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp_l)

	var party_wrap := HBoxContainer.new()
	party_wrap.add_theme_constant_override("separation", 6)
	party_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(party_wrap)
	_party_count_lbl = UITheme.make_label("TAKIM 1/5", 10, UITheme.TEXT_MID)
	party_wrap.add_child(_party_count_lbl)
	_party_slots_row = HBoxContainer.new()
	_party_slots_row.add_theme_constant_override("separation", 5)
	party_wrap.add_child(_party_slots_row)

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp_r)

	# Right: Blank Currencies + Friends + Missions + Settings
	th.add_child(_make_currency_bar(true))

	var fr_wrap := Control.new()
	fr_wrap.custom_minimum_size = Vector2(114, 36)
	fr_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(fr_wrap)
	var fr_btn := Button.new()
	fr_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fr_btn.text = "  ARKADAŞ"
	fr_btn.icon = UITheme.load_icon("icon_friends")
	fr_btn.expand_icon = true
	UITheme.style_button(fr_btn, Color(0.06, 0.085, 0.13, 0.72), UITheme.SO2_GLASS_BORDER, Color(0.11, 0.16, 0.23, 0.88), 3, 11, UITheme.SO2_SILVER)
	fr_btn.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	fr_btn.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_open_friends_drawer("friends")
	)
	fr_wrap.add_child(fr_btn)
	_friends_badge_bg = PanelContainer.new()
	_friends_badge_bg.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_friends_badge_bg.offset_left = -16.0
	_friends_badge_bg.offset_right = 4.0
	_friends_badge_bg.offset_top = -5.0
	_friends_badge_bg.offset_bottom = 13.0
	_friends_badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_friends_badge_bg, UITheme.SO2_ACCENT, Color(0, 0, 0, 0), 9, 0, 2)
	_friends_badge_lbl = UITheme.make_label("", 9, Color("#090d14"), HORIZONTAL_ALIGNMENT_CENTER)
	_friends_badge_bg.add_child(_friends_badge_lbl)
	_friends_badge_bg.visible = false
	fr_wrap.add_child(_friends_badge_bg)

	var mis_wrap := Control.new()
	mis_wrap.custom_minimum_size = Vector2(38, 36)
	mis_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(mis_wrap)
	var mis_btn := Button.new()
	mis_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mis_btn.icon = UITheme.load_icon("icon_missions")
	mis_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mis_btn.expand_icon = true
	UITheme.style_button(mis_btn, Color(0.06, 0.085, 0.13, 0.72), UITheme.SO2_GLASS_BORDER, Color(0.11, 0.16, 0.23, 0.88), 3, 11, UITheme.SO2_SILVER)
	mis_btn.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	mis_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_open_missions_overlay()
	)
	mis_wrap.add_child(mis_btn)

	var mb_bg := PanelContainer.new()
	mb_bg.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mb_bg.offset_left = -16.0
	mb_bg.offset_right = 4.0
	mb_bg.offset_top = -5.0
	mb_bg.offset_bottom = 13.0
	mb_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(mb_bg, UITheme.SO2_GOLD, Color(0, 0, 0, 0), 9, 0, 2)
	_mission_badge = UITheme.make_label("", 9, Color("#090d14"), HORIZONTAL_ALIGNMENT_CENTER)
	mb_bg.add_child(_mission_badge)
	mis_wrap.add_child(mb_bg)

	var set_btn := Button.new()
	set_btn.custom_minimum_size = Vector2(38, 36)
	set_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	set_btn.icon = UITheme.load_icon("nav_settings")
	set_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_btn.expand_icon = true
	UITheme.style_button(set_btn, Color(0.06, 0.085, 0.13, 0.72), UITheme.SO2_GLASS_BORDER, Color(0.11, 0.16, 0.23, 0.88), 3, 11, UITheme.SO2_SILVER)
	set_btn.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	set_btn.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_show_page("set")
	)
	th.add_child(set_btn)

	# Bottom-Left Frosted Operator + Showcase Weapon + Active Mission Cluster
	var bl_pan := PanelContainer.new()
	bl_pan.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl_pan.offset_left = 20.0
	bl_pan.offset_right = 344.0
	bl_pan.offset_top = -174.0
	bl_pan.offset_bottom = -20.0
	UITheme.apply_frosted_card(bl_pan, Color(0.045, 0.060, 0.090, 0.62), UITheme.SO2_GLASS_BORDER, 5, 10, Color(UITheme.SO2_ACCENT.r, UITheme.SO2_ACCENT.g, UITheme.SO2_ACCENT.b, 0.55))
	UITheme.add_panel_grain(bl_pan, 0.03)
	root.add_child(bl_pan)

	var bl := VBoxContainer.new()
	bl.add_theme_constant_override("separation", 7)
	bl_pan.add_child(bl)

	var team_row := HBoxContainer.new()
	team_row.add_theme_constant_override("separation", 6)
	bl.add_child(team_row)
	_home_ct_btn = Button.new()
	_home_ct_btn.text = "CT • SAS"
	_home_ct_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_ct_btn.custom_minimum_size = Vector2(0, 32)
	_home_ct_btn.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	_home_ct_btn.pressed.connect(func():
		if _showcase_team != 0:
			AudioManager.play_ui("ui_switch")
			_showcase_team = 0
			_cam_fov_pulse = 1.6
			_spawn_operator()
			_refresh_home_summary()
	)
	team_row.add_child(_home_ct_btn)
	_home_t_btn = Button.new()
	_home_t_btn.text = "T • PHOENIX"
	_home_t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_t_btn.custom_minimum_size = Vector2(0, 32)
	_home_t_btn.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	_home_t_btn.pressed.connect(func():
		if _showcase_team != 1:
			AudioManager.play_ui("ui_switch")
			_showcase_team = 1
			_cam_fov_pulse = 1.6
			_spawn_operator()
			_refresh_home_summary()
	)
	team_row.add_child(_home_t_btn)

	var wpn_card: Panel = _make_free_card(Color(0.068, 0.090, 0.132, 0.72), UITheme.SO2_LINE, 3, 1)
	wpn_card.custom_minimum_size = Vector2(0, 56)
	bl.add_child(wpn_card)
	var wh := HBoxContainer.new()
	wh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wh.offset_left = 10.0
	wh.offset_right = -10.0
	wh.offset_top = 4.0
	wh.offset_bottom = -4.0
	wh.add_theme_constant_override("separation", 10)
	wh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wpn_card.add_child(wh)
	_home_wpn_tex = TextureRect.new()
	_home_wpn_tex.custom_minimum_size = Vector2(76, 42)
	_home_wpn_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_home_wpn_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_home_wpn_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh.add_child(_home_wpn_tex)
	var wv := VBoxContainer.new()
	wv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wv.alignment = BoxContainer.ALIGNMENT_CENTER
	wv.add_theme_constant_override("separation", 1)
	wv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh.add_child(wv)
	_home_wpn_name = UITheme.make_label("AK-47", 14, Color.WHITE)
	_home_wpn_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wv.add_child(_home_wpn_name)
	_home_wpn_skin = UITheme.make_label("KARBON", 10, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_LEFT, false)
	_home_wpn_skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wv.add_child(_home_wpn_skin)
	var inv_tag: Label = UITheme.make_label("ENVANTER ▸", 10, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	inv_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh.add_child(inv_tag)
	var wpn_hit := Button.new()
	wpn_hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wpn_hit.flat = true
	wpn_hit.focus_mode = Control.FOCUS_NONE
	wpn_hit.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	wpn_hit.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_show_page("inv")
	)
	wpn_card.add_child(wpn_hit)

	var mis_strip: Panel = _make_free_card(Color(0.044, 0.058, 0.086, 0.72), UITheme.SO2_LINE, 2, 1)
	mis_strip.custom_minimum_size = Vector2(0, 30)
	bl.add_child(mis_strip)
	var mh := HBoxContainer.new()
	mh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mh.offset_left = 10.0
	mh.offset_right = -10.0
	mh.offset_bottom = -3.0
	mh.add_theme_constant_override("separation", 6)
	mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mis_strip.add_child(mh)
	_home_mission_lbl = UITheme.make_label("GÖREV: Keskin Başlangıç", 10, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_LEFT, false)
	_home_mission_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_mission_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mh.add_child(_home_mission_lbl)
	_home_mission_prog = UITheme.make_label("0/10", 10, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_home_mission_prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mh.add_child(_home_mission_prog)
	_home_mission_bar = ProgressBar.new()
	_home_mission_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_home_mission_bar.offset_top = -2.0
	_home_mission_bar.show_percentage = false
	_home_mission_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home_mission_bar.add_theme_stylebox_override("background", UITheme.panel(Color(0.08, 0.11, 0.16, 0.90), Color(0, 0, 0, 0), 0, 0, 0))
	_home_mission_bar.add_theme_stylebox_override("fill", UITheme.panel(UITheme.SO2_GOLD, Color(0, 0, 0, 0), 0, 0, 0))
	mis_strip.add_child(_home_mission_bar)
	var ms_hit := Button.new()
	ms_hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ms_hit.flat = true
	ms_hit.focus_mode = Control.FOCUS_NONE
	ms_hit.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	ms_hit.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_open_missions_overlay()
	)
	mis_strip.add_child(ms_hit)

	# Bottom-Right Unified Frosted Launch Console (356px)
	var dock_pan := PanelContainer.new()
	dock_pan.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dock_pan.offset_left = -376.0
	dock_pan.offset_right = -20.0
	dock_pan.offset_top = -272.0
	dock_pan.offset_bottom = -20.0
	UITheme.apply_glass_panel(dock_pan, Color(0.042, 0.056, 0.084, 0.64), UITheme.SO2_GLASS_BORDER, 5, 1, 0, 1.9, 0.08)
	UITheme.add_panel_grain(dock_pan, 0.03)
	root.add_child(dock_pan)

	var dock_mg := MarginContainer.new()
	dock_mg.add_theme_constant_override("margin_left", 10)
	dock_mg.add_theme_constant_override("margin_right", 10)
	dock_mg.add_theme_constant_override("margin_top", 10)
	dock_mg.add_theme_constant_override("margin_bottom", 10)
	dock_pan.add_child(dock_mg)

	var dock := VBoxContainer.new()
	dock.add_theme_constant_override("separation", 8)
	dock_mg.add_child(dock)

	var map_card: Panel = _make_free_card(UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1)
	map_card.custom_minimum_size = Vector2(0, 132)
	dock.add_child(map_card)
	_map_banner_tex = TextureRect.new()
	_map_banner_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_banner_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_map_banner_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_banner_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_card.add_child(_map_banner_tex)
	map_card.add_child(UITheme.make_gradient_scrim(Color(0.025, 0.035, 0.06, 0.14), Color(0.025, 0.035, 0.06, 0.92)))

	var mode_pill := PanelContainer.new()
	mode_pill.position = Vector2(10, 10)
	mode_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(mode_pill, Color(0.04, 0.06, 0.09, 0.86), UITheme.SO2_ACCENT, 2, 1, 5)
	_map_mode_lbl = UITheme.make_label("5v5 REKABETÇİ", 10, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_map_mode_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_pill.add_child(_map_mode_lbl)
	map_card.add_child(mode_pill)

	var chg_lbl: Label = UITheme.make_label("HARİTA SEÇ ▸", 10, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_RIGHT)
	chg_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chg_lbl.offset_left = -96.0
	chg_lbl.offset_right = -10.0
	chg_lbl.offset_top = 12.0
	chg_lbl.offset_bottom = 30.0
	chg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_card.add_child(chg_lbl)

	_map_banner_title = UITheme.make_label("SANDSTONE", 22, Color.WHITE)
	_map_banner_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_map_banner_title.offset_left = 12.0
	_map_banner_title.offset_right = -12.0
	_map_banner_title.offset_top = -50.0
	_map_banner_title.offset_bottom = -24.0
	_map_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_card.add_child(_map_banner_title)
	_map_banner_sub = UITheme.make_label("3D Orijinal • Çeşme / Balkon", 11, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_LEFT, false)
	_map_banner_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_map_banner_sub.offset_left = 12.0
	_map_banner_sub.offset_right = -12.0
	_map_banner_sub.offset_top = -26.0
	_map_banner_sub.offset_bottom = -6.0
	_map_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_card.add_child(_map_banner_sub)

	var map_hit := Button.new()
	map_hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_hit.flat = true
	map_hit.focus_mode = Control.FOCUS_NONE
	map_hit.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	map_hit.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_open_mode_overlay()
	)
	map_card.add_child(map_hit)

	# Instant 1-tap 5-mode strip
	var mode_strip := HBoxContainer.new()
	mode_strip.add_theme_constant_override("separation", 4)
	dock.add_child(mode_strip)
	_home_mode_btns.clear()
	for md_pair in [["5v5", "5v5"], ["2v2", "2v2"], ["tdm", "TDM"], ["arms_race", "YARIŞ"], ["training", "POLİGON"]]:
		var mid: String = str(md_pair[0])
		var mb := Button.new()
		mb.text = str(md_pair[1])
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 32)
		UITheme.style_so2_segment(mb, false, 11)
		mb.mouse_entered.connect(func(): AudioManager.play_ui_hover())
		mb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			ProfileData.selected_mode = mid
			ProfileData.ensure_valid_selection()
			ProfileData.save_profile()
			_refresh_home_summary()
		)
		mode_strip.add_child(mb)
		_home_mode_btns[mid] = mb

	# Refined Tactical Emerald MAÇ BAŞLAT CTA
	var play_btn := Button.new()
	play_btn.text = "▶  MAÇ BAŞLAT"
	play_btn.custom_minimum_size = Vector2(0, 52)
	UITheme.style_tactical_cta(play_btn, Color("#1a8f52"), Color("#4bd889"), 20, Color.WHITE)
	play_btn.mouse_entered.connect(func(): AudioManager.play_ui_hover())
	play_btn.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		get_tree().change_scene_to_file("res://scenes/loading.tscn")
	)
	dock.add_child(play_btn)

func _rebuild_party_slots() -> void:
	if not is_instance_valid(_party_slots_row) or not is_instance_valid(ProfileData):
		return
	for ch in _party_slots_row.get_children():
		ch.queue_free()
	var total_in: int = 1 + ProfileData.party_members.size()
	if is_instance_valid(_party_count_lbl):
		_party_count_lbl.text = "TAKIM %d/5" % total_in
	for i in range(5):
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(30, 30)
		slot_btn.focus_mode = Control.FOCUS_NONE
		if i == 0:
			slot_btn.text = ""
			slot_btn.icon = UITheme.load_icon("icon_operator")
			slot_btn.expand_icon = true
			UITheme.style_button(slot_btn, Color(0.08, 0.22, 0.30, 0.90), UITheme.SO2_ACCENT, Color(0.12, 0.28, 0.38, 0.96), 3, 10, Color.WHITE)
			slot_btn.pressed.connect(func():
				AudioManager.play_ui("ui_click")
				_open_profile_overlay()
			)
		elif i - 1 < ProfileData.party_members.size():
			var fid: String = str(ProfileData.party_members[i - 1])
			var fname: String = "?"
			for f in ProfileData.friends:
				if str(f.get("id", "")) == fid:
					fname = str(f.get("name", "?")).substr(0, 1).to_upper()
					break
			slot_btn.text = fname
			UITheme.style_button(slot_btn, Color(0.08, 0.20, 0.14, 0.88), UITheme.GREEN, Color(0.11, 0.26, 0.18, 0.94), 3, 12, UITheme.GREEN)
			slot_btn.pressed.connect(func():
				AudioManager.play_ui("ui_click")
				_open_friends_drawer("party")
			)
		else:
			slot_btn.text = "+"
			UITheme.style_button(slot_btn, Color(0.05, 0.07, 0.11, 0.56), UITheme.SO2_LINE, Color(0.09, 0.14, 0.21, 0.82), 3, 13, UITheme.TEXT_MID)
			slot_btn.pressed.connect(func():
				AudioManager.play_ui("ui_click")
				_open_friends_drawer("friends")
			)
		slot_btn.mouse_entered.connect(func(): AudioManager.play_ui_hover())
		_party_slots_row.add_child(slot_btn)

func _refresh_home_summary() -> void:
	if is_instance_valid(ProfileData):
		if is_instance_valid(_home_name_lbl):
			_home_name_lbl.text = ProfileData.player_name
		if is_instance_valid(_home_clan_tag_lbl):
			var has_c: bool = ProfileData.has_clan()
			_home_clan_tag_lbl.visible = has_c
			if has_c:
				_home_clan_tag_lbl.text = "[%s]" % str(ProfileData.clan.get("tag", ""))
				_home_clan_tag_lbl.add_theme_color_override("font_color", Color(str(ProfileData.clan.get("color", "#5ec8e5"))))
		if is_instance_valid(_home_status_dot):
			var scol: Color = UITheme.GREEN if ProfileData.online_status == "online" else (UITheme.SO2_GOLD if ProfileData.online_status == "busy" else UITheme.TEXT_DIM)
			_home_status_dot.color = scol
		var ri: Dictionary = ProfileData.get_rank_info()
		if is_instance_valid(_rank_lbl):
			_rank_lbl.text = "%s • %d XP" % [str(ri["name"]), int(ri["xp"])]
			_rank_lbl.add_theme_color_override("font_color", ri["color"])
		if is_instance_valid(_xp_bar):
			_xp_bar.value = float(ri["progress"]) * 100.0
		if is_instance_valid(_home_stat_lbl):
			var kd: float = float(ProfileData.total_kills) / maxf(float(ProfileData.total_deaths), 1.0)
			_home_stat_lbl.text = "%d Z • K/D %.2f" % [ProfileData.total_wins, kd]
		var uncl: int = ProfileData.get_unclaimed_mission_count()
		if is_instance_valid(_mission_badge):
			_mission_badge.text = str(uncl)
			(_mission_badge.get_parent() as Control).visible = uncl > 0
		var req_cnt: int = ProfileData.friend_requests.size()
		if is_instance_valid(_friends_badge_lbl) and is_instance_valid(_friends_badge_bg):
			_friends_badge_lbl.text = str(req_cnt)
			_friends_badge_bg.visible = req_cnt > 0
		_rebuild_party_slots()

		var mm_d: Dictionary = MODE_META.get(ProfileData.selected_mode, MODE_META["5v5"]) as Dictionary
		var mp_d: Dictionary = MAP_META.get(ProfileData.selected_map, MAP_META["sandstone"]) as Dictionary
		if is_instance_valid(_map_mode_lbl):
			_map_mode_lbl.text = str(mm_d["title"])
		if is_instance_valid(_map_banner_title):
			_map_banner_title.text = str(mp_d["title"])
		if is_instance_valid(_map_banner_sub):
			_map_banner_sub.text = str(mp_d["sub"])
		var mp_path: String = "res://assets/ui/map_%s.jpg" % ProfileData.selected_map
		if is_instance_valid(_map_banner_tex) and ResourceLoader.exists(mp_path):
			_map_banner_tex.texture = ResourceLoader.load(mp_path) as Texture2D

		for mk in _home_mode_btns:
			var mid: String = str(mk)
			UITheme.style_so2_segment(_home_mode_btns[mk], ProfileData.selected_mode == mid, 11)

		var sw_id: String = ProfileData.showcase_weapon
		if not WeaponDB.WEAPONS.has(sw_id):
			sw_id = "ak47"
		var wd: Dictionary = WeaponDB.get_weapon(sw_id)
		var sk_id: String = ProfileData.get_equipped_skin(sw_id)
		var sd: Dictionary = WeaponDB.get_skin(sk_id)
		if is_instance_valid(_home_wpn_tex):
			var c_path: String = "res://assets/ui/cards/w_%s.png" % sw_id
			_home_wpn_tex.texture = ResourceLoader.load(c_path) as Texture2D if ResourceLoader.exists(c_path) else UITheme.load_icon("w_" + sw_id)
		if is_instance_valid(_home_wpn_name):
			_home_wpn_name.text = str(wd.get("name", sw_id)).to_upper()
		if is_instance_valid(_home_wpn_skin):
			_home_wpn_skin.text = str(sd.get("name", sk_id)).to_upper()

		if is_instance_valid(_home_mission_lbl) and is_instance_valid(_home_mission_prog) and is_instance_valid(_home_mission_bar):
			var found_m: bool = false
			for m in ProfileData.MISSIONS:
				var md: Dictionary = m as Dictionary
				var mid: String = str(md["id"])
				if not ProfileData.claimed_missions.has(mid):
					var prog: int = ProfileData.get_mission_progress(str(md["stat"]))
					var goal: int = maxi(int(md["goal"]), 1)
					_home_mission_lbl.text = "GÖREV: " + str(md["title"])
					_home_mission_prog.text = ("%d/%d" % [mini(prog, goal), goal]) + (" ✓" if prog >= goal else "")
					_home_mission_prog.add_theme_color_override("font_color", UITheme.GREEN if prog >= goal else UITheme.SO2_GOLD)
					_home_mission_bar.value = clampf(float(prog) / float(goal) * 100.0, 0.0, 100.0)
					found_m = true
					break
			if not found_m:
				_home_mission_lbl.text = "TÜM GÖREVLER TAMAMLANDI"
				_home_mission_prog.text = "✓"
				_home_mission_prog.add_theme_color_override("font_color", UITheme.GREEN)
				_home_mission_bar.value = 100.0

	if is_instance_valid(_home_ct_btn):
		var ct_act: bool = (_showcase_team == 0)
		UITheme.style_button(
			_home_ct_btn,
			Color(0.08, 0.22, 0.30, 0.94) if ct_act else UITheme.SO2_DARK_OPT,
			UITheme.SO2_ACCENT if ct_act else UITheme.SO2_LINE,
			Color(0.12, 0.28, 0.38, 0.96), 2, 12,
			Color.WHITE if ct_act else UITheme.TEXT_MID
		)
	if is_instance_valid(_home_t_btn):
		var t_act: bool = (_showcase_team == 1)
		UITheme.style_button(
			_home_t_btn,
			Color(0.28, 0.19, 0.07, 0.94) if t_act else UITheme.SO2_DARK_OPT,
			UITheme.SO2_GOLD if t_act else UITheme.SO2_LINE,
			Color(0.36, 0.24, 0.09, 0.96), 2, 12,
			Color.WHITE if t_act else UITheme.TEXT_MID
		)

# ------------------------------------------------------------------------------
# SCREEN 2: INVENTORY ("inv")
# ------------------------------------------------------------------------------
func _build_page_inventory() -> void:
	var root := _make_page_root("inv", true)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22.0
	v.offset_right = -22.0
	v.offset_top = 12.0
	v.offset_bottom = -12.0
	v.add_theme_constant_override("separation", 8)
	root.add_child(v)

	# Top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	v.add_child(top)
	var tab_inv := Button.new()
	tab_inv.text = "ENVANTER"
	UITheme.style_so2_tab(tab_inv, true, 16)
	top.add_child(tab_inv)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var team_sw := HBoxContainer.new()
	team_sw.add_theme_constant_override("separation", 6)
	top.add_child(team_sw)
	_inv_ct_btn = Button.new()
	_inv_ct_btn.text = "CT • SAS"
	_inv_ct_btn.custom_minimum_size = Vector2(104, 34)
	_inv_ct_btn.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_showcase_team = 0
		_spawn_operator()
		_refresh_inv_team_btns()
		_show_toast("Aktif Operatör: CT • SAS")
	)
	team_sw.add_child(_inv_ct_btn)
	_inv_t_btn = Button.new()
	_inv_t_btn.text = "T • PHOENIX"
	_inv_t_btn.custom_minimum_size = Vector2(118, 34)
	_inv_t_btn.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_showcase_team = 1
		_spawn_operator()
		_refresh_inv_team_btns()
		_show_toast("Aktif Operatör: T • PHOENIX")
	)
	team_sw.add_child(_inv_t_btn)
	_refresh_inv_team_btns()
	top.add_child(_make_currency_bar(true))
	v.add_child(_make_divider())

	# Category filter row
	var cats := HBoxContainer.new()
	cats.add_theme_constant_override("separation", 8)
	v.add_child(cats)
	for c in ["TÜMÜ", "TÜFEK", "NİŞANCI", "SMG", "POMPALI", "TABANCA", "BIÇAK"]:
		var cb := Button.new()
		cb.text = c
		cb.custom_minimum_size = Vector2(96, 30)
		UITheme.style_so2_segment(cb, c == _inv_cat, 12)
		var cat_val: String = c
		cb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_inv_cat = cat_val
			for k in _inv_cat_btns:
				UITheme.style_so2_segment(_inv_cat_btns[k], str(k) == _inv_cat, 12)
			_rebuild_inventory_grid()
		)
		cats.add_child(cb)
		_inv_cat_btns[c] = cb

	# 5-column weapon card grid
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_inv_grid = GridContainer.new()
	_inv_grid.columns = 5
	_inv_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_grid.add_theme_constant_override("h_separation", 10)
	_inv_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_inv_grid)

	# Bottom weapon detail & procedural finish selector bar (NO prices, NO SO2 skins!)
	var det := PanelContainer.new()
	det.custom_minimum_size = Vector2(0, 130)
	UITheme.apply_frosted_card(det, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 12, Color(UITheme.SO2_ACCENT.r, UITheme.SO2_ACCENT.g, UITheme.SO2_ACCENT.b, 0.45))
	UITheme.add_panel_grain(det, 0.04)
	v.add_child(det)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 16)
	det.add_child(dh)

	_inv_detail_tex = TextureRect.new()
	_inv_detail_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_inv_detail_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_inv_detail_tex.custom_minimum_size = Vector2(186, 98)
	dh.add_child(_inv_detail_tex)

	var dinfo := VBoxContainer.new()
	dinfo.custom_minimum_size = Vector2(276, 0)
	dinfo.alignment = BoxContainer.ALIGNMENT_CENTER
	dinfo.add_theme_constant_override("separation", 4)
	dh.add_child(dinfo)
	_inv_detail_name = UITheme.make_label("AK-47", 20, Color.WHITE)
	dinfo.add_child(_inv_detail_name)
	_inv_detail_cat = UITheme.make_label("TÜFEK  •  OTOMATİK", 11, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_LEFT, false)
	dinfo.add_child(_inv_detail_cat)
	for st in [["dmg", "HASAR"], ["rpm", "ATIŞ HIZI"], ["ap", "ZIRH DELME"], ["mag", "ŞARJÖR"]]:
		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 8)
		var sl: Label = UITheme.make_label(st[1], 10, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false)
		sl.custom_minimum_size = Vector2(72, 13)
		sh.add_child(sl)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(124, 7)
		pb.show_percentage = false
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.add_theme_stylebox_override("background", UITheme.panel(Color(0.06, 0.08, 0.13, 0.90), Color(0, 0, 0, 0), 2, 0, 0))
		pb.add_theme_stylebox_override("fill", UITheme.panel(UITheme.SO2_ACCENT, Color(0, 0, 0, 0), 2, 0, 0))
		sh.add_child(pb)
		var sv: Label = UITheme.make_label("0", 10, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		sv.custom_minimum_size = Vector2(56, 13)
		sh.add_child(sv)
		dinfo.add_child(sh)
		_inv_stat_bars[st[0]] = pb
		_inv_stat_vals[st[0]] = sv

	var fcol := VBoxContainer.new()
	fcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fcol.alignment = BoxContainer.ALIGNMENT_CENTER
	fcol.add_theme_constant_override("separation", 6)
	dh.add_child(fcol)
	fcol.add_child(UITheme.make_label("YÜZEY KAPLAMA (ÖZGÜN)", 12, UITheme.TEXT_MID))
	_inv_finish_row = HBoxContainer.new()
	_inv_finish_row.add_theme_constant_override("separation", 6)
	fcol.add_child(_inv_finish_row)

	_inv_equip_btn = Button.new()
	_inv_equip_btn.text = "VİTRİNE KOY"
	_inv_equip_btn.custom_minimum_size = Vector2(158, 48)
	_inv_equip_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_tactical_cta(_inv_equip_btn, UITheme.SO2_GREEN_CTA, Color("#6ef094"), 14, Color.WHITE)
	_inv_equip_btn.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		if is_instance_valid(ProfileData):
			ProfileData.showcase_weapon = _inv_selected_wpn
			ProfileData.save_profile()
		_attach_showcase_weapon(_inv_selected_wpn)
		_rebuild_inventory_grid()
		_refresh_inv_detail()
		_show_toast("Lobi operatörü silahı güncellendi")
	)
	dh.add_child(_inv_equip_btn)

func _rebuild_inventory_grid() -> void:
	if not is_instance_valid(_inv_grid):
		return
	for ch in _inv_grid.get_children():
		ch.queue_free()
	var order := ["ak47", "m4a1_s", "m4a4", "famas", "awp", "ssg08", "mp9", "p90", "nova", "desert_eagle", "usp_s", "glock_18", "knife"]
	for wid in order:
		var wd: Dictionary = WeaponDB.get_weapon(wid)
		if _inv_cat != "TÜMÜ" and str(wd.get("category", "")) != _inv_cat:
			continue
		var sk_id: String = ProfileData.get_equipped_skin(wid) if is_instance_valid(ProfileData) else "default"
		var sk: Dictionary = WeaponDB.get_skin(sk_id)
		var rar: Color = RARITY_COLOR.get(str(sk.get("rarity", "COMMON")), UITheme.SO2_ACCENT)
		var is_sel: bool = (wid == _inv_selected_wpn)
		var is_show: bool = is_instance_valid(ProfileData) and ProfileData.showcase_weapon == wid

		var border: Color = Color.WHITE if is_sel else UITheme.SO2_GLASS_BORDER
		var card: Panel = _make_free_card(UITheme.SO2_CARD, border, 3, 2 if is_sel else 1)
		card.custom_minimum_size = Vector2(210, 126)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_inv_grid.add_child(card)

		var img_path := "res://assets/ui/cards/w_%s.png" % wid
		var tr := TextureRect.new()
		tr.texture = ResourceLoader.load(img_path) as Texture2D if ResourceLoader.exists(img_path) else UITheme.load_icon("w_" + wid)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = Vector2(12, 10)
		tr.size = Vector2(186, 74)
		tr.set_anchors_preset(Control.PRESET_TOP_WIDE)
		tr.offset_left = 10.0
		tr.offset_right = -10.0
		tr.offset_top = 8.0
		tr.offset_bottom = 84.0
		card.add_child(tr)

		if is_show:
			var chk := TextureRect.new()
			chk.texture = UITheme.load_icon("icon_check")
			chk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			chk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			chk.modulate = UITheme.GREEN
			chk.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			chk.offset_left = -28.0
			chk.offset_right = -8.0
			chk.offset_top = 8.0
			chk.offset_bottom = 28.0
			card.add_child(chk)

		var nm := UITheme.make_label(str(wd.get("name", wid)).to_upper(), 14, Color.WHITE)
		nm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		nm.offset_left = 10.0
		nm.offset_right = -10.0
		nm.offset_top = -42.0
		nm.offset_bottom = -22.0
		card.add_child(nm)

		var sn := UITheme.make_label(str(sk.get("name", "Standart")), 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false)
		sn.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		sn.offset_left = 10.0
		sn.offset_right = -10.0
		sn.offset_top = -24.0
		sn.offset_bottom = -6.0
		card.add_child(sn)

		var rbar := ColorRect.new()
		rbar.color = rar
		rbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		rbar.offset_top = -4.0
		rbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(rbar)

		var hit := Button.new()
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		var w_copy: String = wid
		hit.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_inv_selected_wpn = w_copy
			_rebuild_inventory_grid()
			_refresh_inv_detail()
		)
		card.add_child(hit)

func _refresh_inv_team_btns() -> void:
	if is_instance_valid(_inv_ct_btn):
		var ct_act: bool = (_showcase_team == 0)
		UITheme.style_button(
			_inv_ct_btn,
			Color(0.08, 0.22, 0.30, 0.94) if ct_act else UITheme.SO2_DARK_OPT,
			UITheme.SO2_ACCENT if ct_act else UITheme.SO2_LINE,
			Color(0.12, 0.28, 0.38, 0.96), 2, 12,
			Color.WHITE if ct_act else UITheme.TEXT_MID
		)
	if is_instance_valid(_inv_t_btn):
		var t_act: bool = (_showcase_team == 1)
		UITheme.style_button(
			_inv_t_btn,
			Color(0.28, 0.19, 0.07, 0.94) if t_act else UITheme.SO2_DARK_OPT,
			UITheme.SO2_GOLD if t_act else UITheme.SO2_LINE,
			Color(0.36, 0.24, 0.09, 0.96), 2, 12,
			Color.WHITE if t_act else UITheme.TEXT_MID
		)

func _refresh_inv_detail() -> void:
	if not is_instance_valid(_inv_detail_name):
		return
	var wd: Dictionary = WeaponDB.get_weapon(_inv_selected_wpn)
	var img_path := "res://assets/ui/cards/w_%s.png" % _inv_selected_wpn
	_inv_detail_tex.texture = ResourceLoader.load(img_path) as Texture2D if ResourceLoader.exists(img_path) else UITheme.load_icon("w_" + _inv_selected_wpn)
	_inv_detail_name.text = str(wd.get("name", _inv_selected_wpn)).to_upper()
	var cat_txt: String = str(wd.get("category", ""))
	var trait_txt: String = "OTOMATİK" if bool(wd.get("auto", false)) else "YARI OTO"
	if _inv_selected_wpn == "knife":
		trait_txt = "YAKIN DÖVÜŞ"
	elif bool(wd.get("suppressed", false)):
		trait_txt = "SUSTURUCULU"
	elif bool(wd.get("burst_capable", false)):
		trait_txt = "3'LÜ SERİ"
	elif bool(wd.get("scope", false)):
		trait_txt = "2× DÜRBÜN"
	elif int(wd.get("pellets", 1)) > 1:
		trait_txt = "SAÇMA"
	_inv_detail_cat.text = "%s  •  %s" % [cat_txt, trait_txt]

	var dmg_v: int = int(wd.get("damage", 25))
	var fr: float = maxf(float(wd.get("fire_rate", 0.2)), 0.05)
	var rpm_v: int = int(round(60.0 / fr))
	var ap_pct: int = int(round(float(wd.get("armor_pen", 0.5)) * 100.0))
	var mag_v: int = int(wd.get("mag", 0))
	var res_v: int = int(wd.get("reserve", 0))

	(_inv_stat_bars["dmg"] as ProgressBar).value = clampf(float(dmg_v) / 115.0 * 100.0, 8.0, 100.0)
	(_inv_stat_bars["rpm"] as ProgressBar).value = clampf(float(rpm_v) / 860.0 * 100.0, 8.0, 100.0)
	(_inv_stat_bars["ap"] as ProgressBar).value = clampf(float(ap_pct), 6.0, 100.0)
	(_inv_stat_bars["mag"] as ProgressBar).value = clampf(float(mag_v) / 50.0 * 100.0, 4.0, 100.0) if mag_v > 0 else 0.0
	if _inv_stat_vals.has("dmg"):
		(_inv_stat_vals["dmg"] as Label).text = str(dmg_v)
	if _inv_stat_vals.has("rpm"):
		(_inv_stat_vals["rpm"] as Label).text = ("%d/dk" % rpm_v) if _inv_selected_wpn != "knife" else "—"
	if _inv_stat_vals.has("ap"):
		(_inv_stat_vals["ap"] as Label).text = "%d%%" % ap_pct
	if _inv_stat_vals.has("mag"):
		(_inv_stat_vals["mag"] as Label).text = ("%d/%d" % [mag_v, res_v]) if mag_v > 0 else "∞"

	if is_instance_valid(_inv_equip_btn):
		var is_shown: bool = is_instance_valid(ProfileData) and ProfileData.showcase_weapon == _inv_selected_wpn
		if is_shown:
			_inv_equip_btn.text = "VİTRİNDE ✓"
			UITheme.style_button(_inv_equip_btn, Color(0.08, 0.24, 0.16, 0.90), UITheme.GREEN, Color(0.11, 0.30, 0.20, 0.96), 3, 14, UITheme.GREEN)
		else:
			_inv_equip_btn.text = "VİTRİNE KOY"
			UITheme.style_tactical_cta(_inv_equip_btn, UITheme.SO2_GREEN_CTA, Color("#6ef094"), 14, Color.WHITE)

	for ch in _inv_finish_row.get_children():
		ch.queue_free()
	var cur_sk: String = ProfileData.get_equipped_skin(_inv_selected_wpn) if is_instance_valid(ProfileData) else "default"
	for sid in SKIN_ORDER:
		var sd: Dictionary = WeaponDB.get_skin(sid)
		var is_eq: bool = (sid == cur_sk)
		var b := Button.new()
		b.custom_minimum_size = Vector2(54, 46)
		b.tooltip_text = str(sd.get("name", sid))
		var sw: Color = sd.get("swatch", Color("#55626d"))
		UITheme.style_button(b, sw, Color.WHITE if is_eq else UITheme.SO2_LINE, sw.lightened(0.14), 2, 10, Color.WHITE)
		var s_copy: String = sid
		b.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			if is_instance_valid(ProfileData):
				if not ProfileData.unlocked_skins.has(s_copy):
					ProfileData.unlocked_skins.append(s_copy)
				ProfileData.equipped_skins[_inv_selected_wpn] = s_copy
				ProfileData.save_profile()
			if is_instance_valid(ProfileData) and ProfileData.showcase_weapon == _inv_selected_wpn:
				_attach_showcase_weapon(_inv_selected_wpn)
			_rebuild_inventory_grid()
			_refresh_inv_detail()
		)
		_inv_finish_row.add_child(b)
		if is_eq:
			var chk := TextureRect.new()
			chk.texture = UITheme.load_icon("icon_check")
			chk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			chk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			chk.set_anchors_preset(Control.PRESET_CENTER)
			chk.offset_left = -10.0
			chk.offset_right = 10.0
			chk.offset_top = -10.0
			chk.offset_bottom = 10.0
			b.add_child(chk)

# ------------------------------------------------------------------------------
# SCREEN 3: SHOP ("shop") — Blank Prices ("—") & Original Containers
# ------------------------------------------------------------------------------
func _build_page_shop() -> void:
	var root := _make_page_root("shop", true)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22.0
	v.offset_right = -22.0
	v.offset_top = 14.0
	v.offset_bottom = -18.0
	v.add_theme_constant_override("separation", 12)
	root.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	for td in [["store", "MAĞAZA"], ["gold", "GOLD"]]:
		var tb := Button.new()
		tb.text = td[1]
		UITheme.style_so2_tab(tb, td[0] == _shop_tab, 16)
		var tk: String = td[0]
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_shop_tab = tk
			for k in _shop_tab_btns:
				UITheme.style_so2_tab(_shop_tab_btns[k], str(k) == _shop_tab, 16)
			_rebuild_shop_grid()
		)
		top.add_child(tb)
		_shop_tab_btns[td[0]] = tb
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_make_currency_bar(true))
	v.add_child(_make_divider())

	_shop_grid_host = Control.new()
	_shop_grid_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_shop_grid_host)
	_rebuild_shop_grid()

func _rebuild_shop_grid() -> void:
	if not is_instance_valid(_shop_grid_host):
		return
	for ch in _shop_grid_host.get_children():
		ch.queue_free()
	if _shop_tab == "gold":
		var p := PanelContainer.new()
		p.set_anchors_preset(Control.PRESET_CENTER)
		p.offset_left = -280.0
		p.offset_right = 280.0
		p.offset_top = -120.0
		p.offset_bottom = 120.0
		UITheme.apply_lite_glass(p, UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1, 28)
		_shop_grid_host.add_child(p)
		var bv := VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", 12)
		p.add_child(bv)
		bv.add_child(UITheme.make_label("BAKİYE & PAKETLER", 22, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		bv.add_child(UITheme.make_label("Fiyatlandırma ve ekonomi sistemi\ngelecek güncellemelerde belirlenecektir.", 14, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false))
		bv.add_child(UITheme.make_label("—", 28, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER))
		return

	var grid := GridContainer.new()
	grid.columns = 4
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_shop_grid_host.add_child(grid)

	var dark_tex: Texture2D = ResourceLoader.load("res://assets/ui/cards/case_dark.png") as Texture2D if ResourceLoader.exists("res://assets/ui/cards/case_dark.png") else null
	var light_tex: Texture2D = ResourceLoader.load("res://assets/ui/cards/crate_light.png") as Texture2D if ResourceLoader.exists("res://assets/ui/cards/crate_light.png") else null

	for c in SHOP_DARK_CASES:
		grid.add_child(_make_shop_card(c["name"], c["sub"], dark_tex, Color("#e8a838")))
	for c in SHOP_LIGHT_CRATES:
		grid.add_child(_make_shop_card(c["name"], c["sub"], light_tex, Color("#5ea3d9")))

func _make_shop_card(title: String, sub: String, tex: Texture2D, bar_col: Color) -> Panel:
	var card: Panel = _make_free_card(UITheme.SO2_CARD, UITheme.SO2_LINE, 3, 1)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.add_panel_grain(card, 0.05)

	var tag := PanelContainer.new()
	tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tag.offset_left = -74.0
	tag.offset_right = -10.0
	tag.offset_top = 10.0
	tag.offset_bottom = 30.0
	UITheme.apply_lite_glass(tag, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 2, 1, 2)
	tag.add_child(UITheme.make_label("YAKINDA", 10, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	card.add_child(tag)

	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_left = 20.0
	tr.offset_right = -20.0
	tr.offset_top = 28.0
	tr.offset_bottom = -78.0
	card.add_child(tr)

	var tl := UITheme.make_label(title.to_upper(), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	tl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tl.offset_top = -72.0
	tl.offset_bottom = -48.0
	card.add_child(tl)
	var sl := UITheme.make_label(sub, 12, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false)
	sl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sl.offset_top = -50.0
	sl.offset_bottom = -32.0
	card.add_child(sl)
	var pl := UITheme.make_label("—", 16, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER)
	pl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	pl.offset_top = -30.0
	pl.offset_bottom = -8.0
	card.add_child(pl)

	var bar := ColorRect.new()
	bar.color = bar_col
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -5.0
	card.add_child(bar)

	var hit := Button.new()
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.pressed.connect(func(): _show_toast("Kasa ekonomisi ve fiyatlar gelecek sürümde açılacak"))
	card.add_child(hit)
	return card

# ------------------------------------------------------------------------------
# SCREEN 4: MARKET ("market") — Blank Prices & Filter Rail
# ------------------------------------------------------------------------------
func _build_page_market() -> void:
	var root := _make_page_root("market", true)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22.0
	v.offset_right = -22.0
	v.offset_top = 14.0
	v.offset_bottom = -18.0
	v.add_theme_constant_override("separation", 12)
	root.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	for td in [["market", "MARKET"], ["orders", "TALEPLERİM"], ["history", "GEÇMİŞ"]]:
		var tb := Button.new()
		tb.text = td[1]
		UITheme.style_so2_tab(tb, td[0] == _mkt_tab, 16)
		var tk: String = td[0]
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_mkt_tab = tk
			for k in _mkt_tab_btns:
				UITheme.style_so2_tab(_mkt_tab_btns[k], str(k) == _mkt_tab, 16)
			if is_instance_valid(_mkt_content_lbl):
				_mkt_content_lbl.text = "Aktif pazar ilanı yok.\nEkonomi ve fiyatlar gelecek sürümde aktifleşecek." if tk == "market" else ("Bekleyen talebiniz bulunmuyor." if tk == "orders" else "İşlem geçmişi boş.")
		)
		top.add_child(tb)
		_mkt_tab_btns[td[0]] = tb
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_make_currency_bar(false))
	v.add_child(_make_divider())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	v.add_child(body)

	# Left sort/filter rail
	var rail := PanelContainer.new()
	rail.custom_minimum_size = Vector2(236, 0)
	UITheme.apply_lite_glass(rail, UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1, 14)
	UITheme.add_panel_grain(rail, 0.05)
	body.add_child(rail)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	rail.add_child(rv)
	rv.add_child(UITheme.make_label("Şuna göre sırala:", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
	var opt := OptionButton.new()
	opt.add_item("En Yeni")
	opt.add_item("Nadirlik")
	opt.add_item("İsim (A-Z)")
	opt.custom_minimum_size = Vector2(0, 36)
	UITheme.style_button(opt, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 13)
	rv.add_child(opt)
	rv.add_child(_make_divider())
	rv.add_child(UITheme.make_label("Nadirlik", 13, UITheme.TEXT_MID))
	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", 6)
	for rc in ["#7c8ea8", "#4a8fd9", "#9f6be0", "#e8a838"]:
		var sw := ColorRect.new()
		sw.color = Color(rc)
		sw.custom_minimum_size = Vector2(44, 24)
		rrow.add_child(sw)
	rv.add_child(rrow)
	rv.add_child(_make_divider())
	rv.add_child(UITheme.make_label("Fiyat", 13, UITheme.TEXT_MID))
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	for ph in ["Min —", "Maks —"]:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.custom_minimum_size = Vector2(0, 34)
		UITheme.apply_lite_glass(box, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 2, 1, 6)
		box.add_child(UITheme.make_label(ph, 12, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false))
		prow.add_child(box)
	rv.add_child(prow)
	rv.add_child(_make_divider())
	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 6)
	var fic := TextureRect.new()
	fic.texture = UITheme.load_icon("icon_filter")
	fic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fic.custom_minimum_size = Vector2(16, 16)
	fh.add_child(fic)
	fh.add_child(UITheme.make_label("Filtre", 13, Color.WHITE))
	rv.add_child(fh)
	for fcat in ["Tüfekler", "Tabancalar", "Bıçaklar", "Kasalar"]:
		var fb := Button.new()
		fb.text = fcat
		fb.custom_minimum_size = Vector2(0, 32)
		UITheme.style_button(fb, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 12, UITheme.TEXT_MID)
		fb.pressed.connect(func(): _show_toast("Pazar filtreleri çevrimiçi açılışta aktifleşecek"))
		rv.add_child(fb)

	# Right 4-column empty grid placeholder
	var rpane := PanelContainer.new()
	rpane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_lite_glass(rpane, UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1, 18)
	body.add_child(rpane)
	var rv2 := VBoxContainer.new()
	rv2.alignment = BoxContainer.ALIGNMENT_CENTER
	rv2.add_theme_constant_override("separation", 18)
	rpane.add_child(rv2)
	var skeleton_grid := GridContainer.new()
	skeleton_grid.columns = 4
	skeleton_grid.add_theme_constant_override("h_separation", 12)
	skeleton_grid.add_theme_constant_override("v_separation", 12)
	for _i in range(8):
		var sk := PanelContainer.new()
		sk.custom_minimum_size = Vector2(0, 124)
		sk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.apply_lite_glass(sk, Color(0.10, 0.11, 0.18, 0.56), UITheme.SO2_LINE, 2, 1, 8)
		sk.add_child(UITheme.make_label("—", 18, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))
		skeleton_grid.add_child(sk)
	rv2.add_child(skeleton_grid)
	_mkt_content_lbl = UITheme.make_label("Aktif pazar ilanı yok.\nEkonomi ve fiyatlar gelecek sürümde aktifleşecek.", 15, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false)
	rv2.add_child(_mkt_content_lbl)

# ------------------------------------------------------------------------------
# SCREEN 5: CLAN ("clan")
# ------------------------------------------------------------------------------
func _build_page_clan() -> void:
	var root := _make_page_root("clan", true)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22.0
	v.offset_right = -22.0
	v.offset_top = 14.0
	v.offset_bottom = -18.0
	v.add_theme_constant_override("separation", 12)
	root.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	_clan_tab_btns.clear()
	for td in [["my", "KLANIM"], ["create", "KLAN OLUŞTUR"], ["find", "KLAN BUL"], ["req", "İSTEKLER"]]:
		var tb := Button.new()
		tb.text = str(td[1])
		UITheme.style_so2_tab(tb, str(td[0]) == _clan_tab, 15)
		var tk: String = str(td[0])
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_clan_tab = tk
			_rebuild_clan_view()
		)
		top.add_child(tb)
		_clan_tab_btns[tk] = tb
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_make_currency_bar(false))
	v.add_child(_make_divider())

	_clan_body_host = VBoxContainer.new()
	_clan_body_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(_clan_body_host as VBoxContainer).add_theme_constant_override("separation", 12)
	v.add_child(_clan_body_host)
	_rebuild_clan_view()

func _rebuild_clan_view() -> void:
	if not is_instance_valid(_clan_body_host):
		return
	for k in _clan_tab_btns:
		UITheme.style_so2_tab(_clan_tab_btns[k], str(k) == _clan_tab, 15)
	for ch in _clan_body_host.get_children():
		ch.queue_free()

	if _clan_tab == "my":
		_build_clan_tab_my()
	elif _clan_tab == "create":
		_build_clan_tab_create()
	elif _clan_tab == "find":
		_build_clan_tab_find()
	else:
		_build_clan_tab_req()

func _build_clan_tab_my() -> void:
	if not is_instance_valid(ProfileData) or not ProfileData.has_clan():
		var card := PanelContainer.new()
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UITheme.apply_frosted_card(card, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 5, 28, UITheme.SO2_ACCENT)
		UITheme.add_panel_grain(card, 0.04)
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 14)
		card.add_child(cv)
		var ico := TextureRect.new()
		ico.texture = UITheme.load_icon("nav_clan")
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.custom_minimum_size = Vector2(60, 60)
		ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ico.modulate = UITheme.SO2_ACCENT
		cv.add_child(ico)
		cv.add_child(UITheme.make_label("HENÜZ BİR KLANA ÜYE DEĞİLSİNİZ", 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
		var sub: Label = UITheme.make_label("Kendi taktik klanınızı yerel olarak oluşturup profil etiketinizi, logonuzu ve duyurunuzu hazırlayın.\nÇevrimiçi sunucular açıldığında tüm klan verileri otomatik senkronize edilir.", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD
		cv.add_child(sub)
		var btns := HBoxContainer.new()
		btns.alignment = BoxContainer.ALIGNMENT_CENTER
		btns.add_theme_constant_override("separation", 12)
		var cr_b := Button.new()
		cr_b.text = "KLAN OLUŞTUR"
		cr_b.custom_minimum_size = Vector2(180, 42)
		UITheme.style_tactical_cta(cr_b, Color(0.08, 0.24, 0.32, 0.94), UITheme.SO2_ACCENT, 13, Color.WHITE)
		cr_b.pressed.connect(func():
			AudioManager.play_ui("ui_switch")
			_clan_tab = "create"
			_rebuild_clan_view()
		)
		btns.add_child(cr_b)
		var fd_b := Button.new()
		fd_b.text = "KLAN BUL"
		fd_b.custom_minimum_size = Vector2(150, 42)
		UITheme.style_button(fd_b, UITheme.SO2_DARK_OPT, UITheme.SO2_GLASS_BORDER, UITheme.SO2_CARD, 3, 13, Color.WHITE)
		fd_b.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_clan_tab = "find"
			_rebuild_clan_view()
		)
		btns.add_child(fd_b)
		cv.add_child(btns)
		_clan_body_host.add_child(card)
		return

	var c: Dictionary = ProfileData.clan
	var c_col := Color(str(c.get("color", "#5ec8e5")))
	var banner := PanelContainer.new()
	UITheme.apply_frosted_card(banner, Color(c_col.r * 0.14, c_col.g * 0.16, c_col.b * 0.20, 0.72), Color(c_col, 0.60), 5, 16, c_col)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 14)
	banner.add_child(bh)
	var emb_f := PanelContainer.new()
	emb_f.custom_minimum_size = Vector2(64, 64)
	UITheme.apply_lite_glass(emb_f, Color(0.04, 0.06, 0.09, 0.85), c_col, 4, 2, 10)
	var emb_t := TextureRect.new()
	emb_t.texture = UITheme.load_icon(str(c.get("emblem", "brand_mark")))
	emb_t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emb_t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emb_t.modulate = c_col
	emb_f.add_child(emb_t)
	bh.add_child(emb_f)
	var bv := VBoxContainer.new()
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_theme_constant_override("separation", 3)
	bv.add_child(UITheme.make_label("[%s]  %s" % [str(c.get("tag", "")), str(c.get("name", ""))], 22, Color.WHITE))
	var d_txt: String = str(c.get("desc", ""))
	bv.add_child(UITheme.make_label(d_txt if not d_txt.is_empty() else "Taktik Strike Flame klanı", 12, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_LEFT, false))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	chips.add_child(UITheme.make_label("BÖLGE: " + str(c.get("region", "TR")), 11, c_col))
	chips.add_child(UITheme.make_label("•  KATILIM: " + str(c.get("policy", "ONAYLI")), 11, UITheme.TEXT_MID))
	chips.add_child(UITheme.make_label("•  ID: " + str(c.get("id", "CLN-0000")), 11, UITheme.TEXT_DIM))
	bv.add_child(chips)
	bh.add_child(bv)
	var lvl_p := PanelContainer.new()
	lvl_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.apply_lite_glass(lvl_p, Color(0.04, 0.06, 0.09, 0.80), c_col, 3, 1, 10)
	lvl_p.add_child(UITheme.make_label("SEVİYE %d • YEREL TEMEL" % int(c.get("level", 1)), 11, c_col, HORIZONTAL_ALIGNMENT_CENTER))
	bh.add_child(lvl_p)
	_clan_body_host.add_child(banner)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	_clan_body_host.add_child(cols)

	# Left HQ: Member Roster
	var l_card := PanelContainer.new()
	l_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_frosted_card(l_card, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 16, c_col)
	cols.add_child(l_card)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	l_card.add_child(lv)
	lv.add_child(UITheme.make_section_header("ÜYE LİSTESİ (1/25)", c_col))
	var me_row := PanelContainer.new()
	UITheme.apply_lite_glass(me_row, Color(0.07, 0.11, 0.16, 0.78), c_col, 3, 1, 10)
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 10)
	me_row.add_child(mh)
	var mv := VBoxContainer.new()
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.add_child(UITheme.make_label(ProfileData.player_name, 14, Color.WHITE))
	var ri: Dictionary = ProfileData.get_rank_info()
	var kd: float = float(ProfileData.total_kills) / maxf(float(ProfileData.total_deaths), 1.0)
	mv.add_child(UITheme.make_label("%s • K/D %.2f • %s" % [str(ri["name"]), kd, ProfileData.player_id], 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
	mh.add_child(mv)
	mh.add_child(UITheme.make_label("LİDER", 11, UITheme.SO2_GOLD))
	lv.add_child(me_row)
	var m_sp := Control.new()
	m_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(m_sp)
	var leave_b := Button.new()
	leave_b.text = "KLANDAN AYRIL"
	leave_b.custom_minimum_size = Vector2(150, 36)
	leave_b.size_flags_horizontal = Control.SIZE_SHRINK_END
	UITheme.style_button(leave_b, Color(0.22, 0.08, 0.09, 0.85), UITheme.RED, Color(0.32, 0.11, 0.12, 0.94), 3, 11, Color("#ffb0aa"))
	leave_b.pressed.connect(func():
		AudioManager.play_ui("ui_back")
		ProfileData.leave_clan()
		_show_toast("Klandan ayrıldınız")
		_refresh_home_summary()
		_clan_tab = "create"
		_rebuild_clan_view()
	)
	lv.add_child(leave_b)

	# Right HQ: Editable Announcement + Stats
	var r_card := PanelContainer.new()
	r_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_frosted_card(r_card, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 16, UITheme.SO2_GOLD)
	cols.add_child(r_card)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	r_card.add_child(rv)
	rv.add_child(UITheme.make_section_header("KLAN DUYURUSU", UITheme.SO2_GOLD))
	var ann_in := LineEdit.new()
	ann_in.text = str(c.get("announcement", ""))
	ann_in.max_length = 140
	ann_in.custom_minimum_size = Vector2(0, 38)
	ann_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 10))
	ann_in.add_theme_color_override("font_color", Color.WHITE)
	rv.add_child(ann_in)
	var upd_b := Button.new()
	upd_b.text = "DUYURUYU GÜNCELLE"
	upd_b.custom_minimum_size = Vector2(180, 34)
	upd_b.size_flags_horizontal = Control.SIZE_SHRINK_END
	UITheme.style_button(upd_b, Color(0.08, 0.22, 0.30, 0.92), UITheme.SO2_ACCENT, Color(0.12, 0.30, 0.40, 0.96), 3, 11, Color.WHITE)
	upd_b.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		ProfileData.update_clan_announcement(ann_in.text)
		_show_toast("Klan duyurusu kaydedildi")
	)
	rv.add_child(upd_b)
	rv.add_child(UITheme.make_section_header("KLAN BİLGİLERİ", c_col))
	var sg := GridContainer.new()
	sg.columns = 2
	sg.add_theme_constant_override("h_separation", 8)
	sg.add_theme_constant_override("v_separation", 8)
	sg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sg)
	for st_d in [
		["ÜYELER", "1 / 25", Color.WHITE],
		["BÖLGE", str(c.get("region", "TR")), c_col],
		["KATILIM", str(c.get("policy", "ONAYLI")), UITheme.SO2_GOLD],
		["DURUM", "ÇEVRİMİÇİ HAZIR", UITheme.GREEN],
	]:
		var sp_p := PanelContainer.new()
		sp_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UITheme.apply_lite_glass(sp_p, Color(0.055, 0.075, 0.115, 0.72), UITheme.SO2_LINE, 3, 1, 8)
		var sv := VBoxContainer.new()
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.add_child(UITheme.make_label(str(st_d[0]), 10, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER))
		sv.add_child(UITheme.make_label(str(st_d[1]), 14, st_d[2] as Color, HORIZONTAL_ALIGNMENT_CENTER))
		sp_p.add_child(sv)
		sg.add_child(sp_p)

func _build_clan_tab_create() -> void:
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	_clan_body_host.add_child(cols)

	# Left Form
	var form_p := PanelContainer.new()
	form_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_frosted_card(form_p, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 16, UITheme.SO2_ACCENT)
	cols.add_child(form_p)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 7)
	form_p.add_child(fv)
	fv.add_child(UITheme.make_section_header("KLAN BİLGİLERİ", UITheme.SO2_ACCENT))

	var nt_row := HBoxContainer.new()
	nt_row.add_theme_constant_override("separation", 8)
	fv.add_child(nt_row)
	var name_in := LineEdit.new()
	name_in.placeholder_text = "Klan Adı (3–22 karakter)"
	name_in.text = str(_clan_form.get("name", ""))
	name_in.max_length = 22
	name_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_in.custom_minimum_size = Vector2(0, 36)
	name_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 8))
	name_in.add_theme_color_override("font_color", Color.WHITE)
	nt_row.add_child(name_in)
	var tag_in := LineEdit.new()
	tag_in.placeholder_text = "ETİKET (2–5)"
	tag_in.text = str(_clan_form.get("tag", ""))
	tag_in.max_length = 5
	tag_in.custom_minimum_size = Vector2(126, 36)
	tag_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 8))
	tag_in.add_theme_color_override("font_color", UITheme.SO2_ACCENT)
	nt_row.add_child(tag_in)

	var desc_in := LineEdit.new()
	desc_in.placeholder_text = "Kısa açıklama (isteğe bağlı)"
	desc_in.text = str(_clan_form.get("desc", ""))
	desc_in.max_length = 80
	desc_in.custom_minimum_size = Vector2(0, 34)
	desc_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 8))
	desc_in.add_theme_color_override("font_color", Color.WHITE)
	fv.add_child(desc_in)

	# Preview panel refs created ahead so form signals update in-place without losing LineEdit focus
	var prev_p := PanelContainer.new()
	prev_p.custom_minimum_size = Vector2(360, 0)
	UITheme.apply_frosted_card(prev_p, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 18, UITheme.SO2_GOLD)
	UITheme.add_panel_grain(prev_p, 0.04)
	cols.add_child(prev_p)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	prev_p.add_child(pv)
	pv.add_child(UITheme.make_section_header("CANLI ÖNİZLEME", UITheme.SO2_GOLD))

	var card_p := PanelContainer.new()
	pv.add_child(card_p)
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 8)
	card_p.add_child(cv)
	var p_emb_f := PanelContainer.new()
	p_emb_f.custom_minimum_size = Vector2(76, 76)
	p_emb_f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var p_emb_t := TextureRect.new()
	p_emb_t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_emb_t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_emb_f.add_child(p_emb_t)
	cv.add_child(p_emb_f)
	var p_title_l: Label = UITheme.make_label("[SF] Strike Klanı", 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	cv.add_child(p_title_l)
	var p_desc_l: Label = UITheme.make_label("", 12, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_CENTER, false)
	p_desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	cv.add_child(p_desc_l)
	var p_meta_l: Label = UITheme.make_label("TR • ONAYLI • 1/25", 11, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	cv.add_child(p_meta_l)
	pv.add_child(UITheme.make_label("Lider: " + (ProfileData.player_name if is_instance_valid(ProfileData) else "SEN"), 12, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var p_sync: Label = UITheme.make_label("Oluşturulan klan yerelde saklanır ve profil başlığında [ETİKET] olarak görünür. Çevrimiçi sürümde sunucuya aktarılır.", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	p_sync.autowrap_mode = TextServer.AUTOWRAP_WORD
	pv.add_child(p_sync)

	var update_preview := func() -> void:
		var nm: String = str(_clan_form.get("name", "")).strip_edges()
		var tg: String = str(_clan_form.get("tag", "")).strip_edges().to_upper()
		var ds: String = str(_clan_form.get("desc", "")).strip_edges()
		var emb: String = str(_clan_form.get("emblem", "brand_mark"))
		var col_hx: String = str(_clan_form.get("color", "#5ec8e5"))
		var col_c := Color(col_hx)
		var pol: String = str(_clan_form.get("policy", "ONAYLI"))
		var reg: String = str(_clan_form.get("region", "TR"))
		UITheme.apply_frosted_card(card_p, Color(col_c.r * 0.14, col_c.g * 0.16, col_c.b * 0.22, 0.72), Color(col_c, 0.58), 5, 18, col_c)
		UITheme.apply_lite_glass(p_emb_f, Color(0.04, 0.06, 0.09, 0.88), col_c, 6, 2, 12)
		p_emb_t.texture = UITheme.load_icon(emb)
		p_emb_t.modulate = col_c
		p_title_l.text = "[%s]  %s" % [tg if not tg.is_empty() else "TAG", nm if not nm.is_empty() else "Klan Adınız"]
		p_desc_l.text = ds if not ds.is_empty() else "Taktik ekip açıklaması burada görünür."
		p_meta_l.text = "%s  •  %s  •  1 / 25" % [reg, pol]
		p_meta_l.add_theme_color_override("font_color", col_c)

	name_in.text_changed.connect(func(t: String):
		_clan_form["name"] = t
		update_preview.call()
	)
	tag_in.text_changed.connect(func(t: String):
		_clan_form["tag"] = t.to_upper()
		update_preview.call()
	)
	desc_in.text_changed.connect(func(t: String):
		_clan_form["desc"] = t
		update_preview.call()
	)

	fv.add_child(UITheme.make_label("Arma Seçimi", 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
	var emb_row := HBoxContainer.new()
	emb_row.add_theme_constant_override("separation", 6)
	var emb_btns: Dictionary = {}
	for emb_id in ["brand_mark", "icon_trophy", "icon_operator", "nav_clan", "c4_icon", "headshot"]:
		var eid: String = str(emb_id)
		var eb := Button.new()
		eb.icon = UITheme.load_icon(eid)
		eb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		eb.expand_icon = true
		eb.custom_minimum_size = Vector2(44, 38)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_clan_form["emblem"] = eid
			for k in emb_btns:
				var act: bool = (str(k) == eid)
				UITheme.style_button(emb_btns[k], Color(0.10, 0.22, 0.30, 0.90) if act else UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT if act else UITheme.SO2_LINE, UITheme.SO2_CARD, 3, 10)
			update_preview.call()
		)
		emb_row.add_child(eb)
		emb_btns[eid] = eb
	for k in emb_btns:
		var act: bool = (str(k) == str(_clan_form.get("emblem", "brand_mark")))
		UITheme.style_button(emb_btns[k], Color(0.10, 0.22, 0.30, 0.90) if act else UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT if act else UITheme.SO2_LINE, UITheme.SO2_CARD, 3, 10)
	fv.add_child(emb_row)

	fv.add_child(UITheme.make_label("Klan Rengi", 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
	var col_row := HBoxContainer.new()
	col_row.add_theme_constant_override("separation", 6)
	var col_btns: Dictionary = {}
	for hx in ["#5ec8e5", "#f0b849", "#3de89a", "#f07828", "#ff4d3d", "#9f6be0"]:
		var hx_s: String = str(hx)
		var cc := Color(hx_s)
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(44, 30)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_clan_form["color"] = hx_s
			for k in col_btns:
				var kc := Color(str(k))
				var act: bool = (str(k) == hx_s)
				cb_style_swatch(col_btns[k], kc, act)
			update_preview.call()
		)
		col_row.add_child(cb)
		col_btns[hx_s] = cb
	for k in col_btns:
		cb_style_swatch(col_btns[k], Color(str(k)), str(k) == str(_clan_form.get("color", "#5ec8e5")))
	fv.add_child(col_row)

	var pr_row := HBoxContainer.new()
	pr_row.add_theme_constant_override("separation", 10)
	fv.add_child(pr_row)
	var pol_v := VBoxContainer.new()
	pol_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pol_v.add_child(UITheme.make_label("Katılım Politikası", 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
	var pol_h := HBoxContainer.new()
	pol_h.add_theme_constant_override("separation", 4)
	var pol_btns: Dictionary = {}
	for p_opt in ["AÇIK", "ONAYLI", "DAVET"]:
		var po: String = str(p_opt)
		var pb := Button.new()
		pb.text = po
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 30)
		pb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_clan_form["policy"] = po
			for k in pol_btns:
				UITheme.style_so2_segment(pol_btns[k], str(k) == po, 10)
			update_preview.call()
		)
		pol_h.add_child(pb)
		pol_btns[po] = pb
	for k in pol_btns:
		UITheme.style_so2_segment(pol_btns[k], str(k) == str(_clan_form.get("policy", "ONAYLI")), 10)
	pol_v.add_child(pol_h)
	pr_row.add_child(pol_v)

	var reg_v := VBoxContainer.new()
	reg_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_v.add_child(UITheme.make_label("Bölge", 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
	var reg_h := HBoxContainer.new()
	reg_h.add_theme_constant_override("separation", 4)
	var reg_btns: Dictionary = {}
	for r_opt in ["TR", "EU", "GLOBAL"]:
		var ro: String = str(r_opt)
		var rb := Button.new()
		rb.text = ro
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.custom_minimum_size = Vector2(0, 30)
		rb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_clan_form["region"] = ro
			for k in reg_btns:
				UITheme.style_so2_segment(reg_btns[k], str(k) == ro, 10)
			update_preview.call()
		)
		reg_h.add_child(rb)
		reg_btns[ro] = rb
	for k in reg_btns:
		UITheme.style_so2_segment(reg_btns[k], str(k) == str(_clan_form.get("region", "TR")), 10)
	reg_v.add_child(reg_h)
	pr_row.add_child(reg_v)

	var f_sp := Control.new()
	f_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fv.add_child(f_sp)
	var submit_b := Button.new()
	submit_b.text = "KLANI OLUŞTUR"
	submit_b.custom_minimum_size = Vector2(0, 44)
	UITheme.style_tactical_cta(submit_b, Color("#1a8f52"), Color("#4bd889"), 15, Color.WHITE)
	submit_b.pressed.connect(func():
		var res: Dictionary = ProfileData.create_clan(
			str(_clan_form.get("name", "")),
			str(_clan_form.get("tag", "")),
			str(_clan_form.get("desc", "")),
			str(_clan_form.get("emblem", "brand_mark")),
			str(_clan_form.get("color", "#5ec8e5")),
			str(_clan_form.get("policy", "ONAYLI")),
			str(_clan_form.get("region", "TR"))
		)
		AudioManager.play_ui("ui_confirm" if bool(res.get("ok", false)) else "ui_error")
		_show_toast(str(res.get("msg", "")))
		if bool(res.get("ok", false)):
			_refresh_home_summary()
			_clan_tab = "my"
			_rebuild_clan_view()
	)
	fv.add_child(submit_b)
	update_preview.call()

func cb_style_swatch(btn: Button, col: Color, active: bool) -> void:
	var sb := UITheme.panel(col, Color.WHITE if active else UITheme.SO2_LINE, 3, 2 if active else 1, 4)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", UITheme.panel(col.lightened(0.12), Color.WHITE, 3, 2, 4))
	btn.add_theme_stylebox_override("pressed", sb)

func _build_clan_tab_find() -> void:
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	_clan_body_host.add_child(srow)
	var s_in := LineEdit.new()
	s_in.text = _clan_search_query
	s_in.placeholder_text = "Klan adı veya etiketi ara..."
	s_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_in.custom_minimum_size = Vector2(0, 38)
	s_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 10))
	s_in.add_theme_color_override("font_color", Color.WHITE)
	srow.add_child(s_in)

	var reg_btns: Dictionary = {}
	var list_host := VBoxContainer.new()
	list_host.add_theme_constant_override("separation", 8)

	var fill_list := func() -> void:
		for ch in list_host.get_children():
			ch.queue_free()
		var catalog: Array = []
		if is_instance_valid(ProfileData) and ProfileData.has_clan():
			var c: Dictionary = ProfileData.clan
			catalog.append({
				"tag": "[%s]" % str(c.get("tag", "")),
				"name": str(c.get("name", "")),
				"region": str(c.get("region", "TR")),
				"mem": "1 / 25",
				"state": "KLANINIZ",
				"col": Color(str(c.get("color", "#3de89a"))),
				"mine": true,
			})
		for sample in [
			{"tag": "[APEX]", "name": "Anadolu Taktik", "region": "TR", "mem": "—", "state": "ÇEVRİMİÇİ BEKLİYOR", "col": UITheme.SO2_ACCENT, "mine": false},
			{"tag": "[NOVA]", "name": "Kuzey Yıldızı", "region": "TR", "mem": "—", "state": "ÇEVRİMİÇİ BEKLİYOR", "col": UITheme.SO2_GOLD, "mine": false},
			{"tag": "[IRON]", "name": "Euro Vanguard", "region": "EU", "mem": "—", "state": "ÇEVRİMİÇİ BEKLİYOR", "col": UITheme.SO2_SILVER, "mine": false},
			{"tag": "[GLB]", "name": "Strike Global", "region": "GLOBAL", "mem": "—", "state": "ÇEVRİMİÇİ BEKLİYOR", "col": Color("#9f6be0"), "mine": false},
		]:
			catalog.append(sample)
		var q: String = _clan_search_query.strip_edges().to_lower()
		var shown: int = 0
		for row_raw in catalog:
			var rd: Dictionary = row_raw as Dictionary
			if _clan_region_filter != "TÜMÜ" and str(rd["region"]) != _clan_region_filter:
				continue
			if not q.is_empty() and not (str(rd["name"]).to_lower().contains(q) or str(rd["tag"]).to_lower().contains(q)):
				continue
			shown += 1
			var rc := PanelContainer.new()
			var rcol: Color = rd["col"] as Color
			UITheme.apply_lite_glass(rc, UITheme.SO2_CARD, rcol if bool(rd["mine"]) else UITheme.SO2_LINE, 3, 1, 10)
			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 10)
			rc.add_child(rh)
			var l1: Label = UITheme.make_label("%s  %s" % [str(rd["tag"]), str(rd["name"])], 14, Color.WHITE)
			l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l1.size_flags_stretch_ratio = 2.8
			rh.add_child(l1)
			var lr: Label = UITheme.make_label(str(rd["region"]), 12, rcol, HORIZONTAL_ALIGNMENT_CENTER)
			lr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lr.size_flags_stretch_ratio = 0.8
			rh.add_child(lr)
			var l2: Label = UITheme.make_label(str(rd["mem"]), 12, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER)
			l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l2.size_flags_stretch_ratio = 0.8
			rh.add_child(l2)
			var l3: Label = UITheme.make_label(str(rd["state"]), 11, UITheme.GREEN if bool(rd["mine"]) else UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER)
			l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l3.size_flags_stretch_ratio = 1.4
			rh.add_child(l3)
			var ab := Button.new()
			ab.text = "AÇ" if bool(rd["mine"]) else "BİLGİ"
			ab.custom_minimum_size = Vector2(92, 32)
			UITheme.style_button(ab, UITheme.SO2_DARK_OPT, rcol if bool(rd["mine"]) else UITheme.SO2_LINE, UITheme.SO2_CARD.lightened(0.08), 3, 11, Color.WHITE)
			ab.pressed.connect(func():
				AudioManager.play_ui("ui_click")
				if bool(rd["mine"]):
					_clan_tab = "my"
					_rebuild_clan_view()
				else:
					_show_toast("Çevrimiçi klan sunucusu bağlandığında katılım açılacak")
			)
			rh.add_child(ab)
			list_host.add_child(rc)
		if shown == 0:
			list_host.add_child(UITheme.make_label("Arama kriterine uygun klan bulunamadı.", 14, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false))

	for rf in ["TÜMÜ", "TR", "EU", "GLOBAL"]:
		var r_id: String = str(rf)
		var rb := Button.new()
		rb.text = r_id
		rb.custom_minimum_size = Vector2(68, 38)
		rb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_clan_region_filter = r_id
			for k in reg_btns:
				UITheme.style_so2_segment(reg_btns[k], str(k) == r_id, 11)
			fill_list.call()
		)
		srow.add_child(rb)
		reg_btns[r_id] = rb
	for k in reg_btns:
		UITheme.style_so2_segment(reg_btns[k], str(k) == _clan_region_filter, 11)

	s_in.text_changed.connect(func(t: String):
		_clan_search_query = t
		fill_list.call()
	)

	var body := PanelContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.apply_frosted_card(body, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 14, UITheme.SO2_ACCENT)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 10)
	body.add_child(bv)
	var hh := HBoxContainer.new()
	for col_s in [["KLAN", 2.8], ["BÖLGE", 0.8], ["ÜYE", 0.8], ["DURUM", 1.4], ["EYLEM", 0.9]]:
		var hl: Label = UITheme.make_label(str(col_s[0]), 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT if str(col_s[0]) == "KLAN" else HORIZONTAL_ALIGNMENT_CENTER)
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hl.size_flags_stretch_ratio = float(col_s[1])
		hh.add_child(hl)
	bv.add_child(hh)
	bv.add_child(_make_divider())
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list_host)
	bv.add_child(sc)
	bv.add_child(UITheme.make_label("Yerel arama & filtre aktif • Bölgesel örnek klanlar çevrimiçi sunucu bağlandığında canlı verilerle değişir.", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false))
	_clan_body_host.add_child(body)
	fill_list.call()

func _build_clan_tab_req() -> void:
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.apply_frosted_card(card, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 5, 28, UITheme.SO2_GOLD)
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 12)
	card.add_child(cv)
	cv.add_child(UITheme.make_label("BEKLEYEN KLAN İSTEĞİ YOK", 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	cv.add_child(UITheme.make_label("Çevrimiçi klan davetleri ve katılım başvuruları sunucu bağlantısı açıldığında burada listelenecek.", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false))
	var fr_b := Button.new()
	fr_b.text = "ARKADAŞLAR ÇEKMECESİNİ AÇ"
	fr_b.custom_minimum_size = Vector2(246, 40)
	fr_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_tactical_cta(fr_b, Color(0.08, 0.22, 0.30, 0.94), UITheme.SO2_ACCENT, 13, Color.WHITE)
	fr_b.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_open_friends_drawer("requests")
	)
	cv.add_child(fr_b)
	_clan_body_host.add_child(card)

# ------------------------------------------------------------------------------
# SCREEN 6: SETTINGS ("set") — 5 SEKMELİ, 2 SÜTUNLU TAKTİK STÜDYO
# ------------------------------------------------------------------------------
func _build_page_settings() -> void:
	var root := _make_page_root("set", true)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 24.0
	v.offset_right = -24.0
	v.offset_top = 14.0
	v.offset_bottom = -16.0
	v.add_theme_constant_override("separation", 10)
	root.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var title_lbl: Label = UITheme.make_label("AYARLAR", 21, Color.WHITE)
	title_lbl.custom_minimum_size = Vector2(96, 36)
	top.add_child(title_lbl)
	var vsep := ColorRect.new()
	vsep.color = UITheme.SO2_LINE
	vsep.custom_minimum_size = Vector2(1, 22)
	vsep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(vsep)
	for td in [["game", "GENEL"], ["video", "GÖRÜNTÜ"], ["controls", "KONTROLLER"], ["crosshair", "NİŞANGAH"], ["audio", "SES"]]:
		var tb := Button.new()
		tb.text = str(td[1])
		UITheme.style_so2_tab(tb, str(td[0]) == _set_main_tab, 15)
		var tk: String = str(td[0])
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_set_main_tab = tk
			for k in _set_main_btns:
				UITheme.style_so2_tab(_set_main_btns[k], str(k) == _set_main_tab, 15)
			_rebuild_settings_rows()
		)
		top.add_child(tb)
		_set_main_btns[str(td[0])] = tb

	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_sp)
	var auto_chip := PanelContainer.new()
	UITheme.apply_lite_glass(auto_chip, Color(0.06, 0.16, 0.11, 0.85), Color(UITheme.GREEN, 0.45), 2, 1, 8)
	auto_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	auto_chip.add_child(UITheme.make_label("●  OTOMATİK KAYIT", 10, UITheme.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	top.add_child(auto_chip)

	v.add_child(_make_divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_set_rows_host = VBoxContainer.new()
	_set_rows_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_rows_host.add_theme_constant_override("separation", 12)
	scroll.add_child(_set_rows_host)

	# Bottom footer: status + VARSAYILANA DÖN / KAYDET VE KAPAT
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	var hint_lbl: Label = UITheme.make_label("Değişiklikler anında kaydedilir ve maçlara otomatik uygulanır.", 12, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(hint_lbl)
	var def_b := Button.new()
	def_b.text = "VARSAYILANA DÖN"
	def_b.custom_minimum_size = Vector2(168, 40)
	UITheme.style_button(def_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 12, UITheme.SO2_SILVER)
	def_b.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		GameSettings.reset_defaults()
		_rebuild_settings_rows()
		_show_toast("Varsayılan ayarlar yüklendi")
	)
	foot.add_child(def_b)
	var app_b := Button.new()
	app_b.text = "KAYDET VE KAPAT"
	app_b.custom_minimum_size = Vector2(182, 40)
	UITheme.style_tactical_cta(app_b, UITheme.SO2_ACCENT, UITheme.SO2_ACCENT.lightened(0.28), 13, Color("#090d14"))
	app_b.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		GameSettings.save_settings()
		_show_toast("Ayarlar kaydedildi")
		_show_page("play")
	)
	foot.add_child(app_b)

	_rebuild_settings_rows()

func _make_settings_card(parent: Control, title: String, accent: Color = UITheme.SO2_ACCENT, fixed_w: float = 0.0) -> VBoxContainer:
	var pan := PanelContainer.new()
	if fixed_w > 0.0:
		pan.custom_minimum_size = Vector2(fixed_w, 0)
	else:
		pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.apply_frosted_card(pan, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 16, Color(accent.r, accent.g, accent.b, 0.55))
	UITheme.add_panel_grain(pan, 0.035)
	parent.add_child(pan)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	pan.add_child(col)
	col.add_child(UITheme.make_section_header(title, accent))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 2)
	col.add_child(gap)
	return col

func _rebuild_settings_rows() -> void:
	if not is_instance_valid(_set_rows_host):
		return
	for ch in _set_rows_host.get_children():
		ch.queue_free()
	_crosshair_preview = null

	match _set_main_tab:
		"game":
			var cols := HBoxContainer.new()
			cols.add_theme_constant_override("separation", 14)
			_set_rows_host.add_child(cols)
			var left_c: VBoxContainer = _make_settings_card(cols, "PROFİL VE MAÇ", UITheme.SO2_ACCENT)
			# Editable player nickname row
			var nm_row := HBoxContainer.new()
			nm_row.custom_minimum_size = Vector2(0, 38)
			nm_row.add_theme_constant_override("separation", 6)
			nm_row.add_child(UITheme.make_label("Oyuncu Adı", 13, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, false))
			var nm_sp := Control.new()
			nm_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm_row.add_child(nm_sp)
			var nm_in := LineEdit.new()
			nm_in.text = ProfileData.player_name if is_instance_valid(ProfileData) else "STRIKE OYUNCUSU"
			nm_in.max_length = 18
			nm_in.custom_minimum_size = Vector2(180, 32)
			nm_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 8))
			nm_in.add_theme_color_override("font_color", Color.WHITE)
			nm_row.add_child(nm_in)
			var nm_btn := Button.new()
			nm_btn.text = "KAYDET"
			nm_btn.custom_minimum_size = Vector2(74, 32)
			UITheme.style_button(nm_btn, Color(0.08, 0.22, 0.30, 0.92), UITheme.SO2_ACCENT, Color(0.12, 0.30, 0.40, 0.96), 3, 10, Color.WHITE)
			nm_btn.pressed.connect(func():
				if ProfileData.set_player_name(nm_in.text):
					AudioManager.play_ui("ui_confirm")
					_show_toast("Oyuncu adı kaydedildi: " + ProfileData.player_name)
					_refresh_home_summary()
				else:
					AudioManager.play_ui("ui_error")
					_show_toast("Oyuncu adı en az 3 karakter olmalı")
			)
			nm_row.add_child(nm_btn)
			left_c.add_child(nm_row)
			left_c.add_child(_make_divider())
			_add_segment_row("Bot Zorluğu", ["KOLAY", "NORMAL", "ZOR"], GameSettings.bot_difficulty, func(i: int):
				GameSettings.bot_difficulty = i
				GameSettings.save_settings()
			, left_c)
			_add_segment_row("HUD Görünümü", ["MİNİMAL", "DENGELİ", "TAM"], GameSettings.hud_visibility, func(i: int):
				GameSettings.hud_visibility = i
				GameSettings.save_settings()
			, left_c)
			_add_segment_row("Radar Modu", ["DÖNEN", "SABİT"], 0 if GameSettings.radar_rotate else 1, func(i: int):
				GameSettings.radar_rotate = (i == 0)
				GameSettings.save_settings()
			, left_c)
			_add_slider_row("Radar Yakınlaştırma", 0.70, 1.35, 0.05, GameSettings.radar_zoom, "%.2fx", func(val: float):
				GameSettings.radar_zoom = val
				GameSettings.save_settings()
			, left_c)

			var right_c: VBoxContainer = _make_settings_card(cols, "OYNANIŞ VE DOKUNMATİK", UITheme.SO2_GOLD)
			_add_segment_row("Hasar Sayıları", ["KAPALI", "AÇIK"], 1 if GameSettings.show_damage_numbers else 0, func(i: int):
				GameSettings.show_damage_numbers = (i == 1)
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("Otomatik Silah Değiştir", ["KAPALI", "AÇIK"], 1 if GameSettings.auto_equip_pickup else 0, func(i: int):
				GameSettings.auto_equip_pickup = (i == 1)
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("Sol El Düzeni", ["KAPALI", "AÇIK"], 1 if GameSettings.left_handed else 0, func(i: int):
				GameSettings.left_handed = (i == 1)
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("Dinamik Joystick", ["KAPALI", "AÇIK"], 1 if GameSettings.dynamic_joystick else 0, func(i: int):
				GameSettings.dynamic_joystick = (i == 1)
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("Ateş + Sürükle Nişan", ["KAPALI", "AÇIK"], 1 if GameSettings.fire_drag_aim else 0, func(i: int):
				GameSettings.fire_drag_aim = (i == 1)
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("Dokunsal Titreşim", ["KAPALI", "AÇIK"], 1 if GameSettings.haptics_enabled else 0, func(i: int):
				GameSettings.haptics_enabled = (i == 1)
				GameSettings.save_settings()
			, right_c)

		"video":
			var cols := HBoxContainer.new()
			cols.add_theme_constant_override("separation", 14)
			_set_rows_host.add_child(cols)
			var left_c: VBoxContainer = _make_settings_card(cols, "GRAFİK VE CAM EFEKTİ", UITheme.SO2_ACCENT)
			_add_segment_row("Genel Kalite", ["DÜŞÜK", "ORTA", "YÜKSEK"], GameSettings.graphics_quality, func(i: int):
				GameSettings.graphics_quality = i
				GameSettings.save_settings()
			, left_c)
			_add_segment_row("Doku Detayı", ["DÜŞÜK", "ORTA", "YÜKSEK"], GameSettings.texture_detail, func(i: int):
				GameSettings.texture_detail = i
				GameSettings.save_settings()
			, left_c)
			_add_segment_row("Efekt Detayı", ["DÜŞÜK", "ORTA", "YÜKSEK"], GameSettings.effect_detail, func(i: int):
				GameSettings.effect_detail = i
				GameSettings.save_settings()
			, left_c)
			_add_segment_row("Arayüz Bulanıklık", ["KAPALI", "DÜŞÜK", "YÜKSEK"], GameSettings.blur_quality, func(i: int):
				GameSettings.blur_quality = i
				GameSettings.save_settings()
				if is_instance_valid(_ui):
					UITheme.refresh_blur_tree(_ui)
			, left_c)
			var tip_b: Label = UITheme.make_label("Eski cihazlarda bulanıklığı Düşük veya Kapalı yapmak menü akıcılığını artırır.", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
			tip_b.autowrap_mode = TextServer.AUTOWRAP_WORD
			left_c.add_child(tip_b)

			var right_c: VBoxContainer = _make_settings_card(cols, "EKRAN VE GÖRÜNÜM", UITheme.SO2_GOLD)
			_add_chip_row("FPS Hedefi", [30, 60, 90, 120], GameSettings.fps_target, "", func(val: int):
				GameSettings.fps_target = val
				GameSettings.save_settings()
			, right_c)
			_add_slider_row("Görüş Açısı (FOV)", 68.0, 105.0, 1.0, GameSettings.fov, "%.0f°", func(val: float):
				GameSettings.fov = val
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("Silah Görünümü", ["KLASİK", "KOMPAKT", "ESPOR"], GameSettings.viewmodel_preset, func(i: int):
				GameSettings.viewmodel_preset = i
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("FPS / ms Sayacı", ["KAPALI", "AÇIK"], 1 if GameSettings.show_perf_overlay else 0, func(i: int):
				GameSettings.show_perf_overlay = (i == 1)
				GameSettings.save_settings()
			, right_c)

		"controls":
			var cols := HBoxContainer.new()
			cols.add_theme_constant_override("separation", 14)
			_set_rows_host.add_child(cols)
			var left_c: VBoxContainer = _make_settings_card(cols, "DOKUNMATİK HUD DÜZENİ", UITheme.SO2_ACCENT)
			var ov_cnt: int = GameSettings.custom_hud_layout.size()
			var stat_row := HBoxContainer.new()
			stat_row.add_theme_constant_override("separation", 8)
			var st_lbl: Label = UITheme.make_label("Aktif Tuş Düzeni:", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false)
			st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stat_row.add_child(st_lbl)
			stat_row.add_child(UITheme.make_label(("Özel (%d tuş)" % ov_cnt) if ov_cnt > 0 else "Varsayılan (2 Parmak)", 12, UITheme.SO2_ACCENT if ov_cnt > 0 else UITheme.SO2_SILVER))
			left_c.add_child(stat_row)
			var hud_btn := Button.new()
			hud_btn.text = "TUŞ DÜZENLEYİCİYİ AÇ"
			hud_btn.custom_minimum_size = Vector2(0, 40)
			UITheme.style_tactical_cta(hud_btn, Color(0.08, 0.22, 0.30, 0.96), UITheme.SO2_ACCENT, 13, Color("#e4f9ff"))
			hud_btn.pressed.connect(func():
				AudioManager.play_ui("ui_click")
				if is_instance_valid(_hud_editor):
					_hud_editor.open_editor()
			)
			left_c.add_child(hud_btn)
			left_c.add_child(UITheme.make_label("Hızlı Parmak Şablonları", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false))
			var pre_row := HBoxContainer.new()
			pre_row.add_theme_constant_override("separation", 6)
			for pd in [["default", "2 PARMAK"], ["claw_3", "3 PARMAK"], ["claw_4", "4 PARMAK"]]:
				var pid: String = str(pd[0])
				var pb := Button.new()
				pb.text = str(pd[1])
				pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pb.custom_minimum_size = Vector2(0, 32)
				UITheme.style_so2_segment(pb, false, 11)
				pb.pressed.connect(func():
					AudioManager.play_ui("ui_click")
					GameSettings.apply_hud_preset(pid, true)
					_show_toast("Tuş şablonu uygulandı: " + str(pd[1]))
					_rebuild_settings_rows()
				)
				pre_row.add_child(pb)
			left_c.add_child(pre_row)
			left_c.add_child(_make_divider())
			_add_slider_row("Buton Boyutu", 0.75, 1.35, 0.05, GameSettings.btn_scale, "%.2fx", func(val: float):
				GameSettings.btn_scale = val
				GameSettings.save_settings()
			, left_c)
			_add_slider_row("Buton Şeffaflığı", 0.35, 1.0, 0.05, GameSettings.btn_opacity, "%.2f", func(val: float):
				GameSettings.btn_opacity = val
				GameSettings.save_settings()
			, left_c)

			var right_c: VBoxContainer = _make_settings_card(cols, "NİŞAN VE HASSASİYET", UITheme.SO2_GOLD)
			_add_slider_row("Bakış Hassasiyeti", 0.3, 2.5, 0.05, GameSettings.look_sensitivity, "%.2f", func(val: float):
				GameSettings.look_sensitivity = val
				GameSettings.save_settings()
			, right_c)
			_add_slider_row("Dürbün Hassasiyeti", 0.2, 1.6, 0.05, GameSettings.scope_sensitivity, "%.2f", func(val: float):
				GameSettings.scope_sensitivity = val
				GameSettings.save_settings()
			, right_c)
			_add_slider_row("Nişan Yumuşatma", 0.0, 1.0, 0.05, GameSettings.aim_smoothing, "%.2f", func(val: float):
				GameSettings.aim_smoothing = val
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("Dokunmatik Nişan Yardımı", ["KAPALI", "AÇIK"], 1 if GameSettings.aim_assist else 0, func(i: int):
				GameSettings.aim_assist = (i == 1)
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("Y-Ekseni Ters", ["KAPALI", "AÇIK"], 1 if GameSettings.invert_y else 0, func(i: int):
				GameSettings.invert_y = (i == 1)
				GameSettings.save_settings()
			, right_c)
			var g_sp := Control.new()
			g_sp.custom_minimum_size = Vector2(0, 4)
			right_c.add_child(g_sp)
			right_c.add_child(UITheme.make_section_header("JİROSKOP", UITheme.SO2_GOLD))
			_add_segment_row("Jiroskop Modu", ["KAPALI", "HER ZAMAN", "DÜRBÜNDE"], GameSettings.gyro_mode, func(i: int):
				GameSettings.gyro_mode = i
				GameSettings.gyro_enabled = (i > 0)
				GameSettings.save_settings()
			, right_c)
			_add_slider_row("Jiroskop Hassasiyeti", 0.3, 3.0, 0.05, GameSettings.gyro_sensitivity, "%.2f", func(val: float):
				GameSettings.gyro_sensitivity = val
				GameSettings.save_settings()
			, right_c)

		"crosshair":
			_build_crosshair_settings()

		"audio":
			var cols := HBoxContainer.new()
			cols.add_theme_constant_override("separation", 14)
			_set_rows_host.add_child(cols)
			var left_c: VBoxContainer = _make_settings_card(cols, "SES SEVİYELERİ VE PROFİL", UITheme.SO2_ACCENT)
			_add_slider_row("Ana Ses Seviyesi", 0.0, 1.0, 0.05, GameSettings.master_volume, "%.2f", func(val: float):
				GameSettings.master_volume = val
				GameSettings.save_settings()
			, left_c)
			_add_slider_row("Silah & Efektler (SFX)", 0.0, 1.0, 0.05, GameSettings.sfx_volume, "%.2f", func(val: float):
				GameSettings.sfx_volume = val
				GameSettings.save_settings()
			, left_c)
			_add_slider_row("Arayüz Sesleri (UI)", 0.0, 1.0, 0.05, GameSettings.ui_volume, "%.2f", func(val: float):
				GameSettings.ui_volume = val
				GameSettings.save_settings()
			, left_c)
			_add_slider_row("Müzik & Lobi", 0.0, 1.0, 0.05, GameSettings.music_volume, "%.2f", func(val: float):
				GameSettings.music_volume = val
				GameSettings.save_settings()
			, left_c)
			_add_slider_row("Harita Ortam Sesi", 0.0, 1.0, 0.05, GameSettings.ambience_volume, "%.2f", func(val: float):
				GameSettings.ambience_volume = val
				GameSettings.save_settings()
			, left_c)
			_add_segment_row("Ses Profili", ["STANDART", "AYAK SESİ", "GECE"], GameSettings.audio_profile, func(i: int):
				GameSettings.audio_profile = i
				GameSettings.save_settings()
			, left_c)

			var right_c: VBoxContainer = _make_settings_card(cols, "CANLI SES TEST PANELİ", UITheme.SO2_GOLD)
			for test_spec in [
				["AK-47 ATEŞ (7.62mm)", "ak47", false, Color(0.16, 0.12, 0.06, 0.90), UITheme.SO2_GOLD],
				["AWP SNIPER", "awp", false, Color(0.16, 0.09, 0.08, 0.90), UITheme.TACTICAL_ORANGE],
				["USP-S SUSTURUCULU", "usp_s", false, Color(0.06, 0.12, 0.16, 0.90), UITheme.SO2_ACCENT],
				["KAFA VURUŞU (HS)", "headshot_dink", false, Color(0.14, 0.13, 0.06, 0.90), UITheme.SO2_GOLD],
				["ARAYÜZ ONAY", "ui_confirm", true, UITheme.SO2_DARK_OPT, UITheme.SO2_SILVER],
			]:
				var t_txt: String = str(test_spec[0])
				var t_key: String = str(test_spec[1])
				var t_ui: bool = bool(test_spec[2])
				var t_bg: Color = test_spec[3] as Color
				var t_bd: Color = test_spec[4] as Color
				var tb := Button.new()
				tb.text = "▶  " + t_txt
				tb.custom_minimum_size = Vector2(0, 38)
				UITheme.style_button(tb, t_bg, t_bd, t_bg.lightened(0.12), 3, 12, Color.WHITE)
				tb.pressed.connect(func():
					if t_ui:
						AudioManager.play_ui(t_key)
					else:
						AudioManager.play_2d(t_key, -2.5, 0.02)
				)
				right_c.add_child(tb)
			var a_tip: Label = UITheme.make_label("Ayak Sesi profili düşük-orta/tiz frekansları öne çıkarır; Gece profili patlamaları yumuşatır. Tüm silahlar gerçek CC0 kayıtlardan üretildi.", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
			a_tip.autowrap_mode = TextServer.AUTOWRAP_WORD
			right_c.add_child(a_tip)

func _build_crosshair_settings() -> void:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	_set_rows_host.add_child(cols)

	var left_c: VBoxContainer = _make_settings_card(cols, "CANLI ÖNİZLEME", UITheme.SO2_ACCENT, 436.0)
	_crosshair_preview = CrosshairPreview.new()
	_crosshair_preview.backdrop_mode = _set_bg_mode
	_crosshair_preview.custom_minimum_size = Vector2(400, 232)
	left_c.add_child(_crosshair_preview)

	left_c.add_child(UITheme.make_label("Önizleme Arka Planı", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false))
	var bg_row := HBoxContainer.new()
	bg_row.add_theme_constant_override("separation", 6)
	var bg_btns: Dictionary = {}
	for bd in [["sandstone", "SANDSTONE"], ["sakura", "SAKURA"], ["dark", "KARANLIK"]]:
		var bid: String = str(bd[0])
		var bb := Button.new()
		bb.text = str(bd[1])
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.custom_minimum_size = Vector2(0, 30)
		UITheme.style_so2_segment(bb, bid == _set_bg_mode, 11)
		bb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_set_bg_mode = bid
			if is_instance_valid(_crosshair_preview):
				_crosshair_preview.backdrop_mode = bid
				_crosshair_preview.queue_redraw()
			for k in bg_btns:
				UITheme.style_so2_segment(bg_btns[k], str(k) == bid, 11)
		)
		bg_row.add_child(bb)
		bg_btns[bid] = bb
	left_c.add_child(bg_row)

	left_c.add_child(UITheme.make_label("Hazır Nişangah Profilleri", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false))
	var pre_row := HBoxContainer.new()
	pre_row.add_theme_constant_override("separation", 6)
	var presets: Array = [
		{"name": "KLASİK", "col": "#3de89a", "sz": 7.0, "gap": 4.0, "th": 2.0, "dot": false, "dyn": true, "out": true, "al": 0.95},
		{"name": "PRO NOKTA", "col": "#3cd3e6", "sz": 3.0, "gap": 1.0, "th": 2.0, "dot": true, "dyn": false, "out": true, "al": 1.0},
		{"name": "ESPOR SARI", "col": "#e0ff4f", "sz": 6.0, "gap": 2.5, "th": 2.0, "dot": false, "dyn": false, "out": true, "al": 0.95},
		{"name": "MİNİMAL", "col": "#f3f8fc", "sz": 4.5, "gap": 3.0, "th": 1.25, "dot": true, "dyn": false, "out": false, "al": 0.85},
	]
	for pr in presets:
		var pd: Dictionary = pr
		var pb := Button.new()
		pb.text = str(pd["name"])
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 30)
		UITheme.style_button(pb, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 10, Color.WHITE)
		pb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			GameSettings.crosshair_color = Color(str(pd["col"]))
			GameSettings.crosshair_size = float(pd["sz"])
			GameSettings.crosshair_gap = float(pd["gap"])
			GameSettings.crosshair_thickness = float(pd["th"])
			GameSettings.crosshair_dot = bool(pd["dot"])
			GameSettings.crosshair_dynamic = bool(pd["dyn"])
			GameSettings.crosshair_outline = bool(pd["out"])
			GameSettings.crosshair_alpha = float(pd["al"])
			GameSettings.save_settings()
			_rebuild_settings_rows()
		)
		pre_row.add_child(pb)
	left_c.add_child(pre_row)

	var right_c: VBoxContainer = _make_settings_card(cols, "NİŞANGAH AYARLARI", UITheme.SO2_GOLD)
	right_c.add_theme_constant_override("separation", 4)
	right_c.add_child(UITheme.make_label("Nişangah Rengi", 12, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
	var sw_row := HBoxContainer.new()
	sw_row.add_theme_constant_override("separation", 8)
	for hx in ["#3de89a", "#3cd3e6", "#ffab38", "#ff4d3d", "#f3f8fc", "#e0ff4f"]:
		var col := Color(hx)
		var active_col: bool = GameSettings.crosshair_color.is_equal_approx(col)
		var b := Button.new()
		b.custom_minimum_size = Vector2(44, 28)
		UITheme.style_button(b, col, Color.WHITE if active_col else UITheme.SO2_LINE, col.lightened(0.15), 2, 10)
		if active_col:
			var sb_a: StyleBoxFlat = UITheme.panel(col, Color.WHITE, 2, 2, 4)
			b.add_theme_stylebox_override("normal", sb_a)
		b.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			GameSettings.crosshair_color = col
			GameSettings.save_settings()
			_rebuild_settings_rows()
		)
		sw_row.add_child(b)
	right_c.add_child(sw_row)
	right_c.add_child(_make_divider())
	_add_slider_row("Çizgi Uzunluğu", 3.0, 16.0, 0.5, GameSettings.crosshair_size, "%.1f", func(val: float):
		GameSettings.crosshair_size = val
		GameSettings.save_settings()
		if is_instance_valid(_crosshair_preview): _crosshair_preview.queue_redraw()
	, right_c)
	_add_slider_row("Orta Boşluk", 0.0, 12.0, 0.5, GameSettings.crosshair_gap, "%.1f", func(val: float):
		GameSettings.crosshair_gap = val
		GameSettings.save_settings()
		if is_instance_valid(_crosshair_preview): _crosshair_preview.queue_redraw()
	, right_c)
	_add_slider_row("Çizgi Kalınlığı", 1.0, 4.5, 0.25, GameSettings.crosshair_thickness, "%.2f", func(val: float):
		GameSettings.crosshair_thickness = val
		GameSettings.save_settings()
		if is_instance_valid(_crosshair_preview): _crosshair_preview.queue_redraw()
	, right_c)
	_add_slider_row("Şeffaflık", 0.25, 1.0, 0.05, GameSettings.crosshair_alpha, "%.2f", func(val: float):
		GameSettings.crosshair_alpha = val
		GameSettings.save_settings()
		if is_instance_valid(_crosshair_preview): _crosshair_preview.queue_redraw()
	, right_c)
	_add_segment_row("Dış Çizgi (Outline)", ["KAPALI", "AÇIK"], 1 if GameSettings.crosshair_outline else 0, func(i: int):
		GameSettings.crosshair_outline = (i == 1)
		GameSettings.save_settings()
		if is_instance_valid(_crosshair_preview): _crosshair_preview.queue_redraw()
	, right_c)
	_add_segment_row("Orta Nokta", ["KAPALI", "AÇIK"], 1 if GameSettings.crosshair_dot else 0, func(i: int):
		GameSettings.crosshair_dot = (i == 1)
		GameSettings.save_settings()
		if is_instance_valid(_crosshair_preview): _crosshair_preview.queue_redraw()
	, right_c)
	_add_segment_row("Dinamik Genişleme", ["KAPALI", "AÇIK"], 1 if GameSettings.crosshair_dynamic else 0, func(i: int):
		GameSettings.crosshair_dynamic = (i == 1)
		GameSettings.save_settings()
	, right_c)

func _add_segment_row(label: String, options: Array, active_idx: int, cb: Callable, parent_host: VBoxContainer = null) -> void:
	var host: VBoxContainer = parent_host if is_instance_valid(parent_host) else _set_rows_host
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 36)
	row.add_theme_constant_override("separation", 6)
	var l: Label = UITheme.make_label(label, 13, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var btns: Array = []
	var base_bw: float = 70.0 if options.size() <= 2 else 66.0
	for i in range(options.size()):
		var opt_txt: String = str(options[i])
		var bw: float = maxf(base_bw, float(opt_txt.length()) * 7.2 + 16.0)
		var b := Button.new()
		b.text = opt_txt
		b.custom_minimum_size = Vector2(bw, 28)
		UITheme.style_so2_segment(b, i == active_idx, 10)
		var ii: int = i
		b.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			for j in range(btns.size()):
				UITheme.style_so2_segment(btns[j], j == ii, 10)
			cb.call(ii)
		)
		row.add_child(b)
		btns.append(b)
	host.add_child(row)
	host.add_child(_make_divider())

func _add_chip_row(label: String, values: Array, cur_val: int, suffix: String, cb: Callable, parent_host: VBoxContainer = null) -> void:
	var host: VBoxContainer = parent_host if is_instance_valid(parent_host) else _set_rows_host
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 40)
	row.add_theme_constant_override("separation", 5)
	var l: Label = UITheme.make_label(label, 13, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var btns: Array = []
	for i in range(values.size()):
		var v_item: int = int(values[i])
		var b := Button.new()
		b.text = "%d%s" % [v_item, suffix]
		b.custom_minimum_size = Vector2(52, 30)
		UITheme.style_so2_segment(b, v_item == cur_val, 11)
		var ii: int = i
		b.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			for j in range(btns.size()):
				UITheme.style_so2_segment(btns[j], j == ii, 11)
			cb.call(v_item)
		)
		row.add_child(b)
		btns.append(b)
	host.add_child(row)
	host.add_child(_make_divider())

func _add_stepper_row(label: String, values: Array, cur_val: int, suffix: String, cb: Callable, parent_host: VBoxContainer = null) -> void:
	var host: VBoxContainer = parent_host if is_instance_valid(parent_host) else _set_rows_host
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 40)
	row.add_theme_constant_override("separation", 8)
	var l: Label = UITheme.make_label(label, 13, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)

	var idx_box := [values.find(cur_val)]
	if idx_box[0] < 0:
		idx_box[0] = 0
	var val_l: Label = UITheme.make_label("%d%s" % [int(values[idx_box[0]]), suffix], 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	val_l.custom_minimum_size = Vector2(78, 30)
	var vbg := PanelContainer.new()
	UITheme.apply_lite_glass(vbg, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 2, 1, 2)
	vbg.add_child(val_l)

	var prev_b := Button.new()
	prev_b.text = "◀"
	prev_b.custom_minimum_size = Vector2(34, 30)
	UITheme.style_button(prev_b, UITheme.SO2_CARD, UITheme.SO2_LINE, UITheme.SO2_ACCENT, 2, 11)
	var next_b := Button.new()
	next_b.text = "▶"
	next_b.custom_minimum_size = Vector2(34, 30)
	UITheme.style_button(next_b, UITheme.SO2_CARD, UITheme.SO2_LINE, UITheme.SO2_ACCENT, 2, 11)
	prev_b.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		idx_box[0] = maxi(idx_box[0] - 1, 0)
		var v_now: int = int(values[idx_box[0]])
		val_l.text = "%d%s" % [v_now, suffix]
		cb.call(v_now)
	)
	next_b.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		idx_box[0] = mini(idx_box[0] + 1, values.size() - 1)
		var v_now: int = int(values[idx_box[0]])
		val_l.text = "%d%s" % [v_now, suffix]
		cb.call(v_now)
	)
	row.add_child(prev_b)
	row.add_child(vbg)
	row.add_child(next_b)
	host.add_child(row)
	host.add_child(_make_divider())

func _add_slider_row(label: String, mn: float, mx: float, step: float, cur: float, fmt: String, cb: Callable, parent_host: VBoxContainer = null) -> void:
	var host: VBoxContainer = parent_host if is_instance_valid(parent_host) else _set_rows_host
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 40)
	row.add_theme_constant_override("separation", 10)
	var l: Label = UITheme.make_label(label, 13, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)

	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = cur
	s.custom_minimum_size = Vector2(168, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_slider(s)
	row.add_child(s)

	var vbg := PanelContainer.new()
	vbg.custom_minimum_size = Vector2(58, 28)
	vbg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.apply_lite_glass(vbg, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 2, 1, 2)
	var vl: Label = UITheme.make_label(fmt % cur, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	vbg.add_child(vl)
	row.add_child(vbg)

	s.value_changed.connect(func(val: float):
		vl.text = fmt % val
		cb.call(val)
	)
	host.add_child(row)
	host.add_child(_make_divider())

# ------------------------------------------------------------------------------
# SCREEN 7: CHAT ("chat")
# ------------------------------------------------------------------------------
func _build_page_chat() -> void:
	var root := _make_page_root("chat", true)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22.0
	v.offset_right = -22.0
	v.offset_top = 14.0
	v.offset_bottom = -18.0
	v.add_theme_constant_override("separation", 12)
	root.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	_chat_tab_btns.clear()
	for td in [["friends", "ARKADAŞLAR"], ["clan", "KLAN"], ["system", "SİSTEM"]]:
		var tb := Button.new()
		tb.text = str(td[1])
		UITheme.style_so2_tab(tb, str(td[0]) == _chat_tab, 15)
		var tk: String = str(td[0])
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_chat_tab = tk
			for k in _chat_tab_btns:
				UITheme.style_so2_tab(_chat_tab_btns[k], str(k) == _chat_tab, 15)
			_rebuild_chat_view()
		)
		top.add_child(tb)
		_chat_tab_btns[tk] = tb
	var csp := Control.new()
	csp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(csp)
	var drw_b := Button.new()
	drw_b.text = "  ARKADAŞ ÇEKMECESİ"
	drw_b.icon = UITheme.load_icon("icon_friends")
	drw_b.expand_icon = true
	drw_b.custom_minimum_size = Vector2(182, 34)
	UITheme.style_button(drw_b, UITheme.SO2_DARK_OPT, UITheme.SO2_GLASS_BORDER, UITheme.SO2_CARD, 3, 11, UITheme.SO2_SILVER)
	drw_b.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_open_friends_drawer("friends")
	)
	top.add_child(drw_b)
	v.add_child(_make_divider())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	v.add_child(body)

	var lpane := PanelContainer.new()
	lpane.custom_minimum_size = Vector2(286, 0)
	UITheme.apply_frosted_card(lpane, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 10, Color(UITheme.SO2_ACCENT.r, UITheme.SO2_ACCENT.g, UITheme.SO2_ACCENT.b, 0.45))
	body.add_child(lpane)
	_chat_list_host = VBoxContainer.new()
	_chat_list_host.add_theme_constant_override("separation", 8)
	lpane.add_child(_chat_list_host)

	var rpane := PanelContainer.new()
	rpane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_frosted_card(rpane, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 4, 22, Color(UITheme.SO2_GOLD.r, UITheme.SO2_GOLD.g, UITheme.SO2_GOLD.b, 0.40))
	UITheme.add_panel_grain(rpane, 0.04)
	body.add_child(rpane)
	_chat_detail_host = VBoxContainer.new()
	_chat_detail_host.alignment = BoxContainer.ALIGNMENT_CENTER
	_chat_detail_host.add_theme_constant_override("separation", 12)
	rpane.add_child(_chat_detail_host)
	_rebuild_chat_view()

func _rebuild_chat_view() -> void:
	if not is_instance_valid(_chat_list_host):
		return
	for ch in _chat_list_host.get_children():
		ch.queue_free()
	for ch in _chat_detail_host.get_children():
		ch.queue_free()
	for k in _chat_tab_btns:
		UITheme.style_so2_tab(_chat_tab_btns[k], str(k) == _chat_tab, 15)

	if _chat_tab == "system":
		var item := PanelContainer.new()
		UITheme.apply_lite_glass(item, UITheme.SO2_CARD, UITheme.SO2_ACCENT, 3, 1, 10)
		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 3)
		iv.add_child(UITheme.make_label("STRIKE FLAME v0.32.0", 14, Color.WHITE))
		iv.add_child(UITheme.make_label("HandPoseIK silah tutuşu ve 13 silahlık şarjör animasyon yenilemesi", 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
		item.add_child(iv)
		_chat_list_host.add_child(item)

		_chat_detail_host.alignment = BoxContainer.ALIGNMENT_BEGIN
		_chat_detail_host.add_child(UITheme.make_label("SİSTEM BİLDİRİMİ  •  v0.32.0", 20, UITheme.SO2_ACCENT))
		_chat_detail_host.add_child(_make_divider())
		var note: Label = UITheme.make_label(
			"• Lobi operatörü, birinci şahıs kolları ve botlar ortak HandPoseIK (2 kemikli IK + %55 ön kol burgu paylaşımı) sistemine geçirildi.\n" +
			"• Metakarpalları ezmeden çalışan parmak pozlama profilleri (tetik, kundak, dikey tutamak, bıçak, serbest) eklendi.\n" +
			"• Ana menüde ve botlarda silahlar göğüs/kol içinden geçmeyecek şekilde öne alındı; nefes sırasında eller kabzaya kilitleniyor.\n" +
			"• 13 silahın şarjör değişimi 5 özel koreografiye yükseltildi; ak47/m4a4/m4a1_s şarjör merkezi ve sağ/sol sürgü elleri düzeltildi.\n" +
			"• Nova pompalısına görünür kırmızı-pirinç 12 kalibre fişek doldurma animasyonu eklendi.",
			14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, false
		)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD
		_chat_detail_host.add_child(note)
	elif _chat_tab == "clan":
		if is_instance_valid(ProfileData) and ProfileData.has_clan():
			var c_col := Color(str(ProfileData.clan.get("color", "#5ec8e5")))
			var item := PanelContainer.new()
			UITheme.apply_lite_glass(item, UITheme.SO2_CARD, c_col, 3, 1, 10)
			var iv := VBoxContainer.new()
			iv.add_theme_constant_override("separation", 3)
			iv.add_child(UITheme.make_label("[%s] %s" % [str(ProfileData.clan.get("tag", "")), str(ProfileData.clan.get("name", ""))], 14, Color.WHITE))
			iv.add_child(UITheme.make_label("Klan kanalı • Çevrimiçi hazır", 11, c_col, HORIZONTAL_ALIGNMENT_LEFT, false))
			item.add_child(iv)
			_chat_list_host.add_child(item)

			_chat_detail_host.alignment = BoxContainer.ALIGNMENT_BEGIN
			_chat_detail_host.add_child(UITheme.make_label("[%s] KLAN SOHBETİ" % str(ProfileData.clan.get("tag", "")), 18, c_col))
			_chat_detail_host.add_child(_make_divider())
			var ann_p := PanelContainer.new()
			UITheme.apply_lite_glass(ann_p, Color(0.06, 0.085, 0.13, 0.72), Color(c_col, 0.45), 3, 1, 12)
			var ann_l: Label = UITheme.make_label("DUYURU: " + str(ProfileData.clan.get("announcement", "")), 13, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_LEFT, false)
			ann_l.autowrap_mode = TextServer.AUTOWRAP_WORD
			ann_p.add_child(ann_l)
			_chat_detail_host.add_child(ann_p)
			var sp_c := Control.new()
			sp_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_chat_detail_host.add_child(sp_c)
			var sync_l: Label = UITheme.make_label("Çevrimiçi sunucu bağlandığında klan mesajları gerçek zamanlı senkronize edilir.", 12, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
			_chat_detail_host.add_child(sync_l)
			var in_row := HBoxContainer.new()
			in_row.add_theme_constant_override("separation", 8)
			var msg_in := LineEdit.new()
			msg_in.placeholder_text = "Klan kanalı (çevrimiçi sürümde aktif)..."
			msg_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			msg_in.custom_minimum_size = Vector2(0, 38)
			msg_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 10))
			msg_in.add_theme_color_override("font_color", Color.WHITE)
			in_row.add_child(msg_in)
			var send_b := Button.new()
			send_b.text = "GÖNDER"
			send_b.custom_minimum_size = Vector2(96, 38)
			UITheme.style_button(send_b, UITheme.SO2_DARK_OPT, c_col, UITheme.SO2_CARD, 3, 12, Color.WHITE)
			send_b.pressed.connect(func():
				AudioManager.play_ui("ui_click")
				_show_toast("Çevrimiçi mesajlaşma sunucusu bağlandığında aktifleşecek")
			)
			in_row.add_child(send_b)
			_chat_detail_host.add_child(in_row)
		else:
			_chat_list_host.add_child(UITheme.make_label("Henüz klanınız yok", 13, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false))
			_chat_detail_host.alignment = BoxContainer.ALIGNMENT_CENTER
			var ic := TextureRect.new()
			ic.texture = UITheme.load_icon("nav_clan")
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(54, 54)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ic.modulate = UITheme.SO2_ACCENT
			_chat_detail_host.add_child(ic)
			_chat_detail_host.add_child(UITheme.make_label("Klan sohbetini açmak için bir klan oluşturun", 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
			var go_cl := Button.new()
			go_cl.text = "KLAN MERKEZİNE GİT"
			go_cl.custom_minimum_size = Vector2(210, 40)
			go_cl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			UITheme.style_tactical_cta(go_cl, Color(0.08, 0.22, 0.30, 0.94), UITheme.SO2_ACCENT, 13, Color.WHITE)
			go_cl.pressed.connect(func():
				AudioManager.play_ui("ui_switch")
				_clan_tab = "create"
				_show_page("clan")
			)
			_chat_detail_host.add_child(go_cl)
	else: # friends
		if is_instance_valid(ProfileData) and not ProfileData.friends.is_empty():
			var sel_name: String = ""
			var sel_id: String = _chat_selected_id
			for f_raw in ProfileData.friends:
				var f: Dictionary = f_raw as Dictionary
				var fid: String = str(f.get("id", ""))
				var fname: String = str(f.get("name", "Oyuncu"))
				if sel_id.is_empty():
					sel_id = fid
					_chat_selected_id = fid
				var is_sel: bool = (fid == sel_id)
				if is_sel:
					sel_name = fname
				var fb := Button.new()
				fb.text = "%s  (%s)" % [fname, fid]
				fb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				fb.custom_minimum_size = Vector2(0, 40)
				UITheme.style_button(fb, Color(0.09, 0.16, 0.24, 0.86) if is_sel else UITheme.SO2_CARD, UITheme.SO2_ACCENT if is_sel else UITheme.SO2_LINE, UITheme.SO2_CARD.lightened(0.08), 3, 12, Color.WHITE)
				fb.pressed.connect(func():
					AudioManager.play_ui("ui_click")
					_chat_selected_id = fid
					_rebuild_chat_view()
				)
				_chat_list_host.add_child(fb)

			_chat_detail_host.alignment = BoxContainer.ALIGNMENT_BEGIN
			_chat_detail_host.add_child(UITheme.make_label("%s  •  %s" % [sel_name, sel_id], 18, Color.WHITE))
			_chat_detail_host.add_child(_make_divider())
			var sp_f := Control.new()
			sp_f.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_chat_detail_host.add_child(sp_f)
			_chat_detail_host.add_child(UITheme.make_label("Yerel arkadaş kaydı hazır • Mesajlar çevrimiçi sunucu açıldığında senkronize edilir.", 12, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false))
			var f_in_row := HBoxContainer.new()
			f_in_row.add_theme_constant_override("separation", 8)
			var f_in := LineEdit.new()
			f_in.placeholder_text = "Mesaj yaz (çevrimiçi sürümde aktif)..."
			f_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			f_in.custom_minimum_size = Vector2(0, 38)
			f_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 10))
			f_in.add_theme_color_override("font_color", Color.WHITE)
			f_in_row.add_child(f_in)
			var f_snd := Button.new()
			f_snd.text = "GÖNDER"
			f_snd.custom_minimum_size = Vector2(96, 38)
			UITheme.style_button(f_snd, UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT, UITheme.SO2_CARD, 3, 12, Color.WHITE)
			f_snd.pressed.connect(func():
				AudioManager.play_ui("ui_click")
				_show_toast("Çevrimiçi mesajlaşma gelecek sürümde açılacak")
			)
			f_in_row.add_child(f_snd)
			_chat_detail_host.add_child(f_in_row)
		else:
			_chat_list_host.add_child(UITheme.make_label("Arkadaş listesi boş", 13, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false))
			_chat_detail_host.alignment = BoxContainer.ALIGNMENT_CENTER
			var ic := TextureRect.new()
			ic.texture = UITheme.load_icon("nav_chat")
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(54, 54)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ic.modulate = UITheme.SO2_ACCENT
			_chat_detail_host.add_child(ic)
			_chat_detail_host.add_child(UITheme.make_label("Aktif arkadaş konuşması yok", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
			var btn := Button.new()
			btn.text = "ARKADAŞLAR ÇEKMECESİNİ AÇ"
			btn.custom_minimum_size = Vector2(246, 40)
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			UITheme.style_tactical_cta(btn, Color(0.08, 0.22, 0.30, 0.94), UITheme.SO2_ACCENT, 13, Color.WHITE)
			btn.pressed.connect(func():
				AudioManager.play_ui("ui_switch")
				_open_friends_drawer("friends")
			)
			_chat_detail_host.add_child(btn)
			_chat_detail_host.add_child(UITheme.make_label("Mesajlar yalnızca çevrimiçi sunucular açıldığında senkronize edilir.", 12, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false))

# ------------------------------------------------------------------------------
# OVERLAYS: MODE & MAP SELECTOR + MISSIONS / CAREER
# ------------------------------------------------------------------------------
func _build_mode_overlay() -> void:
	_mode_overlay = Control.new()
	_mode_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mode_overlay.visible = false
	_mode_overlay.z_index = 40
	_ui.add_child(_mode_overlay)
	_mode_overlay.add_child(UITheme.make_fullscreen_blur(Color(0.024, 0.036, 0.064, 0.54), 2.2))

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -450.0
	card.offset_right = 450.0
	card.offset_top = -270.0
	card.offset_bottom = 270.0
	UITheme.apply_frosted_card(card, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 6, 22, UITheme.SO2_ACCENT)
	UITheme.add_panel_grain(card, 0.04)
	_mode_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	var hdr := HBoxContainer.new()
	var hl: Label = UITheme.make_label("OYUN MODU VE HARİTA SEÇİN", 22, Color.WHITE)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hl)
	var cls := Button.new()
	cls.text = "✕"
	cls.custom_minimum_size = Vector2(40, 36)
	UITheme.style_button(cls, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, Color(0.45, 0.15, 0.15, 0.9), 2, 16)
	cls.pressed.connect(func(): _mode_overlay.visible = false)
	hdr.add_child(cls)
	v.add_child(hdr)

	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	v.add_child(mrow)
	for mid in ["5v5", "2v2", "tdm", "arms_race", "training"]:
		var md: Dictionary = MODE_META[mid]
		var mb := Button.new()
		mb.text = "%s\n%s" % [md["title"], md["sub"]]
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 74)
		mb.add_theme_font_size_override("font_size", 11)
		var m_copy: String = mid
		mb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			ProfileData.selected_mode = m_copy
			ProfileData.ensure_valid_selection()
			ProfileData.save_profile()
			_refresh_mode_overlay()
			_refresh_home_summary()
		)
		mrow.add_child(mb)
		_mode_btns[mid] = mb

	_map_row = HBoxContainer.new()
	_map_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_row.add_theme_constant_override("separation", 12)
	v.add_child(_map_row)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 12)
	frow.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(frow)
	var ok_b := Button.new()
	ok_b.text = "SEÇ & KAPAT"
	ok_b.custom_minimum_size = Vector2(180, 48)
	UITheme.style_button(ok_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 14)
	ok_b.pressed.connect(func(): _mode_overlay.visible = false)
	frow.add_child(ok_b)
	var go_b := Button.new()
	go_b.text = "HEMEN OYNA"
	go_b.custom_minimum_size = Vector2(210, 48)
	UITheme.style_button(go_b, UITheme.SO2_GREEN_CTA, Color(0.5, 0.95, 0.6, 0.6), UITheme.SO2_GREEN_CTA.lightened(0.1), 2, 16, Color.WHITE)
	go_b.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		ProfileData.ensure_valid_selection()
		ProfileData.save_profile()
		get_tree().change_scene_to_file("res://scenes/loading.tscn")
	)
	frow.add_child(go_b)

func _rebuild_mode_map_cards() -> void:
	if not is_instance_valid(_map_row):
		return
	ProfileData.ensure_valid_selection()
	_map_btns.clear()
	for c in _map_row.get_children():
		_map_row.remove_child(c)
		c.queue_free()
	var maps_for_mode: Array[String] = ProfileData.get_maps_for_mode(ProfileData.selected_mode)
	for mpid in maps_for_mode:
		var mp: Dictionary = MAP_META.get(mpid, MAP_META["sandstone"]) as Dictionary
		var mc: Panel = _make_free_card(UITheme.SO2_CARD, UITheme.SO2_LINE, 3, 1)
		mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var tex := TextureRect.new()
		var pth := "res://assets/ui/map_%s.jpg" % mpid
		if ResourceLoader.exists(pth):
			tex.texture = ResourceLoader.load(pth) as Texture2D
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mc.add_child(tex)
		var ov: TextureRect = UITheme.make_gradient_scrim(Color(0.03, 0.04, 0.07, 0.12), Color(0.03, 0.04, 0.07, 0.90))
		mc.add_child(ov)
		var t1 := UITheme.make_label(str(mp["title"]), 19, Color.WHITE)
		t1.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		t1.offset_left = 14.0
		t1.offset_top = -54.0
		t1.offset_bottom = -28.0
		mc.add_child(t1)
		var t2 := UITheme.make_label(str(mp["sub"]), 12, Color("#dde8ff"), HORIZONTAL_ALIGNMENT_LEFT, false)
		t2.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		t2.offset_left = 14.0
		t2.offset_top = -28.0
		t2.offset_bottom = -8.0
		mc.add_child(t2)
		var hb := Button.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.flat = true
		hb.focus_mode = Control.FOCUS_NONE
		var mp_copy: String = mpid
		hb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			ProfileData.selected_map = mp_copy
			ProfileData.save_profile()
			_refresh_mode_overlay()
			_refresh_home_summary()
		)
		mc.add_child(hb)
		_map_row.add_child(mc)
		_map_btns[mpid] = mc

func _open_mode_overlay() -> void:
	_refresh_mode_overlay()
	_mode_overlay.visible = true

func _refresh_mode_overlay() -> void:
	_rebuild_mode_map_cards()
	for mid in _mode_btns:
		var act: bool = (ProfileData.selected_mode == str(mid))
		UITheme.style_so2_segment(_mode_btns[mid], act, 14)
	for mpid in _map_btns:
		var act: bool = (ProfileData.selected_map == str(mpid))
		var mc: Panel = _map_btns[mpid]
		mc.add_theme_stylebox_override("panel", UITheme.panel(UITheme.SO2_CARD, UITheme.SO2_GREEN_CTA if act else UITheme.SO2_LINE, 3, 3 if act else 1, 0))

func _build_missions_overlay() -> void:
	_missions_overlay = Control.new()
	_missions_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_missions_overlay.visible = false
	_missions_overlay.z_index = 42
	_ui.add_child(_missions_overlay)
	_missions_overlay.add_child(UITheme.make_fullscreen_blur(Color(0.024, 0.036, 0.064, 0.54), 2.2))

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -430.0
	card.offset_right = 430.0
	card.offset_top = -275.0
	card.offset_bottom = 275.0
	UITheme.apply_frosted_card(card, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 6, 22, UITheme.SO2_ACCENT)
	UITheme.add_panel_grain(card, 0.04)
	_missions_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var hdr := HBoxContainer.new()
	var hl: Label = UITheme.make_label("KARİYER  &  GÖREVLER", 22, Color.WHITE)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hl)
	var cls := Button.new()
	cls.text = "✕"
	cls.custom_minimum_size = Vector2(40, 36)
	UITheme.style_button(cls, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, Color(0.45, 0.15, 0.15, 0.9), 2, 16)
	cls.pressed.connect(func():
		_missions_overlay.visible = false
		_refresh_home_summary()
	)
	hdr.add_child(cls)
	v.add_child(hdr)

	_missions_rank_lbl = UITheme.make_label("", 15, UITheme.SO2_GOLD)
	v.add_child(_missions_rank_lbl)
	_missions_xp_bar = ProgressBar.new()
	_missions_xp_bar.custom_minimum_size = Vector2(0, 10)
	_missions_xp_bar.show_percentage = false
	_missions_xp_bar.add_theme_stylebox_override("background", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 2, 1, 0))
	_missions_xp_bar.add_theme_stylebox_override("fill", UITheme.panel(UITheme.SO2_GOLD, Color(0, 0, 0, 0), 2, 0, 0))
	v.add_child(_missions_xp_bar)
	_career_stats_lbl = UITheme.make_label("", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false)
	v.add_child(_career_stats_lbl)
	v.add_child(_make_divider())

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_missions_list_host = VBoxContainer.new()
	_missions_list_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_missions_list_host.add_theme_constant_override("separation", 8)
	sc.add_child(_missions_list_host)

func _open_missions_overlay() -> void:
	_refresh_missions_overlay()
	_missions_overlay.visible = true

func _refresh_missions_overlay() -> void:
	if not is_instance_valid(ProfileData):
		return
	var ri: Dictionary = ProfileData.get_rank_info()
	_missions_rank_lbl.text = "%s  •  %d / %d XP" % [str(ri["name"]), int(ri["xp"]), int(ri["next_xp"])]
	_missions_rank_lbl.add_theme_color_override("font_color", ri["color"])
	_missions_xp_bar.value = float(ri["progress"]) * 100.0
	var kd: float = float(ProfileData.total_kills) / maxf(float(ProfileData.total_deaths), 1.0)
	var hs_pct: float = (float(ProfileData.total_headshots) / maxf(float(ProfileData.total_kills), 1.0)) * 100.0
	_career_stats_lbl.text = "Leş: %d  •  Ölüm: %d  •  K/D: %.2f  •  HS: %%%.0f  •  C4 Kurma: %d  •  İmha: %d  •  Galibiyet: %d" % [
		ProfileData.total_kills, ProfileData.total_deaths, kd, hs_pct, ProfileData.total_plants, ProfileData.total_defuses, ProfileData.total_wins
	]
	for ch in _missions_list_host.get_children():
		ch.queue_free()
	for m in ProfileData.MISSIONS:
		var md: Dictionary = m
		var mid: String = str(md["id"])
		var prog: int = ProfileData.get_mission_progress(str(md["stat"]))
		var goal: int = int(md["goal"])
		var claimed: bool = ProfileData.claimed_missions.has(mid)
		var ready_claim: bool = (not claimed and prog >= goal)
		var row_p := PanelContainer.new()
		UITheme.apply_lite_glass(row_p, UITheme.SO2_CARD, UITheme.SO2_GREEN_CTA if ready_claim else UITheme.SO2_LINE, 2, 1, 10)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 12)
		row_p.add_child(rh)
		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_child(UITheme.make_label("%s  (%d/%d)" % [str(md["title"]), mini(prog, goal), goal], 14, Color.WHITE))
		lv.add_child(UITheme.make_label(str(md["desc"]), 12, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
		rh.add_child(lv)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(120, 36)
		if claimed:
			btn.text = "ALINDI ✓"
			btn.disabled = true
			UITheme.style_button(btn, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_DARK_OPT, 2, 12, UITheme.TEXT_DIM)
		elif ready_claim:
			btn.text = "ÖDÜLÜ AL"
			UITheme.style_button(btn, UITheme.SO2_GREEN_CTA, Color(0.5, 0.95, 0.6, 0.6), UITheme.SO2_GREEN_CTA.lightened(0.1), 2, 12, Color.WHITE)
			btn.pressed.connect(func():
				AudioManager.play_ui("ui_confirm")
				ProfileData.claim_mission(mid)
				_refresh_missions_overlay()
				_refresh_home_summary()
				_show_toast("Görev tamamlandı!")
			)
		else:
			btn.text = "DEVAM"
			btn.disabled = true
			UITheme.style_button(btn, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_DARK_OPT, 2, 12, UITheme.TEXT_DIM)
		rh.add_child(btn)
		_missions_list_host.add_child(row_p)

# ------------------------------------------------------------------------------
# OVERLAY: FRIENDS & PARTY SLIDE-OVER DRAWER (NO FULLSCREEN BLUR STACKING)
# ------------------------------------------------------------------------------
func _build_friends_drawer() -> void:
	_friends_drawer = Control.new()
	_friends_drawer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_friends_drawer.visible = false
	_friends_drawer.z_index = 45
	_ui.add_child(_friends_drawer)

	# Click-outside dim backdrop without extra fullscreen blur shader
	var dim_btn := Button.new()
	dim_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_btn.flat = false
	dim_btn.focus_mode = Control.FOCUS_NONE
	var dim_sb := StyleBoxFlat.new()
	dim_sb.bg_color = Color(0.015, 0.024, 0.042, 0.46)
	dim_btn.add_theme_stylebox_override("normal", dim_sb)
	dim_btn.add_theme_stylebox_override("hover", dim_sb)
	dim_btn.add_theme_stylebox_override("pressed", dim_sb)
	dim_btn.pressed.connect(_close_friends_drawer)
	_friends_drawer.add_child(dim_btn)

	_friends_panel = PanelContainer.new()
	_friends_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_friends_panel.offset_left = -370.0
	_friends_panel.offset_right = 0.0
	_friends_panel.offset_top = 0.0
	_friends_panel.offset_bottom = 0.0
	UITheme.apply_glass_panel(_friends_panel, Color(0.042, 0.056, 0.086, 0.78), UITheme.SO2_GLASS_BORDER, 0, 1, 0, 2.0, 0.07)
	UITheme.add_panel_grain(_friends_panel, 0.035)
	_friends_drawer.add_child(_friends_panel)

	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 14)
	mg.add_theme_constant_override("margin_right", 14)
	mg.add_theme_constant_override("margin_top", 14)
	mg.add_theme_constant_override("margin_bottom", 14)
	_friends_panel.add_child(mg)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	mg.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	var h_ico := TextureRect.new()
	h_ico.texture = UITheme.load_icon("icon_friends")
	h_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h_ico.custom_minimum_size = Vector2(20, 20)
	h_ico.modulate = UITheme.SO2_ACCENT
	hdr.add_child(h_ico)
	var title_l: Label = UITheme.make_label("ARKADAŞLAR & PARTİ", 16, Color.WHITE)
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_l)
	var close_b := Button.new()
	close_b.text = "✕"
	close_b.custom_minimum_size = Vector2(34, 30)
	UITheme.style_button(close_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, Color(0.28, 0.12, 0.14, 0.90), 3, 13, Color.WHITE)
	close_b.pressed.connect(func():
		AudioManager.play_ui("ui_back")
		_close_friends_drawer()
	)
	hdr.add_child(close_b)

	# Player ID strip
	var id_bar := PanelContainer.new()
	UITheme.apply_lite_glass(id_bar, Color(0.06, 0.085, 0.13, 0.72), UITheme.SO2_LINE, 3, 1, 8)
	v.add_child(id_bar)
	var idh := HBoxContainer.new()
	idh.add_theme_constant_override("separation", 8)
	id_bar.add_child(idh)
	var id_lbl: Label = UITheme.make_label("ID: " + (ProfileData.player_id if is_instance_valid(ProfileData) else "#SF-0000"), 12, UITheme.SO2_ACCENT)
	id_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	idh.add_child(id_lbl)
	var cp_btn := Button.new()
	cp_btn.text = "KOPYALA"
	cp_btn.custom_minimum_size = Vector2(78, 26)
	UITheme.style_button(cp_btn, UITheme.SO2_DARK_OPT, UITheme.SO2_GLASS_BORDER, UITheme.SO2_CARD, 2, 10, Color.WHITE)
	cp_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		if is_instance_valid(ProfileData):
			DisplayServer.clipboard_set(ProfileData.player_id)
			_show_toast("Oyuncu ID kopyalandı: " + ProfileData.player_id)
	)
	idh.add_child(cp_btn)

	# Online status chips
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 5)
	v.add_child(st_row)
	_friends_status_btns.clear()
	for sd in [["online", "ÇEVRİMİÇİ"], ["busy", "MEŞGUL"], ["offline", "GÖRÜNMEZ"]]:
		var st_id: String = str(sd[0])
		var sb := Button.new()
		sb.text = str(sd[1])
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 28)
		sb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			ProfileData.set_online_status(st_id)
			_refresh_home_summary()
			_refresh_friends_status_btns()
		)
		st_row.add_child(sb)
		_friends_status_btns[st_id] = sb
	_refresh_friends_status_btns()

	# Add friend row
	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 6)
	v.add_child(add_row)
	var add_in := LineEdit.new()
	add_in.placeholder_text = "Oyuncu adı veya #SF-XXXX..."
	add_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_in.custom_minimum_size = Vector2(0, 34)
	add_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 8))
	add_in.add_theme_color_override("font_color", Color.WHITE)
	add_row.add_child(add_in)
	var add_b := Button.new()
	add_b.text = "EKLE"
	add_b.custom_minimum_size = Vector2(68, 34)
	UITheme.style_button(add_b, Color(0.08, 0.22, 0.30, 0.92), UITheme.SO2_ACCENT, Color(0.12, 0.30, 0.40, 0.96), 3, 11, Color.WHITE)
	add_b.pressed.connect(func():
		var res: Dictionary = ProfileData.send_friend_request(add_in.text)
		AudioManager.play_ui("ui_confirm" if bool(res.get("ok", false)) else "ui_error")
		_show_toast(str(res.get("msg", "")))
		if bool(res.get("ok", false)):
			add_in.text = ""
			_friends_tab = "requests"
			_refresh_home_summary()
			_rebuild_friends_drawer()
	)
	add_row.add_child(add_b)

	var sync_lbl: Label = UITheme.make_label("Yerel sosyal temel • Çevrimiçi sunucu bağlandığında senkronize edilir", 10, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	sync_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(sync_lbl)

	# 3 tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	v.add_child(tab_row)
	_friends_tab_btns.clear()
	for td in [["friends", "ARKADAŞLAR"], ["requests", "İSTEKLER"], ["party", "PARTİ"]]:
		var tk: String = str(td[0])
		var tb := Button.new()
		tb.text = str(td[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_friends_tab = tk
			_rebuild_friends_drawer()
		)
		tab_row.add_child(tb)
		_friends_tab_btns[tk] = tb
	v.add_child(_make_divider())

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	_friends_list_host = VBoxContainer.new()
	_friends_list_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_friends_list_host.add_theme_constant_override("separation", 7)
	sc.add_child(_friends_list_host)

func _refresh_friends_status_btns() -> void:
	if not is_instance_valid(ProfileData):
		return
	for k in _friends_status_btns:
		var kid: String = str(k)
		UITheme.style_so2_segment(_friends_status_btns[k], ProfileData.online_status == kid, 10)

func _open_friends_drawer(tab: String = "friends") -> void:
	if not is_instance_valid(_friends_drawer):
		return
	_friends_tab = tab
	_refresh_friends_status_btns()
	_rebuild_friends_drawer()
	_friends_drawer.visible = true
	UITheme.animate_fade_slide(_friends_panel, 24.0, 0.16)

func _close_friends_drawer() -> void:
	if is_instance_valid(_friends_drawer):
		_friends_drawer.visible = false

func _rebuild_friends_drawer() -> void:
	if not is_instance_valid(_friends_list_host) or not is_instance_valid(ProfileData):
		return
	if _friends_tab_btns.has("friends"):
		(_friends_tab_btns["friends"] as Button).text = "ARKADAŞ (%d)" % ProfileData.friends.size()
	if _friends_tab_btns.has("requests"):
		(_friends_tab_btns["requests"] as Button).text = "İSTEK (%d)" % ProfileData.friend_requests.size()
	if _friends_tab_btns.has("party"):
		(_friends_tab_btns["party"] as Button).text = "PARTİ (%d/5)" % (1 + ProfileData.party_members.size())
	for k in _friends_tab_btns:
		UITheme.style_so2_tab(_friends_tab_btns[k], str(k) == _friends_tab, 11)

	for ch in _friends_list_host.get_children():
		ch.queue_free()

	if _friends_tab == "friends":
		if ProfileData.friends.is_empty():
			var empty_p := PanelContainer.new()
			UITheme.apply_lite_glass(empty_p, Color(0.05, 0.07, 0.11, 0.56), UITheme.SO2_LINE, 3, 1, 16)
			var ev := VBoxContainer.new()
			ev.add_theme_constant_override("separation", 6)
			ev.add_child(UITheme.make_label("Henüz ekli arkadaş yok", 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
			var eh: Label = UITheme.make_label("Yukarıdan oyuncu adı veya #SF-XXXX yazarak çevrimdışı listenize ekleyebilirsiniz.", 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false)
			eh.autowrap_mode = TextServer.AUTOWRAP_WORD
			ev.add_child(eh)
			empty_p.add_child(ev)
			_friends_list_host.add_child(empty_p)
			return
		for f_raw in ProfileData.friends:
			var f: Dictionary = f_raw as Dictionary
			var fid: String = str(f.get("id", ""))
			var fname: String = str(f.get("name", "Oyuncu"))
			var in_party: bool = ProfileData.party_members.has(fid)
			var rp := PanelContainer.new()
			UITheme.apply_lite_glass(rp, Color(0.07, 0.10, 0.15, 0.72), UITheme.GREEN if in_party else UITheme.SO2_LINE, 3, 1, 8)
			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 8)
			rp.add_child(rh)
			var av := PanelContainer.new()
			av.custom_minimum_size = Vector2(32, 32)
			UITheme.apply_lite_glass(av, Color(0.09, 0.13, 0.20, 0.90), UITheme.SO2_ACCENT, 3, 1, 2)
			av.add_child(UITheme.make_label(fname.substr(0, 1).to_upper(), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
			rh.add_child(av)
			var fv := VBoxContainer.new()
			fv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fv.add_theme_constant_override("separation", 1)
			fv.add_child(UITheme.make_label(fname, 12, Color.WHITE))
			fv.add_child(UITheme.make_label("%s • %s" % [fid, str(f.get("rank", "Silver II"))], 10, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
			rh.add_child(fv)
			var pt_b := Button.new()
			pt_b.text = "PARTİ ✓" if in_party else "PARTİ +"
			pt_b.custom_minimum_size = Vector2(68, 28)
			UITheme.style_button(pt_b, Color(0.08, 0.22, 0.15, 0.90) if in_party else UITheme.SO2_DARK_OPT, UITheme.GREEN if in_party else UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 10, UITheme.GREEN if in_party else Color.WHITE)
			pt_b.pressed.connect(func():
				AudioManager.play_ui("ui_click")
				ProfileData.toggle_party_member(fid)
				_refresh_home_summary()
				_rebuild_friends_drawer()
			)
			rh.add_child(pt_b)
			var rm_b := Button.new()
			rm_b.text = "✕"
			rm_b.custom_minimum_size = Vector2(28, 28)
			UITheme.style_button(rm_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, Color(0.28, 0.12, 0.14, 0.90), 2, 11, UITheme.TEXT_MID)
			rm_b.pressed.connect(func():
				AudioManager.play_ui("ui_back")
				ProfileData.remove_friend(fid)
				_refresh_home_summary()
				_rebuild_friends_drawer()
			)
			rh.add_child(rm_b)
			_friends_list_host.add_child(rp)

	elif _friends_tab == "requests":
		if ProfileData.friend_requests.is_empty():
			_friends_list_host.add_child(UITheme.make_label("Bekleyen arkadaşlık isteği yok.", 12, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false))
			return
		for r_raw in ProfileData.friend_requests:
			var r: Dictionary = r_raw as Dictionary
			var rid: String = str(r.get("id", ""))
			var rname: String = str(r.get("name", "Oyuncu"))
			var dir_txt: String = "GİDEN" if str(r.get("direction", "outgoing")) == "outgoing" else "GELEN"
			var rp := PanelContainer.new()
			UITheme.apply_lite_glass(rp, Color(0.07, 0.10, 0.15, 0.72), UITheme.SO2_GOLD, 3, 1, 8)
			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 6)
			rp.add_child(rh)
			var rv := VBoxContainer.new()
			rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rv.add_child(UITheme.make_label(rname, 12, Color.WHITE))
			rv.add_child(UITheme.make_label("%s • %s" % [rid, dir_txt], 10, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_LEFT, false))
			rh.add_child(rv)
			var ok_b := Button.new()
			ok_b.text = "KABUL"
			ok_b.custom_minimum_size = Vector2(58, 28)
			UITheme.style_button(ok_b, Color(0.08, 0.24, 0.15, 0.92), UITheme.GREEN, Color(0.11, 0.31, 0.19, 0.96), 2, 10, Color.WHITE)
			ok_b.pressed.connect(func():
				AudioManager.play_ui("ui_confirm")
				ProfileData.accept_friend_request(rid)
				_show_toast(rname + " arkadaş listesine eklendi")
				_refresh_home_summary()
				_rebuild_friends_drawer()
			)
			rh.add_child(ok_b)
			var no_b := Button.new()
			no_b.text = "İPTAL"
			no_b.custom_minimum_size = Vector2(52, 28)
			UITheme.style_button(no_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, Color(0.28, 0.12, 0.14, 0.90), 2, 10, UITheme.TEXT_MID)
			no_b.pressed.connect(func():
				AudioManager.play_ui("ui_back")
				ProfileData.remove_friend_request(rid)
				_refresh_home_summary()
				_rebuild_friends_drawer()
			)
			rh.add_child(no_b)
			_friends_list_host.add_child(rp)

	else: # party
		var leader_p := PanelContainer.new()
		UITheme.apply_lite_glass(leader_p, Color(0.08, 0.18, 0.26, 0.78), UITheme.SO2_ACCENT, 3, 1, 9)
		var lh := HBoxContainer.new()
		leader_p.add_child(lh)
		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_child(UITheme.make_label(ProfileData.get_display_name(), 13, Color.WHITE))
		lv.add_child(UITheme.make_label(ProfileData.player_id, 10, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_LEFT, false))
		lh.add_child(lv)
		lh.add_child(UITheme.make_label("LİDER", 10, UITheme.SO2_GOLD))
		_friends_list_host.add_child(leader_p)
		for slot_i in range(4):
			if slot_i < ProfileData.party_members.size():
				var fid: String = str(ProfileData.party_members[slot_i])
				var fname: String = fid
				for f_raw in ProfileData.friends:
					var f: Dictionary = f_raw as Dictionary
					if str(f.get("id", "")) == fid:
						fname = str(f.get("name", fid))
						break
				var mp := PanelContainer.new()
				UITheme.apply_lite_glass(mp, Color(0.07, 0.16, 0.12, 0.74), UITheme.GREEN, 3, 1, 9)
				var mh := HBoxContainer.new()
				mp.add_child(mh)
				var mn: Label = UITheme.make_label(fname, 12, Color.WHITE)
				mn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				mh.add_child(mn)
				var out_b := Button.new()
				out_b.text = "ÇIKAR"
				out_b.custom_minimum_size = Vector2(60, 26)
				UITheme.style_button(out_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, Color(0.28, 0.12, 0.14, 0.90), 2, 10, UITheme.TEXT_MID)
				out_b.pressed.connect(func():
					AudioManager.play_ui("ui_back")
					ProfileData.toggle_party_member(fid)
					_refresh_home_summary()
					_rebuild_friends_drawer()
				)
				mh.add_child(out_b)
				_friends_list_host.add_child(mp)
			else:
				var ep := PanelContainer.new()
				UITheme.apply_lite_glass(ep, Color(0.04, 0.055, 0.085, 0.44), UITheme.SO2_LINE, 3, 1, 9)
				ep.add_child(UITheme.make_label("+ Boş Takım Yuvası (Arkadaşlardan davet et)", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false))
				_friends_list_host.add_child(ep)

# ------------------------------------------------------------------------------
# OVERLAY: PROFILE & CAREER MODAL
# ------------------------------------------------------------------------------
func _build_profile_overlay() -> void:
	_profile_overlay = Control.new()
	_profile_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_profile_overlay.visible = false
	_profile_overlay.z_index = 44
	_ui.add_child(_profile_overlay)
	_profile_overlay.add_child(UITheme.make_fullscreen_blur(Color(0.020, 0.032, 0.056, 0.56), 2.1))

	_profile_card = PanelContainer.new()
	_profile_card.set_anchors_preset(Control.PRESET_CENTER)
	_profile_card.offset_left = -370.0
	_profile_card.offset_right = 370.0
	_profile_card.offset_top = -250.0
	_profile_card.offset_bottom = 250.0
	UITheme.apply_frosted_card(_profile_card, UITheme.SO2_PANEL, UITheme.SO2_GLASS_BORDER, 6, 20, UITheme.SO2_GOLD)
	UITheme.add_panel_grain(_profile_card, 0.04)
	_profile_overlay.add_child(_profile_card)

	_profile_body_host = VBoxContainer.new()
	_profile_body_host.add_theme_constant_override("separation", 12)
	_profile_card.add_child(_profile_body_host)

func _open_profile_overlay() -> void:
	if not is_instance_valid(_profile_overlay):
		return
	_rebuild_profile_body()
	_profile_overlay.visible = true
	UITheme.animate_modal_pop(_profile_overlay, _profile_card, 0.18)

func _rebuild_profile_body() -> void:
	if not is_instance_valid(_profile_body_host) or not is_instance_valid(ProfileData):
		return
	for ch in _profile_body_host.get_children():
		ch.queue_free()

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	var hl: Label = UITheme.make_label("PROFİL & KARİYER", 20, Color.WHITE)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hl)
	var cb := Button.new()
	cb.text = "✕"
	cb.custom_minimum_size = Vector2(36, 32)
	UITheme.style_button(cb, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, Color(0.28, 0.12, 0.14, 0.90), 3, 14, Color.WHITE)
	cb.pressed.connect(func():
		AudioManager.play_ui("ui_back")
		_profile_overlay.visible = false
	)
	hdr.add_child(cb)
	_profile_body_host.add_child(hdr)
	_profile_body_host.add_child(_make_divider())

	# Identity Card
	var id_card := PanelContainer.new()
	UITheme.apply_lite_glass(id_card, Color(0.06, 0.082, 0.124, 0.72), UITheme.SO2_LINE, 4, 1, 12)
	_profile_body_host.add_child(id_card)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 14)
	id_card.add_child(ih)

	var av := PanelContainer.new()
	av.custom_minimum_size = Vector2(68, 68)
	av.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.apply_lite_glass(av, Color(0.09, 0.12, 0.18, 0.92), UITheme.SO2_GOLD, 4, 1, 10)
	var av_t := TextureRect.new()
	av_t.texture = UITheme.load_icon("icon_operator")
	av_t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	av_t.modulate = UITheme.SO2_GOLD
	av.add_child(av_t)
	ih.add_child(av)

	var iv := VBoxContainer.new()
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iv.add_theme_constant_override("separation", 6)
	ih.add_child(iv)

	var nm_row := HBoxContainer.new()
	nm_row.add_theme_constant_override("separation", 8)
	iv.add_child(nm_row)
	var nm_in := LineEdit.new()
	nm_in.text = ProfileData.player_name
	nm_in.placeholder_text = "Oyuncu Adı (3–18)"
	nm_in.max_length = 18
	nm_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm_in.custom_minimum_size = Vector2(0, 34)
	nm_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 3, 1, 8))
	nm_in.add_theme_color_override("font_color", Color.WHITE)
	nm_row.add_child(nm_in)
	var save_b := Button.new()
	save_b.text = "KAYDET"
	save_b.custom_minimum_size = Vector2(88, 34)
	UITheme.style_button(save_b, Color(0.08, 0.22, 0.30, 0.94), UITheme.SO2_ACCENT, Color(0.12, 0.30, 0.40, 0.96), 3, 11, Color.WHITE)
	save_b.pressed.connect(func():
		if ProfileData.set_player_name(nm_in.text):
			AudioManager.play_ui("ui_confirm")
			_show_toast("Oyuncu adı güncellendi: " + ProfileData.player_name)
			_refresh_home_summary()
			_rebuild_profile_body()
		else:
			AudioManager.play_ui("ui_error")
			_show_toast("Oyuncu adı en az 3 karakter olmalı")
	)
	nm_row.add_child(save_b)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 10)
	iv.add_child(meta_row)
	var ri: Dictionary = ProfileData.get_rank_info()
	meta_row.add_child(UITheme.make_label("%s • %d XP" % [str(ri["name"]), int(ri["xp"])], 12, ri["color"]))
	var id_lbl: Label = UITheme.make_label(ProfileData.player_id, 11, UITheme.TEXT_MID)
	meta_row.add_child(id_lbl)
	var cp_b := Button.new()
	cp_b.text = "ID KOPYALA"
	cp_b.custom_minimum_size = Vector2(86, 24)
	UITheme.style_button(cp_b, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 9, UITheme.SO2_SILVER)
	cp_b.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		DisplayServer.clipboard_set(ProfileData.player_id)
		_show_toast("ID kopyalandı: " + ProfileData.player_id)
	)
	meta_row.add_child(cp_b)
	var sp_m := Control.new()
	sp_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.add_child(sp_m)
	if ProfileData.has_clan():
		meta_row.add_child(UITheme.make_label("[%s] %s" % [str(ProfileData.clan.get("tag", "")), str(ProfileData.clan.get("name", ""))], 11, Color(str(ProfileData.clan.get("color", "#5ec8e5")))))
	else:
		var cl_b := Button.new()
		cl_b.text = "KLAN OLUŞTUR"
		cl_b.custom_minimum_size = Vector2(108, 24)
		UITheme.style_button(cl_b, UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 9, UITheme.SO2_ACCENT)
		cl_b.pressed.connect(func():
			AudioManager.play_ui("ui_switch")
			_profile_overlay.visible = false
			_clan_tab = "create"
			_show_page("clan")
		)
		meta_row.add_child(cl_b)

	# 6-card career stats
	_profile_body_host.add_child(UITheme.make_section_header("KARİYER İSTATİSTİKLERİ", UITheme.SO2_ACCENT))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_profile_body_host.add_child(grid)
	var kd: float = float(ProfileData.total_kills) / maxf(float(ProfileData.total_deaths), 1.0)
	var hs_pct: float = (float(ProfileData.total_headshots) / maxf(float(ProfileData.total_kills), 1.0)) * 100.0 if ProfileData.total_kills > 0 else 0.0
	for st_spec in [
		["ÖLDÜRME", str(ProfileData.total_kills), Color.WHITE],
		["K/D ORANI", "%.2f" % kd, UITheme.SO2_ACCENT],
		["KAFA VURUŞU %", "%%%.0f" % hs_pct, UITheme.SO2_GOLD],
		["ZAFER", str(ProfileData.total_wins), UITheme.GREEN],
		["C4 KURMA", str(ProfileData.total_plants), UITheme.TACTICAL_ORANGE],
		["C4 İMHA", str(ProfileData.total_defuses), UITheme.CYAN],
	]:
		var sc := PanelContainer.new()
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UITheme.apply_lite_glass(sc, Color(0.055, 0.075, 0.115, 0.72), UITheme.SO2_LINE, 4, 1, 10)
		var sv := VBoxContainer.new()
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.add_theme_constant_override("separation", 4)
		sv.add_child(UITheme.make_label(str(st_spec[0]), 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER))
		sv.add_child(UITheme.make_label(str(st_spec[1]), 24, st_spec[2] as Color, HORIZONTAL_ALIGNMENT_CENTER))
		sc.add_child(sv)
		grid.add_child(sc)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	var m_btn := Button.new()
	m_btn.text = "GÖREVLER & ÖDÜLLER"
	m_btn.custom_minimum_size = Vector2(210, 40)
	UITheme.style_tactical_cta(m_btn, Color(0.14, 0.11, 0.05, 0.94), UITheme.SO2_GOLD, 13, UITheme.SO2_GOLD)
	m_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_profile_overlay.visible = false
		_open_missions_overlay()
	)
	foot.add_child(m_btn)
	var fsp := Control.new()
	fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fsp)
	var cl_btn := Button.new()
	cl_btn.text = "KAPAT"
	cl_btn.custom_minimum_size = Vector2(120, 40)
	UITheme.style_button(cl_btn, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_CARD, 3, 13, Color.WHITE)
	cl_btn.pressed.connect(func():
		AudioManager.play_ui("ui_back")
		_profile_overlay.visible = false
	)
	foot.add_child(cl_btn)
	_profile_body_host.add_child(foot)

# ------------------------------------------------------------------------------
# TOAST
# ------------------------------------------------------------------------------
func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_panel.offset_left = -220.0
	_toast_panel.offset_right = 220.0
	_toast_panel.offset_top = -68.0
	_toast_panel.offset_bottom = -26.0
	_toast_panel.visible = false
	_toast_panel.z_index = 90
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(_toast_panel, Color(0.08, 0.10, 0.18, 0.92), UITheme.SO2_ACCENT, 3, 1, 8)
	_toast_lbl = UITheme.make_label("", 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_panel.add_child(_toast_lbl)
	_ui.add_child(_toast_panel)

func _show_toast(msg: String) -> void:
	if not is_instance_valid(_toast_panel):
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	if is_instance_valid(_toast_tween):
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(func(): _toast_panel.visible = false)
