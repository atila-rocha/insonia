extends Area2D

@onready var label_interagir: Label = $LabelInteragir

# Aqui criamos uma caixinha no Inspector para você arrastar o destino específico de cada escada
@export var destino: Marker2D 

var player_na_area: bool = false
var player_referencia: Node2D = null

func _ready() -> void:
	if label_interagir:
		label_interagir.visible = false

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("jogador"):
		player_na_area = true
		player_referencia = body
		if label_interagir:
			label_interagir.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("jogador"):
		player_na_area = false
		player_referencia = null
		if label_interagir:
			label_interagir.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if player_na_area and event.is_action_pressed("interagir"):
		interagir()

func interagir() -> void:
	if GerenciadorTransicao:
		GerenciadorTransicao.fade_e_teleportar(self)
	else:
		executar_teleporte()

func executar_teleporte() -> void:
	if player_referencia and destino:
		# Teleporta o player para a posição exata do Marker2D de destino configurado
		player_referencia.global_position = destino.global_position
