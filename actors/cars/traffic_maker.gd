class_name TrafficMaker
extends Node3D

## Function to overwrite for traffic generation
func launch_car() -> Node: return null

@export var continous_stream: bool = false
@export var is_active: bool = true
@export var cars_per_minute: float = 5.
@export_range(0., 1.) var cars_frequency_variance_percentage: float = 0.2
@export_range(0., 1.) var cars_start_force_variance_percentage: float = 0.2
@export var maximum_car_count = 20

func _sample_time_to_next_car_sec() -> float:
	return 60. / (cars_per_minute + (randf_range(-1., 1.) * cars_per_minute * cars_frequency_variance_percentage))

func _ready() -> void:
	if not is_in_group("TrafficMakers"): add_to_group("TrafficMakers")

func _attach_successor_summon_script(to: Node) -> void:
	to.finished.connect(func():
		var successor: Node = launch_car()
		_attach_successor_summon_script(successor)
	)

func count_cars() -> int:
	var num:int = 0
	num = get_child_count()
	print("active cars counted: "+str(num))
	return num

@onready var time_to_launch_car_sec: float = _sample_time_to_next_car_sec()
@onready var stop_timing: bool = false
func _process(delta: float) -> void:
	time_to_launch_car_sec -= delta
	if 0. > time_to_launch_car_sec and is_active and not stop_timing:
		if count_cars() < maximum_car_count:
			time_to_launch_car_sec = _sample_time_to_next_car_sec()
			var launched_car: Node = launch_car()
			if continous_stream:
				stop_timing = true
				_attach_successor_summon_script(launched_car)
		else:
			print("skipping spawning a car because there are too many already")
