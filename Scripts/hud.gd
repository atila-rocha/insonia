extends CanvasLayer

## HUD de jogo. Escuta o jogador pelo grupo para continuar funcionando mesmo
## quando a cena do personagem for trocada.
## A quantidade de comida vem do ConfiguracoesGlobais (persistida entre fases);
## o export abaixo é só a última exibida (fallback de inicialização).
@export var quantidade_comida: int = 0

## Efeito de "pouca sanidade": dessatura/tinge de vermelho a tela e mostra
## frases de desprezo quando o jogador está com a vida baixa. Some quando a
## sanidade sobe (ex.: cura descansando no banquinho). Criado em código.
var _efeito_sanidade: Node

@onready var barra_vida: Control = $Interface/MarginContainer/Linha/BarraVida
@onready var texto_comida: Label = $Interface/Comida/Quantidade
@onready var power_ups: Control = $Interface/MarginContainer2/ColunaPoderes/PowerUps
@onready var titulo_poderes: Control = $Interface/MarginContainer2/ColunaPoderes/Titulo
@onready var cartao_pulo_duplo: Control = $Interface/MarginContainer2/ColunaPoderes/PowerUps/PuloDuplo
@onready var cartao_sprint: Control = $Interface/MarginContainer2/ColunaPoderes/Sprint
@onready var texto_sprint: Label = $Interface/MarginContainer2/ColunaPoderes/Sprint/Texto

var _jogador: Node
## Timer que esconde o cartão de Sprint quando ele está disponível (não usado,
## nem em cooldown) depois de alguns segundos.
var _timer_esconder_sprint: Timer


func _ready() -> void:
	# Efeito de "pouca sanidade": adicionado à raiz da HUD; cria seus próprios
	# CanvasLayers (filtro abaixo da HUD, frase acima) e é dirigido por
	# vida_alterada. Pode ser desligado via set_ativo quando a HUD está oculta.
	_efeito_sanidade = preload("res://Scripts/efeito_sanidade.gd").new()
	_efeito_sanidade.name = "EfeitoSanidade"
	add_child(_efeito_sanidade)

	# Comida é persistida entre fases (power_ups.cfg); mostra a carga salva.
	definir_comida(ConfiguracoesGlobais.obter_comida())

	# Painel de Pulo Duplo visível apenas se já desbloqueado.
	cartao_pulo_duplo.visible = ConfiguracoesGlobais.obter_pulo_duplo()

	# Painel de Sprint: começa escondido. Aparece apenas quando usado, em
	# cooldown ou brevemente quando fica disponível.
	cartao_sprint.visible = false
	texto_sprint.text = "SPRINT"

	# Timer para esconder o Sprint quando estiver disponível (não usado,
	# nem em cooldown) após alguns segundos.
	_timer_esconder_sprint = Timer.new()
	_timer_esconder_sprint.one_shot = true
	_timer_esconder_sprint.wait_time = 6.0  # entre 5 e 7 segundos
	_timer_esconder_sprint.timeout.connect(_esconder_sprint_disponivel)
	add_child(_timer_esconder_sprint)

	# O container "POWER-UPS ATIVOS" (Titulo + PuloDuplo) some após 5s da fase.
	# O Sprint NÃO é filho desse container, então o ciclo dele continua
	# independentemente de ele estar visível ou não.
	call_deferred("_esconder_power_ups_apos_tempo")
	call_deferred("conectar_jogador")


func _esconder_power_ups_apos_tempo() -> void:
	await get_tree().create_timer(5.0).timeout
	power_ups.visible = false
	cartao_pulo_duplo.visible = false
	titulo_poderes.visible = false


