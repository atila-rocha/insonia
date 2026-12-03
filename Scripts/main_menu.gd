extends Control

const CENA_CODEX := preload("res://Cenas/UI_extras/codex.tscn")
const CENA_CONFIGURACOES := preload("res://Cenas/UI_extras/configuracoes.tscn")
## Primeira fase do jogo (para onde INICIAR NOVO JOGO leva, via cutscene).
const CENA_PRIMEIRA_FASE := "res://Cenas/Fases/fase_1.tscn"
## Cutscene de abertura (toca ao começar um NOVO jogo, antes da primeira fase).
const CENA_CUTSCENE_INTRO := "res://Cenas/Cutscenes/cutscene_intro.tscn"
## Tutorial de controles e mecânicas (primeira tela de um NOVO jogo; leva à cutscene).
const CENA_TUTORIAL := "res://Cenas/UI_extras/tutorial.tscn"

# Cores padrão das telas de UI (iguais a vitoria.gd / menu_pausa).
const COR_BORDA := Color("a8b8c8")
const COR_DESTAQUE := Color("f0a030")
const COR_FUNDO_BOTAO := Color("121820")
const COR_FUNDO_APAGADO := Color("0a0f16")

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
var _tem_save := false
var _popup: Control = null

func _ready() -> void:
	# "JOGAR" só faz sentido se houver progresso salvo; sem save ele fica
	# oculto/indisponível.
	_tem_save = ConfiguracoesGlobais.tem_jogo_salvo()
	btn_jogar.visible = _tem_save
	btn_jogar.disabled = not _tem_save

	# Junta os botões visíveis, mantendo a ordem natural (NOVO JOGO vira o
	# primeiro quando "JOGAR" está escondido).
	for filho in caixa.get_children():
		if filho is Button and filho.visible:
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
	if not botoes.is_empty():
		botoes[0].grab_focus()


## Continua o jogo no ponto salvo (a fase que o jogador alcançou). Exige que
## exista um save; sem save o botão fica oculto.
func _jogar() -> void:
	var cena := ConfiguracoesGlobais.carregar_cena_continuacao()
	if cena.is_empty():
		cena = CENA_PRIMEIRA_FASE
	get_tree().change_scene_to_file(cena)


## INICIAR NOVO JOGO: apaga o save e começa do zero. Se já houver jogo salvo,
## pergunta antes de sobrepor.
func _novo_jogo() -> void:
	if ConfiguracoesGlobais.tem_jogo_salvo():
		_abrir_confirmacao()
		return
	_comecar_novo_jogo()


## Executa de fato o novo jogo: limpa o progresso e entra pelo tutorial
## (que leva à cutscene de abertura, e ela à primeira fase).
func _comecar_novo_jogo() -> void:
	var config := ConfiguracoesGlobais
	if FileAccess.file_exists(config.CAMINHO_POWER_UPS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(config.CAMINHO_POWER_UPS))
	config.power_up_escolhido = &""
	config.bonus_raio_holofote = 0.0
	config.quantidade_comida = 0
	config.tem_pulo_duplo = false
	config.baus_abertos.clear()
	config.proxima_cena = ""
	get_tree().change_scene_to_file(CENA_TUTORIAL)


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


# ---------------- Popup de confirmação de novo jogo ----------------

## Abre o diálogo perguntando se o jogador quer mesmo apagar o progresso e
## começar do zero.
func _abrir_confirmacao() -> void:
	if _popup != null:
		return

	# Camada de fundo: escurece o menu e captura o clique.
	var fundo := ColorRect.new()
	fundo.color = Color(0.0, 0.0, 0.0, 0.75)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	fundo.name = "FundoConfirmacao"
	_popup = fundo

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _caixa_fundo_painel())

	# Centraliza o painel: um CenterContainer que ocupa a tela toda.
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	centro.grow_vertical = Control.GROW_DIRECTION_BOTH
	centro.add_child(painel)
	fundo.add_child(centro)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	coluna.custom_minimum_size = Vector2(460, 0)
	painel.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "JOGO EM ANDAMENTO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fs_titulo := LabelSettings.new()
	fs_titulo.font_size = 24
	fs_titulo.font_color = COR_DESTAQUE
	titulo.label_settings = fs_titulo
	coluna.add_child(titulo)

	var mensagem := Label.new()
	mensagem.text = (
		"Já existe um jogo salvo.\n"
		+ "Iniciar um novo jogo vai apagar o progresso atual "
		+ "(fases e melhorias conquistadas).\n\n"
		+ "Deseja continuar?"
	)
	mensagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var fs_msg := LabelSettings.new()
	fs_msg.font_size = 16
	fs_msg.font_color = COR_BORDA
	mensagem.label_settings = fs_msg
	coluna.add_child(mensagem)

	var botoes_popup := HBoxContainer.new()
	botoes_popup.add_theme_constant_override("separation", 14)
	botoes_popup.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_child(botoes_popup)

	var btn_sim := Button.new()
	btn_sim.text = "COMEÇAR NOVO JOGO"
	_estilizar_botao(btn_sim)
	btn_sim.pressed.connect(_ao_confirmar_novo_jogo)
	botoes_popup.add_child(btn_sim)

	var btn_nao := Button.new()
	btn_nao.text = "CANCELAR"
	_estilizar_botao(btn_nao)
	btn_nao.pressed.connect(_fechar_confirmacao)
	botoes_popup.add_child(btn_nao)

	add_child(fundo)
	_definir_foco_menu(false)
	btn_nao.call_deferred("grab_focus")


func _ao_confirmar_novo_jogo() -> void:
	_fechar_confirmacao()
	_comecar_novo_jogo()


func _fechar_confirmacao() -> void:
	if _popup != null:
		_popup.queue_free()
		_popup = null
	_definir_foco_menu(true)
	if not botoes.is_empty():
		botoes[0].grab_focus()


func _caixa_fundo_painel() -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color("121820")
	caixa.border_color = COR_BORDA
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(8)
	caixa.content_margin_left = 28
	caixa.content_margin_right = 28
	caixa.content_margin_top = 22
	caixa.content_margin_bottom = 22
	return caixa


func _estilizar_botao(botao: Button) -> void:
	botao.add_theme_stylebox_override("normal", _caixa(COR_FUNDO_BOTAO, COR_BORDA, true))
	botao.add_theme_stylebox_override("hover", _caixa(COR_FUNDO_BOTAO, COR_DESTAQUE, true))
	botao.add_theme_stylebox_override("pressed", _caixa(COR_FUNDO_APAGADO, COR_DESTAQUE, true))
	botao.add_theme_stylebox_override("focus", _caixa(COR_FUNDO_APAGADO, COR_DESTAQUE, false))
	botao.add_theme_color_override("font_color", COR_BORDA)
	botao.add_theme_color_override("font_hover_color", Color.WHITE)
	botao.add_theme_color_override("font_focus_color", COR_DESTAQUE)
	botao.add_theme_color_override("font_pressed_color", COR_DESTAQUE)


func _caixa(fundo: Color, borda: Color, desenhar_fundo: bool) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.draw_center = desenhar_fundo
	caixa.border_color = borda
	caixa.set_border_width_all(2)
	caixa.content_margin_left = 12
	caixa.content_margin_right = 12
	caixa.content_margin_top = 8
	caixa.content_margin_bottom = 8
	return caixa