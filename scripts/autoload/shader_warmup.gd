extends Node
## Renders the mobile frosted-glass shader once before the first modal needs it.
## The off-screen viewport is tiny and is destroyed immediately after warm-up.

const BLUR_SHADER_PATH: String = "res://assets/shaders/frosted_glass.gdshader"

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	call_deferred("_warm_up_blur_shader")

func _warm_up_blur_shader() -> void:
	if not ResourceLoader.exists(BLUR_SHADER_PATH):
		return
	var shader: Shader = ResourceLoader.load(BLUR_SHADER_PATH) as Shader
	if shader == null:
		return

	var warm_viewport := SubViewport.new()
	warm_viewport.name = "BlurShaderWarmupViewport"
	warm_viewport.size = Vector2i(32, 32)
	warm_viewport.disable_3d = true
	warm_viewport.transparent_bg = true
	warm_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	warm_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(warm_viewport)

	var canvas := Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	warm_viewport.add_child(canvas)

	var sample := ColorRect.new()
	sample.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("panel_size", Vector2(32.0, 32.0))
	material.set_shader_parameter("corner_radius", 5.0)
	sample.material = material
	canvas.add_child(sample)

	# Allow the SubViewport to submit and render the shader at least once.
	await get_tree().process_frame
	await get_tree().process_frame

	if is_instance_valid(warm_viewport):
		warm_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		warm_viewport.queue_free()
