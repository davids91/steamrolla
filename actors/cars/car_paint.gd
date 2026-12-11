extends MeshInstance3D

func _ready() -> void:
	randomizeMaterialColor()

func randomizeMaterialColor() -> void:
	var hue = randf_range(0.0,1.0) # any color hue
	var saturation = randf_range(0.25,1.0) # very rainbowy
	var val = randf_range(0.5, 1.0) # only lighter tints
	var random_tint = Color.from_hsv(hue,saturation,val)
	var mat:ShaderMaterial = get_active_material(0)
	mat.set_shader_parameter("albedo", random_tint)
