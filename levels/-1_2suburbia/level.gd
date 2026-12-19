extends BaseLevel


func _on_left_road_car_detector_body_entered(body: Node3D) -> void:
	if body is MovingCar and not body.crashed and not $HUD.is_objective_completed("left_road"):
		$HUD.objective_complete("left_road")

func _on_right_road_car_detector_body_entered(body: Node3D) -> void:
	if body is MovingCar and not body.crashed and not $HUD.is_objective_completed("right_road"):
		$HUD.objective_complete("right_road")

func _on_middle_road_car_detector_body_entered(body: Node3D) -> void:
	if body is MovingCar and not body.crashed and not $HUD.is_objective_completed("middle_road"):
		$HUD.objective_complete("middle_road")
