extends Node3D
## Modern CS2 Panorama / Standoff 2 frosted-glass Mobile Lobby for STRIKE FLAME.
## Sized cleanly for 1280x720 Android screens with lightweight single-tap blur:
## - Glowing top glass nav bar with rank chip, credits & stats
## - Illustrated Dust 2 / Inferno / Vertigo map banner cards + vibrant mode cards
## - Inventory armory with SVG weapon icons, real RPM/DMG/MAG bars & rarity skin cards
## - Settings panel with live numeric slider readouts & live Crosshair Preview widget
## - Interactive 3D Hangar showcase with ALPHA / BRAVO operator toggle & touch rotation

class CrosshairPreview extends Control:
	func _draw() -> void:
		var sz: Vector2 = size
		var c: Vector2 = sz * 0.5
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.05, 0.08, 0.85), true)
		# Subtle tactical grid lines
		var gc: Color = Color(0.35, 0.55, 0.72, 0.14)
		for gx in range(16, int(sz.x), 24):
			draw_line(Vector2(float(gx), 0.0), Vector2(float(gx), sz.y), gc, 1.0)
		for gy in range(16, int(sz.y), 24):
			draw_line(Vector2(0.0, float(gy)), Vector2(sz.x, float(gy)), gc, 1.0)
		draw_rect(Rect2(Vector2.ONE * 0.5, sz - Vector2.ONE), Color(0.24, 0.83, 0.90, 0.35), false, 1.0)

		var col: Color = GameSettings.crosshair_color if is_instance_valid(GameSettings) else Color("#3de89a")
		var csz: float = GameSettings.crosshair_size if is_instance_valid(GameSettings) else 7.0
		var gap: float = GameSettings.crosshair_gap if is_instance_valid(GameSettings) else 4.5
		var th: float = GameSettings.crosshair_thickness if is_instance_valid(GameSettings) else 2.0
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + d * gap, c + d * (gap + csz), Color(0.0, 0.0, 0.0, 0.75), th + 1.8)
			draw_line(c + d * gap, c + d * (gap + csz), col, th)
		if is_instance_valid(GameSettings) and GameSettings.crosshair_dot:
			draw_circle(c, 2.4, Color(0.0, 0.0, 0.0, 0.8))
			draw_circle(c, 1.4, col)

var _stage: Node3D
var _operator_pivot: Node3D
var _operator_model: Node3D
var _weapon_slot: Node3D
var _cam: Camera3D
var _dragging: bool = false
var _last_x: float = 0.0
var _target_yaw: float = -0.32
var _current_yaw: float = -0.32
var _showcase_team: int = 0 # 0=Alpha SWAT, 1=Bravo Soldier

var _ui: Control
var _play_panel: PanelContainer
var _inv_panel: PanelContainer
var _set_panel: PanelContainer
var _play_cta: Button
var _summary_lbl: Label
var _team_btn: Button
var _credits_lbl: Label
var _stats_lbl: Label
var _rank_lbl: Label
var _mode_btns: Dictionary = {}
var _map_btns: Dictionary = {}
var _map_badges: Dictionary = {}
var _tab_btns: Dictionary = {}
var _tab_lines: Dictionary = {}
var _inv_wpn_btns: Dictionary = {}
var _inv_weapon: String = "ak47"
var _inv_skin_grid: GridContainer
var _inv_wpn_lbl: Label
var _inv_dmg_bar: ProgressBar
var _inv_rpm_bar: ProgressBar
var _inv_mag_bar: ProgressBar
var _inv_dmg_val: Label
var _inv_rpm_val: Label
var _inv_mag_val: Label
var _xhair_preview: CrosshairPreview
var _active_tab: String = "play"
var _panel_tween: Tween
var _rim_light: OmniLight3D
var _ring_in_mat: StandardMaterial3D
var _missions_panel: PanelContainer
var _missions_list: VBoxContainer
var _mission_xp_bar: ProgressBar
var _mission_rank_lbl: Label
var _mission_stats_lbl: Label
var _mission_badge: Label
var _case_overlay: Control
var _case_panel: PanelContainer
var _case_rar: Label
var _case_title: Label
var _case_sub: Label
var _case_swatch: ColorRect
var _case_skin_id: String = ""
var _case_btn: Button
var _xhair_swatches: Dictionary = {}

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_inv_weapon = ProfileData.showcase_weapon if not ProfileData.showcase_weapon.is_empty() else "ak47"
	_build_3d_hangar()
	_build_operator_showcase()
	_build_ui()
	_refresh_selection_styles()
	_refresh_profile_bar()

func _build_3d_hangar() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070c14")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#203448")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	env.fog_enabled = true
	env.fog_light_color = Color("#0b1622")
	env.fog_density = 0.032
	we.environment = env
	add_child(we)

	_cam = Camera3D.new()
	_cam.position = Vector3(-0.34, 1.34, 3.62)
	_cam.fov = 40.0
	add_child(_cam)
	_cam.look_at(Vector3(0.32, 1.06, 0.0), Vector3.UP)

	_stage = Node3D.new()
	add_child(_stage)

	# Concrete hangar floor with subtle metallic sheen
	var floor_m := StandardMaterial3D.new()
	floor_m.albedo_color = Color("#131c26")
	floor_m.roughness = 0.50
	floor_m.metallic = 0.30
	floor_m.uv1_triplanar = true
	floor_m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	if ResourceLoader.exists("res://assets/textures/concrete_floor_albedo.jpg"):
		floor_m.albedo_texture = ResourceLoader.load("res://assets/textures/concrete_floor_albedo.jpg")
	if ResourceLoader.exists("res://assets/textures/concrete_floor_normal.jpg"):
		floor_m.normal_enabled = true
		floor_m.normal_texture = ResourceLoader.load("res://assets/textures/concrete_floor_normal.jpg")
	_add_mesh_box(Vector3(0, -0.05, 0), Vector3(26, 0.1, 26), floor_m)

	# Double-ring glowing hex showcase pedestal
	var ped_m := StandardMaterial3D.new()
	ped_m.albedo_color = Color("#0f1822")
	ped_m.metallic = 0.78
	ped_m.roughness = 0.25
	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.08
	cyl.bottom_radius = 1.28
	cyl.height = 0.16
	cyl.radial_segments = 6
	ped.mesh = cyl
	ped.material_override = ped_m
	ped.position = Vector3(0.86, 0.08, 0.0)
	_stage.add_child(ped)

	var ring_in := MeshInstance3D.new()
	var rm1 := CylinderMesh.new()
	rm1.top_radius = 1.11
	rm1.bottom_radius = 1.11
	rm1.height = 0.025
	rm1.radial_segments = 6
	ring_in.mesh = rm1
	_ring_in_mat = StandardMaterial3D.new()
	_ring_in_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_in_mat.albedo_color = Color("#3cd3e6")
	ring_in.material_override = _ring_in_mat
	ring_in.position = Vector3(0.86, 0.165, 0.0)
	_stage.add_child(ring_in)

	var ring_out := MeshInstance3D.new()
	var rm2 := CylinderMesh.new()
	rm2.top_radius = 1.32
	rm2.bottom_radius = 1.32
	rm2.height = 0.018
	rm2.radial_segments = 6
	ring_out.mesh = rm2
	var rmat_a := StandardMaterial3D.new()
	rmat_a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat_a.albedo_color = Color("#ff9b2f", 0.78)
	ring_out.material_override = rmat_a
	ring_out.position = Vector3(0.86, 0.015, 0.0)
	_stage.add_child(ring_out)

	# Angled metallic hangar backdrop wall + light strips
	var wall_m := StandardMaterial3D.new()
	wall_m.albedo_color = Color("#0c141d")
	wall_m.roughness = 0.78
	_add_mesh_box(Vector3(0, 3.2, -5.8), Vector3(24, 7.0, 0.4), wall_m)
	for px in [-5.0, -2.0, 1.0, 4.0]:
		_add_mesh_box(Vector3(px, 3.2, -5.2), Vector3(0.45, 7.0, 0.65), ped_m)
	var wing := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(3.8, 5.2, 0.25)
	wing.mesh = wb
	wing.material_override = ped_m
	wing.position = Vector3(3.6, 2.4, -3.2)
	wing.rotation_degrees = Vector3(0.0, -28.0, 0.0)
	_stage.add_child(wing)

	var strip_c := StandardMaterial3D.new()
	strip_c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip_c.albedo_color = Color("#3cd3e6")
	_add_mesh_box(Vector3(-2.6, 2.7, -5.45), Vector3(0.08, 3.8, 0.08), strip_c)
	_add_mesh_box(Vector3(-0.1, 2.2, -5.45), Vector3(0.05, 2.4, 0.05), strip_c)
	var strip_a := StandardMaterial3D.new()
	strip_a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip_a.albedo_color = Color("#ff9b2f")
	_add_mesh_box(Vector3(3.0, 2.5, -5.45), Vector3(0.09, 3.8, 0.09), strip_a)

	# 3-point studio lighting (cyan key + map-tinted rim + soft front fill)
	var key := OmniLight3D.new()
	key.position = Vector3(-1.2, 2.8, 2.4)
	key.light_color = Color("#74e4f4")
	key.light_energy = 4.6
	key.omni_range = 13.0
	add_child(key)

	_rim_light = OmniLight3D.new()
	_rim_light.position = Vector3(2.8, 2.4, -1.5)
	_rim_light.light_color = Color("#ffab44")
	_rim_light.light_energy = 5.8
	_rim_light.omni_range = 13.0
	add_child(_rim_light)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-28, -22, 0)
	fill.light_color = Color("#d8ebff")
	fill.light_energy = 0.85
	fill.shadow_enabled = true
	add_child(fill)

	# Subtle floating atmospheric hangar dust motes
	var motes := CPUParticles3D.new()
	motes.position = Vector3(0.8, 1.8, 0.2)
	motes.amount = 26
	motes.lifetime = 6.5
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(3.2, 1.9, 2.2)
	motes.gravity = Vector3(0.0, 0.03, 0.0)
	motes.initial_velocity_min = 0.04
	motes.initial_velocity_max = 0.14
	motes.spread = 180.0
	var mq := QuadMesh.new()
	mq.size = Vector2(0.038, 0.038)
	motes.mesh = mq
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(0.82, 0.94, 1.0, 0.34)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	motes.material_override = mm
	add_child(motes)

