extends Node
class_name MocapRetargeter

## Loads iClone FBX animations and retargets Mixamo bone names to the
## player's game skeleton (root/pelvis/spine_01/upperarm_l, etc.).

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
	"LeftHandIndex1": "index_01_l",
	"LeftHandIndex2": "index_02_l",
	"LeftHandIndex3": "index_03_l",
	"LeftHandIndex4": "index_04_leaf_l",
	"LeftHandMiddle1": "middle_01_l",
	"LeftHandMiddle2": "middle_02_l",
	"LeftHandMiddle3": "middle_03_l",
	"LeftHandMiddle4": "middle_04_leaf_l",
	"LeftHandPinky1": "pinky_01_l",
	"LeftHandPinky2": "pinky_02_l",
	"LeftHandPinky3": "pinky_03_l",
	"LeftHandPinky4": "pinky_04_leaf_l",
	"LeftHandRing1": "ring_01_l",
	"LeftHandRing2": "ring_02_l",
	"LeftHandRing3": "ring_03_l",
	"LeftHandRing4": "ring_04_leaf_l",
	"LeftHandThumb1": "thumb_01_l",
	"LeftHandThumb2": "thumb_02_l",
	"LeftHandThumb3": "thumb_03_l",
	"LeftHandThumb4": "thumb_04_leaf_l",
	"RightHandIndex1": "index_01_r",
	"RightHandIndex2": "index_02_r",
	"RightHandIndex3": "index_03_r",
	"RightHandIndex4": "index_04_leaf_r",
	"RightHandMiddle1": "middle_01_r",
	"RightHandMiddle2": "middle_02_r",
	"RightHandMiddle3": "middle_03_r",
	"RightHandMiddle4": "middle_04_leaf_r",
	"RightHandPinky1": "pinky_01_r",
	"RightHandPinky2": "pinky_02_r",
	"RightHandPinky3": "pinky_03_r",
	"RightHandPinky4": "pinky_04_leaf_r",
	"RightHandRing1": "ring_01_r",
	"RightHandRing2": "ring_02_r",
	"RightHandRing3": "ring_03_r",
	"RightHandRing4": "ring_04_leaf_r",
	"RightHandThumb1": "thumb_01_r",
	"RightHandThumb2": "thumb_02_r",
	"RightHandThumb3": "thumb_03_r",
	"RightHandThumb4": "thumb_04_leaf_r"
}

func install_on_player(visual: Node3D, target_player: AnimationPlayer) -> int:
	if visual == null or target_player == null:
		return 0

	var target_skeleton := _find_skeleton(visual)
	if target_skeleton == null:
		push_warning("Mocap: no Skeleton3D found in player.glb")
		return 0

	# AnimationPlayer paths must be relative to the model root, not to the
	# AnimationPlayer node itself (a frequent cause of a permanent T-pose).
	target_player.root_node = target_player.get_path_to(visual)
	var target_root: Node = visual
	var target_skeleton_path := target_root.get_path_to(target_skeleton)
	var library := AnimationLibrary.new()
	var files := DirAccess.get_files_at(MOTION_DIR)
	files.sort()

	for file_name in files:
		if not file_name.to_lower().ends_with(".fbx"):
			continue
		var source_scene := load(MOTION_DIR.path_join(file_name)) as PackedScene
		if source_scene == null:
			skipped.append(file_name + ": FBX não importado")
			continue

		var source_instance := source_scene.instantiate()
		var source_anim := _find_animation_player(source_instance)
		var source_skeleton := _find_skeleton(source_instance)
		if source_anim == null or source_skeleton == null:
			skipped.append(file_name + ": sem AnimationPlayer/Skeleton3D")
			source_instance.free()
			continue

		var source_root := source_anim.get_node_or_null(source_anim.root_node)
		if source_root == null:
			source_root = source_instance
		var source_skeleton_path := source_root.get_path_to(source_skeleton)
		var prefix := file_name.get_basename().to_lower().replace(" ", "_")

		for animation_name in source_anim.get_animation_list():
			var source_clip := source_anim.get_animation(animation_name)
			if source_clip == null or source_clip.get_track_count() == 0:
				continue

			var clip := source_clip.duplicate(true) as Animation
			var mapped_count := 0
			for track_index in range(clip.get_track_count() - 1, -1, -1):
				var old_path := clip.track_get_path(track_index)
				var old_text := String(old_path)
				var source_bone := _bone_name_from_track(old_path, source_skeleton)
				var target_bone := _retarget_bone_name(source_bone, target_skeleton)

				if not target_bone.is_empty():
					var source_bone_index := source_skeleton.find_bone(source_bone)
					var target_bone_index := target_skeleton.find_bone(target_bone)
					if source_bone_index >= 0 and target_bone_index >= 0:
						_retarget_track_rest_pose(clip, track_index, source_skeleton, source_bone_index, target_skeleton, target_bone_index)
					clip.track_set_path(track_index, NodePath(String(target_skeleton_path) + ":" + target_bone))
					mapped_count += 1
				elif old_text.begins_with(String(source_skeleton_path)):
					# Drop source-only bones/tracks; never leave paths pointing at the FBX rig.
					clip.remove_track(track_index)
				elif clip.track_get_type(track_index) in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
					clip.remove_track(track_index)

			print("Mocap ", file_name, " / ", animation_name, ": ", mapped_count, " ossos ligados ao jogador")
			if mapped_count == 0:
				var source_names: Array[String] = []
				for bone_index in range(mini(source_skeleton.get_bone_count(), 12)):
					source_names.append(source_skeleton.get_bone_name(bone_index))
				var track_samples: Array[String] = []
				for track_index in range(mini(source_clip.get_track_count(), 8)):
					track_samples.append(String(source_clip.track_get_path(track_index)))
				push_warning("Mocap diagnóstico | ossos FBX: " + str(source_names) + " | trilhas: " + str(track_samples))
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

	print("Mocap: ", loaded_count, " animações; ", skipped.size(), " FBX ignorados.")
	return loaded_count


