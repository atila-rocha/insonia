extends Node

## Guarda os controles remapeados pelo jogador e aplica no boot.
## As ações existem em project.godot; aqui só trocamos as teclas em memória
## (InputMap) e persistimos a escolha em user://configuracoes.cfg.

const CAMINHO_ARQUIVO := "user://configuracoes.cfg"
const SECAO := "controles"

# Persistência de power-up escolhido (ex.: qual equipar na próxima fase).
const CAMINHO_POWER_UPS := "user://power_ups.cfg"
const SECAO_POWER_UP := "power_up"
const SECAO_BAUS := "baus"
const SECAO_PROGRESSO := "progresso"

# Cena para onde ir após confirmar o power-up (ex.: próximo teste de boss).
var proxima_cena: String = ""

## Id (StringName) do power-up escolhido pelo jogador.
var power_up_escolhido: StringName = ""

## Bônus total (px) que a Lanterna já concedeu ao raio do holofote.
## É permanente: acumula a cada escolha da Lanterna e fica salvo em disco,
## então não pode ser desligado — só aumenta.
var bonus_raio_holofote: float = 0.0

## Quantidade de comida (coletável) que o jogador carrega entre as fases.
## Ganha ao coletar no chão ou ao escolher o power-up "Comida"; perde 1 ao
## arremessar para distrair o perseguidor. Persistida em power_ups.cfg.
var quantidade_comida: int = 0

## Se o Pulo Duplo está desbloqueado para o jogador.
## Persistido em power_ups.cfg; fica ativo entre fases.
var tem_pulo_duplo: bool = false

## Se o Sprint está desbloqueado para o jogador.
## Persistido em power_ups.cfg; fica ativo entre fases.
var tem_sprint: bool = false

## Quais arenas/fases (pelo scene_file_path) já tiveram o chefe derrotado
## nesta sessão. Ao reabrir a cena (depois da tela de vitória e do power-up),
## o arena_boss.gd consulta isso para não recriar o chefe e já destrancar a
## porta, deixando o jogador andar até ela por conta própria.
var chefes_derrotados: Dictionary = {}

## Marca que o chefe desta cena já foi derrotado.
func marcar_chefe_derrotado(cena: String) -> void:
	chefes_derrotados[cena] = true

## Retorna true se o chefe desta cena já foi derrotado nesta sessão.
func chefe_foi_derrotado(cena: String) -> bool:
	return chefes_derrotados.get(cena, false)

## Baús de comida já abertos (id -> true). Ficam no mesmo arquivo dos power-ups:
## um baú aberto não volta ao recarregar a fase nem ao trocar de fase, e
## INICIAR NOVO JOGO (que apaga power_ups.cfg) devolve todos.
var baus_abertos: Dictionary = {}

## Salva a cena de destino para ir depois de escolher o power-up e persiste
## o progresso em disco, para que "Continuar" no menu consiga retomar a fase.
func salvar_proxima_cena(caminho: String) -> void:
	proxima_cena = caminho
	_salvar_power_ups()

## Retorna a cena de destino salva (ou "" se não houver).
func carregar_proxima_cena() -> String:
	return proxima_cena

