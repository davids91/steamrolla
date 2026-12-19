class_name RollerController
extends RoadworkTool

func start_working() -> void:
	if get_node_or_null("KeyPrompt"): $KeyPrompt.is_enabled = true
	$ToolBubbleIndicator.visible = false
	super()

func stop_working() -> void:
	if get_node_or_null("KeyPrompt"): $KeyPrompt.is_enabled = false
	$ToolBubbleIndicator.visible = true
	$SqueezeSound.stop()
	super()

func handle_movement(delta: float) -> void:
	super(delta)
	velocity = velocity.limit_length(speed)

func prepare_for_runway() -> void:
	$ToolBubbleIndicator.visible = false

var is_on_asphalt: bool = false
var was_on_asphalt: bool = is_on_asphalt
var connected_chunk: RoadChunk
func _on_asphalt_detector_body_entered(body: Node3D) -> void:
	if not connected_chunk or body is RoadChunkBody:
		connected_chunk = body.get_parent() as RoadChunk

func _on_asphalt_detector_body_exited(body: Node3D) -> void:
	if body == connected_chunk: connected_chunk = null

func _ready() -> void:
	# Only keep smoke particles on desktop
	if not (OS.has_feature("windows") or OS.has_feature("linux") or OS.has_feature("macos")):
		$Steam.queue_free()

@export var wheel_rotation_multiplier: float = 0.01
func _process(delta: float) -> void:
	super(delta)

	# Handle positioning of Floor raycast
	$FloorRaycast.global_position.x = global_position.x
	$FloorRaycast.global_position.y = global_position.y + 30.
	$FloorRaycast.global_position.z = global_position.z

	# Handle wheel rotation
	%WheelLeft.rotation.x += movement_intent.y * velocity.length() * wheel_rotation_multiplier
	%WheelRight.rotation.x += -movement_intent.y * velocity.length() * wheel_rotation_multiplier

@export var forward_collision_dampening: float = 0.95
@export var squeeze_shake_amplitude: float = 1.
@export var squeeze_shake_strength: float = 0.05
@onready var original_speed: float = speed
func _physics_process(delta: float) -> void:
	if Input.is_action_pressed("deploy_payload"): speed = original_speed / 2.
	else: speed = original_speed

	# Shake camera gently when squeezing
	if is_working and $ForwardShapeCast.is_colliding() and not is_reversing and is_on_asphalt:
		$OrbitCamera.position = lerp(
			$OrbitCamera.position,
			squeeze_shake_amplitude * Vector3(randf_range(-1., 1.), randf_range(-1., 1.), randf_range(-1., 1.)),
			squeeze_shake_strength
		)
	else: $OrbitCamera.position = Vector3.ZERO

	super(delta)
	(func(): # Handle asphalt detection
		if connected_chunk:
			var asphalt_quantity: float = await connected_chunk.get_asphalt_quantity_at(global_position)
			is_on_asphalt = 0. < asphalt_quantity
			if(
				is_reversing != (direction.z > 0.0) or is_moving != (direction.z != 0.0)
				or was_on_asphalt != is_on_asphalt
			):
				var sound_should_be_playing: bool = (direction.z != 0.0) and is_on_asphalt
				if sound_should_be_playing: # Play from a random time within the length of the audio stream if not already playing
					if not $SqueezeSound.playing: $SqueezeSound.play(randf() * 1.89)
				else: $SqueezeSound.stop()
			was_on_asphalt = is_on_asphalt
	).call_deferred()

	# Stick to the ground
	if is_working and $FloorRaycast.get_collision_point():
		global_position.y = $FloorRaycast.get_collision_point().y

	# Slow down roller when there's anything in front
	if is_working and $ForwardShapeCast.is_colliding() and not is_reversing:
		velocity = velocity.limit_length(velocity.length() * forward_collision_dampening)
		if get_node_or_null("Steam"): $Steam.emitting = is_on_asphalt
		$OrbitCamera.crash_trajectory = $OrbitCamera.crash_trajectory
	else:
		if get_node_or_null("Steam"): $Steam.emitting = false
