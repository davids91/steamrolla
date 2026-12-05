@tool
class_name UIArrow
extends Node2D

@export var target: Vector2 = Vector2.ZERO

func _process(_delta: float) -> void:
	var to_me: Vector2 = global_position - target
	var dir_to_me: Vector2 = to_me.normalized()
	var distance_to_me: float = to_me.length()
	$Head.global_position = target + dir_to_me * $Head.texture.get_width() * 0.5
	$Tail.scale.x = (distance_to_me - $Head.texture.get_width() * 0.5) / $Tail.texture.get_width()
	$Tail.global_position = target + dir_to_me * ($Head.texture.get_width() + $Tail.texture.get_width() * 0.5 * $Tail.scale.x)
	$Head.look_at(target)
	$Tail.look_at(target)
