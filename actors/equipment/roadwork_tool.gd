class_name RoadworkTool
extends CharacterBody3D

enum ControlMethods{
	## Tool is Dragged by mouse
	DRAGGED,

	## Tool is controlled through a @Trajectory
	## the function trajectory_drawn should be connected to @Trajectory:trajectory_drawn
	DRAWN,

	## Tool is controlled by a custom controller
	PILOTED
}

signal work_toggled(is_working: bool)
signal driver_intention_changed(is_moving: bool, forward: bool)

@export var default_color: Color = Color.WHITE
@export var tool_enum: ToolPanel.Tools = ToolPanel.Tools.UNKNOWN
@export var normalized_size: Vector2 = Vector2(0.1, 0.1) ## The size of the tool active part within the update shaders
@export_range(0., TAU) var tool_angle: float = 0. ## The persistent angle offset of the tool active part within the update shaders
@export_range(-10., 10.) var tool_strength: float = 0.5 ## The strength of the tool active part within the update shaders
@export_range(0., 1.) var tool_radius: float = 0.1 ## May not always be used
@export_range(0., 1.) var tool_responsiveness: float = 0.9 ## How sharp the tool updates the level
@export var controlled_by: ControlMethods = ControlMethods.DRAGGED
@export var has_payload: bool = false
@onready var payload_triggered: bool = false

func prepare_for_runway() -> void: pass
func entered_runway() -> void: pass
func exited_runway() -> void: pass
func set_color(_color: Color) -> void: pass
func reset_color() -> void: set_color(default_color)

func start_working() -> void:
	work_toggled.emit(true)
	is_working = true

func stop_working() -> void:
	work_toggled.emit(false)
	is_working = false
	is_highlighted = false
	_set_highlight(is_highlighted)

@export var min_distance_to_move: float = 0.25
## Interface for Roadwork tools dragged by the mouse
func work_at_cursor(target_position: Vector3) -> void:
	if controlled_by != ControlMethods.DRAGGED: return
	is_working = true
	var to_target: Vector3 = (target_position - global_position)
	if to_target.length() > min_distance_to_move:
		look_at(target_position)
		velocity = to_target * speed
		move_and_slide()

var trajectory_tween: Tween
var trajectory_reference_pos: Vector3
## Interface for Roadwork tools moved by a drawn trajectory
func trajectory_drawn(trajectory: PathFollow3D, duration_sec: float, call_when_done: Callable) -> void:
	# Do not start when not configured for this control, or multiple times at once
	if controlled_by != ControlMethods.DRAWN or trajectory_tween: return

	trajectory.progress_ratio = 0.
	global_position = trajectory.global_position
	start_working()
	trajectory_reference_pos = global_position
	get_tree().create_timer(0.0).timeout.connect(func():
		trajectory_tween = create_tween()
		trajectory_tween.tween_method(
			func(w: float):
				trajectory.progress_ratio = w
				trajectory_reference_pos = lerp(global_position, trajectory_reference_pos, inv_turn_responsiveness)
				look_at(trajectory_reference_pos)
				global_position = trajectory.global_position,
			0., 1., duration_sec
		).set_ease(Tween.EASE_IN_OUT).finished.connect(func():
			stop_working()
			trajectory_tween = null
			call_when_done.call()
		)
	)

@export_category("Camera shake from crash")
@export_range(0., 1.) var crash_decrease_percentage: float = 0.1
@export_range(0., 1.) var crash_responsiveness: float = 0.75
@export var crash_shake_displacement: float = 0.15
@onready var crash_trajectory: Vector3 = Vector3.ZERO
func crashed(body: Node3D, force: float) -> void:
	crash_trajectory += lerp(crash_trajectory, (global_position - body.global_position) * force, crash_responsiveness)

@export_category("Piloted Locomotion")
@export var speed: float = 5.0
@export var steering_angle: float = 1.0
@export var steering_epsilon: float = 0.001
@export var turning_speed: float = 0.25
@export var momentum_dampening: float = 0.8

var is_reversing: bool = false
var is_moving: bool = false
var movement_intent: Vector2
var direction: Vector3

## Interface for Piloted Roadwork tools
func handle_movement(delta: float) -> void:
	if not is_working: return
	if abs(movement_intent.y) > 0: velocity += basis.z * speed * -movement_intent.y * delta
	else: velocity += -velocity.sign() * velocity.abs() * momentum_dampening * delta
	if(abs(movement_intent.x) > steering_epsilon and abs(direction.z) > steering_epsilon):
		var rotate_amount: float = signf(direction.z) * steering_angle * movement_intent.x * turning_speed * delta
		rotate(Vector3.UP, rotate_amount)
		velocity = velocity.rotated(Vector3.UP, rotate_amount)

func _physics_process(delta: float) -> void:
	if controlled_by != ControlMethods.PILOTED and not is_working: return
	movement_intent = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backwards")
	direction = Vector3(movement_intent.x, 0, movement_intent.y).normalized()
	handle_movement(delta)
	move_and_slide()
	if is_reversing != (direction.z > 0.0) or is_moving != (direction.z != 0.0):
		driver_intention_changed.emit(direction.z != 0.0, direction.z > 0.0)

	is_reversing = direction.z > 0.0
	is_moving = direction.z != 0.0

	# Handle crash detection
	var crash_intensity: float = crash_trajectory.length()
	crash_trajectory = crash_trajectory.limit_length(crash_intensity - crash_intensity * crash_decrease_percentage)
	if has_node("OrbitCamera"):
		$OrbitCamera.crash_trajectory = crash_trajectory * crash_shake_displacement

@onready var previous_position: Vector3 = global_position
@onready var was_working: bool = is_working
@onready var is_working: bool = false:
	set(v):
		is_working = v
		previous_position = global_position

@export_range(0., 1.) var inv_turn_responsiveness: float = 0.25

static var highlighted_tools: Array[RoadworkTool] = [] # All highlighted tools are stored here
static var highlight_handler_chosen: bool
func _set_highlight(highlighted: bool) -> void:
	if not highlighted:
		highlighted_tools.erase(self)
		$ToolBubbleIndicator.show_tooltip(false)
	elif not highlighted_tools.has(self): highlighted_tools.push_back(self)

var is_highlighted: bool = false
func _on_body_representation_area_entered(area: Area3D) -> void:
	if area.name == "PlayerCursorBody" and area.get_parent().visible and not is_working:
		is_highlighted = true
		_set_highlight(is_highlighted)

func _on_body_representation_area_exited(area: Area3D) -> void:
	if area.name == "PlayerCursorBody" and area.get_parent().visible:
		is_highlighted = false
		_set_highlight(is_highlighted)

func _process(_delta: float) -> void:
	previous_position = lerp(previous_position, global_position, inv_turn_responsiveness)
