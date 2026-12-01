extends Node

## Gestor global de qualidade visual para sprites

signal quality_enhanced

# Configurações de qualidade global
var quality_settings: Dictionary = {
	"texture_filter": CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
	"animation_speed_multiplier": 1.0,
	"shader_enabled": true,
	"anti_aliasing": true
}

# Shader universal para melhoria de sprites
var enhancement_shader: Shader

func _ready() -> void:
	_create_enhancement_shader()
	apply_global_quality_settings()

func _create_enhancement_shader() -> void:
	enhancement_shader = Shader.new()
	enhancement_shader.code = """
		shader_type canvas_item;
		uniform float contrast = 1.1;
		uniform float brightness = 0.05;
		uniform float sharpness = 0.1;
		
		void fragment() {
			vec4 tex_color = texture(TEXTURE, UV);
			
			// Melhorar brilho e contraste
			tex_color.rgb += brightness;
			tex_color.rgb = mix(vec3(0.5), tex_color.rgb, contrast);
			
			// Reduzir serrilhado com blur seletivo
			if (sharpness > 0.0) {
				vec2 pixel_size = 1.0 / textureSize(TEXTURE);
				vec4 blurred = texture(TEXTURE, UV + pixel_size * 0.5) * 0.25;
				blurred += texture(TEXTURE, UV - pixel_size * 0.5) * 0.25;
				blurred += texture(TEXTURE, UV + vec2(pixel_size.x, -pixel_size.y) * 0.5) * 0.25;
				blurred += texture(TEXTURE, UV + vec2(-pixel_size.x, pixel_size.y) * 0.5) * 0.25;
				tex_color = mix(tex_color, blurred, sharpness);
			}
			
			COLOR = tex_color;
		}
	"""

func apply_global_quality_settings() -> void:
	# Aplicar configurações a todos os nós visíveis
	_enhance_node_recursive(get_tree().current_scene)
	quality_enhanced.emit()

func _enhance_node_recursive(node: Node) -> void:
	# Melhorar sprites
	if node is Sprite2D:
		_enhance_sprite(node as Sprite2D)
	
	# Melhorar animações
	if node is AnimationPlayer:
		_enhance_animation_player(node as AnimationPlayer)
	
	# Melhorar outros nós visuais
	if node is CanvasItem:
		_enhance_canvas_item(node as CanvasItem)
	
	# Recursivamente para todos os filhos
	for child in node.get_children():
		_enhance_node_recursive(child)

func _enhance_sprite(sprite: Sprite2D) -> void:
	# Aplicar filtro de alta qualidade
	sprite.texture_filter = quality_settings.texture_filter
	
	# Aplicar shader de melhoria
	if quality_settings.shader_enabled:
		var material := ShaderMaterial.new()
		material.shader = enhancement_shader
		sprite.material = material

func _enhance_animation_player(anim_player: AnimationPlayer) -> void:
	# Melhorar velocidade e smoothness
	var speed_mult = quality_settings.animation_speed_multiplier
	anim_player.speed_scale *= speed_mult
	
	# Melhorar precisão das animações
	for library_name in anim_player.get_animation_list():
		var animation = anim_player.get_animation(library_name)
		if animation:
			animation.step = 0.05  # Maior precisão

func _enhance_canvas_item(item: CanvasItem) -> void:
	# Aplicar anti-aliasing global
	if quality_settings.anti_aliasing:
		item.texture_filter = quality_settings.texture_filter

# Função para melhorar sprites específicos
func enhance_sprite_by_path(node_path: NodePath) -> void:
	var node = get_node_or_null(node_path)
	if node and node is Sprite2D:
		_enhance_sprite(node as Sprite2D)

# Configurações de qualidade (baixa, média, alta, ultra)
func set_quality_level(level: String) -> void:
	match level.to_lower():
		"low":
			quality_settings.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			quality_settings.animation_speed_multiplier = 0.8
			quality_settings.shader_enabled = false
		"medium":
			quality_settings.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			quality_settings.animation_speed_multiplier = 0.9
			quality_settings.shader_enabled = true
		"high":
			quality_settings.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			quality_settings.animation_speed_multiplier = 1.0
			quality_settings.shader_enabled = true
		"ultra":
			quality_settings.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			quality_settings.animation_speed_multiplier = 1.1
			quality_settings.shader_enabled = true
			quality_settings.anti_aliasing = true
	
	apply_global_quality_settings()