func _add_mesh_box(pos: Vector3, sz: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = mat
	m.position = pos
	_stage.add_child(m)

func _build_operator_showcase() -> void:
	_operator_pivot = Node3D.new()
	_operator_pivot.position = Vector3(0.86, 0.16, 0.0)
	add_child(_operator_pivot)

	_weapon_slot = Node3D.new()
	_weapon_slot.position = Vector3(0.10, 1.16, -0.42)
	_weapon_slot.rotation_degrees = Vector3(0.0, 12.0, 0.0)
	_operator_pivot.add_child(_weapon_slot)

	_rebuild_operator_model()
	_refresh_showcase_weapon()

func _pose_bone(skel: Skeleton3D, bname: String, world_delta_q: Quaternion) -> void:
	var idx: int = skel.find_bone(bname)
	if idx < 0:
		return
	var rest_q: Quaternion = skel.get_bone_rest(idx).basis.get_rotation_quaternion()
	var g_rest_q: Quaternion = skel.get_bone_global_rest(idx).basis.get_rotation_quaternion()
	var local_q: Quaternion = g_rest_q.inverse() * world_delta_q * g_rest_q
	skel.set_bone_pose_rotation(idx, rest_q * local_q)

func _rebuild_operator_model() -> void:
	if is_instance_valid(_operator_model):
		_operator_model.queue_free()
		_operator_model = null

	var op_path: String = "res://assets/characters/alpha_swat.glb" if _showcase_team == 0 else "res://assets/characters/bravo_soldier.glb"
	if not ResourceLoader.exists(op_path):
		return
	var inst := (ResourceLoader.load(op_path) as PackedScene).instantiate() as Node3D
	if inst == null:
		return
	inst.scale = Vector3.ONE * 0.96
	inst.rotation_degrees = Vector3(0.0, 180.0, 0.0)

	# Verified axis-independent rifle-holding stance matching CombatBot
	var q_arm_r: Quaternion = Quaternion(Vector3(0.0, 0.0, 1.0), 0.92) * Quaternion(Vector3(0.0, -1.0, 0.0), 0.85)
	var q_fore_r: Quaternion = Quaternion(Vector3(0.0, 0.0, 1.0), 0.65) * Quaternion(Vector3(1.0, 0.0, 0.0), -0.35)
	var q_arm_l: Quaternion = Quaternion(Vector3(0.0, 0.0, 1.0), -1.08) * Quaternion(Vector3(0.0, -1.0, 0.0), -0.78)
	var q_fore_l: Quaternion = Quaternion(Vector3(0.0, 0.0, 1.0), -0.58) * Quaternion(Vector3(1.0, 0.0, 0.0), -0.35)
	for sk in inst.find_children("*", "Skeleton3D", true, false):
		var skel := sk as Skeleton3D
		_pose_bone(skel, "UpperArm.R", q_arm_r)
		_pose_bone(skel, "LowerArm.R", q_fore_r)
		_pose_bone(skel, "UpperArm.L", q_arm_l)
		_pose_bone(skel, "LowerArm.L", q_fore_l)

	var team_primary := Color("#2a4a63") if _showcase_team == 0 else Color("#8f6942")
	var team_dark := Color("#16202a") if _showcase_team == 0 else Color("#332319")
	var team_accent := Color("#3cd3e6") if _showcase_team == 0 else Color("#ff8a2b")
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var mesh_i := mi as MeshInstance3D
		if mesh_i.mesh == null:
			continue
		for si in range(mesh_i.mesh.get_surface_count()):
			var src := mesh_i.mesh.surface_get_material(si)
			var mat := (src.duplicate() as StandardMaterial3D) if (src is StandardMaterial3D) else StandardMaterial3D.new()
			var mname: String = (src.resource_name if src else "").to_lower()
			if mname.contains("visor"):
				mat.albedo_color = team_accent
				mat.emission_enabled = true
				mat.emission = team_accent
				mat.emission_energy_multiplier = 1.65
				mat.roughness = 0.12
				mat.metallic = 0.85
			elif mname.contains("swat") and not mname.contains("black"):
				mat.albedo_color = team_primary
				mat.roughness = 0.78
			elif mname.contains("black") or mname.contains("grey"):
				mat.albedo_color = team_dark
				mat.roughness = 0.72
			mesh_i.set_surface_override_material(si, mat)
	_operator_pivot.add_child(inst)
	_operator_model = inst

func _refresh_showcase_weapon() -> void:
	for c in _weapon_slot.get_children():
		c.queue_free()
	var wid: String = _inv_weapon if _active_tab == "inv" else ProfileData.showcase_weapon
	var w: Dictionary = WeaponDB.get_weapon(wid)
	var path: String = str(w.get("model", ""))
	if not ResourceLoader.exists(path):
		return
	var inst := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
	if inst == null:
		return
	var s_id: String = ProfileData.get_equipped_skin(wid)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var nm: String = m.name.to_lower()
		if nm.contains("hand") or nm.contains("finger") or nm.contains("wrist") or nm.contains("forearm") or nm.contains("thumb") or nm.contains("glove") or nm.contains("sleeve") or nm.contains("knuckle") or nm.contains("cuff"):
			m.visible = false
			continue
		if s_id != "default" and m.mesh != null:
			var is_body: bool = nm.contains("receiver") or nm.contains("dustcover") or nm.contains("handguard") or nm.contains("stock") or nm.contains("chassis") or nm.contains("frame") or nm.contains("slide") or nm.contains("blade")
			var is_acc: bool = nm.contains("mag") or nm.contains("suppressor") or nm.contains("grip") or nm.contains("scope")
			for si in range(m.mesh.get_surface_count()):
				var src := m.mesh.surface_get_material(si)
				var mat := (src.duplicate() as StandardMaterial3D) if (src is StandardMaterial3D) else StandardMaterial3D.new()
				if is_body:
					SkinVisuals.apply_to_material(mat, s_id, false)
				elif is_acc:
					SkinVisuals.apply_to_material(mat, s_id, true)
				m.set_surface_override_material(si, mat)
	inst.scale = Vector3.ONE * (1.06 if wid != "knife" else 1.4)
	_weapon_slot.add_child(inst)

func _input(event: InputEvent) -> void:
	var half_x: float = get_viewport().get_visible_rect().size.x * 0.46
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.position.x > half_x and event.position.y > 82.0:
			_dragging = event.pressed
			_last_x = event.position.x
	elif event is InputEventMouseMotion and _dragging:
		_target_yaw += (event.position.x - _last_x) * 0.008
		_last_x = event.position.x
	elif event is InputEventScreenDrag and event.position.x > half_x and event.position.y > 82.0:
		_target_yaw += event.relative.x * 0.009

func _process(delta: float) -> void:
	_current_yaw = lerpf(_current_yaw, _target_yaw, 1.0 - exp(-8.0 * delta))
	if is_instance_valid(_operator_pivot):
		var breath: float = sin(Time.get_ticks_msec() * 0.0018) * 0.012
		_operator_pivot.rotation.y = _current_yaw + sin(Time.get_ticks_msec() * 0.0005) * 0.04
		_operator_pivot.position.y = 0.16 + breath

func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_ui)

	# Full-width lightweight frosted-glass Top Nav Bar (single-tap blur_lod=1.4)
	var topbar := PanelContainer.new()
	topbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	topbar.offset_left = 18.0
	topbar.offset_top = 12.0
	topbar.offset_right = -18.0
	topbar.offset_bottom = 74.0
	UITheme.apply_glass_panel(topbar, Color(0.04, 0.068, 0.105, 0.62), Color(0.84, 0.93, 1.0, 0.22), 14, 1, 10, 1.4, 0.06)
	_ui.add_child(topbar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 16)
	th.alignment = BoxContainer.ALIGNMENT_CENTER
	topbar.add_child(th)

	# Brand emblem + title
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	var logo := TextureRect.new()
	logo.texture = UITheme.load_icon("brand_mark")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(40, 40)
	hdr.add_child(logo)
	var title_col := VBoxContainer.new()
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_col.add_theme_constant_override("separation", -2)
	title_col.add_child(UITheme.make_label("STRIKE FLAME", 21, Color.WHITE))
	title_col.add_child(UITheme.make_label("TAKTİKSEL MOBİL FPS", 10, UITheme.CYAN))
	hdr.add_child(title_col)
	th.add_child(hdr)

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp_l)

	# Center nav tabs with glowing cyan bottom bar
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	th.add_child(nav)
	for entry in [["play", "OYNA"], ["inv", "ENVANTER"], ["mis", "GÖREVLER"], ["set", "AYARLAR"]]:
		var tab_key: String = str(entry[0])
		var tab_lbl: String = str(entry[1])
		var tw := Control.new()
		tw.custom_minimum_size = Vector2(114, 42)
		var b := Button.new()
		b.text = tab_lbl
		b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.pressed.connect(func(): _switch_tab(tab_key))
		tw.add_child(b)
		var bar := ColorRect.new()
		bar.color = UITheme.CYAN
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_left = 14.0
		bar.offset_right = -14.0
		bar.offset_top = -3.0
		bar.offset_bottom = 0.0
		tw.add_child(bar)
		if tab_key == "mis":
			_mission_badge = UITheme.make_label("", 10, Color("#081016"), HORIZONTAL_ALIGNMENT_CENTER)
			var mp_b := PanelContainer.new()
			mp_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			mp_b.offset_left = -22.0
			mp_b.offset_right = -2.0
			mp_b.offset_top = 2.0
			mp_b.offset_bottom = 20.0
			mp_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UITheme.apply_lite_glass(mp_b, UITheme.AMBER, Color.WHITE, 9, 1, 1)
			mp_b.add_child(_mission_badge)
			tw.add_child(mp_b)
		nav.add_child(tw)
		_tab_btns[tab_key] = b
		_tab_lines[tab_key] = bar

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp_r)

	# Profile / Rank / Credits pill (zero-cost lite glass inside top bar)
	var prof_bar := PanelContainer.new()
	UITheme.apply_lite_glass(prof_bar, Color(0.08, 0.11, 0.16, 0.72), Color(1.0, 0.67, 0.22, 0.50), 11, 1, 8)
	th.add_child(prof_bar)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 12)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	prof_bar.add_child(ph)
	_rank_lbl = UITheme.make_label("ÇAYLAK I", 12, UITheme.CYAN)
	_credits_lbl = UITheme.make_label("2500 CR", 15, UITheme.AMBER)
	_stats_lbl = UITheme.make_label("0 KİLL • 0 HS", 12, UITheme.TEXT_MID)
	ph.add_child(_rank_lbl)
	ph.add_child(_credits_lbl)
	ph.add_child(_stats_lbl)

	# Left floating glass cards sized cleanly for 1280x720
	_play_panel = _build_play_panel()
	_inv_panel = _build_inv_panel()
	_missions_panel = _build_missions_panel()
	_set_panel = _build_set_panel()
	_ui.add_child(_play_panel)
	_ui.add_child(_inv_panel)
	_ui.add_child(_missions_panel)
	_ui.add_child(_set_panel)
	_build_case_overlay()

	# Operator toggle pill (ALPHA SWAT / BRAVO SOLDIER) anchored bottom-center-right
	_team_btn = Button.new()
	_team_btn.text = "OPERATÖR: ALPHA"
	_team_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_team_btn.offset_left = -336.0
	_team_btn.offset_right = -148.0
	_team_btn.offset_top = -152.0
	_team_btn.offset_bottom = -114.0
	UITheme.style_button(_team_btn, Color(0.06, 0.14, 0.20, 0.74), UITheme.CYAN, Color(0.10, 0.24, 0.34, 0.90), 10, 12, Color.WHITE)
	_team_btn.pressed.connect(func():
		AudioManager.play_ui("ui_select")
		_showcase_team = 1 - _showcase_team
		_team_btn.text = "OPERATÖR: ALPHA" if _showcase_team == 0 else "OPERATÖR: BRAVO"
		UITheme.style_button(
			_team_btn,
			Color(0.06, 0.14, 0.20, 0.74) if _showcase_team == 0 else Color(0.22, 0.12, 0.05, 0.78),
			UITheme.CYAN if _showcase_team == 0 else UITheme.AMBER,
			Color(0.12, 0.26, 0.36, 0.92), 10, 12, Color.WHITE
		)
		_rebuild_operator_model()
	)
	_ui.add_child(_team_btn)

	# Selection summary pill above PLAY CTA
	var sum_pill := PanelContainer.new()
	sum_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sum_pill.offset_left = -336.0
	sum_pill.offset_right = -24.0
	sum_pill.offset_top = -108.0
	sum_pill.offset_bottom = -78.0
	sum_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.apply_lite_glass(sum_pill, Color(0.04, 0.07, 0.11, 0.72), Color(1.0, 0.67, 0.22, 0.38), 9, 1, 4)
	_ui.add_child(sum_pill)
	_summary_lbl = UITheme.make_label("5v5 REKABETÇİ  •  DUST 2", 12, UITheme.TEXT_HI, HORIZONTAL_ALIGNMENT_CENTER)
	sum_pill.add_child(_summary_lbl)

	# Big glowing primary CTA button anchored bottom-right
	_play_cta = Button.new()
	_play_cta.text = "MAÇA BAŞLA  ▸"
	_play_cta.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_play_cta.offset_left = -336.0
	_play_cta.offset_right = -24.0
	_play_cta.offset_top = -72.0
	_play_cta.offset_bottom = -14.0
	UITheme.style_button(_play_cta, Color(0.92, 0.50, 0.08, 0.96), Color("#ffe29e"), Color(1.0, 0.62, 0.16, 1.0), 14, 22, Color("#0a1016"))
	_play_cta.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	)
	_ui.add_child(_play_cta)

	# Subtle drag hint
	var hint := UITheme.make_label("⟲ OPERATÖRÜ DÖNDÜRMEK İÇİN SAĞDA KAYDIR", 10, Color(1, 1, 1, 0.52), HORIZONTAL_ALIGNMENT_CENTER)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -630.0
	hint.offset_right = -350.0
	hint.offset_top = -34.0
	hint.offset_bottom = -14.0
	_ui.add_child(hint)

	_switch_tab("play")

