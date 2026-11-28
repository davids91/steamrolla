extends BaseLevel

func _ready() -> void:
	super()
	if $HUD.is_objective_completed("bomb_set_off"):
		%AsphaltBomb.queue_free()

	if $HUD.is_objective_completed("flowers"):
		$FireHydrant.object_hitting_hydrant = $PlayerView
		$FireHydrant.already_crushed = true
	else: $Flowers.dry_me(0.4)

@export var bomb_flash_duration: float = 0.3
func _on_asphalt_bomb_asphalt_bomb_exploded(_blast_pos: Vector3, _explode_radius: float, _amount_to_add_asphalt: float) -> void:
	$HUD.objective_complete("bomb_set_off")
	(
		create_tween().tween_property($HUD/ScreenBlocker, "modulate", Color.WHITE, bomb_flash_duration)
		.set_ease(Tween.EASE_IN)
		.finished.connect(
			func():create_tween().tween_property($HUD/ScreenBlocker, "modulate", Color.TRANSPARENT, bomb_flash_duration).set_ease(Tween.EASE_OUT)
		)
	)

func _on_fire_hydrant_water_spouts() -> void:
	$HUD.objective_complete("flowers")
