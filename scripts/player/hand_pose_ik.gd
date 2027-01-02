extends RefCounted
class_name HandPoseIK
## Shared analytic 2-bone IK + palm-oriented wrist/forearm twist + phalanx finger posing
## for CS2 PBR character rigs (fps_arms_ct, fps_arms_t, alpha_swat, bravo_soldier).
## All 4 rigs share identical RightHand / LeftHand local axes and palm grip offsets.

const R_FWD_L := Vector3(-0.694, 0.678, 0.244)
const R_PALM_L := Vector3(0.665, 0.472, 0.579)
const R_GRIP_OFFSET_L := Vector3(-0.042, 0.081, 0.049)

const L_FWD_L := Vector3(0.694, 0.678, 0.244)
const L_PALM_L := Vector3(-0.665, 0.471, 0.579)
const L_GRIP_OFFSET_L := Vector3(0.042, 0.081, 0.049)

static func safe_quat_between(a: Vector3, b: Vector3) -> Quaternion:
	var na: Vector3 = a.normalized()
	var nb: Vector3 = b.normalized()
	var d: float = clampf(na.dot(nb), -1.0, 1.0)
	if d > 0.9999:
		return Quaternion.IDENTITY
	if d < -0.9999:
		var ortho: Vector3 = na.cross(Vector3.UP)
		if ortho.length_squared() < 0.001:
			ortho = na.cross(Vector3.RIGHT)
		return Quaternion(ortho.normalized(), PI)
	return Quaternion(na, nb)

static func local_hand_basis(is_right: bool) -> Basis:
	var fwd: Vector3 = (R_FWD_L if is_right else L_FWD_L).normalized()
	var palm_raw: Vector3 = R_PALM_L if is_right else L_PALM_L
	var palm: Vector3 = (palm_raw - fwd * palm_raw.dot(fwd)).normalized()
	var x_axis: Vector3 = fwd.cross(palm).normalized()
	return Basis(x_axis, fwd, palm)

static func compute_hand_global_rot(is_right: bool, want_fwd_skel: Vector3, want_palm_skel: Vector3) -> Quaternion:
	var f: Vector3 = want_fwd_skel.normalized()
	if f.length_squared() < 0.0001:
		f = Vector3.FORWARD
	var p_orth: Vector3 = want_palm_skel - f * want_palm_skel.dot(f)
	if p_orth.length_squared() < 0.0001:
		p_orth = Vector3.UP.cross(f)
		if p_orth.length_squared() < 0.0001:
			p_orth = Vector3.RIGHT.cross(f)
	var p: Vector3 = p_orth.normalized()
	var b_want := Basis(f.cross(p).normalized(), f, p)
	var b_loc: Basis = local_hand_basis(is_right)
	return (b_want * b_loc.transposed()).get_rotation_quaternion().normalized()

static func compute_wrist_target(is_right: bool, grip_pos_skel: Vector3, want_hand_rot: Quaternion) -> Vector3:
	var off: Vector3 = R_GRIP_OFFSET_L if is_right else L_GRIP_OFFSET_L
	return grip_pos_skel - (want_hand_rot * off)

