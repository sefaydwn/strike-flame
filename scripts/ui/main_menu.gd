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

		var col: Color = GameSettings.crosshair_color if is_instance_valid(GameSettings) else Color("#3de89a")
		var csz: float = GameSettings.crosshair_size if is_instance_valid(GameSettings) else 7.0
		var gap: float = GameSettings.crosshair_gap if is_instance_valid(GameSettings) else 4.5
		var th: float = GameSettings.crosshair_thickness if is_instance_valid(GameSettings) else 2.0
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + d * gap, c + d * (gap + csz), Color(0.0, 0.0, 0.0, 0.82), th + 1.8)
			draw_line(c + d * gap, c + d * (gap + csz), col, th)
		if is_instance_valid(GameSettings) and GameSettings.crosshair_dot:
			draw_circle(c, 2.4, Color(0.0, 0.0, 0.0, 0.86))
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
var _hud_editor: HudEditorOverlay
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_tween: Tween

# Home refs
var _stage_rim_mat: StandardMaterial3D
var _stage_rim_light: OmniLight3D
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
var _clan_tab: String = "find"
var _clan_tab_btns: Dictionary = {}
var _clan_rows_host: VBoxContainer
var _set_main_tab: String = "game"
var _set_sub_tab: String = "general"
var _set_main_btns: Dictionary = {}
var _set_sub_row: HBoxContainer
var _set_rows_host: VBoxContainer
var _crosshair_preview: CrosshairPreview
var _chat_tab: String = "friends"
var _chat_tab_btns: Dictionary = {}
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
	_init_slider_styles()
	_build_3d_stage()
	_build_ui_root()
	_show_page("play")
	_refresh_home_summary()
	if is_instance_valid(AudioManager):
		AudioManager.stop_ambience(0.25)
		AudioManager.play_music("lobby_theme", -8.5, true, 0.7)

func _process(delta: float) -> void:
	if not is_instance_valid(_op_pivot):
		return
	if not _dragging and _active_page == "play":
		_target_yaw += delta * 0.08
	_current_yaw = lerp_angle(_current_yaw, _target_yaw, 1.0 - exp(-10.0 * delta))
	_op_pivot.rotation.y = _current_yaw

func _unhandled_input(event: InputEvent) -> void:
	if _active_page != "play":
		return
	if (is_instance_valid(_mode_overlay) and _mode_overlay.visible) or (is_instance_valid(_missions_overlay) and _missions_overlay.visible):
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

	# Brushed gunmetal circular tactical pedestal seated directly on hangar floor
	var ped_mesh := MeshInstance3D.new()
	var ped_cyl := CylinderMesh.new()
	ped_cyl.top_radius = 0.62
	ped_cyl.bottom_radius = 0.68
	ped_cyl.height = 0.05
	ped_cyl.radial_segments = 36
	ped_mesh.mesh = ped_cyl
	ped_mesh.position = Vector3(0.06, -0.025, 0.0)
	ped_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color("#181e28")
	ped_mat.metallic = 0.50
	ped_mat.roughness = 0.45
	ped_mesh.material_override = ped_mat
	add_child(ped_mesh)

	# Emissive team-colored perimeter accent ring
	var ring_mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.60
	torus.outer_radius = 0.64
	torus.rings = 36
	torus.ring_segments = 12
	ring_mesh.mesh = torus
	ring_mesh.position = Vector3(0.06, 0.002, 0.0)
	ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage_rim_mat = StandardMaterial3D.new()
	_stage_rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stage_rim_mat.albedo_color = Color("#5ec8e5")
	ring_mesh.material_override = _stage_rim_mat
	add_child(ring_mesh)

	# Soft radial contact shadow directly beneath operator boots
	var sh_img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var sh_c := Vector2(31.5, 31.5)
	for sy in range(64):
		for sx in range(64):
			var d: float = Vector2(float(sx), float(sy)).distance_to(sh_c) / 31.5
			var a: float = clampf((1.0 - d) * (1.0 - d) * 0.72, 0.0, 0.72)
			sh_img.set_pixel(sx, sy, Color(0.0, 0.0, 0.0, a))
	var sh_quad := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(1.05, 1.05)
	sh_quad.mesh = sq
	sh_quad.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	sh_quad.position = Vector3(0.06, 0.004, 0.0)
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
	key.light_energy = 1.60
	key.rotation_degrees = Vector3(-24.0, 28.0, 0.0)
	key.shadow_enabled = false
	add_child(key)

	_stage_rim_light = OmniLight3D.new()
	_stage_rim_light.position = Vector3(-1.35, 1.85, -1.85)
	_stage_rim_light.light_color = Color("#5ec8e5")
	_stage_rim_light.light_energy = 2.0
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
	motes.amount = 16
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
	pmat.albedo_color = Color(0.70, 0.84, 1.0, 0.20)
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

	var accent_col: Color = Color("#5ec8e5") if _showcase_team == 0 else Color("#f0a43c")
	if _stage_rim_mat != null:
		_stage_rim_mat.albedo_color = accent_col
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

	# Preserve authentic CS2 SAS / Phoenix PBR textures completely! Only pose arms for lobby rifle hold.
	var skel: Skeleton3D = null
	for ch in inst.find_children("*", "Skeleton3D", true, false):
		skel = ch as Skeleton3D
		break
	if is_instance_valid(skel):
		_pose_lobby_arms(skel)

	_attach_showcase_weapon(ProfileData.showcase_weapon if is_instance_valid(ProfileData) else "ak47")

