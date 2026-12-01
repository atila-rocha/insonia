extends CanvasLayer

## HUD de jogo. Escuta o jogador pelo grupo para continuar funcionando mesmo
## quando a cena do personagem for trocada.
## A quantidade de comida vem do ConfiguracoesGlobais (persistida entre fases);
## o export abaixo é só a última exibida (fallback de inicialização).
@export var quantidade_comida: int = 0

@onready var barra_vida: Control = $Interface/MarginContainer/Linha/BarraVida
@onready var texto_comida: Label = $Interface/Comida/Quantidade
@onready var power_ups: Control = $Interface/MarginContainer2/PowerUps
@onready var cartao_pulo_duplo: Control = $Interface/MarginContainer2/PowerUps/PuloDuplo

var _jogador: Node


func _ready() -> void:
	# Comida é persistida entre fases (power_ups.cfg); mostra a carga salva.
	definir_comida(ConfiguracoesGlobais.obter_comida())

	# Painel de Pulo Duplo visível apenas se já desbloqueado.
	cartao_pulo_duplo.visible = ConfiguracoesGlobais.obter_pulo_duplo()

	call_deferred("conectar_jogador")
	call_deferred("_esconder_power_ups_apos_tempo")


func _esconder_power_ups_apos_tempo() -> void:
	await get_tree().create_timer(10.0).timeout
	power_ups.visible = false


func conectar_jogador() -> void:
	var jogadores := get_tree().get_nodes_in_group("jogador")
	if jogadores.is_empty():
		return

	_jogador = jogadores.front()
	if _jogador.has_signal("vida_alterada"):
		_jogador.vida_alterada.connect(_ao_alterar_vida)
	if _jogador.has_signal("comida_alterada"):
		_jogador.comida_alterada.connect(_ao_alterar_comida)

	# Resincroniza com o autoload a cada conexão (a carga pode ter mudado entre
	# fases ou por um script de teste dar comida inicial).
	definir_comida(ConfiguracoesGlobais.obter_comida())

	# Mostra o painel de Pulo Duplo apenas se o power-up estiver desbloqueado.
	cartao_pulo_duplo.visible = ConfiguracoesGlobais.obter_pulo_duplo()

	var maxima: int = _jogador.obter_vida_maxima() if _jogador.has_method("obter_vida_maxima") else 100
	var atual: int = _jogador.get("vida") if _jogador.get("vida") != null else maxima
	_ao_alterar_vida(atual, maxima)


func _ao_alterar_vida(atual: int, maxima: int) -> void:
	barra_vida.definir_vida(atual, maxima)


func _ao_alterar_comida(quantidade: int) -> void:
	definir_comida(quantidade)


func definir_comida(quantidade: int) -> void:
	quantidade_comida = max(quantidade, 0)
	texto_comida.text = "COMIDA: x%d" % quantidade_comida
