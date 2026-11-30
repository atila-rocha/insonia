extends Node

## Guarda os controles remapeados pelo jogador e aplica no boot.
## As ações existem em project.godot; aqui só trocamos as teclas em memória
## (InputMap) e persistimos a escolha em user://configuracoes.cfg.

const CAMINHO_ARQUIVO := "user://configuracoes.cfg"
const SECAO := "controles"

## Ações do jogo na ordem em que aparecem na tela de configurações.
const ACOES: Array[String] = ["left", "right", "jump", "run", "skill", "cima", "pausar"]

## Nome mostrado na tela para cada ação.
const NOMES := {
	"left": "ANDAR PARA A ESQUERDA",
	"right": "ANDAR PARA A DIREITA",
	"jump": "PULAR",
	"run": "CORRER",
	"skill": "ARREMESSAR LÁPIS",
	"cima": "MIRAR PARA CIMA",
	"pausar": "PAUSAR",
}

# acao -> Array[InputEvent] do project.godot, guardado antes de qualquer remapeamento
var _padroes: Dictionary = {}


func _ready() -> void:
	_guardar_padroes()
	carregar()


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