func _build_play_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.offset_left = 18.0
	p.offset_top = 86.0
	p.offset_right = 566.0
	p.offset_bottom = 696.0
	UITheme.apply_glass_panel(p, Color(0.045, 0.075, 0.115, 0.56), UITheme.BORDER_GLASS, 16, 1, 16, 1.4, 0.06)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)

	v.add_child(UITheme.make_label("OYUN MODU", 12, UITheme.CYAN))
	var mg := VBoxContainer.new()
	mg.add_theme_constant_override("separation", 8)
	v.add_child(mg)
	for item in [
		["5v5", "5v5 REKABETÇİ", "Bomba İmha & Ekonomi • İlk 7 Raunt"],
		["2v2", "2v2 WINGMAN", "Hızlı Taktiksel Düello • İlk 5 Raunt"],
		["tdm", "ÖLÜM MAÇI (TDM)", "Sürekli Aksiyon • İlk 30 Skor Kazanır"],
	]:
		var mid: String = str(item[0])
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var blay := VBoxContainer.new()
		blay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		blay.offset_left = 14.0
		blay.offset_right = -14.0
		blay.alignment = BoxContainer.ALIGNMENT_CENTER
		blay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blay.add_child(UITheme.make_label(str(item[1]), 15, Color.WHITE))
		blay.add_child(UITheme.make_label(str(item[2]), 11, UITheme.TEXT_MID))
		b.add_child(blay)
		b.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			ProfileData.selected_mode = mid
			ProfileData.save_profile()
			_refresh_selection_styles()
		)
		mg.add_child(b)
		_mode_btns[mid] = b

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(1, 1, 1, 0.12)
	v.add_child(sep)

	v.add_child(UITheme.make_label("HARİTA SEÇİMİ  •  CS2 KLASİKLERİ", 12, UITheme.AMBER))
	var map_list := VBoxContainer.new()
	map_list.add_theme_constant_override("separation", 9)
	map_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(map_list)

	for item in [
		["dust2", "DUST 2", "ÇÖL • LONG A / MID / B TÜNEL", "res://assets/ui/map_dust2.jpg", Color("#ffab38")],
		["inferno", "INFERNO", "KÖY • MUZ / ÇEŞME / KEMER", "res://assets/ui/map_inferno.jpg", Color("#ff6b4a")],
		["vertigo", "VERTIGO", "GÖKDELEN • A RAMP / B MERDİVEN", "res://assets/ui/map_vertigo.jpg", Color("#4aa8ff")],
	]:
		var mp: String = str(item[0])
		var m_title: String = str(item[1])
		var m_sub: String = str(item[2])
		var art_path: String = str(item[3])
		var m_col: Color = item[4]

		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_contents = true

		# Banner artwork fills button cleanly
		var art := TextureRect.new()
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.offset_left = 2.0
		art.offset_top = 2.0
		art.offset_right = -2.0
		art.offset_bottom = -2.0
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(art_path):
			art.texture = ResourceLoader.load(art_path)
		b.add_child(art)

		# Dark gradient-like bottom scrim for readable crisp typography
		var scrim := ColorRect.new()
		scrim.color = Color(0.02, 0.04, 0.07, 0.68)
		scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		scrim.offset_top = -48.0
		scrim.offset_bottom = 0.0
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(scrim)

		# Left color accent bar
		var stripe := ColorRect.new()
		stripe.color = m_col
		stripe.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		stripe.offset_right = 5.0
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(stripe)

		# Map title & subtitle
		var txt_col := VBoxContainer.new()
		txt_col.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		txt_col.offset_left = 14.0
		txt_col.offset_right = 340.0
		txt_col.offset_top = -44.0
		txt_col.offset_bottom = -4.0
		txt_col.add_theme_constant_override("separation", -2)
		txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_col.add_child(UITheme.make_label(m_title, 18, Color.WHITE))
		txt_col.add_child(UITheme.make_label(m_sub, 10, m_col))
		b.add_child(txt_col)

		# Selected badge pill top-right
		var badge := UITheme.make_label("✓ SEÇİLİ", 11, Color("#0a1016"), HORIZONTAL_ALIGNMENT_CENTER)
		var bp := PanelContainer.new()
		bp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		bp.offset_left = -92.0
		bp.offset_right = -10.0
		bp.offset_top = 8.0
		bp.offset_bottom = 30.0
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.apply_lite_glass(bp, m_col, Color.WHITE, 7, 1, 2)
		bp.add_child(badge)
		b.add_child(bp)
		_map_badges[mp] = bp

		b.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			ProfileData.selected_map = mp
			ProfileData.save_profile()
			_refresh_selection_styles()
		)
		map_list.add_child(b)
		_map_btns[mp] = b

	return p

