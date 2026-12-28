class_name PuzzleSlot
extends Node3D

@export var target_piece_id: String = ""
@export var is_occupied: bool = false
@export var snap_distance: float = 0.75
@export var rotation_tolerance_deg: float = 10.0
@export var required_edges: Dictionary = {"n": 0, "e": 0, "s": 0, "w": 0}


func check_snap(piece: PuzzlePiece) -> bool:
	if is_occupied or piece == null:
		return false
	if target_piece_id != "" and piece.piece_id != target_piece_id:
		return false

	var offset_xz: Vector2 = Vector2(
		piece.global_position.x - global_position.x,
		piece.global_position.z - global_position.z
	)
	if offset_xz.length() > snap_distance:
		return false

	var angle_diff_rad: float = absf(angle_difference(piece.target_rotation.y, global_rotation.y))
	if rad_to_deg(angle_diff_rad) > rotation_tolerance_deg:
		return false

	# Check required edges socket compatibility if specified
	if not required_edges.is_empty():
		var piece_edges: Dictionary = piece.get_rotated_edges()
		for key: String in ["n", "e", "s", "w"]:
			if required_edges.has(key) and piece_edges.has(key):
				if int(required_edges[key]) != int(piece_edges[key]):
					return false

	return true