static func solve_arm_and_hand_ik(
	skel: Skeleton3D,
	u_idx: int,
	f_idx: int,
	h_idx: int,
	parent_g_rot: Quaternion,
	shoulder_pos: Vector3,
	l1: float,
	l2: float,
	u_rest_rot: Quaternion,
	f_rest_rot: Quaternion,
	u_child_dir: Vector3,
	f_child_dir: Vector3,
	wrist_target_skel: Vector3,
	pole_hint: Vector3,
	want_hand_rot: Quaternion
) -> void:
	if not is_instance_valid(skel) or u_idx < 0 or f_idx < 0 or h_idx < 0:
		return
	var to_t: Vector3 = wrist_target_skel - shoulder_pos
	var d_raw: float = to_t.length()
	if d_raw < 0.0005 or not is_finite(d_raw):
		return
	var d: float = clampf(d_raw, absf(l1 - l2) + 0.03, (l1 + l2) * 0.985)
	var dir: Vector3 = to_t / d_raw
	var bend: Vector3 = pole_hint - dir * pole_hint.dot(dir)
	if bend.length_squared() < 0.0001:
		bend = Vector3.DOWN - dir * Vector3.DOWN.dot(dir)
	if bend.length_squared() < 0.0001:
		bend = Vector3.BACK - dir * Vector3.BACK.dot(dir)
	bend = bend.normalized()

	var x: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var y: float = sqrt(maxf(l1 * l1 - x * x, 0.0))
	var elbow_pos: Vector3 = shoulder_pos + dir * x + bend * y
	var wrist_pos: Vector3 = shoulder_pos + dir * d

	var want_u_dir: Vector3 = (elbow_pos - shoulder_pos).normalized()
	var want_f_dir: Vector3 = (wrist_pos - elbow_pos).normalized()

	var u_bind_g_rot: Quaternion = (parent_g_rot * u_rest_rot).normalized()
	var u_bind_dir: Vector3 = (u_bind_g_rot * u_child_dir).normalized()
	var new_u_g_rot: Quaternion = (safe_quat_between(u_bind_dir, want_u_dir) * u_bind_g_rot).normalized()
	var new_u_pose: Quaternion = (parent_g_rot.inverse() * new_u_g_rot).normalized()
	if new_u_pose.is_finite():
		skel.set_bone_pose_rotation(u_idx, new_u_pose)

	var f_bind_g_rot: Quaternion = (new_u_g_rot * f_rest_rot).normalized()
	var f_bind_dir: Vector3 = (f_bind_g_rot * f_child_dir).normalized()
	var new_f_g_rot: Quaternion = (safe_quat_between(f_bind_dir, want_f_dir) * f_bind_g_rot).normalized()

	# Swing-twist forearm roll sharing (42% forearm, 58% leaf twist bones) so wrists/cuffs never tear
	var f_axis: Vector3 = f_child_dir.normalized()
	var rel_h: Quaternion = (new_f_g_rot.inverse() * want_hand_rot).normalized()
	if rel_h.w < 0.0:
		rel_h = Quaternion(-rel_h.x, -rel_h.y, -rel_h.z, -rel_h.w)
	var rv := Vector3(rel_h.x, rel_h.y, rel_h.z)
	var proj: Vector3 = f_axis * rv.dot(f_axis)
	var tw_q := Quaternion(proj.x, proj.y, proj.z, rel_h.w)
	var rolled_f_g_rot: Quaternion = new_f_g_rot
	var rem_ang: float = 0.0
	if tw_q.length_squared() > 0.000001:
		tw_q = tw_q.normalized()
		var sin_half: float = Vector3(tw_q.x, tw_q.y, tw_q.z).dot(f_axis)
		var ang: float = wrapf(2.0 * atan2(sin_half, tw_q.w), -PI, PI)
		ang = clampf(ang, -deg_to_rad(56.0), deg_to_rad(56.0))
		rolled_f_g_rot = (new_f_g_rot * Quaternion(f_axis, ang * 0.42)).normalized()
		rem_ang = ang * 0.58

	var new_f_pose: Quaternion = (new_u_g_rot.inverse() * rolled_f_g_rot).normalized()
	if new_f_pose.is_finite():
		skel.set_bone_pose_rotation(f_idx, new_f_pose)

	var new_h_pose: Quaternion = (rolled_f_g_rot.inverse() * want_hand_rot).normalized()
	if new_h_pose.is_finite():
		skel.set_bone_pose_rotation(h_idx, new_h_pose)

	if absf(rem_ang) > 0.0001:
		for child_i in skel.get_bone_children(f_idx):
			var c_idx: int = int(child_i)
			if c_idx == h_idx or not skel.get_bone_children(c_idx).is_empty():
				continue
			var rest_tf: Transform3D = skel.get_bone_rest(c_idx)
			var orig_len: float = rest_tf.origin.length()
			if orig_len >= 0.06 and orig_len <= 0.24:
				var frac: float = clampf(orig_len / maxf(l2, 0.1), 0.15, 0.85) * 0.65
				var tw_rest_q: Quaternion = rest_tf.basis.get_rotation_quaternion().normalized()
				skel.set_bone_pose_rotation(c_idx, (Quaternion(f_axis, rem_ang * frac) * tw_rest_q).normalized())