func _build_inv_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.offset_left = 18.0
	p.offset_top = 86.0
	p.offset_right = 566.0
	p.offset_bottom = 696.0
	UITheme.apply_glass_panel(p, Color(0.045, 0.075, 0.115, 0.56), UITheme.BORDER_GLASS, 16, 1, 16, 1.4, 0.06)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	p.add_child(v)

	var inv_hdr := HBoxContainer.new()
	inv_hdr.add_theme_constant_override("separation", 8)
	v.add_child(inv_hdr)
	var inv_t := UITheme.make_label("SİLAH SEÇ  •  CANLI 3D ÖNİZLEME", 12, UITheme.CYAN)
	inv_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_hdr.add_child(inv_t)
	_case_btn = Button.new()
	_case_btn.text = "KASA AÇ (500 CR)"
	_case_btn.icon = UITheme.load_icon("case_box")
	_case_btn.expand_icon = true
	_case_btn.custom_minimum_size = Vector2(168, 34)
	UITheme.style_button(_case_btn, Color(0.28, 0.16, 0.04, 0.88), UITheme.AMBER, Color(0.42, 0.24, 0.06, 0.96), 9, 12, UITheme.AMBER)
	_case_btn.pressed.connect(_on_open_case)
	inv_hdr.add_child(_case_btn)

	var w_grid := GridContainer.new()
	w_grid.columns = 3
	w_grid.add_theme_constant_override("h_separation", 8)
	w_grid.add_theme_constant_override("v_separation", 6)
	v.add_child(w_grid)
	for wid in ["ak47", "m4a1_s", "m4a4", "famas", "awp", "ssg08", "mp9", "p90", "nova", "desert_eagle", "usp_s", "knife"]:
		var cw: String = str(wid)
		var w: Dictionary = WeaponDB.get_weapon(cw)
		var b := Button.new()
		b.text = str(w["name"])
		var ico_path: String = str(w.get("icon", ""))
		if ResourceLoader.exists(ico_path):
			b.icon = ResourceLoader.load(ico_path)
			b.expand_icon = true
		b.custom_minimum_size = Vector2(162, 36)
		b.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			_inv_weapon = cw
			ProfileData.showcase_weapon = cw
			ProfileData.save_profile()
			_refresh_inv_weapon_styles()
			_refresh_inv_skins()
			_refresh_showcase_weapon()
		)
		w_grid.add_child(b)
		_inv_wpn_btns[cw] = b
	_refresh_inv_weapon_styles()

	# Live weapon stat preview bars with numeric values
	var stat_box := VBoxContainer.new()
	stat_box.add_theme_constant_override("separation", 4)
	v.add_child(stat_box)
	var r_dmg: Array = _mk_stat_row(stat_box, "HASAR", 115.0, UITheme.RED)
	_inv_dmg_bar = r_dmg[0]
	_inv_dmg_val = r_dmg[1]
	var r_rpm: Array = _mk_stat_row(stat_box, "ATIŞ HIZI", 850.0, UITheme.AMBER)
	_inv_rpm_bar = r_rpm[0]
	_inv_rpm_val = r_rpm[1]
	var r_mag: Array = _mk_stat_row(stat_box, "ŞARJÖR", 35.0, UITheme.CYAN)
	_inv_mag_bar = r_mag[0]
	_inv_mag_val = r_mag[1]

	_inv_wpn_lbl = UITheme.make_label("AK-47 KAPLAMALARI", 13, UITheme.AMBER)
	v.add_child(_inv_wpn_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	_inv_skin_grid = GridContainer.new()
	_inv_skin_grid.columns = 2
	_inv_skin_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_skin_grid.add_theme_constant_override("h_separation", 8)
	_inv_skin_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_inv_skin_grid)
	_refresh_inv_skins()
	return p

