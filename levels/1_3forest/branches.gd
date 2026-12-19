extends Node

func _ready() -> void:
	for c in get_children(): if c is RigidBody3D:
		c.body_entered.connect(func(body: Node):if body is RoadworkTool: $BranchCrackSound.play())