func _pose_lobby_arms(skel: Skeleton3D) -> void:
	var names := ["RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]
	var ids: Dictionary = {}
	var r_q: Dictionary = {}
	var gr_q: Dictionary = {}
	for bn in names:
		var idx: int = skel.find_bone(bn)
		if idx >= 0:
			ids[bn] = idx
			r_q[bn] = skel.get_bone_rest(idx).basis.get_rotation_quaternion()
			gr_q[bn] = skel.get_bone_global_rest(idx).basis.get_rotation_quaternion()
	var apply_chain := func(ua: String, fa: String, hb: String, u_tgt: Vector3, f_tgt: Vector3):
		if not (ids.has(ua) and ids.has(fa) and ids.has(hb)):
			return
		var p_u: Vector3 = skel.get_bone_global_rest(int(ids[ua])).origin
		var p_f: Vector3 = skel.get_bone_global_rest(int(ids[fa])).origin
		var p_h: Vector3 = skel.get_bone_global_rest(int(ids[hb])).origin
		var du: Vector3 = (p_f - p_u).normalized()
		var df: Vector3 = (p_h - p_f).normalized()
		var u_d := Quaternion(du, u_tgt.normalized())
		var f_d := Quaternion(df, f_tgt.normalized())
		var f_loc: Quaternion = u_d.inverse() * f_d
		var u_lq: Quaternion = (gr_q[ua] as Quaternion).inverse() * u_d * (gr_q[ua] as Quaternion)
		var f_lq: Quaternion = (gr_q[fa] as Quaternion).inverse() * f_loc * (gr_q[fa] as Quaternion)
		skel.set_bone_pose_rotation(int(ids[ua]), (r_q[ua] as Quaternion) * u_lq)
		skel.set_bone_pose_rotation(int(ids[fa]), (r_q[fa] as Quaternion) * f_lq)
	# Skeleton space facing +Z toward camera (+X=Left, -X=Right, +Y=Up)
	apply_chain.call("RightArm", "RightForeArm", "RightHand", Vector3(-0.10, -0.78, 0.62), Vector3(0.83, -0.39, 0.39))
	apply_chain.call("LeftArm", "LeftForeArm", "LeftHand", Vector3(0.28, -0.82, 0.50), Vector3(-0.35, -0.06, 0.93))

func _attach_showcase_weapon(w_id: String) -> void:
	if is_instance_valid(_op_weapon):
		_op_weapon.queue_free()
		_op_weapon = null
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
	# Positioned naturally across chest in operator's hands (facing +Z toward camera)
	var is_pistol: bool = str(wd.get("slot", "")) == "secondary" or w_id == "knife"
	if is_pistol:
		inst.position = Vector3(-0.03, 1.12 if _showcase_team == 0 else 1.09, 0.30)
		inst.rotation_degrees = Vector3(8.0, -145.0, -4.0)
		inst.scale = Vector3.ONE * 1.02
	else:
		inst.position = Vector3(0.02, 1.15 if _showcase_team == 0 else 1.12, 0.30)
		inst.rotation_degrees = Vector3(6.0, -108.0, -4.0)
		inst.scale = Vector3.ONE * 0.90
	_op_pivot.add_child(inst)
	_op_weapon = inst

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
	UITheme.apply_glass_panel(sb, UITheme.SO2_SIDEBAR, Color(0, 0, 0, 0), 0, 0, 0, 1.3, 0.03)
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

	var ver: Label = UITheme.make_label("v0.28", 10, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false)
	ver.custom_minimum_size = Vector2(0, 24)
	col.add_child(ver)

func _show_page(id: String) -> void:
	_active_page = id
	for k in _pages:
		(_pages[k] as Control).visible = (str(k) == id)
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
		bg.material = UITheme.make_blur_material(Color(0.038, 0.048, 0.072, 0.86), Color(0, 0, 0, 0), 1.5, 0.0, 0.0, 0.02, Vector2(1206.0, 720.0))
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

	# Soft viewport edge scrims so typography reads crisply over the 3D hangar stage
	var top_scrim: TextureRect = UITheme.make_gradient_scrim(Color(0.02, 0.03, 0.05, 0.62), Color(0.02, 0.03, 0.05, 0.0))
	top_scrim.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_scrim.offset_bottom = 96.0
	root.add_child(top_scrim)

	var bot_scrim: TextureRect = UITheme.make_gradient_scrim(Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.80))
	bot_scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_scrim.offset_top = -156.0
	root.add_child(bot_scrim)

	# Top-Left Compact Player Profile Bar (304x64)
	var prof_card := PanelContainer.new()
	prof_card.position = Vector2(22, 16)
	prof_card.size = Vector2(304, 64)
	UITheme.apply_lite_glass(prof_card, Color(0.05, 0.065, 0.092, 0.80), UITheme.SO2_LINE, 3, 1, 8)
	root.add_child(prof_card)

	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_card.add_child(ph)

	var av_frame := PanelContainer.new()
	av_frame.custom_minimum_size = Vector2(44, 44)
	av_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(av_frame, Color(0.09, 0.12, 0.17, 0.94), UITheme.SO2_GOLD, 2, 1, 6)
	var av_ico := TextureRect.new()
	av_ico.texture = UITheme.load_icon("icon_operator")
	av_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	av_ico.modulate = UITheme.SO2_GOLD
	av_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_frame.add_child(av_ico)
	ph.add_child(av_frame)

	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 2)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(pv)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(name_row)
	var p_name: Label = UITheme.make_label("STRIKE OYUNCUSU", 15, Color.WHITE)
	p_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(p_name)
	_home_stat_lbl = UITheme.make_label("0 ZAFER • K/D 0.00", 10, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_home_stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(_home_stat_lbl)

	_rank_lbl = UITheme.make_label("Silver I  •  0 XP", 11, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_LEFT, false)
	_rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(_rank_lbl)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 3)
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_bar.add_theme_stylebox_override("background", UITheme.panel(Color(0.10, 0.13, 0.19, 0.90), Color(0, 0, 0, 0), 1, 0, 0))
	_xp_bar.add_theme_stylebox_override("fill", UITheme.panel(UITheme.SO2_GOLD, Color(0, 0, 0, 0), 1, 0, 0))
	pv.add_child(_xp_bar)

	var prof_btn := Button.new()
	prof_btn.position = Vector2(22, 16)
	prof_btn.size = Vector2(304, 64)
	prof_btn.flat = true
	prof_btn.focus_mode = Control.FOCUS_NONE
	prof_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_open_missions_overlay()
	)
	root.add_child(prof_btn)

	# Top-Right Compact Utility Bar (Blank Currencies + Missions + Settings)
	var util_bar := HBoxContainer.new()
	util_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	util_bar.offset_left = -280.0
	util_bar.offset_right = -22.0
	util_bar.offset_top = 16.0
	util_bar.offset_bottom = 52.0
	util_bar.alignment = BoxContainer.ALIGNMENT_END
	util_bar.add_theme_constant_override("separation", 8)
	root.add_child(util_bar)

	util_bar.add_child(_make_currency_bar(true))

	var mis_wrap := Control.new()
	mis_wrap.custom_minimum_size = Vector2(40, 36)
	util_bar.add_child(mis_wrap)
	var mis_btn := Button.new()
	mis_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mis_btn.icon = UITheme.load_icon("icon_missions")
	mis_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mis_btn.expand_icon = true
	UITheme.style_button(mis_btn, UITheme.SO2_PANEL, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 11, UITheme.SO2_SILVER)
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
	set_btn.custom_minimum_size = Vector2(40, 36)
	set_btn.icon = UITheme.load_icon("nav_settings")
	set_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_btn.expand_icon = true
	UITheme.style_button(set_btn, UITheme.SO2_PANEL, UITheme.SO2_LINE, UITheme.SO2_CARD, 2, 11, UITheme.SO2_SILVER)
	set_btn.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_show_page("set")
	)
	util_bar.add_child(set_btn)

	# Bottom-Left Operator + Weapon Showcase + Active Mission Cluster
	var bl := VBoxContainer.new()
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_left = 22.0
	bl.offset_right = 336.0
	bl.offset_top = -162.0
	bl.offset_bottom = -20.0
	bl.add_theme_constant_override("separation", 8)
	root.add_child(bl)

	var team_row := HBoxContainer.new()
	team_row.add_theme_constant_override("separation", 6)
	bl.add_child(team_row)
	_home_ct_btn = Button.new()
	_home_ct_btn.text = "CT • SAS"
	_home_ct_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_ct_btn.custom_minimum_size = Vector2(0, 34)
	_home_ct_btn.pressed.connect(func():
		if _showcase_team != 0:
			AudioManager.play_ui("ui_switch")
			_showcase_team = 0
			_spawn_operator()
			_refresh_home_summary()
	)
	team_row.add_child(_home_ct_btn)
	_home_t_btn = Button.new()
	_home_t_btn.text = "T • PHOENIX"
	_home_t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_t_btn.custom_minimum_size = Vector2(0, 34)
	_home_t_btn.pressed.connect(func():
		if _showcase_team != 1:
			AudioManager.play_ui("ui_switch")
			_showcase_team = 1
			_spawn_operator()
			_refresh_home_summary()
	)
	team_row.add_child(_home_t_btn)

	var wpn_card: Panel = _make_free_card(Color(0.055, 0.070, 0.100, 0.86), UITheme.SO2_LINE, 3, 1)
	wpn_card.custom_minimum_size = Vector2(0, 60)
	bl.add_child(wpn_card)
	var wh := HBoxContainer.new()
	wh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wh.offset_left = 10.0
	wh.offset_right = -12.0
	wh.offset_top = 6.0
	wh.offset_bottom = -6.0
	wh.add_theme_constant_override("separation", 10)
	wh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wpn_card.add_child(wh)
	_home_wpn_tex = TextureRect.new()
	_home_wpn_tex.custom_minimum_size = Vector2(78, 44)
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
	_home_wpn_skin = UITheme.make_label("KARBON", 11, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_LEFT, false)
	_home_wpn_skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wv.add_child(_home_wpn_skin)
	var inv_tag: Label = UITheme.make_label("ENVANTER ▸", 10, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	inv_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh.add_child(inv_tag)
	var wpn_hit := Button.new()
	wpn_hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wpn_hit.flat = true
	wpn_hit.focus_mode = Control.FOCUS_NONE
	wpn_hit.pressed.connect(func():
		AudioManager.play_ui("ui_switch")
		_show_page("inv")
	)
	wpn_card.add_child(wpn_hit)

	var mis_strip: Panel = _make_free_card(Color(0.048, 0.062, 0.088, 0.84), UITheme.SO2_LINE, 2, 1)
	mis_strip.custom_minimum_size = Vector2(0, 32)
	bl.add_child(mis_strip)
	var mh := HBoxContainer.new()
	mh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mh.offset_left = 10.0
	mh.offset_right = -10.0
	mh.offset_bottom = -3.0
	mh.add_theme_constant_override("separation", 6)
	mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mis_strip.add_child(mh)
	_home_mission_lbl = UITheme.make_label("GÖREV: Keskin Başlangıç", 11, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_LEFT, false)
	_home_mission_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_mission_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mh.add_child(_home_mission_lbl)
	_home_mission_prog = UITheme.make_label("0/10", 11, UITheme.SO2_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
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
	ms_hit.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_open_missions_overlay()
	)
	mis_strip.add_child(ms_hit)

	# Bottom-Right Tactical Match-Launch Dock (334px wide)
	var dock := VBoxContainer.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dock.offset_left = -356.0
	dock.offset_right = -22.0
	dock.offset_top = -266.0
	dock.offset_bottom = -20.0
	dock.add_theme_constant_override("separation", 8)
	root.add_child(dock)

	var map_card: Panel = _make_free_card(UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1)
	map_card.custom_minimum_size = Vector2(0, 138)
	dock.add_child(map_card)
	_map_banner_tex = TextureRect.new()
	_map_banner_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_banner_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_map_banner_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_banner_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_card.add_child(_map_banner_tex)
	map_card.add_child(UITheme.make_gradient_scrim(Color(0.03, 0.04, 0.07, 0.14), Color(0.03, 0.04, 0.07, 0.92)))

	var mode_pill := PanelContainer.new()
	mode_pill.position = Vector2(12, 10)
	mode_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(mode_pill, Color(0.04, 0.06, 0.09, 0.86), UITheme.SO2_ACCENT, 2, 1, 5)
	_map_mode_lbl = UITheme.make_label("5v5 REKABETÇİ", 10, UITheme.SO2_ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_map_mode_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_pill.add_child(_map_mode_lbl)
	map_card.add_child(mode_pill)

	var chg_lbl: Label = UITheme.make_label("DEĞİŞTİR ▸", 10, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_RIGHT)
	chg_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chg_lbl.offset_left = -92.0
	chg_lbl.offset_right = -12.0
	chg_lbl.offset_top = 12.0
	chg_lbl.offset_bottom = 30.0
	chg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_card.add_child(chg_lbl)

	_map_banner_title = UITheme.make_label("SANDSTONE", 23, Color.WHITE)
	_map_banner_title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_map_banner_title.offset_left = 14.0
	_map_banner_title.offset_right = -14.0
	_map_banner_title.offset_top = -54.0
	_map_banner_title.offset_bottom = -26.0
	_map_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_card.add_child(_map_banner_title)
	_map_banner_sub = UITheme.make_label("3D Orijinal • Çeşme / Balkon", 11, UITheme.SO2_SILVER, HORIZONTAL_ALIGNMENT_LEFT, false)
	_map_banner_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_map_banner_sub.offset_left = 14.0
	_map_banner_sub.offset_right = -14.0
	_map_banner_sub.offset_top = -28.0
	_map_banner_sub.offset_bottom = -8.0
	_map_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_card.add_child(_map_banner_sub)

	var map_hit := Button.new()
	map_hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_hit.flat = true
	map_hit.focus_mode = Control.FOCUS_NONE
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
		mb.custom_minimum_size = Vector2(0, 34)
		UITheme.style_so2_segment(mb, false, 11)
		mb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			ProfileData.selected_mode = mid
			ProfileData.ensure_valid_selection()
			ProfileData.save_profile()
			_refresh_home_summary()
		)
		mode_strip.add_child(mb)
		_home_mode_btns[mid] = mb

	# Signature Tactical Green OYNA CTA
	var play_btn := Button.new()
	play_btn.text = "▶  OYNA"
	play_btn.custom_minimum_size = Vector2(0, 58)
	UITheme.style_tactical_cta(play_btn, UITheme.SO2_GREEN_CTA, Color("#6ef094"), 24, Color.WHITE)
	play_btn.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		get_tree().change_scene_to_file("res://scenes/loading.tscn")
	)
	dock.add_child(play_btn)