func _refresh_inv_weapon_styles() -> void:
	for k in _inv_wpn_btns:
		var cw: String = str(k)
		var sel: bool = (cw == _inv_weapon)
		UITheme.style_button(
			_inv_wpn_btns[k],
			Color(0.10, 0.30, 0.40, 0.84) if sel else Color(0.08, 0.12, 0.17, 0.56),
			UITheme.CYAN if sel else UITheme.BORDER_GLASS,
			Color(0.15, 0.38, 0.48, 0.92),
			10, 12, Color.WHITE if sel else UITheme.TEXT_MID
		)

func _mk_stat_row(parent: VBoxContainer, title: String, max_val: float, col: Color) -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UITheme.make_label(title, 11, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(74, 16)
	h.add_child(l)
	var pb := ProgressBar.new()
	pb.max_value = max_val
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.custom_minimum_size = Vector2(0, 8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	h.add_child(pb)
	var val_lbl := UITheme.make_label("0", 11, col, HORIZONTAL_ALIGNMENT_RIGHT)
	val_lbl.custom_minimum_size = Vector2(58, 16)
	h.add_child(val_lbl)
	parent.add_child(h)
	return [pb, val_lbl]

func _refresh_inv_skins() -> void:
	if not is_instance_valid(_inv_skin_grid):
		return
	for c in _inv_skin_grid.get_children():
		c.queue_free()
	var w: Dictionary = WeaponDB.get_weapon(_inv_weapon)
	var dmg: float = float(w.get("damage", 0))
	var fr: float = maxf(float(w.get("fire_rate", 0.2)), 0.05)
	var rpm: float = 0.0 if _inv_weapon == "knife" else (60.0 / fr)
	var mag: float = float(w.get("mag", 0))
	if is_instance_valid(_inv_dmg_bar):
		_inv_dmg_bar.value = dmg
		_inv_dmg_val.text = "%d" % int(dmg)
	if is_instance_valid(_inv_rpm_bar):
		_inv_rpm_bar.value = minf(rpm, 850.0)
		_inv_rpm_val.text = "—" if _inv_weapon == "knife" else ("%d RPM" % int(round(rpm)))
	if is_instance_valid(_inv_mag_bar):
		_inv_mag_bar.value = mag
		_inv_mag_val.text = "∞" if _inv_weapon == "knife" else ("%d" % int(mag))
	_inv_wpn_lbl.text = "%s KAPLAMALARI" % str(w.get("name", _inv_weapon)).to_upper()

	var rarity_info: Dictionary = {
		"COMMON": ["STANDART", Color("#94a3b8")],
		"RARE": ["NADİR", Color("#38bdf8")],
		"EPIC": ["EPİK", Color("#c084fc")],
		"LEGENDARY": ["EFSANEVİ", Color("#fbbf24")],
	}
	var eq: String = ProfileData.get_equipped_skin(_inv_weapon)
	for sid in WeaponDB.SKINS:
		var csid: String = str(sid)
		var sk: Dictionary = WeaponDB.get_skin(csid)
		var unlocked: bool = ProfileData.is_skin_unlocked(csid)
		var equipped: bool = (eq == csid)
		var sw: Color = sk["swatch"]
		var rar_key: String = str(sk.get("rarity", "COMMON"))
		var rpair: Array = rarity_info.get(rar_key, ["STANDART", Color("#94a3b8")])
		var r_text: String = str(rpair[0])
		var r_col: Color = rpair[1]

		var b := Button.new()
		b.custom_minimum_size = Vector2(246, 68)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var border: Color = UITheme.GREEN if equipped else (r_col if unlocked else Color(1, 1, 1, 0.16))
		UITheme.style_button(b, Color(sw.r * 0.24, sw.g * 0.24, sw.b * 0.24, 0.72), border, Color(sw.r * 0.36, sw.g * 0.36, sw.b * 0.36, 0.90), 10, 12)

		var strip := ColorRect.new()
		strip.color = sw
		strip.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		strip.offset_left = 2.0
		strip.offset_top = 4.0
		strip.offset_right = 9.0
		strip.offset_bottom = -4.0
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)

		var col_v := VBoxContainer.new()
		col_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col_v.offset_left = 18.0
		col_v.offset_right = -10.0
		col_v.alignment = BoxContainer.ALIGNMENT_CENTER
		col_v.add_theme_constant_override("separation", 0)
		col_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_v.add_child(UITheme.make_label(r_text, 9, r_col))
		col_v.add_child(UITheme.make_label(str(sk["name"]), 14, Color.WHITE))
		var status_txt: String = "KUŞANILDI ✓" if equipped else ("KUŞAN" if unlocked else "%d CR" % int(sk["price"]))
		var status_col: Color = UITheme.GREEN if equipped else (UITheme.TEXT_MID if unlocked else UITheme.AMBER)
		col_v.add_child(UITheme.make_label(status_txt, 11, status_col))
		b.add_child(col_v)

		b.pressed.connect(func():
			if ProfileData.buy_or_equip_skin(_inv_weapon, csid):
				AudioManager.play_ui("ui_buy" if not unlocked else "ui_select")
				_refresh_inv_skins()
				_refresh_showcase_weapon()
				_refresh_profile_bar()
			else:
				AudioManager.play_ui("ui_error")
		)
		_inv_skin_grid.add_child(b)

func _build_set_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.offset_left = 18.0
	p.offset_top = 86.0
	p.offset_right = 566.0
	p.offset_bottom = 696.0
	UITheme.apply_glass_panel(p, Color(0.045, 0.075, 0.115, 0.56), UITheme.BORDER_GLASS, 16, 1, 16, 1.4, 0.06)
	var sc := ScrollContainer.new()
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)

	v.add_child(UITheme.make_label("KONTROL & NİŞAN", 12, UITheme.CYAN))
	v.add_child(_mk_slider("Bakış Hızı", 0.3, 2.5, 0.05, GameSettings.look_sensitivity, "%.2f", func(x: float): GameSettings.look_sensitivity = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Dürbün Hızı", 0.2, 1.5, 0.05, GameSettings.scope_sensitivity, "%.2f", func(x: float): GameSettings.scope_sensitivity = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Görüş Açısı (FOV)", 70.0, 102.0, 1.0, GameSettings.fov, "%.0f°", func(x: float): GameSettings.fov = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Buton Boyutu", 0.75, 1.35, 0.05, GameSettings.btn_scale, "%.2f×", func(x: float): GameSettings.btn_scale = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Buton Şeffaflığı", 35.0, 100.0, 5.0, GameSettings.btn_opacity * 100.0, "%.0f%%", func(x: float): GameSettings.btn_opacity = x / 100.0; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Nişan Yardımı (Aim Assist)", GameSettings.aim_assist, func(x: bool): GameSettings.aim_assist = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Jiroskop Nişan", GameSettings.gyro_enabled, func(x: bool): GameSettings.gyro_enabled = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Dinamik Joystick", GameSettings.dynamic_joystick, func(x: bool): GameSettings.dynamic_joystick = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Ateşten Kaydırarak Nişan", GameSettings.fire_drag_aim, func(x: bool): GameSettings.fire_drag_aim = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Sol El Düzeni", GameSettings.left_handed, func(x: bool): GameSettings.left_handed = x; GameSettings.save_settings()))

	v.add_child(UITheme.make_label("NİŞANGAH ÖNİZLEME & AYAR", 12, UITheme.CYAN))
	_xhair_preview = CrosshairPreview.new()
	_xhair_preview.custom_minimum_size = Vector2(0, 82)
	v.add_child(_xhair_preview)
	v.add_child(_mk_slider("Boyut", 3.0, 16.0, 0.5, GameSettings.crosshair_size, "%.1f px", func(x: float): GameSettings.crosshair_size = x; GameSettings.save_settings(); _xhair_preview.queue_redraw()))
	v.add_child(_mk_slider("Aralık", 1.0, 12.0, 0.5, GameSettings.crosshair_gap, "%.1f px", func(x: float): GameSettings.crosshair_gap = x; GameSettings.save_settings(); _xhair_preview.queue_redraw()))
	# Live crosshair color swatches
	var sw_row := HBoxContainer.new()
	sw_row.add_theme_constant_override("separation", 8)
	var sw_lbl := UITheme.make_label("Nişangah Rengi", 13, UITheme.TEXT_MID)
	sw_lbl.custom_minimum_size = Vector2(150, 24)
	sw_row.add_child(sw_lbl)
	for hex_c in ["#3de89a", "#3cd3e6", "#ffab38", "#ff4d3d", "#f8fafc", "#c084fc"]:
		var col_c: Color = Color(str(hex_c))
		var sb := Button.new()
		sb.custom_minimum_size = Vector2(40, 28)
		sb.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			GameSettings.crosshair_color = col_c
			GameSettings.save_settings()
			_refresh_xhair_swatches()
			_xhair_preview.queue_redraw()
		)
		sw_row.add_child(sb)
		_xhair_swatches[str(hex_c)] = sb
	v.add_child(sw_row)
	_refresh_xhair_swatches()
	v.add_child(_mk_toggle("Merkez Nokta", GameSettings.crosshair_dot, func(x: bool): GameSettings.crosshair_dot = x; GameSettings.save_settings(); _xhair_preview.queue_redraw()))
	v.add_child(_mk_toggle("Dinamik Hareket", GameSettings.crosshair_dynamic, func(x: bool): GameSettings.crosshair_dynamic = x; GameSettings.save_settings()))

	v.add_child(UITheme.make_label("GRAFİK, SES & BOT ZORLUĞU", 12, UITheme.CYAN))
	v.add_child(_mk_enum_slider("Grafik Kalitesi", ["Düşük", "Orta", "Yüksek"], GameSettings.graphics_quality, func(idx: int): GameSettings.graphics_quality = idx; GameSettings.save_settings()))
	v.add_child(_mk_slider("Ana Ses", 0.0, 1.0, 0.05, GameSettings.master_volume, "%.0f%%", func(x: float): GameSettings.master_volume = x; GameSettings.save_settings(), 100.0))
	v.add_child(_mk_slider("Efekt Sesi (SFX)", 0.0, 1.0, 0.05, GameSettings.sfx_volume, "%.0f%%", func(x: float): GameSettings.sfx_volume = x; GameSettings.save_settings(), 100.0))
	v.add_child(_mk_enum_slider("Bot Zorluğu", ["Kolay", "Normal", "Zor"], GameSettings.bot_difficulty, func(idx: int): GameSettings.bot_difficulty = idx; GameSettings.save_settings()))
	return p

func _refresh_xhair_swatches() -> void:
	for k in _xhair_swatches:
		var c: Color = Color(str(k))
		var sel: bool = c.is_equal_approx(GameSettings.crosshair_color)
		UITheme.style_button(_xhair_swatches[k], c, Color.WHITE if sel else Color(0, 0, 0, 0.45), c.lightened(0.15), 7, 10)

func _build_missions_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.offset_left = 18.0
	p.offset_top = 86.0
	p.offset_right = 566.0
	p.offset_bottom = 696.0
	UITheme.apply_glass_panel(p, Color(0.045, 0.075, 0.115, 0.56), UITheme.BORDER_GLASS, 16, 1, 16, 1.4, 0.06)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)

	v.add_child(UITheme.make_label("KARİYER, RÜTBE & GÖREVLER", 12, UITheme.CYAN))
	var rank_card := PanelContainer.new()
	UITheme.apply_lite_glass(rank_card, Color(0.06, 0.10, 0.15, 0.72), Color(0.24, 0.83, 0.90, 0.42), 12, 1, 12)
	v.add_child(rank_card)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rank_card.add_child(rv)
	_mission_rank_lbl = UITheme.make_label("ÇAYLAK I  •  0 XP", 16, UITheme.CYAN)
	rv.add_child(_mission_rank_lbl)
	_mission_xp_bar = ProgressBar.new()
	_mission_xp_bar.max_value = 1.0
	_mission_xp_bar.show_percentage = false
	_mission_xp_bar.custom_minimum_size = Vector2(0, 10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = UITheme.AMBER
	fg.set_corner_radius_all(5)
	_mission_xp_bar.add_theme_stylebox_override("background", bg)
	_mission_xp_bar.add_theme_stylebox_override("fill", fg)
	rv.add_child(_mission_xp_bar)
	_mission_stats_lbl = UITheme.make_label("K/D: 0.00  •  HS: 0%  •  Galibiyet: 0  •  C4: 0/0", 12, UITheme.TEXT_MID)
	rv.add_child(_mission_stats_lbl)

	v.add_child(UITheme.make_label("AKTİF GÖREVLER & ÖDÜLLER", 12, UITheme.AMBER))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	_missions_list = VBoxContainer.new()
	_missions_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_missions_list.add_theme_constant_override("separation", 8)
	sc.add_child(_missions_list)
	_refresh_missions()
	return p

func _refresh_missions() -> void:
	if not is_instance_valid(_missions_list):
		return
	var rinfo: Dictionary = ProfileData.get_rank_info()
	if is_instance_valid(_mission_rank_lbl):
		var max_txt: String = "MAKSİMUM RÜTBE" if bool(rinfo["maxed"]) else ("%d / %d XP" % [int(rinfo["xp"]), int(rinfo["next_xp"])])
		_mission_rank_lbl.text = "%s   •   %s" % [str(rinfo["name"]), max_txt]
		_mission_rank_lbl.add_theme_color_override("font_color", rinfo["color"])
	if is_instance_valid(_mission_xp_bar):
		_mission_xp_bar.value = float(rinfo["progress"])
	if is_instance_valid(_mission_stats_lbl):
		var kd: float = float(ProfileData.total_kills) / maxf(float(ProfileData.total_deaths), 1.0)
		var hs_pct: int = int(round(100.0 * float(ProfileData.total_headshots) / maxf(float(ProfileData.total_kills), 1.0)))
		_mission_stats_lbl.text = "K/D: %.2f   •   HS: %%%d   •   Galibiyet: %d   •   C4: %d/%d" % [kd, hs_pct, ProfileData.total_wins, ProfileData.total_plants, ProfileData.total_defuses]

	for c in _missions_list.get_children():
		c.queue_free()
	for m in ProfileData.MISSIONS:
		var md: Dictionary = m
		var mid: String = str(md["id"])
		var cur: int = ProfileData.get_mission_progress(str(md["stat"]))
		var goal: int = int(md["goal"])
		var claimed: bool = ProfileData.claimed_missions.has(mid)
		var ready: bool = (not claimed) and (cur >= goal)
		var card := PanelContainer.new()
		UITheme.apply_lite_glass(
			card,
			Color(0.06, 0.16, 0.12, 0.72) if ready else Color(0.07, 0.10, 0.14, 0.68),
			UITheme.GREEN if ready else (Color(1, 1, 1, 0.10) if claimed else UITheme.BORDER_GLASS),
			10, 1, 10
		)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		card.add_child(h)
		var col_v := VBoxContainer.new()
		col_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_v.add_theme_constant_override("separation", 2)
		col_v.add_child(UITheme.make_label(str(md["title"]), 14, Color.WHITE if not claimed else UITheme.TEXT_DIM))
		col_v.add_child(UITheme.make_label("%s  (%d / %d)" % [str(md["desc"]), mini(cur, goal), goal], 11, UITheme.TEXT_MID if not claimed else UITheme.TEXT_DIM))
		var pb := ProgressBar.new()
		pb.max_value = float(goal)
		pb.value = minf(float(cur), float(goal))
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 6)
		var pbg := StyleBoxFlat.new()
		pbg.bg_color = Color(0, 0, 0, 0.45)
		pbg.set_corner_radius_all(3)
		var pfg := StyleBoxFlat.new()
		pfg.bg_color = UITheme.GREEN if (ready or claimed) else UITheme.CYAN
		pfg.set_corner_radius_all(3)
		pb.add_theme_stylebox_override("background", pbg)
		pb.add_theme_stylebox_override("fill", pfg)
		col_v.add_child(pb)
		h.add_child(col_v)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(126, 40)
		if claimed:
			btn.text = "ALINDI ✓"
			btn.disabled = true
			UITheme.style_button(btn, Color(0.08, 0.12, 0.14, 0.5), Color(1, 1, 1, 0.12), Color(0.08, 0.12, 0.14, 0.5), 9, 12, UITheme.TEXT_DIM)
		elif ready:
			btn.text = "AL +%d CR" % int(md["reward"])
			UITheme.style_button(btn, Color(0.10, 0.38, 0.24, 0.92), UITheme.GREEN, Color(0.14, 0.50, 0.32, 0.98), 9, 12, Color.WHITE)
			btn.pressed.connect(func():
				if ProfileData.claim_mission(mid) > 0:
					AudioManager.play_ui("ui_buy")
					_refresh_missions()
					_refresh_profile_bar()
					_refresh_inv_skins()
			)
		else:
			btn.text = "%d CR" % int(md["reward"])
			btn.disabled = true
			UITheme.style_button(btn, Color(0.10, 0.12, 0.16, 0.6), UITheme.BORDER_GLASS, Color(0.10, 0.12, 0.16, 0.6), 9, 12, UITheme.AMBER)
		h.add_child(btn)
		_missions_list.add_child(card)

