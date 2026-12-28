class_name Main
extends Node3D

signal puzzle_completed

const ISO_ROTATION_DEG: Vector3 = Vector3(-35.264, 45.0, 0.0)
const GROUND_PLANE: Plane = Plane(Vector3.UP, 0.0)

@export var camera: Camera3D
@export var drag_elevation: float = 0.2
@export var grid_size: Vector2i = Vector2i(2, 2)
@export var cell_spacing: float = 1.0


@onready var completion_label: Label = $CanvasLayer/CompletionLabel

var _pieces: Array[PuzzlePiece] = []
var _slots: Array[PuzzleSlot] = []
var _dragged_piece: PuzzlePiece = null
var _drag_offset: Vector3 = Vector3.ZERO
var _drag_start_y: float = 0.0
var is_completed: bool = false


	_setup_modular_grid()



func _ready() -> void:
	camera = _find_camera()
func _setup_modular_grid() -> void:
	for slot: PuzzleSlot in _slots:
		var mesh_inst: MeshInstance3D = slot.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if mesh_inst != null and mesh_inst.material_override == null:
			var mat: Material = mesh_inst.get_surface_override_material(0)
			if mat == null and mesh_inst.mesh != null:
				mat = mesh_inst.mesh.material
			if mat != null:
				mesh_inst.material_override = mat.duplicate()

	for piece: PuzzlePiece in _pieces:
		var mesh_inst: MeshInstance3D = piece.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if mesh_inst != null and mesh_inst.material_override == null:
			var mat: Material = mesh_inst.get_surface_override_material(0)
			if mat == null and mesh_inst.mesh != null:
				mat = mesh_inst.mesh.material
			if mat != null:
				mesh_inst.material_override = mat.duplicate()

	_setup_isometric_camera()
	_collect_puzzle_nodes()
	if not puzzle_completed.is_connected(_on_puzzle_completed):
		puzzle_completed.connect(_on_puzzle_completed)


func _process(_delta: float) -> void:
	if _dragged_piece == null:
		return
	var hit: Variant = _get_mouse_ground_position()
	if hit is Vector3:
		var hit_pos: Vector3 = hit
		var target_pos: Vector3 = hit_pos + _drag_offset
		target_pos.y = drag_elevation
		_dragged_piece.global_position = target_pos


func _input(event: InputEvent) -> void:
	if _dragged_piece == null:
		return
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and not mouse_event.pressed:
			_release_dragged_piece()


func _setup_isometric_camera() -> void:
	if camera == null:
		push_warning("Main: Camera3D bulunamadı.")
		return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees = ISO_ROTATION_DEG


func _find_camera() -> Camera3D:
	if camera != null:
		return camera
	var direct_cam: Camera3D = get_node_or_null("Camera3D") as Camera3D
	if direct_cam != null:
		return direct_cam
	var found_cameras: Array[Node] = find_children("*", "Camera3D", true, false)
	if not found_cameras.is_empty():
		return found_cameras[0] as Camera3D
	return get_viewport().get_camera_3d()


func _collect_puzzle_nodes() -> void:
	_pieces.clear()
	_slots.clear()
	_collect_recursive(self)
	for group_name: String in ["puzzle_pieces", "puzzle_piece"]:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			_register_piece(node)
	for group_name: String in ["puzzle_slots", "puzzle_slot"]:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			_register_slot(node)


func _collect_recursive(root: Node) -> void:
	for child: Node in root.get_children():
		_register_piece(child)
		_register_slot(child)
		_collect_recursive(child)


func _register_piece(node: Node) -> void:
	if not (node is PuzzlePiece):
		return
	var piece: PuzzlePiece = node as PuzzlePiece
	if not _pieces.has(piece):
		_pieces.append(piece)
	if not piece.drag_requested.is_connected(_on_piece_drag_requested):
		piece.drag_requested.connect(_on_piece_drag_requested)


func _register_slot(node: Node) -> void:
	if not (node is PuzzleSlot):
		return
	var slot: PuzzleSlot = node as PuzzleSlot
	if not _slots.has(slot):
		_slots.append(slot)


func _get_mouse_ground_position() -> Variant:
	if camera == null:
		return null
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_origin: Vector3 = camera.project_ray_origin(mouse_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(mouse_pos)
	return GROUND_PLANE.intersects_ray(ray_origin, ray_dir)


func _on_piece_drag_requested(piece: PuzzlePiece) -> void:
	if is_completed or _dragged_piece != null or piece.is_snapped:
		return
	_dragged_piece = piece
	_dragged_piece.is_dragging = true
	_drag_start_y = _dragged_piece.global_position.y

	var hit: Variant = _get_mouse_ground_position()
	if hit is Vector3:
		var hit_pos: Vector3 = hit
		_drag_offset = Vector3(
			_dragged_piece.global_position.x - hit_pos.x,
			0.0,
			_dragged_piece.global_position.z - hit_pos.z
		)
	else:
		_drag_offset = Vector3.ZERO


func _release_dragged_piece() -> void:
	if _dragged_piece == null:
		return
	var piece: PuzzlePiece = _dragged_piece
	_dragged_piece = null
	piece.is_dragging = false

	var best_slot: PuzzleSlot = _find_nearest_valid_slot(piece)
	if best_slot != null:
		best_slot.is_occupied = true
		piece.snap_to(best_slot.global_position, best_slot.global_rotation)
		_check_puzzle_completion()
	else:
		piece.global_position.y = _drag_start_y


func _check_puzzle_completion() -> void:
	if is_completed or _slots.is_empty():
		return
	var snapped_count: int = 0
	for slot: PuzzleSlot in _slots:
		if slot.is_occupied:
			snapped_count += 1
	if snapped_count >= _slots.size():
		is_completed = true
		print("Puzzle completed!")
		puzzle_completed.emit()


func _on_puzzle_completed() -> void:
	if completion_label != null:
		completion_label.visible = true
		completion_label.pivot_offset = completion_label.size * 0.5
		completion_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
		completion_label.scale = Vector2(0.85, 0.85)

		var tween := create_tween()
		tween.set_parallel(true)
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(completion_label, "modulate:a", 1.0, 0.45)
		tween.tween_property(completion_label, "scale", Vector2.ONE, 0.45)



func _find_nearest_valid_slot(piece: PuzzlePiece) -> PuzzleSlot:
	var best_slot: PuzzleSlot = null
	var best_dist: float = INF

	for slot: PuzzleSlot in _slots:
		if not slot.check_snap(piece):
			continue
		var dist: float = Vector2(
			piece.global_position.x - slot.global_position.x,
			piece.global_position.z - slot.global_position.z
		).length()
		if dist < best_dist:
			best_dist = dist
			best_slot = slot

	return best_slot