static func collect_hand_fingers(skel: Skeleton3D, hand_idx: int, is_right: bool) -> Dictionary:
	var out: Dictionary = {"thumb": [], "index": [], "other": [], "thumb_meta": {}}
	if not is_instance_valid(skel) or hand_idx < 0:
		return out
	var palm_loc_h: Vector3 = (R_PALM_L if is_right else L_PALM_L).normalized()
	var rest_palm_g: Vector3 = (skel.get_bone_global_rest(hand_idx).basis * palm_loc_h).normalized()

	var thumb_entries: Array = []
	var four_fingers: Array = [] # {z: float, entries: Array}

	for meta_idx in skel.get_bone_children(hand_idx):
		var chain: Array[int] = [int(meta_idx)]
		var cur: int = int(meta_idx)
		while true:
			var chs: PackedInt32Array = skel.get_bone_children(cur)
			if chs.is_empty():
				break
			cur = int(chs[0])
			chain.append(cur)

		# Skip depth-0 metacarpal (chain[0]) and leaf tips (no children)
		var phalanges: Array = []
		var j_num: int = 0
		for ci in range(1, chain.size()):
			var b_idx: int = chain[ci]
			var chs_b: PackedInt32Array = skel.get_bone_children(b_idx)
			if chs_b.is_empty():
				continue
			var bone_dir_raw: Vector3 = skel.get_bone_rest(int(chs_b[0])).origin
			var bone_dir_l: Vector3 = bone_dir_raw.normalized() if bone_dir_raw.length_squared() > 0.000001 else Vector3.UP
			var b_g_rot: Quaternion = skel.get_bone_global_rest(b_idx).basis.get_rotation_quaternion().normalized()
			var p_in_b: Vector3 = (b_g_rot.inverse() * rest_palm_g).normalized()
			var axis: Vector3 = bone_dir_l.cross(p_in_b)
			if axis.length_squared() < 0.0001:
				axis = Vector3(0.0, 0.0, -1.0 if is_right else 1.0)
			axis = axis.normalized()
			phalanges.append({
				"idx": b_idx,
				"rest": skel.get_bone_rest(b_idx).basis.get_rotation_quaternion().normalized(),
				"axis": axis,
				"joint": j_num,
			})
			j_num += 1

		if chain.size() == 3:
			var tm_idx: int = chain[0]
			var tm_g_rot: Quaternion = skel.get_bone_global_rest(tm_idx).basis.get_rotation_quaternion().normalized()
			var tm_axis: Vector3 = (tm_g_rot.inverse() * rest_palm_g).normalized()
			out["thumb_meta"] = {
				"idx": tm_idx,
				"rest": skel.get_bone_rest(tm_idx).basis.get_rotation_quaternion().normalized(),
				"axis": tm_axis,
				"sign": 1.0 if is_right else -1.0,
			}
			thumb_entries.append_array(phalanges)
		elif chain.size() >= 4:
			var z_val: float = skel.get_bone_global_rest(chain[1]).origin.z
			four_fingers.append({"z": z_val, "entries": phalanges})

	four_fingers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["z"]) > float(b["z"])
	)
	var index_entries: Array = []
	var other_entries: Array = []
	for fi in range(four_fingers.size()):
		var fd: Dictionary = four_fingers[fi] as Dictionary
		var ents: Array = fd["entries"] as Array
		if fi == 0:
			index_entries.append_array(ents)
		else:
			other_entries.append_array(ents)

	out["thumb"] = thumb_entries
	out["index"] = index_entries
	out["other"] = other_entries
	return out