func _build_case_overlay() -> void:
	_case_overlay = Control.new()
	_case_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_case_overlay.visible = false
	_case_overlay.z_index = 50
	_ui.add_child(_case_overlay)
	var dim: ColorRect = UITheme.make_fullscreen_blur(Color(0.02, 0.035, 0.06, 0.66), 1.8)
	_case_overlay.add_child(dim)
	_case_panel = PanelContainer.new()
	_case_panel.set_anchors_preset(Control.PRESET_CENTER)
	_case_panel.offset_left = -220.0
	_case_panel.offset_right = 220.0
	_case_panel.offset_top = -170.0
	_case_panel.offset_bottom = 170.0
	UITheme.apply_lite_glass(_case_panel, Color(0.05, 0.08, 0.12, 0.90), UITheme.AMBER, 18, 2, 22)
	_case_overlay.add_child(_case_panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	_case_panel.add_child(v)
	_case_rar = UITheme.make_label("KASA ÖDÜLÜ", 13, UITheme.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_case_rar)
	_case_swatch = ColorRect.new()
	_case_swatch.custom_minimum_size = Vector2(220, 74)
	_case_swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_case_swatch)
	_case_title = UITheme.make_label("", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_case_title)
	_case_sub = UITheme.make_label("", 13, UITheme.TEXT_MID, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_case_sub)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var eq_btn := Button.new()
	eq_btn.text = "BU SİLAHA KUŞAN"
	eq_btn.custom_minimum_size = Vector2(180, 44)
	UITheme.style_button(eq_btn, Color(0.10, 0.42, 0.52, 0.92), UITheme.CYAN, Color(0.16, 0.52, 0.64, 0.98), 10, 14, Color.WHITE)
	eq_btn.pressed.connect(func():
		if not _case_skin_id.is_empty():
			ProfileData.buy_or_equip_skin(_inv_weapon, _case_skin_id)
			AudioManager.play_ui("ui_confirm")
			_refresh_inv_skins()
			_refresh_showcase_weapon()
		_case_overlay.visible = false
	)
	row.add_child(eq_btn)
	var ok_btn := Button.new()
	ok_btn.text = "KAPAT"
	ok_btn.custom_minimum_size = Vector2(110, 44)
	UITheme.style_button(ok_btn, Color(0.12, 0.16, 0.22, 0.8), UITheme.BORDER_GLASS, Color(0.18, 0.24, 0.34, 0.92), 10, 14)
	ok_btn.pressed.connect(func():
		AudioManager.play_ui("ui_click")
		_case_overlay.visible = false
	)
	row.add_child(ok_btn)

