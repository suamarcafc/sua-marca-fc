extends Node
class_name MocapRetargeter

## Loads the supplied iClone FBX scenes and transfers their animation tracks
## onto the player's imported skeleton by matching bone names.

const MOTION_DIR := "res://assets/mocap/iclone"

var loaded_count := 0
var skipped: Array[String] = []

func install_on_player(visual: Node3D, target_player: AnimationPlayer) -> int:
	if visual == null or target_player == null:
		return 0
	var target_skeleton := _find_skeleton(visual)
	if target_skeleton == null:
		push_warning("Mocap: no Skeleton3D found in player.glb")
		return 0

	var target_root := target_player.get_node_or_null(target_player.root_node)
	if target_root == null:
		target_root = visual
	var target_skeleton_path := target_root.get_path_to(target_skeleton)
	var library := AnimationLibrary.new()
	var files := DirAccess.get_files_at(MOTION_DIR)
	files.sort()

	for file_name in files:
		if not file_name.to_lower().ends_with(".fbx"):
			continue
		var source_scene := load(MOTION_DIR.path_join(file_name)) as PackedScene
		if source_scene == null:
			skipped.append(file_name + ": import FBX failed")
			continue
		var source_instance := source_scene.instantiate()
		var source_anim := _find_animation_player(source_instance)
		var source_skeleton := _find_skeleton(source_instance)
		if source_anim == null or source_skeleton == null:
			skipped.append(file_name + ": missing AnimationPlayer/Skeleton3D")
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
			var mapped_tracks := 0
			for track_index in range(clip.get_track_count()):
				var old_path := clip.track_get_path(track_index)
				var old_text := String(old_path)
				var source_text := String(source_skeleton_path)
				if old_text.begins_with(source_text):
					var new_text := String(target_skeleton_path) + old_text.substr(source_text.length())
					clip.track_set_path(track_index, NodePath(new_text))
					mapped_tracks += 1
			# remove faixas que não existem no boneco (rosto, ossos com outro nome)
			var total := clip.get_track_count()
			for i in range(total - 1, -1, -1):
				if not _track_exists(target_root, clip.track_get_path(i)):
					clip.remove_track(i)
			mapped_tracks = clip.get_track_count()
			print("Mocap ", file_name, ": ", mapped_tracks, " de ", total, " faixas servem no boneco")
			if mapped_tracks == 0:
				continue
			var safe_name := prefix + "_" + String(animation_name).to_lower().replace(" ", "_")
			if library.has_animation(safe_name):
				continue
			library.add_animation(safe_name, clip)
		source_instance.free()

	if library.get_animation_list().size() > 0:
		if target_player.has_animation_library("mocap"):
			target_player.remove_animation_library("mocap")
		target_player.add_animation_library("mocap", library)
		loaded_count = library.get_animation_list().size()
	return loaded_count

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
