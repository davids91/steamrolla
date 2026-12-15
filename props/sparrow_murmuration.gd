extends Node3D

# move in a big circle and wobble a bit!
# trying to fake a bird flock "murmuration"
# by moving the entire particle system around

@export var circle_radius: float = 32
@export var circle_speed: float = 1
@export var wobble_size: float = 12.0
@export var wobble_speed: float = 0.01

var _angle: float = 0.0
var _time: float = 10.0
var _noise: FastNoiseLite = FastNoiseLite.new()
var center_offset: Vector3 = Vector3.ZERO

func _ready() -> void:
	_noise.seed = randi()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	center_offset = global_position
	#center_offset.z -= circle_radius # hmm this seems wrong
	#center_offset.x -= circle_radius # hmm this seems wrong
	global_position = _calculate_target_position(0.0, 0.0)

func _process(delta: float) -> void:
	_angle += circle_speed * delta
	_time += delta * wobble_speed
	var target_pos: Vector3 = _calculate_target_position(_angle, _time)

	# point in movement direction: FIXME: very glitchy!!!!!!!!!?????????
	# works but it flickers like crazy
	# look_at(target_pos, Vector3.UP)
	
	# smoother?
	var target_transform = global_transform.looking_at(target_pos, Vector3.UP)
	var turn_speed = 8.0
	var weight = 1.0 - exp(-turn_speed * delta)
	global_transform = global_transform.interpolate_with(target_transform, weight)	

func _calculate_target_position(angle: float, time: float) -> Vector3:
	var base_x: float = cos(angle) * circle_radius
	var base_z: float = sin(angle) * circle_radius
	var noise_x: float = _noise.get_noise_2d(time, 0.0) * wobble_size
	var noise_y: float = _noise.get_noise_2d(time, 100.0) * wobble_size
	var noise_z: float = _noise.get_noise_2d(time, 200.0) * wobble_size
	return center_offset + Vector3(base_x + noise_x, noise_y, base_z + noise_z)
