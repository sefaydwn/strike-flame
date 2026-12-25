extends Node3D
## LIVE 3D Tactical Hangar Main Menu for STRIKE FLAME.
## Features the real Quaternius SWAT operator GLB holding the player's currently
## equipped skinned Blender weapon GLB, touch-rotatable, framed with cinematic
## teal key + warm amber rim lighting, sleek Play / Inventory / Settings navigation.

var _stage: Node3D
var _operator_pivot: Node3D
var _weapon_slot: Node3D
var _cam: Camera3D
var _dragging := false
var _last_x := 0.0
var _target_yaw := -0.32
var _current_yaw := -0.32

var _ui: Control
var _play_panel: PanelContainer
var _inv_panel: PanelContainer
var _set_panel: PanelContainer
var _credits_lbl: Label
var _stats_lbl: Label
var _mode_btns := {}
var _map_btns := {}
var _inv_weapon := "ak47"
var _inv_skin_grid: GridContainer
var _inv_wpn_lbl: Label
var _active_tab := "play"

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_3d_hangar()
	_build_operator_showcase()
	_build_ui()
	_refresh_selection_styles()
	_refresh_profile_bar()

func _build_3d_hangar() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#080d14")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#243647")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("#0d1824")
	env.fog_density = 0.032
	we.environment = env
	add_child(we)

	_cam = Camera3D.new()
	_cam.position = Vector3(-0.35, 1.38, 3.65)
	_cam.fov = 42.0
	add_child(_cam)
	_cam.look_at(Vector3(0.15, 1.08, 0.0), Vector3.UP)

	_stage = Node3D.new()
	add_child(_stage)

	# Concrete hangar floor with subtle metallic sheen
	var floor_m := StandardMaterial3D.new()
	floor_m.albedo_color = Color("#18212b")
	floor_m.roughness = 0.58
	floor_m.metallic = 0.25
	floor_m.uv1_triplanar = true
	floor_m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	if ResourceLoader.exists("res://assets/textures/concrete_floor_albedo.jpg"):
		floor_m.albedo_texture = ResourceLoader.load("res://assets/textures/concrete_floor_albedo.jpg")
	if ResourceLoader.exists("res://assets/textures/concrete_floor_normal.jpg"):
		floor_m.normal_enabled = true
		floor_m.normal_texture = ResourceLoader.load("res://assets/textures/concrete_floor_normal.jpg")
	_add_mesh_box(Vector3(0, -0.05, 0), Vector3(24, 0.1, 24), floor_m)

	# Glowing hexagonal showcase pedestal under operator
	var ped_m := StandardMaterial3D.new()
	ped_m.albedo_color = Color("#121b24")
	ped_m.metallic = 0.72
	ped_m.roughness = 0.30
	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.05
	cyl.bottom_radius = 1.22
	cyl.height = 0.16
	cyl.radial_segments = 6
	ped.mesh = cyl
	ped.material_override = ped_m
	ped.position = Vector3(0.68, 0.08, 0.0)
	_stage.add_child(ped)

	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 1.08
	rm.bottom_radius = 1.08
	rm.height = 0.025
	rm.radial_segments = 6
	ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color("#3cd3e6")
	ring.material_override = rmat
	ring.position = Vector3(0.68, 0.165, 0.0)
	_stage.add_child(ring)

	# Hangar back structural pillars & light strips
	var wall_m := StandardMaterial3D.new()
	wall_m.albedo_color = Color("#101821")
	wall_m.roughness = 0.78
	_add_mesh_box(Vector3(0, 3.2, -5.8), Vector3(20, 6.8, 0.4), wall_m)
	for px in [-5.0, -2.0, 1.0, 4.0]:
		_add_mesh_box(Vector3(px, 3.2, -5.3), Vector3(0.45, 6.8, 0.65), ped_m)
	var strip_c := StandardMaterial3D.new()
	strip_c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip_c.albedo_color = Color("#3cd3e6")
	_add_mesh_box(Vector3(-2.4, 2.7, -5.5), Vector3(0.08, 3.6, 0.08), strip_c)
	var strip_a := StandardMaterial3D.new()
	strip_a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip_a.albedo_color = Color("#ff9b2f")
	_add_mesh_box(Vector3(3.2, 2.5, -5.5), Vector3(0.08, 3.6, 0.08), strip_a)

	# Dramatic 3-point hangar lighting (cyan key + warm amber rim + soft front fill!)
	var key := OmniLight3D.new()
	key.position = Vector3(-1.4, 2.8, 2.2)
	key.light_color = Color("#70e1f2")
	key.light_energy = 4.2
	key.omni_range = 12.0
	add_child(key)

	var rim := OmniLight3D.new()
	rim.position = Vector3(2.4, 2.4, -1.8)
	rim.light_color = Color("#ffab44")
	rim.light_energy = 5.4
	rim.omni_range = 12.0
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
	_operator_pivot.position = Vector3(0.68, 0.16, 0.0)
	add_child(_operator_pivot)

	var op_path := "res://assets/characters/alpha_swat.glb"
	if ResourceLoader.exists(op_path):
		var inst := (ResourceLoader.load(op_path) as PackedScene).instantiate() as Node3D
		if inst:
			inst.scale = Vector3.ONE * 0.96
			# Pose arms to hold rifle confidently!
			for sk in inst.find_children("*", "Skeleton3D", true, false):
				var skel := sk as Skeleton3D
				var ur := skel.find_bone("UpperArm.R")
				var ul := skel.find_bone("UpperArm.L")
				if ur >= 0:
					skel.set_bone_pose_rotation(ur, Quaternion.from_euler(Vector3(-1.12, 0.08, -0.22)))
				if ul >= 0:
					skel.set_bone_pose_rotation(ul, Quaternion.from_euler(Vector3(-1.02, 0.34, 0.28)))
			for mi in inst.find_children("*", "MeshInstance3D", true, false):
				var mesh_i := mi as MeshInstance3D
				if mesh_i.mesh == null: continue
				for si in range(mesh_i.mesh.get_surface_count()):
					var src := mesh_i.mesh.surface_get_material(si)
					if src and src.resource_name.to_lower().contains("visor"):
						var vm := StandardMaterial3D.new()
						vm.albedo_color = Color("#3cd3e6")
						vm.emission_enabled = true
						vm.emission = Color("#3cd3e6")
						vm.emission_energy_multiplier = 1.6
						vm.roughness = 0.12
						vm.metallic = 0.85
						mesh_i.set_surface_override_material(si, vm)
			_operator_pivot.add_child(inst)

	_weapon_slot = Node3D.new()
	_weapon_slot.position = Vector3(-0.24, 1.24, 0.36)
	_weapon_slot.rotation_degrees = Vector3(6.0, 172.0, -8.0)
	_operator_pivot.add_child(_weapon_slot)
	_refresh_showcase_weapon()

