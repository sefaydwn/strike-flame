extends Node3D
## Modern CS2 Panorama / Standoff 2 frosted-glass Main Menu for STRIKE FLAME.
## Full-width glass top nav bar, floating blurred glass cards, live 3D operator
## showcase holding the equipped weapon GLB (touch-rotatable), glowing CTA button.

var _stage: Node3D
var _operator_pivot: Node3D
var _weapon_slot: Node3D
var _cam: Camera3D
var _dragging: bool = false
var _last_x: float = 0.0
var _target_yaw: float = -0.32
var _current_yaw: float = -0.32

var _ui: Control
var _play_panel: PanelContainer
var _inv_panel: PanelContainer
var _set_panel: PanelContainer
var _play_cta: Button
var _credits_lbl: Label
var _stats_lbl: Label
var _rank_lbl: Label
var _mode_btns: Dictionary = {}
var _map_btns: Dictionary = {}
var _tab_btns: Dictionary = {}
var _inv_wpn_btns: Dictionary = {}
var _inv_weapon: String = "ak47"
var _inv_skin_grid: GridContainer
var _inv_wpn_lbl: Label
var _inv_dmg_bar: ProgressBar
var _inv_rpm_bar: ProgressBar
var _inv_mag_bar: ProgressBar
var _active_tab: String = "play"
var _panel_tween: Tween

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
	env.background_color = Color("#070c13")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#1e3144")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.08
	env.fog_enabled = true
	env.fog_light_color = Color("#0b1622")
	env.fog_density = 0.036
	we.environment = env
	add_child(we)

	_cam = Camera3D.new()
	_cam.position = Vector3(-0.38, 1.36, 3.68)
	_cam.fov = 40.0
	add_child(_cam)
	_cam.look_at(Vector3(0.22, 1.06, 0.0), Vector3.UP)

	_stage = Node3D.new()
	add_child(_stage)

	# Concrete hangar floor with subtle metallic sheen
	var floor_m := StandardMaterial3D.new()
	floor_m.albedo_color = Color("#141d26")
	floor_m.roughness = 0.52
	floor_m.metallic = 0.30
	floor_m.uv1_triplanar = true
	floor_m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	if ResourceLoader.exists("res://assets/textures/concrete_floor_albedo.jpg"):
		floor_m.albedo_texture = ResourceLoader.load("res://assets/textures/concrete_floor_albedo.jpg")
	if ResourceLoader.exists("res://assets/textures/concrete_floor_normal.jpg"):
		floor_m.normal_enabled = true
		floor_m.normal_texture = ResourceLoader.load("res://assets/textures/concrete_floor_normal.jpg")
	_add_mesh_box(Vector3(0, -0.05, 0), Vector3(26, 0.1, 26), floor_m)

	# Glowing hexagonal showcase pedestal under operator
	var ped_m := StandardMaterial3D.new()
	ped_m.albedo_color = Color("#101923")
	ped_m.metallic = 0.78
	ped_m.roughness = 0.26
	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.06
	cyl.bottom_radius = 1.26
	cyl.height = 0.16
	cyl.radial_segments = 6
	ped.mesh = cyl
	ped.material_override = ped_m
	ped.position = Vector3(0.72, 0.08, 0.0)
	_stage.add_child(ped)

	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 1.09
	rm.bottom_radius = 1.09
	rm.height = 0.025
	rm.radial_segments = 6
	ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color("#3cd3e6")
	ring.material_override = rmat
	ring.position = Vector3(0.72, 0.165, 0.0)
	_stage.add_child(ring)

	# Hangar back structural pillars & accent light strips
	var wall_m := StandardMaterial3D.new()
	wall_m.albedo_color = Color("#0c141d")
	wall_m.roughness = 0.80
	_add_mesh_box(Vector3(0, 3.2, -5.8), Vector3(22, 6.8, 0.4), wall_m)
	for px in [-5.0, -2.0, 1.0, 4.0]:
		_add_mesh_box(Vector3(px, 3.2, -5.3), Vector3(0.45, 6.8, 0.65), ped_m)
	var strip_c := StandardMaterial3D.new()
	strip_c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip_c.albedo_color = Color("#3cd3e6")
	_add_mesh_box(Vector3(-2.6, 2.7, -5.5), Vector3(0.08, 3.8, 0.08), strip_c)
	_add_mesh_box(Vector3(-0.2, 2.2, -5.5), Vector3(0.05, 2.2, 0.05), strip_c)
	var strip_a := StandardMaterial3D.new()
	strip_a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip_a.albedo_color = Color("#ff9b2f")
	_add_mesh_box(Vector3(3.1, 2.5, -5.5), Vector3(0.09, 3.8, 0.09), strip_a)

	# Cinematic 3-point hangar lighting (cyan key + warm amber rim + soft front fill)
	var key := OmniLight3D.new()
	key.position = Vector3(-1.3, 2.8, 2.3)
	key.light_color = Color("#74e4f4")
	key.light_energy = 4.4
	key.omni_range = 13.0
	add_child(key)

	var rim := OmniLight3D.new()
	rim.position = Vector3(2.5, 2.4, -1.7)
	rim.light_color = Color("#ffab44")
	rim.light_energy = 5.6
	rim.omni_range = 13.0
	add_child(rim)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-28, -22, 0)
	fill.light_color = Color("#d8ebff")
	fill.light_energy = 0.85
	fill.shadow_enabled = true
	add_child(fill)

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
	_operator_pivot.position = Vector3(0.72, 0.16, 0.0)
	add_child(_operator_pivot)

	var op_path: String = "res://assets/characters/alpha_swat.glb"
	if ResourceLoader.exists(op_path):
		var inst := (ResourceLoader.load(op_path) as PackedScene).instantiate() as Node3D
		if inst:
			inst.scale = Vector3.ONE * 0.96
			# Pose arms relative to bone rest rotation so limbs stay naturally oriented
			for sk in inst.find_children("*", "Skeleton3D", true, false):
				var skel := sk as Skeleton3D
				var ur: int = skel.find_bone("UpperArm.R")
				var ul: int = skel.find_bone("UpperArm.L")
				if ur >= 0:
					var rest_r: Quaternion = skel.get_bone_rest(ur).basis.get_rotation_quaternion()
					skel.set_bone_pose_rotation(ur, rest_r * Quaternion.from_euler(Vector3(-0.35, 0.05, 0.0)))
				if ul >= 0:
					var rest_l: Quaternion = skel.get_bone_rest(ul).basis.get_rotation_quaternion()
					skel.set_bone_pose_rotation(ul, rest_l * Quaternion.from_euler(Vector3(-0.30, 0.16, 0.0)))
			for mi in inst.find_children("*", "MeshInstance3D", true, false):
				var mesh_i := mi as MeshInstance3D
				if mesh_i.mesh == null:
					continue
				for si in range(mesh_i.mesh.get_surface_count()):
					var src := mesh_i.mesh.surface_get_material(si)
					if src and src.resource_name.to_lower().contains("visor"):
						var vm := StandardMaterial3D.new()
						vm.albedo_color = Color("#3cd3e6")
						vm.emission_enabled = true
						vm.emission = Color("#3cd3e6")
						vm.emission_energy_multiplier = 1.65
						vm.roughness = 0.12
						vm.metallic = 0.85
						mesh_i.set_surface_override_material(si, vm)
			_operator_pivot.add_child(inst)

	_weapon_slot = Node3D.new()
	_weapon_slot.position = Vector3(-0.22, 1.24, 0.36)
	_weapon_slot.rotation_degrees = Vector3(6.0, 172.0, -8.0)
	_operator_pivot.add_child(_weapon_slot)
	_refresh_showcase_weapon()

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
	var skin: Dictionary = WeaponDB.get_skin(s_id)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var nm: String = m.name.to_lower()
		if nm.contains("hand") or nm.contains("finger") or nm.contains("wrist") or nm.contains("forearm") or nm.contains("thumb"):
			m.visible = false
			continue
		if s_id != "default" and m.mesh != null:
			var is_body: bool = nm.contains("receiver") or nm.contains("dustcover") or nm.contains("handguard") or nm.contains("stock") or nm.contains("chassis") or nm.contains("frame") or nm.contains("slide") or nm.contains("blade")
			var is_acc: bool = nm.contains("mag") or nm.contains("suppressor") or nm.contains("grip") or nm.contains("scope")
			for si in range(m.mesh.get_surface_count()):
				var src := m.mesh.surface_get_material(si)
				var mat := (src.duplicate() as StandardMaterial3D) if (src is StandardMaterial3D) else StandardMaterial3D.new()
				if is_body:
					mat.albedo_color = skin.get("tint", mat.albedo_color)
					if float(skin.get("metallic", -1.0)) >= 0.0:
						mat.metallic = float(skin.get("metallic"))
					if float(skin.get("roughness", -1.0)) >= 0.0:
						mat.roughness = float(skin.get("roughness"))
				elif is_acc:
					mat.albedo_color = mat.albedo_color.lerp(skin.get("accent", mat.albedo_color), 0.72)
				m.set_surface_override_material(si, mat)
	inst.scale = Vector3.ONE * (1.28 if wid != "knife" else 1.55)
	_weapon_slot.add_child(inst)

