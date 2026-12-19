extends Node2D

@export var exit_duration_sec: float = 0.5
@export var blink_duration_sec: float = 0.35

func _ready() -> void:
	if LevelStructure.level_attribute_present("tutorials", "exit"):
		queue_free()
		return

var exit_tween: Tween
func fulfilled() -> void:
	if exit_tween: return
	LevelStructure.level_attribute_store("tutorials", "select")
	exit_tween = create_tween()
	exit_tween.tween_property($Label, "modulate", Color.TRANSPARENT, exit_duration_sec)
	exit_tween.tween_property($Thing, "modulate", Color.TRANSPARENT, exit_duration_sec)
	exit_tween.tween_callback(func(): queue_free())

@onready var time_to_switch_sec: float = blink_duration_sec
func _process(delta: float) -> void:
	time_to_switch_sec -= delta
	if 0. >= time_to_switch_sec:
		$Thing.visible = not $Thing.visible
		time_to_switch_sec = blink_duration_sec

@onready var tool_selected: bool = false
func _on_tool_controller_tool_switch(from: RoadworkTool, to: RoadworkTool) -> void:
	if( # Display exit prompt when a relevant tool is actually activated
		not tool_selected and to != null
		and to.controlled_by == RoadworkTool.ControlMethods.PILOTED
	):
		# Only display after positioning is set to true
		if not LevelStructure.level_attribute_present("tutorials", "position"):
			to.work_toggled.connect(
				func(is_working: bool):
					if is_working:
						tool_selected = true
						visible = true,
				CONNECT_ONE_SHOT
			)
		else:
			tool_selected = true
			visible = true
		return

	if tool_selected and from != null and to == null:
		LevelStructure.level_attribute_store("tutorials", "exit")
		fulfilled()
