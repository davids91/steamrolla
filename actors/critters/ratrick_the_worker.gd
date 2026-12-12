extends Node3D

func _ready() -> void:
	$AnimationPlayer.play("jumping_out")

var in_proximity: Array[Node3D]
func _on_proximity_detector_body_entered(body: Node3D) -> void:
	#TechDebt: BirdReactable should be a group that spooks critters
	if body.is_in_group("BirdReactable") and not in_proximity.has(body):
		in_proximity.push_back(body)
	if not  in_proximity.is_empty(): $AnimationPlayer.play("jumping_in")

func _on_proximity_detector_body_exited(body: Node3D) -> void:
	in_proximity.erase(body)
	if in_proximity.is_empty(): $AnimationPlayer.play("jumping_out")
