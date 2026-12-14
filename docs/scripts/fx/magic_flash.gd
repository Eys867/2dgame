class_name MagicFlash
extends ColorRect
## Полноэкранная вспышка магии (шейдер + твин).
##
## Сцена собрана как CanvasLayer -> ColorRect, поэтому вспышка живёт в
## экранных координатах и не зависит от камеры.

@export var duration: float = 0.55

## strength: уровень магии 1..3 — влияет на яркость вспышки.
func play(strength: int) -> void:
	var shader_material: ShaderMaterial = material as ShaderMaterial
	if shader_material == null:
		return

	shader_material = shader_material.duplicate() as ShaderMaterial
	material = shader_material
	shader_material.set_shader_parameter("progress", 0.0)
	shader_material.set_shader_parameter(
		"power",
		clampf(0.45 + 0.2 * float(strength), 0.45, 1.0)
	)

	var tween: Tween = create_tween()
	tween.tween_method(_set_progress.bind(shader_material), 0.0, 1.0, duration)
	tween.tween_callback(_finish)

func _set_progress(value: float, shader_material: ShaderMaterial) -> void:
	shader_material.set_shader_parameter("progress", value)

func _finish() -> void:
	var root: Node = get_parent()
	if root != null:
		root.queue_free()
	else:
		queue_free()