func _on_open_case() -> void:
	var res: Dictionary = ProfileData.open_skin_case(500)
	if not bool(res.get("ok", false)):
		AudioManager.play_ui("ui_error")
		return
	var sid: String = str(res["skin_id"])
	_case_skin_id = sid
	var sk: Dictionary = WeaponDB.get_skin(sid)
	var rar_map: Dictionary = {
		"COMMON": ["STANDART", Color("#94a3b8")],
		"RARE": ["NADİR", Color("#38bdf8")],
		"EPIC": ["EPİK", Color("#c084fc")],
		"LEGENDARY": ["EFSANEVİ", Color("#fbbf24")],
	}
	var rp: Array = rar_map.get(str(sk.get("rarity", "COMMON")), ["STANDART", Color("#94a3b8")])
	var r_col: Color = rp[1]
	_case_rar.text = str(rp[0]) + " KAPLAMA ÇIKTI!"
	_case_rar.add_theme_color_override("font_color", r_col)
	_case_swatch.color = sk["swatch"]
	_case_title.text = str(sk["name"])
	if bool(res["duplicate"]):
		_case_sub.text = "Zaten sahiptin  •  +%d CR iade edildi" % int(res["refund"])
	else:
		_case_sub.text = "Envanterine eklendi!"
	var sb: StyleBoxFlat = _case_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = r_col
	_case_overlay.visible = true
	_case_panel.scale = Vector2(0.82, 0.82)
	_case_panel.pivot_offset = Vector2(220, 170)
	var tw: Tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_case_panel, "scale", Vector2.ONE, 0.34)
	AudioManager.play_ui("ui_buy")
	_refresh_inv_skins()
	_refresh_profile_bar()

