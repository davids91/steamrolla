extends Camera3D

@export var target: Node3D

func _ready() -> void:
	# they are so far away we need aa to look nice
	get_viewport().msaa_3d = Viewport.MSAA_4X

func _process(delta: float) -> void:
	if not target or global_position == target.global_position: return

	# smoothly look at something
	var turn_speed: float = 8.0
	var desired_transform := global_transform.looking_at(target.global_position, Vector3.UP)
	global_transform.basis = global_transform.basis.slerp(desired_transform.basis,1.0-exp(-turn_speed * delta)).orthonormalized()
