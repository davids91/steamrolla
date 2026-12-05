class_name OrbitCamera3D extends Node3D

@export var orbit_speed: float = 0.005
@export var zoom_speed: float = 0.5
@export var panning_speed: float = 0.01

@onready var _camera_3d: Camera3D = %Camera3D
@onready var camera_anchor: Node3D = $CameraAnchor

func make_current() -> void: _camera_3d.make_current()
func get_current() -> bool: return _camera_3d.current
func get_view_origin() -> Vector3: return camera_anchor.global_position
func unproject_position(pos: Vector3) -> Vector2: return _camera_3d.unproject_position(pos)

@onready var camera_transform_before_transition: Transform3D
var transition_tween: Tween:
	set(v):
		if transition_tween: transition_tween.kill()
		transition_tween = v

## Moves the current camera into the place of the given one before it makes it the current
func transition_to(other: OrbitCamera3D, transition_duration_sec: float = 1.) -> Tween:
	$TransitionSound.play()
	if not transition_tween:
		camera_transform_before_transition = camera_anchor.transform
	transition_tween = create_tween()
	transition_tween.tween_property(camera_anchor, "global_transform", other.camera_anchor.global_transform, transition_duration_sec)
	transition_tween.tween_callback(func():
		other.make_current()
		camera_anchor.transform = camera_transform_before_transition
	)
	return transition_tween

@export var control_disabled: bool = false
func _unhandled_input(event: InputEvent) -> void:
	if not get_current() or control_disabled: return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var offset: Vector2 = event.screen_relative * orbit_speed
		_rotate_camera_by(offset)

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_anchor.position.z += zoom_speed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_anchor.position.z -= zoom_speed
			
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var offset: Vector3 = Vector3(-event.relative.x * panning_speed, event.relative.y * panning_speed, 0)
		var local_offset_transform: Transform3D = Transform3D(Basis.IDENTITY, offset)
		set_transform(transform * local_offset_transform)

func _rotate_camera_by(offset: Vector2) -> void:
	rotation.y -= offset.x
	rotation.x -= offset.y
	rotation.y = wrapf(rotation.y, -PI, PI)

@export var min_crash_for_shake: float = 1.
@export var max_crash_amount: float = 3.
@export var crash_shake_displacement: float = 1.4
@export var crash_smoothness: float = 0.8
@onready var crash_trajectory = Vector3.ZERO
func _process(_delta: float) -> void:
	crash_trajectory = crash_trajectory.limit_length(max_crash_amount)
	if crash_trajectory.length() >= min_crash_for_shake:
		_camera_3d.position = lerp(
			_camera_3d.position,
			Vector3(
				randf() * crash_trajectory.x * crash_shake_displacement,
				randf() * crash_trajectory.y * crash_shake_displacement,
				randf() * crash_trajectory.z * crash_shake_displacement,
			),
			crash_smoothness
		)
	else: _camera_3d.position = lerp(_camera_3d.position, Vector3.ZERO, crash_smoothness)
