extends Control

const CENA_CODEX := preload("res://Cenas/UI_extras/codex.tscn")
const CENA_CONFIGURACOES := preload("res://Cenas/UI_extras/configuracoes.tscn")
## Primeira fase do jogo (para onde INICIAR NOVO JOGO leva).
const CENA_PRIMEIRA_FASE := "res://Cenas/Fases/fase_1.tscn"
## Cutscene de abertura (para onde JOGAR leva, antes da primeira fase).
const CENA_CUTSCENE_INTRO := "res://Cenas/Cutscenes/cutscene_intro.tscn"

@onready var caixa: VBoxContainer = $MarginContainer/VBoxContainer
@onready var lua: TextureRect = $Moon
@onready var btn_jogar: Button = $MarginContainer/VBoxContainer/Button
@onready var btn_novo_jogo: Button = $MarginContainer/VBoxContainer/Button2
@onready var btn_codex: Button = $MarginContainer/VBoxContainer/Button3
@onready var btn_config: Button = $MarginContainer/VBoxContainer/Button4
@onready var btn_sair: Button = $MarginContainer/VBoxContainer/Button5

@export var margem_lua: float = 12.0
var lua_x: float = 0.0

var botoes: Array[Button] = []
var _overlay: Control = null
var _botao_origem: Button = null

func _ready() -> void:
	# Junta todos os botões que estão dentro do VBoxContainer
	for filho in caixa.get_children():
		if filho is Button:
			botoes.append(filho)

	# Quando um botão recebe foco, a lua vai até ele
	for botao in botoes:
		botao.focus_entered.connect(_ao_focar.bind(botao))
		botao.mouse_entered.connect(botao.grab_focus)

	btn_jogar.pressed.connect(_jogar)
	btn_novo_jogo.pressed.connect(_novo_jogo)
	btn_codex.pressed.connect(_abrir_codex)
	btn_config.pressed.connect(_abrir_configuracoes)
	btn_sair.pressed.connect(_sair)

	# Espera 1 frame para o container calcular as posições
	await get_tree().process_frame
	lua_x = _calcular_x_lua()
	botoes[0].grab_focus()

## Continua com o progresso salvo (power-ups e comida em ConfiguracoesGlobais).
## Passa pela cutscene de abertura antes de cair na primeira fase.
func _jogar() -> void:
	get_tree().change_scene_to_file(CENA_CUTSCENE_INTRO)


## Apaga o progresso salvo e começa do zero.
func _novo_jogo() -> void:
	var config := ConfiguracoesGlobais
	if FileAccess.file_exists(config.CAMINHO_POWER_UPS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(config.CAMINHO_POWER_UPS))
	config.power_up_escolhido = &""
	config.bonus_raio_holofote = 0.0
	config.quantidade_comida = 0
	config.tem_pulo_duplo = false
	config.baus_abertos.clear()
	config.proxima_cena = ""
	get_tree().change_scene_to_file(CENA_PRIMEIRA_FASE)


func _abrir_codex() -> void:
	_abrir_overlay(CENA_CODEX, btn_codex)

func _abrir_configuracoes() -> void:
	_abrir_overlay(CENA_CONFIGURACOES, btn_config)

# Codex e Configurações são overlays: abrem por cima do menu e se fecham sozinhos.
func _abrir_overlay(cena: PackedScene, botao: Button) -> void:
	if _overlay != null:
		return
	_botao_origem = botao
	_overlay = cena.instantiate()
	add_child(_overlay)
	_overlay.fechado.connect(_ao_fechar_overlay)
	_definir_foco_menu(false)  # o foco não escapa para os botões atrás do overlay

func _ao_fechar_overlay() -> void:
	_overlay = null
	_definir_foco_menu(true)
	if _botao_origem != null:
		_botao_origem.grab_focus()

func _definir_foco_menu(ativo: bool) -> void:
	for botao in botoes:
		botao.focus_mode = Control.FOCUS_ALL if ativo else Control.FOCUS_NONE

func _sair() -> void:
	get_tree().quit()

func _largura_texto(botao: Button) -> float:
	var fonte: Font = botao.get_theme_font("font")
	var tamanho_fonte: int = botao.get_theme_font_size("font_size")
	return fonte.get_string_size(
		botao.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte
	).x

func _calcular_x_lua() -> float:
	# Encontra o ponto onde começa o texto mais largo do menu
	var x_mais_a_esquerda: float = INF
	for botao in botoes:
		var centro_x: float = botao.global_position.x + botao.size.x / 2.0
		var inicio_texto: float = centro_x - _largura_texto(botao) / 2.0
		x_mais_a_esquerda = min(x_mais_a_esquerda, inicio_texto)
	return x_mais_a_esquerda - lua.size.x - margem_lua

func _ao_focar(botao: Button) -> void:
	lua.global_position = Vector2(
		lua_x,
		botao.global_position.y + (botao.size.y - lua.size.y) / 2.0
	)
