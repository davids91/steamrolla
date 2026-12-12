extends Label


func _ready() -> void:
	if LevelStructure.level_attribute_present("tutorials", "objectives"):
		queue_free()

@export var blink_interval_sec: float = 0.13
@export var start_display_delay_sec: float = 5.
@onready var lines_shown: bool = true
@onready var time_to_switch_sec: float = blink_interval_sec
@onready var time_to_show_sec: float = start_display_delay_sec
func _process(delta: float) -> void:
	time_to_switch_sec -= delta
	time_to_show_sec -= delta
	if 0. >= time_to_switch_sec:
		time_to_switch_sec = blink_interval_sec
		if lines_shown: $ExclamationLines.modulate = Color.TRANSPARENT
		else: $ExclamationLines.modulate = Color.WHITE
		lines_shown = not lines_shown
	
	if 0. > time_to_show_sec:
		visible = true

func _on_objective_panel_panel_shown() -> void:
	LevelStructure.level_attribute_store("tutorials", "objectives")
	queue_free()