func _mk_enum_slider(lbl: String, options: Array, cur_idx: int, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UITheme.make_label(lbl, 13, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(150, 22)
	h.add_child(l)
	var max_idx: int = maxi(options.size() - 1, 0)
	var clamped_idx: int = clampi(cur_idx, 0, max_idx)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = float(max_idx)
	s.step = 1.0
	s.value = float(clamped_idx)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var val_lbl := UITheme.make_label(str(options[clamped_idx]), 12, UITheme.CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	val_lbl.custom_minimum_size = Vector2(64, 22)
	s.value_changed.connect(func(x: float):
		var i: int = clampi(int(round(x)), 0, max_idx)
		val_lbl.text = str(options[i])
		cb.call(i)
	)
	h.add_child(s)
	h.add_child(val_lbl)
	return h

func _mk_slider(lbl: String, mn: float, mx: float, step_v: float, cur: float, fmt: String, cb: Callable, disp_scale: float = 1.0) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UITheme.make_label(lbl, 13, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(150, 22)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step_v
	s.value = cur
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var val_lbl := UITheme.make_label(fmt % (cur * disp_scale), 12, UITheme.CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	val_lbl.custom_minimum_size = Vector2(64, 22)
	s.value_changed.connect(func(x: float):
		val_lbl.text = fmt % (x * disp_scale)
		cb.call(x)
	)
	h.add_child(s)
	h.add_child(val_lbl)
	return h

func _mk_toggle(lbl: String, cur: bool, cb: Callable) -> Control:
	var c := CheckButton.new()
	c.text = lbl
	c.button_pressed = cur
	c.add_theme_font_size_override("font_size", 13)
	c.add_theme_color_override("font_color", UITheme.TEXT_HI)
	c.toggled.connect(cb)
	return c

func _switch_tab(tab: String) -> void:
	_active_tab = tab
	AudioManager.play_ui("ui_click")
	_play_panel.visible = (tab == "play")
	_inv_panel.visible = (tab == "inv")
	_missions_panel.visible = (tab == "mis")
	_set_panel.visible = (tab == "set")
	for k in _tab_btns:
		var sel: bool = (str(k) == tab)
		UITheme.style_button(
			_tab_btns[k],
			Color(0.11, 0.32, 0.44, 0.80) if sel else Color(0.08, 0.12, 0.17, 0.42),
			UITheme.CYAN if sel else Color(1, 1, 1, 0.14),
			Color(0.16, 0.42, 0.54, 0.90),
			10, 13, Color.WHITE if sel else UITheme.TEXT_MID
		)
		var bar: ColorRect = _tab_lines[k]
		bar.visible = sel
	var active_p: PanelContainer = _play_panel if tab == "play" else (_inv_panel if tab == "inv" else (_missions_panel if tab == "mis" else _set_panel))
	if is_instance_valid(_panel_tween):
		_panel_tween.kill()
	active_p.modulate.a = 0.0
	active_p.offset_left = 4.0
	active_p.offset_right = 552.0
	_panel_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_panel_tween.tween_property(active_p, "modulate:a", 1.0, 0.22)
	_panel_tween.tween_property(active_p, "offset_left", 18.0, 0.22)
	_panel_tween.tween_property(active_p, "offset_right", 566.0, 0.22)
	if tab == "set" and is_instance_valid(_xhair_preview):
		_xhair_preview.queue_redraw()
	if tab == "mis":
		_refresh_missions()
	_refresh_showcase_weapon()

func _refresh_selection_styles() -> void:
	var mode_colors: Dictionary = {
		"5v5": Color("#3cd3e6"),
		"2v2": Color("#9f7aea"),
		"tdm": Color("#ff5c5c"),
	}
	var mode_names: Dictionary = {
		"5v5": "5v5 REKABETÇİ",
		"2v2": "2v2 WINGMAN",
		"tdm": "ÖLÜM MAÇI",
	}
	for k in _mode_btns:
		var mk: String = str(k)
		var sel: bool = (mk == ProfileData.selected_mode)
		var ac: Color = mode_colors.get(mk, UITheme.CYAN)
		UITheme.style_button(
			_mode_btns[k],
			Color(ac.r * 0.34, ac.g * 0.34, ac.b * 0.34, 0.90) if sel else Color(0.08, 0.11, 0.16, 0.62),
			ac if sel else Color(ac.r, ac.g, ac.b, 0.32),
			Color(ac.r * 0.44, ac.g * 0.44, ac.b * 0.44, 0.96),
			12, 13, Color.WHITE if sel else UITheme.TEXT_MID
		)
	var map_colors: Dictionary = {
		"dust2": Color("#ffab38"),
		"inferno": Color("#ff6b4a"),
		"vertigo": Color("#4aa8ff"),
	}
	var map_names: Dictionary = {
		"dust2": "DUST 2",
		"inferno": "INFERNO",
		"vertigo": "VERTIGO",
	}
	for k in _map_btns:
		var mp: String = str(k)
		var sel: bool = (mp == ProfileData.selected_map)
		var ac: Color = map_colors.get(mp, UITheme.AMBER)
		UITheme.style_button(
			_map_btns[k],
			Color(0.04, 0.06, 0.09, 0.72),
			ac if sel else Color(1, 1, 1, 0.18),
			Color(0.06, 0.09, 0.13, 0.80),
			12, 13, Color.WHITE
		)
		var badge: Control = _map_badges.get(mp)
		if is_instance_valid(badge):
			badge.visible = sel
	# Dynamically tint Hangar rim light & inner pedestal ring to match selected map theme!
	var theme_col: Color = map_colors.get(ProfileData.selected_map, UITheme.AMBER)
	if is_instance_valid(_rim_light):
		_rim_light.light_color = theme_col
	if is_instance_valid(_ring_in_mat):
		_ring_in_mat.albedo_color = theme_col
	if is_instance_valid(_summary_lbl):
		var mn: String = str(mode_names.get(ProfileData.selected_mode, "5v5 REKABETÇİ"))
		var mpn: String = str(map_names.get(ProfileData.selected_map, "DUST 2"))
		_summary_lbl.text = "%s  •  %s" % [mn, mpn]

func _refresh_profile_bar() -> void:
	if is_instance_valid(_rank_lbl):
		var rinfo: Dictionary = ProfileData.get_rank_info()
		_rank_lbl.text = str(rinfo["name"])
		_rank_lbl.add_theme_color_override("font_color", rinfo["color"])
	if is_instance_valid(_credits_lbl):
		_credits_lbl.text = "%d CR" % ProfileData.credits
	if is_instance_valid(_stats_lbl):
		_stats_lbl.text = "%d KİLL  •  %d HS" % [ProfileData.total_kills, ProfileData.total_headshots]
	if is_instance_valid(_mission_badge):
		var uncl: int = ProfileData.get_unclaimed_mission_count()
		_mission_badge.text = str(uncl) if uncl > 0 else ""
		var parent_p := _mission_badge.get_parent() as Control
		if is_instance_valid(parent_p):
			parent_p.visible = uncl > 0
