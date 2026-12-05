extends Label3D

func start() -> void:
	visible = true

func fulfilled() -> void:
	LevelStructure.level_attribute_store(get_parent().get_name(), "refill")
	queue_free()

func _ready() -> void:
	if LevelStructure.level_attribute_present(get_parent().get_name(), "refill"):
		queue_free()
