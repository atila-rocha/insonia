extends Control

# Aviso que o resto do jogo escuta para saber qual power-up foi escolhido
signal power_up_confirmado(dados: PowerUpData)

# Preenchidos no Inspector (passo 5)
@export var pool: Array[PowerUpData] = []
@export var cena_carta: PackedScene

## Para testes: garante que a Lanterna (id "light") apareça sempre entre as
## cartas sorteadas. Desative no Inspector para voltar ao sorteio aleatório.
@export var garantir_lanterna_no_teste: bool = true
## Para testes: garante que o Pulo Duplo (id "double") apareça sempre entre as
## cartas sorteadas. Tem prioridade sobre garantir_lanterna_no_teste.
@export var garantir_pulo_duplo_no_teste: bool = false
## Para testes: garante que o Sprint (id "sprint") apareça sempre entre as
## cartas sorteadas. Tem prioridade sobre garantir_pulo_duplo_no_teste.
@export var garantir_sprint_no_teste: bool = false

@onready var cartas_box: HBoxContainer = %Cartas
@onready var nome_label: Label = %NomeLabel
@onready var descricao_label: Label = %DescricaoLabel
@onready var botao_confirmar: Button = %ConfirmarButton

var _grupo := ButtonGroup.new() # garante que só uma carta fique selecionada
var _cartas: Array[PowerUpCard] = []
var _escolhido: PowerUpData = null
var _confirmado := false


func _ready() -> void:
	# Garante que a seleção processe input mesmo se a árvore vier pausada
	# (ex.: da tela de vitória, que pausa o jogo).
	process_mode = Node.PROCESS_MODE_ALWAYS
	botao_confirmar.disabled = true
	botao_confirmar.pressed.connect(_ao_confirmar)
	_criar_cartas(_sortear_dois())
	_mostrar(null)
	# Quando o jogador confirma um power-up, aplica o efeito no jogo (ex.: lanterna aumenta o raio do holofote).
	power_up_confirmado.connect(_aplicar_efeito)

	# O nó raiz e o fundo não devem capturar o clique; só as cartas e o botão.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := get_node_or_null("ColorRect")
	if fundo:
		fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Containers intermediários não devem capturar o clique.
	for caminho in [
		"MarginContainer",
		"MarginContainer/VBoxContainer",
		"MarginContainer/VBoxContainer/Label",
		"MarginContainer/VBoxContainer/Cartas",
		"MarginContainer/VBoxContainer/PanelContainer",
	]:
		var no := get_node_or_null(caminho)
		if no:
			no.mouse_filter = Control.MOUSE_FILTER_IGNORE


# Embaralha a lista e pega os 2 primeiros: nunca repete.
# Com garantir_lanterna_no_teste ativo, a Lanterna entra sempre e a segunda
# carta é sorteada entre os demais.
func _sortear_dois() -> Array[PowerUpData]:
	if pool.size() < 2:
		push_warning("O pool precisa ter pelo menos 2 power-ups.")
		return pool.duplicate()

	if garantir_sprint_no_teste:
		var sprint: PowerUpData = null
		var outros: Array[PowerUpData] = []
		for dados in pool:
			if dados.id == &"sprint":
				sprint = dados
			else:
				outros.append(dados)
		if sprint != null:
			outros.shuffle()
			var resultado: Array[PowerUpData] = [sprint]
			if not outros.is_empty():
				resultado.append(outros[0])
			return resultado

	if garantir_pulo_duplo_no_teste:
		var pulo_duplo: PowerUpData = null
		var outros: Array[PowerUpData] = []
		for dados in pool:
			if dados.id == &"double":
				pulo_duplo = dados
			else:
				outros.append(dados)
		if pulo_duplo != null:
			outros.shuffle()
			var resultado: Array[PowerUpData] = [pulo_duplo]
			if not outros.is_empty():
				resultado.append(outros[0])
			return resultado

	if garantir_lanterna_no_teste:
		var lanterna: PowerUpData = null
		var outros: Array[PowerUpData] = []
		for dados in pool:
			if dados.id == &"light":
				lanterna = dados
			else:
				outros.append(dados)
		if lanterna != null:
			outros.shuffle()
			var resultado: Array[PowerUpData] = [lanterna]
			if not outros.is_empty():
				resultado.append(outros[0])
			return resultado

	var embaralhado := pool.duplicate()
	embaralhado.shuffle()
	var resultado: Array[PowerUpData] = []
	for i in mini(2, embaralhado.size()):
		resultado.append(embaralhado[i])
	return resultado


