extends Node2D

@export var view: OrbitCamera3D
@export var exit_duration_sec: float = 0.05
@export var arrow_update_speed: float = 500.

var arrows: Dictionary[RoadworkTool, UIArrow] = {}

var exit_tween: Tween
func fulfilled() -> void:
	if exit_tween or not visible: return
	LevelStructure.level_attribute_store("tutorials", "select")
	exit_tween = create_tween()
	for arrow in arrows.values():
		exit_tween.tween_property(arrow, "modulate", Color.TRANSPARENT, exit_duration_sec)
	exit_tween.tween_property($Mouse, "modulate", Color.TRANSPARENT, exit_duration_sec)
	exit_tween.tween_property($Label, "modulate", Color.TRANSPARENT, exit_duration_sec)
	exit_tween.tween_property($Panel, "modulate", Color.TRANSPARENT, exit_duration_sec)
	exit_tween.tween_callback(func(): queue_free())

const ARROW_TEMPLATE: PackedScene = preload("res://UI/visual_elements/ui_arrow.tscn")
func set_arrows(tools: Array[RoadworkTool]) -> void:
	for a in arrows: a.queue_free()
	for t in tools:
		arrows[t] = ARROW_TEMPLATE.instantiate()
		arrows[t].target = global_position
		add_child(arrows[t])

func _ready() -> void:
	assert(view != null, "Selection prompt requires the player view to update its arrows!")
	if LevelStructure.level_attribute_present("tutorials", "select"):
		queue_free()
		return
	$Mouse.play("default")

func _process(delta: float) -> void:
	for t in arrows.keys():
		arrows[t].target = arrows[t].target.move_toward(
			view.unproject_position(t.global_position), arrow_update_speed * delta
		)

func _on_tool_controller_tool_switch(_from: RoadworkTool, to: RoadworkTool) -> void:
	if to != null: fulfilled()
