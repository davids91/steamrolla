extends Node2D

func _ready() -> void:
	if LevelStructure.level_attribute_present("tutorials", "position"):
		queue_free()
	return

@export var transition_duration_sec: float = 0.3
@export var placement_duration_sec: float = 2.
@export var wrapup_duration_sec: float = 0.7
func start() -> void:
	var loop_tween: Tween = create_tween()
	visible = true
	loop_tween.set_loops()
	loop_tween.tween_property(%Mouse, "modulate", Color.WHITE, transition_duration_sec)
	loop_tween.tween_property(%PositionPathPivot, "progress_ratio", 0.8, placement_duration_sec).set_ease(Tween.EASE_IN_OUT)
	loop_tween.tween_callback(func():
		%CursorMover.update_position = false
		%Mouse.frame = 1
		get_tree().create_timer(transition_duration_sec).timeout.connect(
			func(): %Mouse.frame = 0
		)
	)
	loop_tween.tween_property(%PositionPathPivot, "progress_ratio", 1.0, wrapup_duration_sec).set_delay(transition_duration_sec)
	loop_tween.tween_callback(func(): %PositionPathPivot.progress_ratio = 0.)
	loop_tween.tween_property(%Mouse, "modulate", Color.TRANSPARENT, transition_duration_sec)
	loop_tween.tween_callback(func():
		%CursorMover.update_position = true
		create_tween().tween_property(self, "modulate", lerp(Color.WHITE, Color.TRANSPARENT, 0.5), wrapup_duration_sec)
	)

func fulfilled() -> void:
	LevelStructure.level_attribute_store("tutorials", "position")
	queue_free()
