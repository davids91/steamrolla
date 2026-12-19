extends Sprite3D

signal fulfilled()

func _ready() -> void:
	if LevelStructure.level_attribute_present(get_parent().get_name(), "drag"):
		queue_free()
		return
	%Mouse.play("default")

var drag_start: Vector3 = Vector3.ZERO
func start_drag() -> void: drag_start = global_position
func stop_drag() -> void: drag_start = Vector3.ZERO

@export var distance_for_acceptance: float = 5.
@export var exit_duration_sec: float = 3.
var exit_tween: Tween
func _process(_delta: float) -> void:
	if(
		drag_start != Vector3.ZERO and not exit_tween
		and (global_position - drag_start).length() > distance_for_acceptance
	):
		LevelStructure.level_attribute_store(get_parent().get_name(), "drag")
		fulfilled.emit()
		exit_tween = create_tween()
		exit_tween.tween_property(self, "modulate", Color.TRANSPARENT, exit_duration_sec)
		exit_tween.tween_callback(func(): queue_free())