func _input(event: InputEvent) -> void:
	var half_x: float = get_viewport().get_visible_rect().size.x * 0.44
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.position.x > half_x:
			_dragging = event.pressed
			_last_x = event.position.x
	elif event is InputEventMouseMotion and _dragging:
		_target_yaw += (event.position.x - _last_x) * 0.008
		_last_x = event.position.x
	elif event is InputEventScreenDrag and event.position.x > half_x:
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

	# Full-width frosted-glass Top Navigation Bar (CS2 Panorama / Standoff 2)
	var topbar := PanelContainer.new()
	topbar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	topbar.offset_left = 18
	topbar.offset_top = 14
	topbar.offset_right = -18
	topbar.offset_bottom = 78
	UITheme.apply_glass_panel(topbar, Color(0.04, 0.068, 0.105, 0.58), Color(0.84, 0.93, 1.0, 0.22), 16, 1, 10, 1.5, 0.06)
	_ui.add_child(topbar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 18)
	th.alignment = BoxContainer.ALIGNMENT_CENTER
	topbar.add_child(th)

	# Brand logo left
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	var logo := TextureRect.new()
	logo.texture = UITheme.load_icon("brand_mark")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(42, 42)
	hdr.add_child(logo)
	var title_col := VBoxContainer.new()
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_col.add_theme_constant_override("separation", -2)
	title_col.add_child(UITheme.make_label("STRIKE FLAME", 22, Color.WHITE))
	title_col.add_child(UITheme.make_label("TAKTİKSEL MOBİL FPS", 10, UITheme.CYAN))
	hdr.add_child(title_col)
	th.add_child(hdr)

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp_l)

	# Center glass navigation pills
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	th.add_child(nav)
	for entry in [["play", "OYNA"], ["inv", "ENVANTER"], ["set", "AYARLAR"]]:
		var tab_key: String = str(entry[0])
		var tab_lbl: String = str(entry[1])
		var b := Button.new()
		b.text = tab_lbl
		b.custom_minimum_size = Vector2(126, 40)
		b.pressed.connect(func(): _switch_tab(tab_key))
		nav.add_child(b)
		_tab_btns[tab_key] = b

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp_r)

	# Right profile / credits glass pill
	var prof_bar := PanelContainer.new()
	UITheme.apply_glass_panel(prof_bar, Color(0.08, 0.11, 0.15, 0.50), Color(1.0, 0.67, 0.22, 0.48), 11, 1, 8, 2.2, 0.08)
	th.add_child(prof_bar)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 12)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	prof_bar.add_child(ph)
	_rank_lbl = UITheme.make_label("ÇAYLAK", 11, UITheme.CYAN)
	_credits_lbl = UITheme.make_label("2,500 CR", 15, UITheme.AMBER)
	_stats_lbl = UITheme.make_label("0 KİLL • 0 HS", 12, UITheme.TEXT_MID)
	ph.add_child(_rank_lbl)
	ph.add_child(_credits_lbl)
	ph.add_child(_stats_lbl)

	# Floating left glass panels (clear breathing room, real frosted blur)
	_play_panel = _build_play_panel()
	_inv_panel = _build_inv_panel()
	_set_panel = _build_set_panel()
	_ui.add_child(_play_panel)
	_ui.add_child(_inv_panel)
	_ui.add_child(_set_panel)

	# Big glowing primary CTA button anchored bottom-right under the operator
	_play_cta = Button.new()
	_play_cta.text = "MAÇA BAŞLA  ▸"
	_play_cta.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_play_cta.offset_left = -316
	_play_cta.offset_top = -102
	_play_cta.offset_right = -26
	_play_cta.offset_bottom = -32
	UITheme.style_button(_play_cta, Color(0.90, 0.52, 0.10, 0.94), Color("#ffe09e"), Color(1.0, 0.62, 0.16, 1.0), 16, 22, Color("#081018"))
	_play_cta.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	)
	_ui.add_child(_play_cta)

	# Subtle operator drag hint above bottom-right CTA
	var hint := UITheme.make_label("OPERATÖRÜ DÖNDÜRMEK İÇİN KAYDIRIN", 10, Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -346
	hint.offset_top = -28
	hint.offset_right = -16
	hint.offset_bottom = -8
	_ui.add_child(hint)

	_switch_tab("play")

func _build_play_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.position = Vector2(22, 98)
	p.size = Vector2(448, 468)
	UITheme.apply_glass_panel(p, Color(0.045, 0.075, 0.115, 0.54), UITheme.BORDER_GLASS, 18, 1, 18, 1.5, 0.06)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)

	v.add_child(UITheme.make_label("OYUN MODU", 12, UITheme.CYAN))
	var mg := VBoxContainer.new()
	mg.add_theme_constant_override("separation", 8)
	v.add_child(mg)
	for item in [
		["5v5", "5v5 REKABETÇİ   •   Bomba İmha & Ekonomi"],
		["2v2", "2v2 WINGMAN   •   Hızlı Taktiksel Düello"],
		["tdm", "ÖLÜM MAÇI   •   İlk 30 Skor Kazanır"],
	]:
		var b := Button.new()
		b.text = str(item[1])
		b.custom_minimum_size = Vector2(0, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mid: String = str(item[0])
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
	sep.color = Color(1, 1, 1, 0.10)
	v.add_child(sep)

	v.add_child(UITheme.make_label("HARİTA SEÇİMİ", 12, UITheme.CYAN))
	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 8)
	v.add_child(map_row)
	for item in [
		["dust2", "DUST 2\nÇöl & Mid"],
		["inferno", "INFERNO\nKöy & Muz"],
		["vertigo", "VERTIGO\nGökdelen"],
	]:
		var b := Button.new()
		b.text = str(item[1])
		b.custom_minimum_size = Vector2(128, 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mp: String = str(item[0])
		b.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			ProfileData.selected_map = mp
			ProfileData.save_profile()
			_refresh_selection_styles()
		)
		map_row.add_child(b)
		_map_btns[mp] = b

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var tip := UITheme.make_label("İPUCU: Envanterden silah kaplaması kuşanıp operatörde canlı önizleyebilirsin.", 11, UITheme.TEXT_DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tip)
	return p