## Lê do disco o power-up salvo e o bônus acumulado da Lanterna.
func carregar_power_ups() -> void:
	var arquivo := ConfigFile.new()
	if arquivo.load(CAMINHO_POWER_UPS) != OK:
		return
	if arquivo.has_section_key(SECAO_POWER_UP, "escolhido"):
		power_up_escolhido = arquivo.get_value(SECAO_POWER_UP, "escolhido")
	if arquivo.has_section_key(SECAO_POWER_UP, "bonus_raio"):
		bonus_raio_holofote = float(arquivo.get_value(SECAO_POWER_UP, "bonus_raio"))
	elif power_up_escolhido == &"light":
		# Save antigo (antes do bônus acumulado) que já tinha a Lanterna:
		# migra uma vez para o bônus valer a partir de agora.
		bonus_raio_holofote = _bonus_da_lanterna()
		_salvar_power_ups()
	if arquivo.has_section_key(SECAO_POWER_UP, "comida"):
		quantidade_comida = int(arquivo.get_value(SECAO_POWER_UP, "comida"))
	if arquivo.has_section_key(SECAO_POWER_UP, "pulo_duplo"):
		tem_pulo_duplo = bool(arquivo.get_value(SECAO_POWER_UP, "pulo_duplo"))
	if arquivo.has_section_key(SECAO_POWER_UP, "sprint"):
		tem_sprint = bool(arquivo.get_value(SECAO_POWER_UP, "sprint"))
	if arquivo.has_section(SECAO_BAUS):
		for id in arquivo.get_section_keys(SECAO_BAUS):
			if bool(arquivo.get_value(SECAO_BAUS, id)):
				baus_abertos[id] = true
	if arquivo.has_section_key(SECAO_PROGRESSO, "cena_atual"):
		proxima_cena = arquivo.get_value(SECAO_PROGRESSO, "cena_atual")

## Salva o id do power-up escolhido e persiste em disco.
## Mantém o bônus acumulado da Lanterna no arquivo.
func salvar_power_up(id: StringName) -> void:
	power_up_escolhido = id
	_salvar_power_ups()


## True se existe um jogo em andamento (progresso ou upgrades já adquiridos).
## Usado pelo menu para mostrar "Continuar" e confirmar antes de apagar o save.
func tem_jogo_salvo() -> bool:
	var arquivo := ConfigFile.new()
	if arquivo.load(CAMINHO_POWER_UPS) != OK:
		return false
	if arquivo.has_section_key(SECAO_POWER_UP, "escolhido"):
		return true
	if float(arquivo.get_value(SECAO_POWER_UP, "bonus_raio", 0.0)) > 0.0:
		return true
	if int(arquivo.get_value(SECAO_POWER_UP, "comida", 0)) > 0:
		return true
	if bool(arquivo.get_value(SECAO_POWER_UP, "pulo_duplo", false)):
		return true
	if bool(arquivo.get_value(SECAO_POWER_UP, "sprint", false)):
		return true
	if arquivo.has_section(SECAO_BAUS):
		return true
	if arquivo.has_section_key(SECAO_PROGRESSO, "cena_atual") and not arquivo.get_value(SECAO_PROGRESSO, "cena_atual") == "":
		return true
	return false


## Cena de onde continuar a partida salva (ou "" se ainda no início).
func carregar_cena_continuacao() -> String:
	var arquivo := ConfigFile.new()
	if arquivo.load(CAMINHO_POWER_UPS) != OK:
		return ""
	return str(arquivo.get_value(SECAO_PROGRESSO, "cena_atual", ""))

## Soma um bônus permanente ao raio do holofote (Lanterna).
## Como a Lanterna não se desliga, o valor nunca diminui.
func adicionar_bonus_raio(quantidade: float) -> void:
	if quantidade <= 0.0:
		return
	bonus_raio_holofote += quantidade
	_salvar_power_ups()

## Carrega o id do power-up salvo (ou "" se não houver).
func carregar_power_up() -> StringName:
	carregar_power_ups()
	return power_up_escolhido

## Bônus total já acumulado da Lanterna (px). Nunca diminui.
func obter_bonus_raio() -> float:
	return bonus_raio_holofote


# ---------------- Comida (coletável) ----------------

## Quantidade atual de comida carregada entre fases.
func obter_comida() -> int:
	return quantidade_comida


## Soma comida à carga (coleta no chão ou power-up "Comida").
func adicionar_comida(quantidade: int) -> void:
	if quantidade <= 0:
		return
	quantidade_comida += quantidade
	_salvar_power_ups()


## Consome 1 comida ao arremessar para distrair o perseguidor.
## Retorna false se não houver comida.
func usar_comida() -> bool:
	if quantidade_comida <= 0:
		return false
	quantidade_comida -= 1
	_salvar_power_ups()
	return true


## Define a quantidade exata (útil em testes/manipulação de save).
func definir_comida(quantidade: int) -> void:
	quantidade_comida = maxi(quantidade, 0)
	_salvar_power_ups()