## Converte cada pose local do FBX para o referencial local do osso equivalente.
## As chaves de Animation são poses locais absolutas, não deltas globais.
func _retarget_track_rest_pose(
	clip: Animation,
	track_index: int,
	source_skeleton: Skeleton3D,
	source_bone_index: int,
	target_skeleton: Skeleton3D,
	target_bone_index: int
) -> void:
	var source_rest := source_skeleton.get_bone_rest(source_bone_index)
	var target_rest := target_skeleton.get_bone_rest(target_bone_index)
	var source_rest_rotation := source_rest.basis.get_rotation_quaternion().normalized()
	var target_rest_rotation := target_rest.basis.get_rotation_quaternion().normalized()
	var axis_conversion := (target_rest_rotation * source_rest_rotation.inverse()).normalized()

	match clip.track_get_type(track_index):
		Animation.TYPE_ROTATION_3D:
			for key_index in range(clip.track_get_key_count(track_index)):
				var key_value: Variant = clip.track_get_key_value(track_index, key_index)
				if key_value is Quaternion:
					var source_pose: Quaternion = key_value.normalized()
					clip.track_set_key_value(track_index, key_index, (axis_conversion * source_pose).normalized())
		Animation.TYPE_POSITION_3D:
			for key_index in range(clip.track_get_key_count(track_index)):
				var key_value: Variant = clip.track_get_key_value(track_index, key_index)
				if key_value is Vector3:
					var source_pose: Vector3 = key_value
					var source_delta := source_pose - source_rest.origin
					clip.track_set_key_value(track_index, key_index, target_rest.origin + axis_conversion * source_delta)


func _bone_name_from_track(track_path: NodePath, source_skeleton: Skeleton3D) -> String:
	var candidates: Array[String] = []
	var path_text := String(track_path)
	var subnames := String(track_path.get_concatenated_subnames())
	if not subnames.is_empty():
		candidates.append(subnames)
	if not path_text.is_empty():
		candidates.append(path_text)
	for part in path_text.split("/"):
		candidates.append(part)
	for part in subnames.split(":"):
		candidates.append(part)

	# Compara a trilha com os nomes reais do esqueleto importado.
	for bone_index in range(source_skeleton.get_bone_count()):
		var actual_name := String(source_skeleton.get_bone_name(bone_index))
		var actual_key := _canonical_bone_name(actual_name)
		for candidate in candidates:
			var tail := String(candidate).get_slice(":", String(candidate).get_slice_count(":") - 1)
			tail = tail.get_slice("/", tail.get_slice_count("/") - 1)
			if _canonical_bone_name(tail) == actual_key:
				return actual_name

	for candidate in candidates:
		var value := String(candidate).strip_edges()
		value = value.get_slice(":", value.get_slice_count(":") - 1)
		value = value.get_slice("/", value.get_slice_count("/") - 1)
		value = value.trim_prefix("mixamorig:")
		value = value.trim_suffix("_Skele")
		if BONE_MAP.has(value) or value == "Reference":
			return value
	return ""


func _canonical_bone_name(value: String) -> String:
	var name := value.strip_edges()
	name = name.replace("mixamorig:", "")
	name = name.replace("mixamorig_", "")
	name = name.trim_suffix("_Skele")
	name = name.trim_suffix("_skele")
	return name.to_lower()

func _extract_source_bone(subnames: String, full_path: String) -> String:
	var candidate := subnames
	if candidate.is_empty() and full_path.contains(":"):
		candidate = full_path.get_slice(":", full_path.get_slice_count(":") - 1)
	if candidate.contains(":"):
		candidate = candidate.get_slice(":", candidate.get_slice_count(":") - 1)
	candidate = candidate.trim_prefix("mixamorig:")
	candidate = candidate.trim_suffix("_Skele")
	return candidate


func _retarget_bone_name(source_name: String, target_skeleton: Skeleton3D) -> String:
	# O nome retornado pela leitura da trilha é o nome REAL importado no FBX.
	# Ele pode vir como mixamorig:Hips_Skele, enquanto BONE_MAP usa Hips.
	# Compara os nomes normalizados para não exigir igualdade literal.
	var source_key := _canonical_bone_name(source_name)
	var mapped := ""
	for map_key in BONE_MAP.keys():
		if _canonical_bone_name(String(map_key)) == source_key:
			mapped = String(BONE_MAP[map_key])
			break
	if mapped.is_empty():
		return ""
	if target_skeleton.find_bone(mapped) < 0:
		return ""
	return mapped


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


func _track_exists(root: Node, path: NodePath) -> bool:
	var node := root.get_node_or_null(NodePath(String(path.get_concatenated_names())))
	if node == null:
		return false
	var sub := String(path.get_concatenated_subnames())
	if sub.is_empty():
		return true
	if node is Skeleton3D:
		return (node as Skeleton3D).find_bone(sub) >= 0
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		return mesh.find_blend_shape_by_name(sub.trim_prefix("blend_shapes/")) >= 0
	return true