func _build_inv_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.position = Vector2(22, 98)
	p.size = Vector2(468, 540)
	UITheme.apply_glass_panel(p, Color(0.045, 0.075, 0.115, 0.48), UITheme.BORDER_GLASS, 18, 1, 18, 1.5, 0.06)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)

	v.add_child(UITheme.make_label("SİLAH SEÇ (CANLI 3D ÖNİZLEME)", 12, UITheme.CYAN))
	var w_grid := GridContainer.new()
	w_grid.columns = 3
	w_grid.add_theme_constant_override("h_separation", 8)
	w_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(w_grid)
	for wid in ["ak47", "m4a1_s", "m4a4", "awp", "desert_eagle", "mp9", "nova", "usp_s", "knife"]:
		var cw: String = str(wid)
		var w: Dictionary = WeaponDB.get_weapon(cw)
		var b := Button.new()
		b.text = str(w["name"])
		b.custom_minimum_size = Vector2(138, 38)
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

	# Live weapon stat preview bars
	var stat_box := VBoxContainer.new()
	stat_box.add_theme_constant_override("separation", 4)
	v.add_child(stat_box)
	_inv_dmg_bar = _mk_stat_row(stat_box, "HASAR", 115.0, UITheme.RED)
	_inv_rpm_bar = _mk_stat_row(stat_box, "ATIŞ HIZI", 900.0, UITheme.AMBER)
	_inv_mag_bar = _mk_stat_row(stat_box, "ŞARJÖR", 35.0, UITheme.CYAN)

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
			Color(0.10, 0.28, 0.36, 0.72) if sel else Color(0.08, 0.12, 0.17, 0.48),
			UITheme.CYAN if sel else UITheme.BORDER_GLASS,
			Color(0.15, 0.36, 0.46, 0.86),
			9, 12, Color.WHITE if sel else UITheme.TEXT_MID
		)

