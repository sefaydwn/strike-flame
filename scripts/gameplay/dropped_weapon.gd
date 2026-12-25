extends Node3D
class_name DroppedWeapon
## Physical dropped primary weapon pickup on the ground (CS2/Standoff 2 feel).
## Auto-equips when the player walks over it with an empty primary slot!

var weapon_id: String = "ak47"
var _bob_phase: float = 0.0
var _mesh_root: Node3D
var _picked: bool = false

func _ready() -> void:
	add_to_group("dropped_weapons")
	_bob_phase = randf() * TAU
	var w: Dictionary = WeaponDB.get_weapon(weapon_id)
	var path: String = str(w.get("model", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		_mesh_root = (ResourceLoader.load(path) as PackedScene).instantiate() as Node3D
		if _mesh_root:
			# Hide attached first-person hands/sleeves on world pickup!
			for mi in _mesh_root.find_children("*", "MeshInstance3D", true, false):
				var nm: String = mi.name.to_lower()
				if nm.contains("hand") or nm.contains("finger") or nm.contains("wrist") or nm.contains("forearm") or nm.contains("thumb") or nm.contains("glove") or nm.contains("sleeve") or nm.contains("knuckle") or nm.contains("cuff"):
					mi.visible = false
			_mesh_root.scale = Vector3.ONE * 1.15
			_mesh_root.rotation_degrees = Vector3(0.0, randf() * 360.0, 22.0)
			_mesh_root.position = Vector3(0.0, 0.28, 0.0)
			add_child(_mesh_root)

	# Subtle ground halo ring for mobile pickup readability
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.1, 1.1)
	ring.mesh = pm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_texture = FXPool.get_ring_texture()
	rm.albedo_color = Color(0.24, 0.83, 0.90, 0.42)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring.material_override = rm
	ring.position = Vector3(0.0, 0.05, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

func _process(delta: float) -> void:
	if _picked:
		return
	_bob_phase += delta * 2.4
	if is_instance_valid(_mesh_root):
		_mesh_root.rotation.y += delta * 0.85
		_mesh_root.position.y = 0.26 + sin(_bob_phase) * 0.05

	var player := get_tree().get_first_node_in_group("local_player") as PlayerController
	if is_instance_valid(player) and player.is_alive():
		var d: float = Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
		if d < 1.95 and absf(player.global_position.y - global_position.y) < 1.3:
			if str(player.owned_slots.get("primary", "")).is_empty():
				pickup(player)

func pickup(player: PlayerController) -> void:
	if _picked or not is_instance_valid(player):
		return
	_picked = true
	player.grant_weapon(weapon_id)
	AudioManager.play_2d("ui_buy", -4.0, 0.05)
	var mm := get_tree().get_first_node_in_group("match_manager") as MatchManager
	if is_instance_valid(mm):
		var wn: String = str(WeaponDB.get_weapon(weapon_id).get("name", weapon_id.to_upper()))
		mm.round_banner.emit("SİLAH ALINDI", wn, Color("#3de89a"))
	queue_free()