func _criar_cartas(lista: Array[PowerUpData]) -> void:
	for dados in lista:
		var carta: PowerUpCard = cena_carta.instantiate()
		cartas_box.add_child(carta)
		# Define o grupo DEPOIS de adicionar à árvore (garante registro no ButtonGroup).
		carta.button_group = _grupo
		carta.configurar(dados)
		carta.escolhido.connect(_ao_escolher)
		# Conexão direta via pressed: funciona independente do ButtonGroup/toggle_mode.
		carta.pressed.connect(_ao_escolher.bind(carta.dados))
		carta.mouse_sobre.connect(_mostrar)
		carta.mouse_saiu.connect(_ao_mouse_sair)
		_cartas.append(carta)


# Atualiza o painel. Se não receber nada, mostra a mensagem inicial.
func _mostrar(dados: PowerUpData) -> void:
	if dados == null:
		nome_label.text = "Escolha um power-up"
		descricao_label.text = "Passe o mouse sobre uma carta para ver os detalhes."
	else:
		nome_label.text = dados.nome
		descricao_label.text = dados.descricao


func _ao_mouse_sair() -> void:
	_mostrar(_escolhido) # volta a mostrar a carta selecionada (ou a mensagem inicial)


func _ao_escolher(dados: PowerUpData) -> void:
	_escolhido = dados
	botao_confirmar.disabled = false
	_mostrar(dados)


func _ao_confirmar() -> void:
	if _escolhido == null or _confirmado:
		return
	_confirmado = true
	botao_confirmar.disabled = true
	for carta in _cartas:
		carta.travar(carta.dados == _escolhido)
	nome_label.text = _escolhido.nome + " equipado!"
	power_up_confirmado.emit(_escolhido)


## Aplica o efeito do power-up escolhido no jogo em execução.
## Lanterna (bonus_raio): bônus permanente que acumula no ConfiguracoesGlobais
## (autoload/autosave) e é aplicado ao holofote da próxima cena.
## Comida (bonus_comida): soma à carga de comida que o jogador carrega entre
## fases, também persistida.
func _aplicar_efeito(dados: PowerUpData) -> void:
	if dados == null:
		return

	# Persiste a escolha do jogador (mesmo que não tenha efeito persistente).
	ConfiguracoesGlobais.salvar_power_up(dados.id)

	if dados.bonus_comida > 0:
		ConfiguracoesGlobais.adicionar_comida(dados.bonus_comida)

	if dados.bonus_raio > 0:
		# A Lanterna não pode ser desligada: o bônus só aumenta e fica salvo.
		ConfiguracoesGlobais.adicionar_bonus_raio(dados.bonus_raio)

		# Se já houver holofote nesta cena, mostra o aumento na hora. Caso
		# contrário, a próxima cena aplica o total salvo ao instanciar o holofote.
		var holofotes := get_tree().get_nodes_in_group("holofote")
		if not holofotes.is_empty() and holofotes[0].has_method("aumentar_raio"):
			holofotes[0].aumentar_raio(dados.bonus_raio, 1.0)

	if dados.bonus_pulo_duplo:
		# Desbloqueia o pulo duplo para o jogador (permanente entre fases).
		ConfiguracoesGlobais.habilitar_pulo_duplo()

	if dados.duracao_sprint > 0.0:
		# Desbloqueia o Sprint para o jogador (permanente entre fases).
		ConfiguracoesGlobais.habilitar_sprint()

	_ir_para_proxima_cena()


## Muda de cena para a próxima salva em ConfiguracoesGlobais.
func _ir_para_proxima_cena() -> void:
	var proxima := ConfiguracoesGlobais.carregar_proxima_cena()
	if proxima != "":
		get_tree().change_scene_to_file(proxima)