func _mk_stat_row(parent: VBoxContainer, title: String, max_val: float, col: Color) -> ProgressBar:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UITheme.make_label(title, 10, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(72, 14)
	h.add_child(l)
	var pb := ProgressBar.new()
	pb.max_value = max_val
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.custom_minimum_size = Vector2(0, 7)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	h.add_child(pb)
	parent.add_child(h)
	return pb

func _refresh_inv_skins() -> void:
	if not is_instance_valid(_inv_skin_grid):
		return
	for c in _inv_skin_grid.get_children():
		c.queue_free()
	var w: Dictionary = WeaponDB.get_weapon(_inv_weapon)
	if is_instance_valid(_inv_dmg_bar):
		_inv_dmg_bar.value = float(w.get("damage", 0))
	if is_instance_valid(_inv_rpm_bar):
		_inv_rpm_bar.value = float(w.get("rpm", 0))
	if is_instance_valid(_inv_mag_bar):
		_inv_mag_bar.value = float(w.get("mag", 0))
	_inv_wpn_lbl.text = "%s KAPLAMALARI" % str(w.get("name", _inv_weapon)).to_upper()
	var eq: String = ProfileData.get_equipped_skin(_inv_weapon)
	for sid in WeaponDB.SKINS:
		var csid: String = str(sid)
		var sk: Dictionary = WeaponDB.get_skin(csid)
		var unlocked: bool = ProfileData.is_skin_unlocked(csid)
		var equipped: bool = (eq == csid)
		var sw: Color = sk["swatch"]
		var b := Button.new()
		b.custom_minimum_size = Vector2(204, 62)
		var lbl: String = "%s\n%s" % [str(sk["name"]), ("KUŞANILDI ✓" if equipped else ("KUŞAN" if unlocked else "%d CR" % int(sk["price"])))]
		b.text = lbl
		var border: Color = UITheme.GREEN if equipped else (sw if unlocked else Color(1, 1, 1, 0.16))
		UITheme.style_button(b, Color(sw, 0.20), border, Color(sw, 0.38), 10, 12)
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
	p.position = Vector2(22, 98)
	p.size = Vector2(468, 540)
	UITheme.apply_glass_panel(p, Color(0.045, 0.075, 0.115, 0.48), UITheme.BORDER_GLASS, 18, 1, 18, 2.8, 0.10)
	var sc := ScrollContainer.new()
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)

	v.add_child(UITheme.make_label("KONTROL & NİŞAN", 12, UITheme.CYAN))
	v.add_child(_mk_slider("Bakış Hızı", 0.3, 2.5, GameSettings.look_sensitivity, func(x: float): GameSettings.look_sensitivity = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Dürbün Hızı", 0.2, 1.5, GameSettings.scope_sensitivity, func(x: float): GameSettings.scope_sensitivity = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Görüş Açısı (FOV)", 70.0, 102.0, GameSettings.fov, func(x: float): GameSettings.fov = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Nişan Yardımı (Aim Assist)", GameSettings.aim_assist, func(x: bool): GameSettings.aim_assist = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Jiroskop Nişan", GameSettings.gyro_enabled, func(x: bool): GameSettings.gyro_enabled = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Ateşten Kaydırarak Nişan", GameSettings.fire_drag_aim, func(x: bool): GameSettings.fire_drag_aim = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Sol El Düzeni", GameSettings.left_handed, func(x: bool): GameSettings.left_handed = x; GameSettings.save_settings()))

	v.add_child(UITheme.make_label("NİŞANGAH", 12, UITheme.CYAN))
	v.add_child(_mk_slider("Boyut", 3.0, 16.0, GameSettings.crosshair_size, func(x: float): GameSettings.crosshair_size = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Aralık", 1.0, 12.0, GameSettings.crosshair_gap, func(x: float): GameSettings.crosshair_gap = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Merkez Nokta", GameSettings.crosshair_dot, func(x: bool): GameSettings.crosshair_dot = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Dinamik Hareket", GameSettings.crosshair_dynamic, func(x: bool): GameSettings.crosshair_dynamic = x; GameSettings.save_settings()))

	v.add_child(UITheme.make_label("SES & BOT ZORLUĞU", 12, UITheme.CYAN))
	v.add_child(_mk_slider("Ana Ses", 0.0, 1.0, GameSettings.master_volume, func(x: float): GameSettings.master_volume = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Bot Zorluğu (0-2)", 0.0, 2.0, float(GameSettings.bot_difficulty), func(x: float): GameSettings.bot_difficulty = int(round(x)); GameSettings.save_settings()))
	return p

func _mk_slider(lbl: String, mn: float, mx: float, cur: float, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	var l := UITheme.make_label(lbl, 13, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(154, 22)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = 1.0 if mx == 2.0 else 0.05
	s.value = cur
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(cb)
	h.add_child(s)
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
	_set_panel.visible = (tab == "set")
	for k in _tab_btns:
		var sel: bool = (str(k) == tab)
		UITheme.style_button(
			_tab_btns[k],
			Color(0.11, 0.34, 0.44, 0.78) if sel else Color(0.08, 0.12, 0.17, 0.36),
			UITheme.CYAN if sel else Color(1, 1, 1, 0.14),
			Color(0.16, 0.42, 0.54, 0.88),
			11, 14, Color.WHITE if sel else UITheme.TEXT_MID
		)
	var active_p: PanelContainer = _play_panel if tab == "play" else (_inv_panel if tab == "inv" else _set_panel)
	if is_instance_valid(_panel_tween):
		_panel_tween.kill()
	active_p.modulate.a = 0.0
	active_p.position.x = 6.0
	_panel_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_panel_tween.tween_property(active_p, "modulate:a", 1.0, 0.22)
	_panel_tween.tween_property(active_p, "position:x", 22.0, 0.22)
	_refresh_showcase_weapon()

func _refresh_selection_styles() -> void:
	var mode_colors: Dictionary = {
		"5v5": Color("#3cd3e6"),
		"2v2": Color("#9f7aea"),
		"tdm": Color("#ff5c5c"),
	}
	for k in _mode_btns:
		var mk: String = str(k)
		var sel: bool = (mk == ProfileData.selected_mode)
		var ac: Color = mode_colors.get(mk, UITheme.CYAN)
		UITheme.style_button(
			_mode_btns[k],
			Color(ac.r * 0.34, ac.g * 0.34, ac.b * 0.34, 0.88) if sel else Color(0.08, 0.11, 0.16, 0.56),
			ac if sel else Color(ac.r, ac.g, ac.b, 0.30),
			Color(ac.r * 0.44, ac.g * 0.44, ac.b * 0.44, 0.94),
			14, 14, Color.WHITE if sel else UITheme.TEXT_MID
		)
	var map_colors: Dictionary = {
		"dust2": Color("#ffab38"),
		"inferno": Color("#ff6b4a"),
		"vertigo": Color("#4aa8ff"),
	}
	for k in _map_btns:
		var mp: String = str(k)
		var sel: bool = (mp == ProfileData.selected_map)
		var ac: Color = map_colors.get(mp, UITheme.AMBER)
		UITheme.style_button(
			_map_btns[k],
			Color(ac.r * 0.36, ac.g * 0.30, ac.b * 0.22, 0.90) if sel else Color(0.08, 0.11, 0.16, 0.56),
			ac if sel else Color(ac.r, ac.g, ac.b, 0.32),
			Color(ac.r * 0.48, ac.g * 0.40, ac.b * 0.28, 0.96),
			14, 13, Color.WHITE if sel else UITheme.TEXT_MID
		)

func _refresh_profile_bar() -> void:
	if is_instance_valid(_rank_lbl):
		var k: int = ProfileData.total_kills
		if k >= 100:
			_rank_lbl.text = "EFSANE"
			_rank_lbl.add_theme_color_override("font_color", UITheme.AMBER)
		elif k >= 40:
			_rank_lbl.text = "ALTIN"
			_rank_lbl.add_theme_color_override("font_color", Color("#ffd166"))
		elif k >= 15:
			_rank_lbl.text = "GÜMÜŞ"
			_rank_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
		else:
			_rank_lbl.text = "ÇAYLAK"
			_rank_lbl.add_theme_color_override("font_color", UITheme.CYAN)
	if is_instance_valid(_credits_lbl):
		_credits_lbl.text = "%d CR" % ProfileData.credits
	if is_instance_valid(_stats_lbl):
		_stats_lbl.text = "%d KİLL  •  %d HS" % [ProfileData.total_kills, ProfileData.total_headshots]