# ---------------- Pulo Duplo ----------------

## Retorna true se o jogador já desbloqueou o pulo duplo.
func obter_pulo_duplo() -> bool:
	return tem_pulo_duplo


## Desbloqueia o pulo duplo (permanente entre fases) e salva em disco.
func habilitar_pulo_duplo() -> void:
	tem_pulo_duplo = true
	_salvar_power_ups()


# ---------------- Sprint ----------------

## Retorna true se o jogador já desbloqueou o Sprint.
func obter_sprint() -> bool:
	return tem_sprint


## Desbloqueia o Sprint (permanente entre fases) e salva em disco.
func habilitar_sprint() -> void:
	tem_sprint = true
	_salvar_power_ups()


# ---------------- Baús de comida ----------------

## True se o baú `id` já foi aberto nesta partida (persistido em disco).
func bau_ja_aberto(id: String) -> bool:
	return not id.is_empty() and baus_abertos.has(id)


## Marca o baú como aberto e persiste: ele não volta ao mapa ao recarregar.
func marcar_bau_aberto(id: String) -> void:
	if id.is_empty() or baus_abertos.has(id):
		return
	baus_abertos[id] = true
	_salvar_power_ups()


func _salvar_power_ups() -> void:
	var arquivo := ConfigFile.new()
	arquivo.set_value(SECAO_POWER_UP, "escolhido", power_up_escolhido)
	arquivo.set_value(SECAO_POWER_UP, "bonus_raio", bonus_raio_holofote)
	arquivo.set_value(SECAO_POWER_UP, "comida", quantidade_comida)
	arquivo.set_value(SECAO_POWER_UP, "pulo_duplo", tem_pulo_duplo)
	arquivo.set_value(SECAO_POWER_UP, "sprint", tem_sprint)
	for id in baus_abertos:
		arquivo.set_value(SECAO_BAUS, id, true)
	# Progresso: fase alcançada, para o menu "Continuar" retomar a partida.
	arquivo.set_value(SECAO_PROGRESSO, "cena_atual", proxima_cena)
	arquivo.save(CAMINHO_POWER_UPS)

## Bônus de raio configurado no recurso da Lanterna (light.tres).
func _bonus_da_lanterna() -> float:
	var dados := load("res://Assets/resources/light.tres")
	if dados != null and "bonus_raio" in dados:
		return float(dados.bonus_raio)
	return 0.0

## Ações do jogo na ordem em que aparecem na tela de configurações.
## Mantenha em sincronia com o [input] do project.godot: toda ação jogável
## precisa estar aqui para poder ser remapeada.
const ACOES: Array[String] = [
	"left", "right", "cima", "jump", "run",
	"skill", "interagir", "comida", "pausar",
]

## Nome mostrado na tela para cada ação.
const NOMES := {
	"left": "ANDAR PARA A ESQUERDA",
	"right": "ANDAR PARA A DIREITA",
	"cima": "MIRAR PARA CIMA",
	"jump": "PULAR",
	"run": "CORRER",
	"skill": "ARREMESSAR LÁPIS",
	"interagir": "INTERAGIR",
	"comida": "ARREMESSAR COMIDA",
	"pausar": "PAUSAR",
}

# acao -> Array[InputEvent] do project.godot, guardado antes de qualquer remapeamento
var _padroes: Dictionary = {}


func _ready() -> void:
	_guardar_padroes()
	carregar()
	carregar_power_ups()


func acoes() -> Array[String]:
	return ACOES


func nome_acao(acao: String) -> String:
	return NOMES.get(acao, acao.to_upper())


func evento_atual(acao: String) -> InputEvent:
	var eventos := InputMap.action_get_events(acao)
	return eventos[0] if not eventos.is_empty() else null