static func apply_hand_fingers(skel: Skeleton3D, fdata: Dictionary, preset: String) -> void:
	if not is_instance_valid(skel) or fdata.is_empty():
		return
	var idx_d0: float = 44.0
	var idx_d1: float = 56.0
	var oth_d0: float = 64.0
	var oth_d1: float = 58.0
	var th_d0: float = 16.0
	var th_d1: float = 12.0
	var th_meta: float = 26.0
	match preset:
		"cradle_grip":
			idx_d0 = 40.0; idx_d1 = 34.0; oth_d0 = 46.0; oth_d1 = 38.0; th_d0 = 14.0; th_d1 = 10.0; th_meta = 0.0
		"vertical_grip":
			idx_d0 = 60.0; idx_d1 = 54.0; oth_d0 = 64.0; oth_d1 = 58.0; th_d0 = 20.0; th_d1 = 14.0; th_meta = 22.0
		"knife_grip":
			idx_d0 = 72.0; idx_d1 = 68.0; oth_d0 = 74.0; oth_d1 = 68.0; th_d0 = 26.0; th_d1 = 18.0; th_meta = 18.0
		"open_pinch":
			idx_d0 = 38.0; idx_d1 = 34.0; oth_d0 = 26.0; oth_d1 = 20.0; th_d0 = 24.0; th_d1 = 16.0; th_meta = 8.0
		"relaxed":
			idx_d0 = 18.0; idx_d1 = 14.0; oth_d0 = 22.0; oth_d1 = 16.0; th_d0 = 12.0; th_d1 = 8.0; th_meta = 0.0

	var tm: Dictionary = fdata.get("thumb_meta", {}) as Dictionary
	if not tm.is_empty():
		var tm_idx: int = int(tm["idx"])
		var tm_rest: Quaternion = tm["rest"] as Quaternion
		var tm_axis: Vector3 = tm["axis"] as Vector3
		var tm_sign: float = float(tm["sign"])
		skel.set_bone_pose_rotation(tm_idx, (tm_rest * Quaternion(tm_axis, deg_to_rad(th_meta * tm_sign))).normalized())

	for grp_spec in [["index", idx_d0, idx_d1], ["other", oth_d0, oth_d1], ["thumb", th_d0, th_d1]]:
		var key: String = str(grp_spec[0])
		var d0: float = float(grp_spec[1])
		var d1: float = float(grp_spec[2])
		var arr: Array = fdata.get(key, []) as Array
		for item_raw in arr:
			var item: Dictionary = item_raw as Dictionary
			var b_idx: int = int(item["idx"])
			var rest_q: Quaternion = item["rest"] as Quaternion
			var axis: Vector3 = item["axis"] as Vector3
			var deg: float = d0 if int(item["joint"]) == 0 else d1
			skel.set_bone_pose_rotation(b_idx, (rest_q * Quaternion(axis, deg_to_rad(deg))).normalized())