func _refresh_showcase_weapon() -> void:
	for c in _weapon_slot.get_children():
		c.queue_free()
	var wid := _inv_weapon if _active_tab == "inv" else ProfileData.showcase_weapon
	var w := WeaponDB.get_weapon(wid)
	var path := str(w.get("model", ""))
	if not ResourceLoader.exists(path):
		return
	var inst := (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
	if inst == null:
		return
	var s_id := ProfileData.get_equipped_skin(wid)
	var skin := WeaponDB.get_skin(s_id)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var nm := m.name.to_lower()
		if nm.contains("hand") or nm.contains("finger") or nm.contains("wrist") or nm.contains("forearm") or nm.contains("thumb"):
			m.visible = false
			continue
		if s_id != "default" and m.mesh != null:
			var is_body := nm.contains("receiver") or nm.contains("dustcover") or nm.contains("handguard") or nm.contains("stock") or nm.contains("chassis") or nm.contains("frame") or nm.contains("slide") or nm.contains("blade")
			var is_acc := nm.contains("mag") or nm.contains("suppressor") or nm.contains("grip") or nm.contains("scope")
			for si in range(m.mesh.get_surface_count()):
				var src := m.mesh.surface_get_material(si)
				var mat := (src.duplicate() as StandardMaterial3D) if (src is StandardMaterial3D) else StandardMaterial3D.new()
				if is_body:
					mat.albedo_color = skin.get("tint", mat.albedo_color)
					if float(skin.get("metallic", -1.0)) >= 0.0: mat.metallic = float(skin.get("metallic"))
					if float(skin.get("roughness", -1.0)) >= 0.0: mat.roughness = float(skin.get("roughness"))
				elif is_acc:
					mat.albedo_color = mat.albedo_color.lerp(skin.get("accent", mat.albedo_color), 0.72)
				m.set_surface_override_material(si, mat)
	inst.scale = Vector3.ONE * (1.28 if wid != "knife" else 1.55)
	_weapon_slot.add_child(inst)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.position.x > get_viewport().get_visible_rect().size.x * 0.45:
			_dragging = event.pressed
			_last_x = event.position.x
	elif event is InputEventMouseMotion and _dragging:
		_target_yaw += (event.position.x - _last_x) * 0.008
		_last_x = event.position.x
	elif event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.45:
		_target_yaw += event.relative.x * 0.009

func _process(delta: float) -> void:
	_current_yaw = lerpf(_current_yaw, _target_yaw, 1.0 - exp(-8.0 * delta))
	if is_instance_valid(_operator_pivot):
		var breath := sin(Time.get_ticks_msec() * 0.0018) * 0.014
		_operator_pivot.rotation.y = _current_yaw + sin(Time.get_ticks_msec() * 0.0005) * 0.04
		_operator_pivot.position.y = 0.16 + breath

func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_ui)

	# Left sidebar gradient backing
	var side := ColorRect.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	side.custom_minimum_size = Vector2(490, 0)
	side.size = Vector2(490, 720)
	side.color = Color(0.025, 0.042, 0.064, 0.68)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(side)

	# Brand header
	var hdr := HBoxContainer.new()
	hdr.position = Vector2(28, 22)
	hdr.size = Vector2(430, 64)
	hdr.add_theme_constant_override("separation", 12)
	_ui.add_child(hdr)
	var logo := TextureRect.new()
	logo.texture = UITheme.load_icon("brand_mark")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(54, 54)
	hdr.add_child(logo)
	var title_col := VBoxContainer.new()
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	var t1 := UITheme.make_label("STRIKE FLAME", 30, Color.WHITE)
	var t2 := UITheme.make_label("TAKTİKSEL MOBİL FPS", 11, UITheme.CYAN)
	title_col.add_child(t1)
	title_col.add_child(t2)
	hdr.add_child(title_col)

	# Top-right credits & stats badge
	var prof_bar := PanelContainer.new()
	prof_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	prof_bar.position = Vector2(-330, 22)
	prof_bar.size = Vector2(304, 48)
	prof_bar.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_GLASS, UITheme.AMBER, 10, 1, 8))
	_ui.add_child(prof_bar)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 14)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	prof_bar.add_child(ph)
	_credits_lbl = UITheme.make_label("2,500 CR", 16, UITheme.AMBER)
	_stats_lbl = UITheme.make_label("0 KİLL  •  0 HS", 13, UITheme.TEXT_MID)
	ph.add_child(_credits_lbl)
	ph.add_child(_stats_lbl)

	# Hint bottom-right under operator
	var hint := UITheme.make_label("OPERATÖRÜ DÖNDÜRMEK İÇİN KAYDIRIN", 11, Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position = Vector2(-460, -34)
	hint.size = Vector2(360, 22)
	_ui.add_child(hint)

	# Navigation tabs
	var nav := HBoxContainer.new()
	nav.position = Vector2(28, 98)
	nav.size = Vector2(430, 42)
	nav.add_theme_constant_override("separation", 8)
	_ui.add_child(nav)
	for entry in [["play", "OYNA"], ["inv", "ENVANTER"], ["set", "AYARLAR"]]:
		var b := Button.new()
		b.text = entry[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_button(b, UITheme.BG_CARD, Color(1, 1, 1, 0.14), Color(0.14, 0.24, 0.32, 0.95), 8, 14)
		var tab_key: String = entry[0]
		b.pressed.connect(func(): _switch_tab(tab_key))
		nav.add_child(b)

	_play_panel = _build_play_panel()
	_inv_panel = _build_inv_panel()
	_set_panel = _build_set_panel()
	_ui.add_child(_play_panel)
	_ui.add_child(_inv_panel)
	_ui.add_child(_set_panel)
	_switch_tab("play")

func _build_play_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.position = Vector2(28, 152)
	p.size = Vector2(430, 536)
	p.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_GLASS, Color(1, 1, 1, 0.12), 12, 1, 14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)

	v.add_child(UITheme.make_label("OYUN MODU", 13, UITheme.CYAN))
	var mg := GridContainer.new()
	mg.columns = 2
	mg.add_theme_constant_override("h_separation", 8)
	mg.add_theme_constant_override("v_separation", 8)
	v.add_child(mg)
	for item in [
		["5v5", "5v5 REKABETÇİ\nBomba İmha"],
		["2v2", "2v2 WINGMAN\nHızlı Düello"],
		["tdm", "ÖLÜM MAÇI\nİlk 30 Skor"],
		["range", "POLİGON\nNişan & Test"],
	]:
		var b := Button.new()
		b.text = item[1]
		b.custom_minimum_size = Vector2(194, 62)
		var mid: String = item[0]
		b.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			ProfileData.selected_mode = mid
			ProfileData.save_profile()
			_refresh_selection_styles()
		)
		mg.add_child(b)
		_mode_btns[mid] = b

	v.add_child(UITheme.make_label("HARİTA", 13, UITheme.CYAN))
	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 8)
	v.add_child(map_row)
	for item in [["solaris", "SOLARIS\nÇöl & Kemer"], ["bastion", "BASTION\nGece Depo"]]:
		var b := Button.new()
		b.text = item[1]
		b.custom_minimum_size = Vector2(194, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mp: String = item[0]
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

	var play_btn := Button.new()
	play_btn.text = "MAÇA BAŞLA  ▸"
	play_btn.custom_minimum_size = Vector2(0, 66)
	UITheme.style_button(play_btn, Color("#d47a16"), Color("#ffcb78"), Color("#eb9022"), 12, 22, Color("#0a1016"))
	play_btn.pressed.connect(func():
		AudioManager.play_ui("ui_confirm")
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	)
	v.add_child(play_btn)

	return p

func _build_inv_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.position = Vector2(28, 152)
	p.size = Vector2(430, 536)
	p.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_GLASS, Color(1, 1, 1, 0.12), 12, 1, 14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)

	v.add_child(UITheme.make_label("SİLAH SEÇ (CANLI ÖNİZLEME)", 12, UITheme.CYAN))
	var w_grid := GridContainer.new()
	w_grid.columns = 3
	w_grid.add_theme_constant_override("h_separation", 6)
	w_grid.add_theme_constant_override("v_separation", 6)
	v.add_child(w_grid)
	for wid in ["ak47", "m4a1_s", "m4a4", "awp", "desert_eagle", "mp9", "nova", "usp_s", "knife"]:
		var w := WeaponDB.get_weapon(wid)
		var b := Button.new()
		b.text = w["name"]
		b.custom_minimum_size = Vector2(126, 36)
		UITheme.style_button(b, UITheme.BG_CARD, Color(1, 1, 1, 0.12), Color(0.14, 0.25, 0.34, 0.95), 7, 12)
		var cw: String = str(wid)
		b.pressed.connect(func():
			AudioManager.play_ui("ui_select")
			_inv_weapon = cw
			ProfileData.showcase_weapon = cw
			ProfileData.save_profile()
			_refresh_inv_skins()
			_refresh_showcase_weapon()
		)
		w_grid.add_child(b)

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