func _refresh_home_summary() -> void:
	if is_instance_valid(ProfileData):
		var ri: Dictionary = ProfileData.get_rank_info()
		if is_instance_valid(_rank_lbl):
			_rank_lbl.text = "%s  •  %d XP" % [str(ri["name"]), int(ri["xp"])]
			_rank_lbl.add_theme_color_override("font_color", ri["color"])
		if is_instance_valid(_xp_bar):
			_xp_bar.value = float(ri["progress"]) * 100.0
		if is_instance_valid(_home_stat_lbl):
			var kd: float = float(ProfileData.total_kills) / maxf(float(ProfileData.total_deaths), 1.0)
			_home_stat_lbl.text = "%d ZAFER • K/D %.2f" % [ProfileData.total_wins, kd]
		var uncl: int = ProfileData.get_unclaimed_mission_count()
		if is_instance_valid(_mission_badge):
			_mission_badge.text = str(uncl)
			(_mission_badge.get_parent() as Control).visible = uncl > 0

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
	v.offset_top = 14.0
	v.offset_bottom = -16.0
	v.add_theme_constant_override("separation", 10)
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
		cb.custom_minimum_size = Vector2(96, 32)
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
	_inv_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_inv_grid)

	# Bottom weapon detail & procedural finish selector bar (NO prices, NO SO2 skins!)
	var det := PanelContainer.new()
	det.custom_minimum_size = Vector2(0, 140)
	UITheme.apply_lite_glass(det, UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1, 12)
	UITheme.add_panel_grain(det, 0.05)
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

		var border: Color = Color.WHITE if is_sel else UITheme.SO2_LINE
		var card: Panel = _make_free_card(UITheme.SO2_CARD, border, 3, 2 if is_sel else 1)
		card.custom_minimum_size = Vector2(210, 146)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_inv_grid.add_child(card)

		var img_path := "res://assets/ui/cards/w_%s.png" % wid
		var tr := TextureRect.new()
		tr.texture = ResourceLoader.load(img_path) as Texture2D if ResourceLoader.exists(img_path) else UITheme.load_icon("w_" + wid)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.position = Vector2(12, 16)
		tr.size = Vector2(186, 86)
		tr.set_anchors_preset(Control.PRESET_TOP_WIDE)
		tr.offset_left = 10.0
		tr.offset_right = -10.0
		tr.offset_top = 12.0
		tr.offset_bottom = 102.0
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
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	for td in [["find", "KLAN BUL"], ["req", "İSTEKLER"]]:
		var tb := Button.new()
		tb.text = td[1]
		UITheme.style_so2_tab(tb, td[0] == _clan_tab, 16)
		var tk: String = td[0]
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_clan_tab = tk
			for k in _clan_tab_btns:
				UITheme.style_so2_tab(_clan_tab_btns[k], str(k) == _clan_tab, 16)
			_rebuild_clan_rows()
		)
		top.add_child(tb)
		_clan_tab_btns[td[0]] = tb
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var create_b := Button.new()
	create_b.text = "KLAN OLUŞTURUN"
	create_b.custom_minimum_size = Vector2(182, 38)
	UITheme.style_button(create_b, UITheme.SO2_ACCENT, Color(0.85, 0.90, 1.0, 0.6), UITheme.SO2_ACCENT.lightened(0.1), 2, 13, Color("#111524"))
	create_b.pressed.connect(func(): _show_toast("Klan sistemi çevrimiçi sürümde aktifleşecek"))
	top.add_child(create_b)
	top.add_child(_make_currency_bar(false))
	v.add_child(_make_divider())

	# Search row
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	v.add_child(srow)
	var s_in := LineEdit.new()
	s_in.placeholder_text = "Klan adı veya etiketi ara..."
	s_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_in.custom_minimum_size = Vector2(0, 40)
	s_in.add_theme_stylebox_override("normal", UITheme.panel(UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 2, 1, 10))
	s_in.add_theme_color_override("font_color", Color.WHITE)
	srow.add_child(s_in)
	var sbtn := Button.new()
	sbtn.icon = UITheme.load_icon("icon_search")
	sbtn.expand_icon = true
	sbtn.custom_minimum_size = Vector2(46, 40)
	UITheme.style_button(sbtn, UITheme.SO2_CARD, UITheme.SO2_LINE, UITheme.SO2_CARD.lightened(0.1), 2, 12)
	sbtn.pressed.connect(func(): _show_toast("Çevrimiçi klan araması henüz aktif değil"))
	srow.add_child(sbtn)

	# Header + table body
	var hdr := PanelContainer.new()
	UITheme.apply_lite_glass(hdr, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, 2, 1, 10)
	v.add_child(hdr)
	var hh := HBoxContainer.new()
	hdr.add_child(hh)
	for col in [["KLAN", 3.0], ["ÜYELER", 1.0], ["DURUM", 1.0], ["EYLEMLER", 1.2]]:
		var l: Label = UITheme.make_label(col[0], 12, UITheme.TEXT_MID)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = float(col[1])
		hh.add_child(l)

	var body := PanelContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.apply_lite_glass(body, UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1, 14)
	UITheme.add_panel_grain(body, 0.05)
	v.add_child(body)
	_clan_rows_host = VBoxContainer.new()
	_clan_rows_host.add_theme_constant_override("separation", 10)
	body.add_child(_clan_rows_host)
	_rebuild_clan_rows()

