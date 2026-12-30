extends Node
## Renders the mobile frosted-glass shader before the first modal needs it.
## A tiny texture consumer makes the SubViewport render target active, without
## displaying the sample on the game UI.

const BLUR_SHADER_PATH: String = "res://assets/shaders/frosted_glass.gdshader"
const WARMUP_SIZE: Vector2i = Vector2i(32, 32)

var warmup_finished: bool = false

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		warmup_finished = true
		return
	call_deferred("_warm_up_blur_shader")

func _create_texture_consumer(viewport: SubViewport) -> TextureRect:
	var layer := CanvasLayer.new()
	layer.name = "BlurShaderWarmupTextureLayer"
	layer.layer = 127
	add_child(layer)

	var consumer := TextureRect.new()
	consumer.name = "BlurShaderWarmupTextureConsumer"
	consumer.texture = viewport.get_texture()
	consumer.position = Vector2.ZERO
	consumer.size = Vector2.ONE
	consumer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	consumer.stretch_mode = TextureRect.STRETCH_SCALE
	consumer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	consumer.modulate = Color(1.0, 1.0, 1.0, 0.0)
	layer.add_child(consumer)
	return consumer

func _warm_up_blur_shader() -> void:
	if not ResourceLoader.exists(BLUR_SHADER_PATH):
		warmup_finished = true
		return
	var shader: Shader = ResourceLoader.load(BLUR_SHADER_PATH) as Shader
	if shader == null:
		warmup_finished = true
		return

	var warm_viewport := SubViewport.new()
	warm_viewport.name = "BlurShaderWarmupViewport"
	warm_viewport.size = WARMUP_SIZE
	warm_viewport.disable_3d = true
	warm_viewport.transparent_bg = true
	warm_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	warm_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(warm_viewport)

	var canvas := Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	warm_viewport.add_child(canvas)

	var sample := ColorRect.new()
	sample.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("panel_size", Vector2(float(WARMUP_SIZE.x), float(WARMUP_SIZE.y)))
	material.set_shader_parameter("corner_radius", 5.0)
	sample.material = material
	canvas.add_child(sample)

	# The texture consumer is required for a SubViewport to be rendered.
	var consumer: TextureRect = _create_texture_consumer(warm_viewport)
	if is_instance_valid(consumer):
		await RenderingServer.frame_post_draw

	if is_instance_valid(warm_viewport):
		warm_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		warm_viewport.queue_free()
	if is_instance_valid(consumer):
		var consumer_layer: Node = consumer.get_parent()
		if is_instance_valid(consumer_layer):
			consumer_layer.queue_free()
	warmup_finished = true