func conectar_jogador() -> void:
	var jogadores := get_tree().get_nodes_in_group("jogador")
	if jogadores.is_empty():
		return

	_jogador = jogadores.front()
	if _efeito_sanidade and _efeito_sanidade.has_method("set_ativo"):
		# Cenas de boss/cutscene que escondem a HUD não devem mostrar o efeito.
		_efeito_sanidade.set_ativo(_jogador.get("mostrar_hud") is bool and _jogador.mostrar_hud)
	if _jogador.has_signal("vida_alterada"):
		_jogador.vida_alterada.connect(_ao_alterar_vida)
		_jogador.vida_alterada.connect(_ao_alterar_vida_efeito)
	if _jogador.has_signal("comida_alterada"):
		_jogador.comida_alterada.connect(_ao_alterar_comida)
	if _jogador.has_signal("sprint_alterado"):
		_jogador.sprint_alterado.connect(_ao_alterar_sprint)

	# Resincroniza com o autoload a cada conexão (a carga pode ter mudado entre
	# fases ou por um script de teste dar comida inicial).
	definir_comida(ConfiguracoesGlobais.obter_comida())

	# Mostra o painel de Pulo Duplo apenas se o power-up estiver desbloqueado.
	cartao_pulo_duplo.visible = ConfiguracoesGlobais.obter_pulo_duplo()

	# Sincroniza o estado inicial do Sprint com o jogador (se já foi usado
	# antes de a HUD se conectar).
	if _jogador.has_method("obter_estado_sprint"):
		var estado = _jogador.obter_estado_sprint()
		_ao_alterar_sprint(estado["ativo"], estado["tempo_restante"], estado["em_cooldown"], estado["tempo_cooldown"])
	elif _jogador.has_method("obter_sprint") and ConfiguracoesGlobais.obter_sprint():
		# Ainda não usado: mostra brevemente como disponível.
		_mostrar_sprint_disponivel()

	var maxima: int = _jogador.obter_vida_maxima() if _jogador.has_method("obter_vida_maxima") else 100
	var atual: int = _jogador.get("vida") if _jogador.get("vida") != null else maxima
	_ao_alterar_vida(atual, maxima)
	if _efeito_sanidade and _efeito_sanidade.has_method("atualizar_vida"):
		_efeito_sanidade.atualizar_vida(atual, maxima)


func _ao_alterar_vida(atual: int, maxima: int) -> void:
	barra_vida.definir_vida(atual, maxima)


## Encaminha mudanças de vida ao efeito de "pouca sanidade" (filtro + frases).
func _ao_alterar_vida_efeito(atual: int, maxima: int) -> void:
	if _efeito_sanidade and _efeito_sanidade.has_method("atualizar_vida"):
		_efeito_sanidade.atualizar_vida(atual, maxima)


func _ao_alterar_comida(quantidade: int) -> void:
	definir_comida(quantidade)


## True enquanto o Sprint está "disponível" (apareceu o "DISPONÍVEL" e ainda
## não passou o timer de esconder).
var _disponivel_sprint: bool = false


func _ao_alterar_sprint(ativo: bool, tempo_restante: float, em_cooldown: bool, tempo_cooldown: float) -> void:
	# Sprint ainda não desbloqueado (power-up "Corrida"): o cartão nunca
	# aparece — mesmo na sincronização inicial da HUD, que antes mostrava
	# "DISPONÍVEL" no início de cada fase sem o jogador ter o power-up.
	if not ConfiguracoesGlobais.obter_sprint():
		_disponivel_sprint = false
		_timer_esconder_sprint.stop()
		texto_sprint.text = "SPRINT"
		cartao_sprint.visible = false
		return
	if em_cooldown:
		texto_sprint.text = "RECARREGANDO: %d" % ceil(tempo_cooldown)
		_timer_esconder_sprint.stop()  # não esconde enquanto está em cooldown
	elif ativo:
		texto_sprint.text = "SPRINT: %d" % ceil(tempo_restante)
		_timer_esconder_sprint.stop()  # não esconde enquanto está ativo
	else:
		# Disponível: mostra brevemente e depois esconde.
		_disponivel_sprint = true
		_timer_esconder_sprint.start()
		texto_sprint.text = "DISPONÍVEL"

	# O Sprint é um nó independente (filho de Interface), NÃO do container
	# PowerUps. Por isso ele continua aparecendo mesmo depois do "POWER-UPS
	# ATIVOS" esconder após 5s. A visibilidade aqui controla só este cartão.
	cartao_sprint.visible = ativo or em_cooldown or _disponivel_sprint


func _mostrar_sprint_disponivel() -> void:
	if not ConfiguracoesGlobais.obter_sprint():
		_esconder_sprint_disponivel()
		return
	_disponivel_sprint = true
	texto_sprint.text = "DISPONÍVEL"
	cartao_sprint.visible = true
	_timer_esconder_sprint.start()


func _esconder_sprint_disponivel() -> void:
	_disponivel_sprint = false
	texto_sprint.text = "SPRINT"
	cartao_sprint.visible = false


func definir_comida(quantidade: int) -> void:
	quantidade_comida = max(quantidade, 0)
	texto_comida.text = "COMIDA: x%d" % quantidade_comida
