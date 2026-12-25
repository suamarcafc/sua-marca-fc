extends Node
class_name MocapRetargeter

const MOTION_DIR := "res://assets/mocap/iclone"

var loaded_count := 0
var skipped: Array[String] = []

const BONE_MAP := {
	"Reference": "root",
	"Hips": "pelvis",
	"Spine": "spine_01",
	"Spine1": "spine_02",
	"Spine2": "spine_03",
	"Neck": "neck_01",
	"Head": "Head",
	"LeftShoulder": "clavicle_l",
	"LeftArm": "upperarm_l",
	"LeftForeArm": "lowerarm_l",
	"LeftHand": "hand_l",
	"RightShoulder": "clavicle_r",
	"RightArm": "upperarm_r",
	"RightForeArm": "lowerarm_r",
	"RightHand": "hand_r",
	"LeftUpLeg": "thigh_l",
	"LeftLeg": "calf_l",
	"LeftFoot": "foot_l",
	"LeftToeBase": "ball_l",
	"RightUpLeg": "thigh_r",
	"RightLeg": "calf_r",
	"RightFoot": "foot_r",
	"RightToeBase": "ball_r",
}

func install_on_player(visual: Node3D, target_player: AnimationPlayer) -> int:
	loaded_count = 0
	skipped.clear()
	if visual == null or target_player == null:
		return 0

	var target_skeleton := _find_skeleton(visual)
	if target_skeleton == null:
		push_warning("Mocap: Skeleton3D nao encontrado no jogador.")
		return 0

	target_player.root_node = target_player.get_path_to(visual)
	var target_skeleton_path := visual.get_path_to(target_skeleton)
	var library := AnimationLibrary.new()

	var dir := DirAccess.open(MOTION_DIR)
	if dir == null:
		push_warning("Mocap: pasta nao encontrada: " + MOTION_DIR)
		return 0

	var files := dir.get_files()
	files.sort()

	for file_name in files:
		if not file_name.to_lower().ends_with(".fbx"):
			continue
		var source_scene := load(MOTION_DIR.path_join(file_name)) as PackedScene
		if source_scene == null:
			skipped.append(file_name + ": FBX nao importado")
			continue

		var source_instance := source_scene.instantiate()
		var source_anim := _find_animation_player(source_instance)
		var source_skeleton := _find_skeleton(source_instance)
		if source_anim == null or source_skeleton == null:
			skipped.append(file_name + ": sem AnimationPlayer/Skeleton3D")
			source_instance.free()
			continue

		var hip_scale := _calc_pelvis_scale(source_skeleton, target_skeleton)
		var prefix := file_name.get_basename().to_lower().replace(" ", "_")

		for animation_name in source_anim.get_animation_list():
			var source_clip := source_anim.get_animation(animation_name)
			if source_clip == null or source_clip.get_track_count() == 0:
				continue

			var clip := source_clip.duplicate(true) as Animation
			var mapped_count := 0

			for track_index in range(clip.get_track_count() - 1, -1, -1):
				var track_type := clip.track_get_type(track_index)
				if track_type not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
					clip.remove_track(track_index)
					continue

				var old_path := clip.track_get_path(track_index)
				var source_bone := _bone_name_from_track(old_path, source_skeleton)
				var target_bone := _retarget_bone_name(source_bone, target_skeleton)

				if target_bone.is_empty():
					clip.remove_track(track_index)
					continue

				if track_type == Animation.TYPE_SCALE_3D:
					clip.remove_track(track_index)
					continue

				if track_type == Animation.TYPE_POSITION_3D and target_bone != "pelvis":
					clip.remove_track(track_index)
					continue

				if track_type == Animation.TYPE_POSITION_3D and target_bone == "pelvis":
					_scale_pelvis_position_track(clip, track_index, source_skeleton, target_skeleton, hip_scale)

				clip.track_set_path(track_index, NodePath(String(target_skeleton_path) + ":" + target_bone))
				mapped_count += 1

			if mapped_count == 0:
				continue

			var safe_name := prefix + "_" + String(animation_name).to_lower().replace(" ", "_")
			if not library.has_animation(safe_name):
				library.add_animation(safe_name, clip)

		source_instance.free()

	if library.get_animation_list().size() > 0:
		if target_player.has_animation_library("mocap"):
			target_player.remove_animation_library("mocap")
		target_player.add_animation_library("mocap", library)
		loaded_count = library.get_animation_list().size()

	print("Mocap: ", loaded_count, " animacoes; ", skipped.size(), " FBX ignorados.")
	return loaded_count

func _calc_pelvis_scale(source_skel: Skeleton3D, target_skel: Skeleton3D) -> float:
	var s_idx := source_skel.find_bone("Hips")
	if s_idx < 0:
		s_idx = source_skel.find_bone("mixamorig:Hips")
	var t_idx := target_skel.find_bone("pelvis")
	if s_idx < 0 or t_idx < 0:
		return 1.0
	var s_y := absf(source_skel.get_bone_rest(s_idx).origin.y)
	var t_y := absf(target_skel.get_bone_rest(t_idx).origin.y)
	if s_y < 0.001:
		return 1.0
	return clampf(t_y / s_y, 0.25, 4.0)

func _scale_pelvis_position_track(
	clip: Animation,
	track_index: int,
	source_skel: Skeleton3D,
	target_skel: Skeleton3D,
	hip_scale: float
) -> void:
	var s_idx := source_skel.find_bone("Hips")
	if s_idx < 0:
		s_idx = source_skel.find_bone("mixamorig:Hips")
	var t_idx := target_skel.find_bone("pelvis")
	if s_idx < 0 or t_idx < 0:
		return
	var s_rest := source_skel.get_bone_rest(s_idx).origin
	var t_rest := target_skel.get_bone_rest(t_idx).origin
	for key_index in range(clip.track_get_key_count(track_index)):
		var val: Variant = clip.track_get_key_value(track_index, key_index)
		if val is Vector3:
			var delta: Vector3 = (val - s_rest) * hip_scale
			delta.y = clampf(delta.y, -0.25, 0.25)
			clip.track_set_key_value(track_index, key_index, t_rest + delta)

func _bone_name_from_track(track_path: NodePath, source_skeleton: Skeleton3D) -> String:
	var subnames := String(track_path.get_concatenated_subnames())
	var raw := subnames if not subnames.is_empty() else String(track_path)
	raw = raw.get_slice(":", raw.get_slice_count(":") - 1)
	raw = raw.get_slice("/", raw.get_slice_count("/") - 1)
	var key := _canonical_bone_name(raw)
	for i in range(source_skeleton.get_bone_count()):
		var bname := String(source_skeleton.get_bone_name(i))
		if _canonical_bone_name(bname) == key:
			return bname
	return raw

func _canonical_bone_name(value: String) -> String:
	var s := value.strip_edges().to_lower()
	s = s.replace("mixamorig:", "").replace("mixamorig_", "")
	s = s.trim_suffix("_skele")
	return s

func _retarget_bone_name(source_name: String, target_skeleton: Skeleton3D) -> String:
	var key := _canonical_bone_name(source_name)
	for k in BONE_MAP.keys():
		if _canonical_bone_name(String(k)) == key:
			var mapped := String(BONE_MAP[k])
			if target_skeleton.find_bone(mapped) >= 0:
				return mapped
	return ""

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