func nome_evento(evento: InputEvent) -> String:
	if evento == null:
		return "—"
	if evento is InputEventKey:
		var codigo: int = evento.physical_keycode
		if codigo == 0:
			codigo = evento.keycode
		var nome := OS.get_keycode_string(codigo)
		return nome if nome != "" else "?"
	if evento is InputEventMouseButton:
		match evento.button_index:
			MOUSE_BUTTON_LEFT:
				return "CLIQUE ESQ."
			MOUSE_BUTTON_RIGHT:
				return "CLIQUE DIR."
			MOUSE_BUTTON_MIDDLE:
				return "CLIQUE MEIO"
			_:
				return "BOTÃO %d" % evento.button_index
	return evento.as_text()


## Troca a tecla de `acao`. Se a tecla já pertencia a outra ação do jogo,
## as duas trocam de tecla para nenhuma ficar sem controle.
## Retorna o nome da ação que trocou, ou "" se não houve conflito.
func definir_evento(acao: String, evento: InputEvent) -> String:
	if evento == null or not InputMap.has_action(acao):
		return ""

	var antigo := evento_atual(acao)
	var conflito := ""
	for outra in ACOES:
		if outra == acao:
			continue
		if _mesmo_controle(evento_atual(outra), evento):
			conflito = outra
			break

	if conflito != "":
		InputMap.action_erase_events(conflito)
		if antigo != null:
			InputMap.action_add_event(conflito, antigo)

	InputMap.action_erase_events(acao)
	InputMap.action_add_event(acao, evento)
	salvar()
	return conflito


func restaurar_padroes() -> void:
	for acao in ACOES:
		if not _padroes.has(acao) or not InputMap.has_action(acao):
			continue
		InputMap.action_erase_events(acao)
		for evento in _padroes[acao]:
			InputMap.action_add_event(acao, evento.duplicate())
	salvar()


func carregar() -> void:
	var arquivo := ConfigFile.new()
	if arquivo.load(CAMINHO_ARQUIVO) != OK:
		return  # primeira vez: mantém os padrões do project.godot

	for acao in ACOES:
		if not InputMap.has_action(acao):
			continue
		if not arquivo.has_section_key(SECAO, acao):
			continue
		var evento := _dado_para_evento(arquivo.get_value(SECAO, acao))
		if evento == null:
			continue
		InputMap.action_erase_events(acao)
		InputMap.action_add_event(acao, evento)


func salvar() -> void:
	var arquivo := ConfigFile.new()
	for acao in ACOES:
		var evento := evento_atual(acao)
		if evento != null:
			arquivo.set_value(SECAO, acao, _evento_para_dado(evento))
	arquivo.save(CAMINHO_ARQUIVO)


func _guardar_padroes() -> void:
	_padroes.clear()
	for acao in ACOES:
		if InputMap.has_action(acao):
			_padroes[acao] = InputMap.action_get_events(acao).duplicate(true)


func _mesmo_controle(a: InputEvent, b: InputEvent) -> bool:
	if a == null or b == null:
		return false
	if a is InputEventKey and b is InputEventKey:
		return _codigo_tecla(a) == _codigo_tecla(b)
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return a.button_index == b.button_index
	return false


func _codigo_tecla(evento: InputEventKey) -> int:
	return evento.physical_keycode if evento.physical_keycode != 0 else evento.keycode


# Guardamos só o essencial (tipo + código) para o .cfg ficar legível.
func _evento_para_dado(evento: InputEvent) -> Dictionary:
	if evento is InputEventKey:
		return {"tipo": "tecla", "codigo": _codigo_tecla(evento)}
	if evento is InputEventMouseButton:
		return {"tipo": "mouse", "codigo": evento.button_index}
	return {}


func _dado_para_evento(dado: Variant) -> InputEvent:
	if typeof(dado) != TYPE_DICTIONARY:
		return null

	var codigo: int = int(dado.get("codigo", 0))
	if codigo <= 0:
		return null

	match str(dado.get("tipo", "")):
		"tecla":
			# Igual ao project.godot: só a posição física, independente do layout.
			var tecla := InputEventKey.new()
			tecla.physical_keycode = codigo as Key
			return tecla
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = codigo as MouseButton
			return mouse
	return null