static func get_weapon_grip_spec(w_id: String) -> Dictionary:
	var r_fwd := Vector3(-0.14, -0.32, -0.94).normalized()
	var r_palm := Vector3(-0.96, -0.14, 0.16).normalized()
	var l_fwd := Vector3(0.58, 0.14, -0.80).normalized()
	var l_palm := Vector3(0.46, 0.86, 0.22).normalized()

	if w_id == "knife":
		return {
			"r_fwd": Vector3(-0.22, -0.58, -0.78).normalized(),
			"r_palm": Vector3(-0.92, 0.34, -0.18).normalized(),
			"r_preset": "knife_grip",
			"r_offset": Vector3(-0.004, -0.004, 0.006),
			"l_fwd": Vector3.FORWARD,
			"l_palm": Vector3.RIGHT,
			"l_preset": "relaxed",
			"l_offset": Vector3.ZERO,
			"two_hand": false,
			"bolt_hand": "none",
			"reload_style": "none",
			"idle_rot_deg": Vector3(14.0, 26.0, -24.0),
		}
	if w_id in ["glock_18", "usp_s", "desert_eagle"]:
		return {
			"r_fwd": Vector3(-0.16, -0.26, -0.95).normalized(),
			"r_palm": Vector3(-0.96, -0.10, 0.18).normalized(),
			"r_preset": "trigger_grip",
			"r_offset": Vector3(-0.002, -0.018, -0.008),
			"l_fwd": Vector3(0.44, -0.12, -0.89).normalized(),
			"l_palm": Vector3(0.88, 0.12, 0.45).normalized(),
			"l_preset": "vertical_grip",
			"l_offset": Vector3(-0.010, -0.010, -0.006),
			"two_hand": true,
			"bolt_hand": "left",
			"reload_style": "pistol",
			"idle_rot_deg": Vector3.ZERO,
		}
	if w_id == "mp9":
		return {
			"r_fwd": r_fwd,
			"r_palm": r_palm,
			"r_preset": "trigger_grip",
			"r_offset": Vector3(-0.002, -0.018, -0.010),
			"l_fwd": Vector3(0.32, -0.10, -0.94).normalized(),
			"l_palm": Vector3(0.94, 0.14, 0.30).normalized(),
			"l_preset": "vertical_grip",
			"l_offset": Vector3(-0.004, -0.008, 0.0),
			"two_hand": true,
			"bolt_hand": "right",
			"reload_style": "smg_grip",
			"idle_rot_deg": Vector3.ZERO,
		}
	if w_id == "p90":
		return {
			"r_fwd": r_fwd,
			"r_palm": r_palm,
			"r_preset": "trigger_grip",
			"r_offset": Vector3(-0.002, -0.018, -0.010),
			"l_fwd": Vector3(0.46, 0.06, -0.88).normalized(),
			"l_palm": Vector3(0.68, 0.68, 0.26).normalized(),
			"l_preset": "cradle_grip",
			"l_offset": Vector3(0.0, -0.006, 0.0),
			"two_hand": true,
			"bolt_hand": "right",
			"reload_style": "p90_top",
			"idle_rot_deg": Vector3.ZERO,
		}
	if w_id == "nova":
		return {
			"r_fwd": r_fwd,
			"r_palm": r_palm,
			"r_preset": "trigger_grip",
			"r_offset": Vector3(-0.002, -0.018, -0.010),
			"l_fwd": l_fwd,
			"l_palm": l_palm,
			"l_preset": "cradle_grip",
			"l_offset": Vector3(0.0, -0.006, 0.0),
			"two_hand": true,
			"bolt_hand": "left",
			"reload_style": "shell",
			"idle_rot_deg": Vector3.ZERO,
		}
	if w_id in ["awp", "ssg08"]:
		return {
			"r_fwd": r_fwd,
			"r_palm": r_palm,
			"r_preset": "trigger_grip",
			"r_offset": Vector3(-0.004, -0.022, -0.014),
			"l_fwd": l_fwd,
			"l_palm": l_palm,
			"l_preset": "cradle_grip",
			"l_offset": Vector3(0.0, -0.006, 0.0),
			"two_hand": true,
			"bolt_hand": "right",
			"reload_style": "rifle",
			"idle_rot_deg": Vector3.ZERO,
		}
	if w_id == "ak47":
		return {
			"r_fwd": r_fwd,
			"r_palm": r_palm,
			"r_preset": "trigger_grip",
			"r_offset": Vector3(-0.004, -0.022, -0.014),
			"l_fwd": l_fwd,
			"l_palm": l_palm,
			"l_preset": "cradle_grip",
			"l_offset": Vector3(0.0, -0.006, 0.0),
			"two_hand": true,
			"bolt_hand": "right",
			"reload_style": "ak_rock",
			"idle_rot_deg": Vector3.ZERO,
		}
	# m4a4, m4a1_s, famas
	return {
		"r_fwd": r_fwd,
		"r_palm": r_palm,
		"r_preset": "trigger_grip",
		"r_offset": Vector3(-0.004, -0.022, -0.014),
		"l_fwd": l_fwd,
		"l_palm": l_palm,
		"l_preset": "cradle_grip",
		"l_offset": Vector3(0.0, -0.006, 0.0),
		"two_hand": true,
		"bolt_hand": "left",
		"reload_style": "rifle",
		"idle_rot_deg": Vector3.ZERO,
	}

static func get_lobby_showcase_spec(w_id: String, team: int) -> Dictionary:
	var y_off: float = 0.0 if team == 0 else -0.02
	if w_id == "knife":
		return {
			"pos": Vector3(-0.18, 1.15 + y_off, 0.32),
			"rot_deg": Vector3(20.0, -134.0, -16.0),
			"scale": 1.05,
			"two_hand": false,
		}
	if w_id in ["glock_18", "usp_s", "desert_eagle"]:
		return {
			"pos": Vector3(-0.17, 1.19 + y_off, 0.32),
			"rot_deg": Vector3(16.0, -148.0, -6.0),
			"scale": 1.02,
			"two_hand": false,
		}
	if w_id in ["awp", "ssg08"]:
		return {
			"pos": Vector3(0.03, 1.14 + y_off, 0.35),
			"rot_deg": Vector3(11.0, -95.0, -7.0),
			"scale": 0.85,
			"two_hand": true,
		}
	return {
		"pos": Vector3(-0.02, 1.13 + y_off, 0.34),
		"rot_deg": Vector3(8.0, -98.0, -5.0),
		"scale": 0.88,
		"two_hand": true,
	}
