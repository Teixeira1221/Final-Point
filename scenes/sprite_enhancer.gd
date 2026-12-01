extends Node2D

## Sistema para melhorar a qualidade visual dos sprites

# Configurações de melhoria para sprites do player
static func enhance_player_sprite(sprite: Sprite2D) -> void:
	# Melhorar filtro e qualidade de renderização
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	
	# Ajustar escala para melhor qualidade visual
	sprite.scale = Vector2(1.5, 1.5)
	
	# Adicionar shader para melhoria visual (se disponível)
	var shader_material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
		shader_type canvas_item;
		
		void fragment() {
			vec4 tex_color = texture(TEXTURE, UV);
			// Melhorar contraste e saturação
			tex_color.rgb = mix(tex_color.rgb, vec3(1.0), 0.1);
			tex_color.rgb = pow(tex_color.rgb, vec3(0.9));
			COLOR = tex_color;
		}
	"""
	shader_material.shader = shader
	sprite.material = shader_material

static func enhance_animation_quality(anim_player: AnimationPlayer) -> void:
	# Melhorar smoothness das animações
	anim_player.speed_scale = 1.0
	
	# Adicionar interpolação melhor se disponível
	for library_name in anim_player.get_animation_list():
		var animation = anim_player.get_animation(library_name)
		if animation:
			animation.step = 0.05  # Maior precisão

static func setup_high_quality_rendering(node: Node2D) -> void:
	# Configurações de alta qualidade para o nó principal
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	
	# Anti-aliasing se disponível
	if node.has_method("set_use_parent_material"):
		node.set_use_parent_material(true)
