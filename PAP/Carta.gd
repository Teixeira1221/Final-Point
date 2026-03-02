extends Area2D

@onready var indicador = $"../CanvasLayer/IndicadorE"
@onready var caixa_texto = $"../CanvasLayer/CaixaTexto"
@onready var texto_label = $"../CanvasLayer/CaixaTexto/Label"

func _ready():
	monitoring = true
	monitorable = true
	indicador.visible = false
	caixa_texto.visible = false

func _process(delta):
	var player_perto = false

	for body in get_overlapping_bodies():
		if body.name == "player":
			player_perto = true

	indicador.visible = player_perto

	if player_perto and Input.is_action_just_pressed("interagir"):
		print("APERTOU E")
		caixa_texto.visible = !caixa_texto.visible
		indicador.visible = !caixa_texto.visible
		texto_label.text = "não te posso dizer quem sou porém posso te dizer o que se passou. O líder Z da comunidade dicionário mandou as letras 'A, H, T' matar os teus pais com uma denúncia anónima de homicídio e tentativa de esconder o corpo da vítima. Encontra-me na gruta da leitura caso queiras saber o que realmente aconteceu."