func _refresh_inv_skins() -> void:
	if not is_instance_valid(_inv_skin_grid): return
	for c in _inv_skin_grid.get_children(): c.queue_free()
	var w := WeaponDB.get_weapon(_inv_weapon)
	_inv_wpn_lbl.text = "%s KAPLAMALARI" % str(w.get("name", _inv_weapon)).to_upper()
	var eq := ProfileData.get_equipped_skin(_inv_weapon)
	for sid in WeaponDB.SKINS:
		var sk := WeaponDB.get_skin(sid)
		var unlocked: bool = ProfileData.is_skin_unlocked(sid)
		var equipped: bool = (eq == sid)
		var b := Button.new()
		b.custom_minimum_size = Vector2(184, 58)
		var lbl := "%s\n%s" % [sk["name"], ("KUŞANILDI ✓" if equipped else ("KUŞAN" if unlocked else "%d CR" % int(sk["price"])))]
		b.text = lbl
		var border: Color = UITheme.GREEN if equipped else (sk["swatch"] if unlocked else Color(1, 1, 1, 0.16))
		UITheme.style_button(b, Color(sk["swatch"], 0.22), border, Color(sk["swatch"], 0.40), 8, 12)
		var csid: String = str(sid)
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
	p.position = Vector2(28, 152)
	p.size = Vector2(430, 536)
	p.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_GLASS, Color(1, 1, 1, 0.12), 12, 1, 14))
	var sc := ScrollContainer.new()
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)

	v.add_child(UITheme.make_label("KONTROL & NİŞAN", 13, UITheme.CYAN))
	v.add_child(_mk_slider("Bakış Hızı", 0.3, 2.5, GameSettings.look_sensitivity, func(x): GameSettings.look_sensitivity = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Dürbün Hızı", 0.2, 1.5, GameSettings.scope_sensitivity, func(x): GameSettings.scope_sensitivity = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Görüş Açısı (FOV)", 70.0, 102.0, GameSettings.fov, func(x): GameSettings.fov = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Nişan Yardımı (Aim Assist)", GameSettings.aim_assist, func(x): GameSettings.aim_assist = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Jiroskop Nişan", GameSettings.gyro_enabled, func(x): GameSettings.gyro_enabled = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Ateşten Kaydırarak Nişan", GameSettings.fire_drag_aim, func(x): GameSettings.fire_drag_aim = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Sol El Düzeni", GameSettings.left_handed, func(x): GameSettings.left_handed = x; GameSettings.save_settings()))

	v.add_child(UITheme.make_label("NİŞANGAH", 13, UITheme.CYAN))
	v.add_child(_mk_slider("Boyut", 3.0, 16.0, GameSettings.crosshair_size, func(x): GameSettings.crosshair_size = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Aralık", 1.0, 12.0, GameSettings.crosshair_gap, func(x): GameSettings.crosshair_gap = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Merkez Nokta", GameSettings.crosshair_dot, func(x): GameSettings.crosshair_dot = x; GameSettings.save_settings()))
	v.add_child(_mk_toggle("Dinamik Hareket", GameSettings.crosshair_dynamic, func(x): GameSettings.crosshair_dynamic = x; GameSettings.save_settings()))

	v.add_child(UITheme.make_label("SES & GRAFİK", 13, UITheme.CYAN))
	v.add_child(_mk_slider("Ana Ses", 0.0, 1.0, GameSettings.master_volume, func(x): GameSettings.master_volume = x; GameSettings.save_settings()))
	v.add_child(_mk_slider("Bot Zorluğu (0-2)", 0.0, 2.0, float(GameSettings.bot_difficulty), func(x): GameSettings.bot_difficulty = int(round(x)); GameSettings.save_settings()))
	return p

