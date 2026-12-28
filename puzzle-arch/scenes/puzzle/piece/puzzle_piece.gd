class_name PuzzlePiece
extends Area3D

signal drag_requested(piece: PuzzlePiece)

@export var piece_id: String = ""
@export var rotate_duration: float = 0.15
@export var snap_duration: float = 0.2
@export var edge_sockets: Dictionary = {"n": 0, "e": 0, "s": 0, "w": 0}

var is_dragging: bool = false
var is_snapped: bool = false
var target_rotation: Vector3 = Vector3.ZERO

var _rotate_tween: Tween = null
var _snap_tween: Tween = null
var _dissolve_tween: Tween = null
var _bounce_tween: Tween = null

@onready var snap_player: AudioStreamPlayer3D = get_node_or_null("SnapPlayer")


func _ready() -> void:
	input_ray_pickable = true
	if not input_event.is_connected(_on_input_event):
		input_event.connect(_on_input_event)
	target_rotation = global_rotation


func _unhandled_input(event: InputEvent) -> void:
	if not is_dragging or is_snapped:
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_R:
			rotate_90()
			get_viewport().set_input_as_handled()


func rotate_90() -> void:
	if is_snapped:
		return
	target_rotation.y += PI * 0.5
	_rotate_sockets_clockwise()
	if _rotate_tween != null and _rotate_tween.is_valid():
		_rotate_tween.kill()
	_rotate_tween = create_tween()
	_rotate_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_rotate_tween.tween_property(self, "global_rotation:y", target_rotation.y, rotate_duration)


func _rotate_sockets_clockwise() -> void:
	var temp: int = int(edge_sockets.get("n", 0))
	edge_sockets["n"] = int(edge_sockets.get("w", 0))
	edge_sockets["w"] = int(edge_sockets.get("s", 0))
	edge_sockets["s"] = int(edge_sockets.get("e", 0))
	edge_sockets["e"] = temp


func get_rotated_edges() -> Dictionary:
	return edge_sockets


func snap_to(slot_pos: Vector3, slot_rot: Vector3) -> void:
	is_dragging = false
	is_snapped = true

	if _rotate_tween != null and _rotate_tween.is_valid():
		_rotate_tween.kill()
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()

	var target_rot: Vector3 = Vector3(
		slot_rot.x,
		global_rotation.y + angle_difference(global_rotation.y, slot_rot.y),
		slot_rot.z
	)
	target_rotation = target_rot

	_snap_tween = create_tween()
	_snap_tween.set_parallel(true)
	_snap_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_snap_tween.tween_property(self, "global_position", slot_pos, snap_duration)
	_snap_tween.tween_property(self, "global_rotation", target_rot, snap_duration)
	
	_snap_tween.chain().tween_callback(play_snap_effect)
	_snap_tween.chain().tween_callback(play_snap_bounce)
	_snap_tween.chain().tween_callback(_play_snap_sound)


func play_snap_effect() -> void:
	var mesh_inst: MeshInstance3D = get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh_inst == null:
		return
	var mat: Material = mesh_inst.get_surface_override_material(0)
	if mat == null:
		mat = mesh_inst.mesh.material if mesh_inst.mesh != null else null
	if mat is ShaderMaterial:
		var shader_mat: ShaderMaterial = mat as ShaderMaterial
		if _dissolve_tween != null and _dissolve_tween.is_valid():
			_dissolve_tween.kill()
		_dissolve_tween = create_tween()
		_dissolve_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_dissolve_tween.tween_method(
			func(val: float) -> void: shader_mat.set_shader_parameter("dissolve_progress", val),
			0.0, 1.0, 0.6
		)


func play_snap_bounce() -> void:
	var mesh_inst: MeshInstance3D = get_node_or_null("MeshInstance3D") as MeshInstance3D
	var target_node: Node3D = mesh_inst if mesh_inst != null else self

	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()

	_bounce_tween = create_tween()
	_bounce_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_property(target_node, "scale", Vector3(1.06, 0.90, 1.06), 0.1)
	_bounce_tween.chain().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_property(target_node, "scale", Vector3.ONE, 0.25)


func _play_snap_sound() -> void:
	if snap_player != null and snap_player.stream != null:
		snap_player.pitch_scale = randf_range(0.95, 1.06)
		snap_player.play()


func _on_input_event(
	_camera: Node,
	event: InputEvent,
	_event_position: Vector3,
	_normal: Vector3,
	_shape_idx: int
) -> void:
	if is_snapped:
		return
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			drag_requested.emit(self)