func _rebuild_clan_rows() -> void:
	if not is_instance_valid(_clan_rows_host):
		return
	for ch in _clan_rows_host.get_children():
		ch.queue_free()
	if _clan_tab == "req":
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 80)
		_clan_rows_host.add_child(sp)
		_clan_rows_host.add_child(UITheme.make_label("Bekleyen klan isteği yok.", 16, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER, false))
		return
	for row_d in [
		{"tag": "[SF]", "name": "Strike Flame Yerel", "mem": "1 / 25", "state": "AÇIK"},
		{"tag": "[ALPHA]", "name": "Alpha Taktik Ekibi", "mem": "—", "state": "YAKINDA"},
		{"tag": "[BRAVO]", "name": "Bravo Operasyon", "mem": "—", "state": "YAKINDA"},
	]:
		var rc := PanelContainer.new()
		UITheme.apply_lite_glass(rc, UITheme.SO2_CARD, UITheme.SO2_LINE, 2, 1, 10)
		_clan_rows_host.add_child(rc)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		rc.add_child(rh)
		var l1: Label = UITheme.make_label("%s  %s" % [row_d["tag"], row_d["name"]], 15, Color.WHITE)
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.size_flags_stretch_ratio = 3.0
		rh.add_child(l1)
		var l2: Label = UITheme.make_label(row_d["mem"], 13, UITheme.TEXT_MID)
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(l2)
		var l3: Label = UITheme.make_label(row_d["state"], 12, UITheme.SO2_ACCENT)
		l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(l3)
		var ab := Button.new()
		ab.text = "İNCELE"
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.size_flags_stretch_ratio = 1.2
		ab.custom_minimum_size = Vector2(0, 34)
		UITheme.style_button(ab, UITheme.SO2_DARK_OPT, UITheme.SO2_LINE, UITheme.SO2_ACCENT, 2, 12, Color.WHITE)
		ab.pressed.connect(func(): _show_toast("Çevrimiçi klanlar yakında açılacak"))
		rh.add_child(ab)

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
	UITheme.apply_lite_glass(pan, UITheme.SO2_PANEL, UITheme.SO2_LINE, 4, 1, 16)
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
			var left_c: VBoxContainer = _make_settings_card(cols, "MAÇ VE ARAYÜZ", UITheme.SO2_ACCENT)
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
			_add_segment_row("FPS / Gecikme Göstergesi", ["KAPALI", "AÇIK"], 1 if GameSettings.show_perf_overlay else 0, func(i: int):
				GameSettings.show_perf_overlay = (i == 1)
				GameSettings.save_settings()
			, left_c)
			var tip_g: Label = UITheme.make_label("HUD görünümü Minimal seçildiğinde radar ve takım çubuğu sadeleşir.", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
			tip_g.autowrap_mode = TextServer.AUTOWRAP_WORD
			left_c.add_child(tip_g)

			var right_c: VBoxContainer = _make_settings_card(cols, "DOKUNMATİK TERCİHLER", UITheme.SO2_GOLD)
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
			var left_c: VBoxContainer = _make_settings_card(cols, "GRAFİK KALİTESİ", UITheme.SO2_ACCENT)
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

			var right_c: VBoxContainer = _make_settings_card(cols, "EKRAN VE PERFORMANS", UITheme.SO2_GOLD)
			_add_chip_row("FPS Hedefi", [30, 60, 90, 120], GameSettings.fps_target, "", func(val: int):
				GameSettings.fps_target = val
				GameSettings.save_settings()
			, right_c)
			_add_slider_row("Görüş Açısı (FOV)", 68.0, 105.0, 1.0, GameSettings.fov, "%.0f°", func(val: float):
				GameSettings.fov = val
				GameSettings.save_settings()
			, right_c)
			_add_segment_row("FPS / ms Sayacı", ["KAPALI", "AÇIK"], 1 if GameSettings.show_perf_overlay else 0, func(i: int):
				GameSettings.show_perf_overlay = (i == 1)
				GameSettings.save_settings()
			, right_c)
			var tip_v: Label = UITheme.make_label("Yüksek FPS hedefi (90–120) destekli telefonlarda daha akıcı nişan sağlar ancak pil tüketimini artırır.", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
			tip_v.autowrap_mode = TextServer.AUTOWRAP_WORD
			right_c.add_child(tip_v)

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
			_add_segment_row("Jiroskop", ["KAPALI", "AÇIK"], 1 if GameSettings.gyro_enabled else 0, func(i: int):
				GameSettings.gyro_enabled = (i == 1)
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
			var left_c: VBoxContainer = _make_settings_card(cols, "SES SEVİYELERİ", UITheme.SO2_ACCENT)
			_add_slider_row("Ana Ses Seviyesi", 0.0, 1.0, 0.05, GameSettings.master_volume, "%.2f", func(val: float):
				GameSettings.master_volume = val
				GameSettings.save_settings()
			, left_c)
			_add_slider_row("Silah & Efektler (SFX)", 0.0, 1.0, 0.05, GameSettings.sfx_volume, "%.2f", func(val: float):
				GameSettings.sfx_volume = val
				GameSettings.save_settings()
			, left_c)
			_add_slider_row("Müzik & Lobi", 0.0, 1.0, 0.05, GameSettings.music_volume, "%.2f", func(val: float):
				GameSettings.music_volume = val
				GameSettings.save_settings()
			, left_c)

			var right_c: VBoxContainer = _make_settings_card(cols, "CANLI SES TESTİ", UITheme.SO2_GOLD)
			var sfx_btn := Button.new()
			sfx_btn.text = "SİLAH SESİ TEST ET (AK-47)"
			sfx_btn.custom_minimum_size = Vector2(0, 42)
			UITheme.style_button(sfx_btn, Color(0.16, 0.12, 0.06, 0.92), UITheme.SO2_GOLD, Color(0.24, 0.18, 0.08, 0.96), 2, 13, UITheme.SO2_GOLD)
			sfx_btn.pressed.connect(func():
				AudioManager.play_2d("ak47", -2.0, 0.02)
			)
			right_c.add_child(sfx_btn)
			var ui_btn := Button.new()
			ui_btn.text = "ARAYÜZ SESİ TEST ET"
			ui_btn.custom_minimum_size = Vector2(0, 42)
			UITheme.style_button(ui_btn, UITheme.SO2_DARK_OPT, UITheme.SO2_ACCENT, UITheme.SO2_CARD, 2, 13, Color.WHITE)
			ui_btn.pressed.connect(func():
				AudioManager.play_ui("ui_confirm")
			)
			right_c.add_child(ui_btn)
			var a_tip: Label = UITheme.make_label("Ayak sesleri ve silah yankıları 3D konumsal ses ile çalışır. Kulaklık önerilir.", 12, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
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
		{"name": "KLASİK", "col": "#3de89a", "sz": 7.0, "gap": 4.0, "th": 2.0, "dot": false, "dyn": true},
		{"name": "PRO NOKTA", "col": "#3cd3e6", "sz": 3.0, "gap": 1.0, "th": 2.0, "dot": true, "dyn": false},
		{"name": "ESPOR SARI", "col": "#e0ff4f", "sz": 6.0, "gap": 2.5, "th": 2.0, "dot": false, "dyn": false},
		{"name": "MİNİMAL", "col": "#f3f8fc", "sz": 4.5, "gap": 3.0, "th": 1.25, "dot": true, "dyn": false},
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
			GameSettings.save_settings()
			_rebuild_settings_rows()
		)
		pre_row.add_child(pb)
	left_c.add_child(pre_row)

	var right_c: VBoxContainer = _make_settings_card(cols, "NİŞANGAH AYARLARI", UITheme.SO2_GOLD)
	right_c.add_child(UITheme.make_label("Nişangah Rengi", 12, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
	var sw_row := HBoxContainer.new()
	sw_row.add_theme_constant_override("separation", 8)
	for hx in ["#3de89a", "#3cd3e6", "#ffab38", "#ff4d3d", "#f3f8fc", "#e0ff4f"]:
		var col := Color(hx)
		var active_col: bool = GameSettings.crosshair_color.is_equal_approx(col)
		var b := Button.new()
		b.custom_minimum_size = Vector2(44, 32)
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
	row.custom_minimum_size = Vector2(0, 40)
	row.add_theme_constant_override("separation", 6)
	var l: Label = UITheme.make_label(label, 13, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var btns: Array = []
	var bw: float = 72.0 if options.size() <= 2 else 66.0
	for i in range(options.size()):
		var b := Button.new()
		b.text = str(options[i])
		b.custom_minimum_size = Vector2(bw, 30)
		UITheme.style_so2_segment(b, i == active_idx, 11)
		var ii: int = i
		b.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			for j in range(btns.size()):
				UITheme.style_so2_segment(btns[j], j == ii, 11)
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
	for td in [["friends", "ARKADAŞLAR"], ["system", "SİSTEM"]]:
		var tb := Button.new()
		tb.text = td[1]
		UITheme.style_so2_tab(tb, td[0] == _chat_tab, 16)
		var tk: String = td[0]
		tb.pressed.connect(func():
			AudioManager.play_ui("ui_click")
			_chat_tab = tk
			for k in _chat_tab_btns:
				UITheme.style_so2_tab(_chat_tab_btns[k], str(k) == _chat_tab, 16)
			_rebuild_chat_view()
		)
		top.add_child(tb)
		_chat_tab_btns[td[0]] = tb
	v.add_child(_make_divider())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	v.add_child(body)

	var lpane := PanelContainer.new()
	lpane.custom_minimum_size = Vector2(278, 0)
	UITheme.apply_lite_glass(lpane, UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1, 10)
	body.add_child(lpane)
	_chat_list_host = VBoxContainer.new()
	_chat_list_host.add_theme_constant_override("separation", 8)
	lpane.add_child(_chat_list_host)

	var rpane := PanelContainer.new()
	rpane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_lite_glass(rpane, UITheme.SO2_PANEL, UITheme.SO2_LINE, 3, 1, 24)
	UITheme.add_panel_grain(rpane, 0.05)
	body.add_child(rpane)
	_chat_detail_host = VBoxContainer.new()
	_chat_detail_host.alignment = BoxContainer.ALIGNMENT_CENTER
	_chat_detail_host.add_theme_constant_override("separation", 14)
	rpane.add_child(_chat_detail_host)
	_rebuild_chat_view()

func _rebuild_chat_view() -> void:
	if not is_instance_valid(_chat_list_host):
		return
	for ch in _chat_list_host.get_children():
		ch.queue_free()
	for ch in _chat_detail_host.get_children():
		ch.queue_free()

	if _chat_tab == "system":
		var item := PanelContainer.new()
		UITheme.apply_lite_glass(item, UITheme.SO2_CARD, UITheme.SO2_ACCENT, 2, 1, 10)
		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 3)
		iv.add_child(UITheme.make_label("STRIKE FLAME v0.28.0", 14, Color.WHITE))
		iv.add_child(UITheme.make_label("Akıllı satın al, takım ekonomisi barı, killfeed rozetleri ve yeni cephanelik", 11, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_LEFT, false))
		item.add_child(iv)
		_chat_list_host.add_child(item)

		_chat_detail_host.alignment = BoxContainer.ALIGNMENT_BEGIN
		_chat_detail_host.add_child(UITheme.make_label("SİSTEM BİLDİRİMİ  •  v0.28.0", 20, UITheme.SO2_ACCENT))
		_chat_detail_host.add_child(_make_divider())
		var note: Label = UITheme.make_label(
			"• Satın alma paneline TEKRAR AL tuşu, bütçe duyarlı HIZLI SET (eko/tabanca ↔ tam set) ve canlı takım ekonomisi şeridi eklendi.\n" +
			"• Killfeed satırları artık DUVAR, SİS, DÜRBÜNSÜZ ve KÖR taktik rozetlerini renkli mikro etiketlerle gösteriyor.\n" +
			"• Cephanelik (Envanter) yenilendi: CT • SAS / T • PHOENIX geçişi, 4 sayısal silah istatistiği ve VİTRİNDE ✓ durumu.\n" +
			"• Canlı dönen taktik radar (DÖNEN / SABİT, dokunarak TÜM harita) ve çoklu öldürme / ACE / Clutch şeridi aktif.\n" +
			"• Mağaza ve pazar fiyatları sonraki ekonomi güncellemeleri için boş bırakıldı.",
			15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, false
		)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD
		_chat_detail_host.add_child(note)
	else:
		_chat_list_host.add_child(UITheme.make_label("Sohbet bulunamadı", 13, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, false))
		_chat_detail_host.alignment = BoxContainer.ALIGNMENT_CENTER
		var ic := TextureRect.new()
		ic.texture = UITheme.load_icon("nav_chat")
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(56, 56)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.modulate = UITheme.SO2_ACCENT
		_chat_detail_host.add_child(ic)
		_chat_detail_host.add_child(UITheme.make_label("Aktif arkadaş konuşması yok", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
		var btn := Button.new()
		btn.text = "YENİ İLETİŞİM KUTUSU"
		btn.custom_minimum_size = Vector2(228, 42)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UITheme.style_button(btn, UITheme.SO2_ACCENT, Color(0.86, 0.92, 1.0, 0.65), UITheme.SO2_ACCENT.lightened(0.1), 2, 13, Color("#111524"))
		btn.pressed.connect(func(): _show_toast("Çevrimiçi mesajlaşma gelecek sürümde açılacak"))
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
	_mode_overlay.add_child(UITheme.make_fullscreen_blur(Color(0.05, 0.06, 0.12, 0.76), 1.7))

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -450.0
	card.offset_right = 450.0
	card.offset_top = -270.0
	card.offset_bottom = 270.0
	UITheme.apply_lite_glass(card, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 4, 1, 22)
	UITheme.add_panel_grain(card, 0.06)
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
	_missions_overlay.add_child(UITheme.make_fullscreen_blur(Color(0.05, 0.06, 0.12, 0.78), 1.7))

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -430.0
	card.offset_right = 430.0
	card.offset_top = -275.0
	card.offset_bottom = 275.0
	UITheme.apply_lite_glass(card, UITheme.SO2_PANEL, UITheme.SO2_ACCENT, 4, 1, 22)
	UITheme.add_panel_grain(card, 0.06)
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