func _mk_slider(lbl: String, mn: float, mx: float, cur: float, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	var l := UITheme.make_label(lbl, 13, UITheme.TEXT_MID)
	l.custom_minimum_size = Vector2(148, 22)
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
	c.toggled.connect(cb)
	return c

func _switch_tab(tab: String) -> void:
	_active_tab = tab
	AudioManager.play_ui("ui_click")
	_play_panel.visible = (tab == "play")
	_inv_panel.visible = (tab == "inv")
	_set_panel.visible = (tab == "set")
	_refresh_showcase_weapon()

func _refresh_selection_styles() -> void:
	for k in _mode_btns:
		var sel: bool = (str(k) == ProfileData.selected_mode)
		UITheme.style_button(_mode_btns[k], Color(0.10, 0.24, 0.30, 0.94) if sel else UITheme.BG_CARD, UITheme.CYAN if sel else Color(1, 1, 1, 0.12), Color(0.14, 0.30, 0.36, 0.95), 9, 13, Color.WHITE if sel else UITheme.TEXT_MID)
	for k in _map_btns:
		var sel: bool = (str(k) == ProfileData.selected_map)
		UITheme.style_button(_map_btns[k], Color(0.24, 0.16, 0.06, 0.94) if sel else UITheme.BG_CARD, UITheme.AMBER if sel else Color(1, 1, 1, 0.12), Color(0.30, 0.22, 0.09, 0.95), 9, 13, Color.WHITE if sel else UITheme.TEXT_MID)

func _refresh_profile_bar() -> void:
	if is_instance_valid(_credits_lbl):
		_credits_lbl.text = "%d CR" % ProfileData.credits
	if is_instance_valid(_stats_lbl):
		_stats_lbl.text = "%d KİLL  •  %d HS" % [ProfileData.total_kills, ProfileData.total_headshots]
