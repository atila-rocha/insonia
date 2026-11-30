extends CanvasLayer

## Tela de "vitória": sobreposição que aparece quando a vida do boss chega a
## zero. Fade-in escurecido, a mensagem final e dois botões: "Salvar e sair
## do jogo" e "Próximo". A animação é toda rodada por _process (nós
## animados por propriedade), então não depende de _draw/create_tween nem do
## estado de pausa da árvore.

signal salvar_e_sair
signal proximo

const CAMINHO_MENU := "res://Cenas/UI_extras/main_menu.tscn"
const CAMINHO_POWER_UP := "res://Cenas/UI_extras/power_up_selection.tscn"

## Cena para onde ir depois de escolher o power-up (definido pela cena que instancia esta tela).
@export var proxima_cena: String = ""

# Cores padronizadas com as demais telas de UI (configuracoes.gd /
# menu_pausa.tscn).
const COR_BORDA := Color("a8b8c8")
const COR_DESTAQUE := Color("f0a030")
const COR_FUNDO_BOTAO := Color("121820")
const COR_FUNDO_APAGADO := Color("0a0f16")

@onready var fundo: ColorRect = $Fundo
@onready var mensagem: Label = $Conteudo/Coluna/Mensagem
@onready var botoes: VBoxContainer = $Conteudo/Coluna/Botoes
@onready var btn_salvar_e_sair: Button = $Conteudo/Coluna/Botoes/BtnSalvarESair
@onready var btn_proximo: Button = $Conteudo/Coluna/Botoes/BtnProximo

# Estado da animação.
var _ativo: bool = false
var _tempo: float = 0.0
var _msg_iniciado: bool = false
var _btn_iniciado: bool = false
var _foco_grabado: bool = false
var _arvore: SceneTree


func _ready() -> void:
	# Estado inicial: tudo escondido.
	fundo.modulate.a = 0.0

	mensagem.visible = false
	mensagem.modulate.a = 0.0
	mensagem.scale = Vector2(0.8, 0.8)

	btn_salvar_e_sair.visible = false
	btn_salvar_e_sair.modulate.a = 0.0
	btn_proximo.visible = false
	btn_proximo.modulate.a = 0.0

	# Estilo dos botões igual às telas de menu e pausa.
	_estilizar_botao(btn_salvar_e_sair)
	_estilizar_botao(btn_proximo)

	btn_salvar_e_sair.pressed.connect(_ao_salvar_e_sair)
	btn_proximo.pressed.connect(_ao_proximo)

	# Pausa o jogo de fundo: chefes, inimigos, jogador, etc. ficam parados
	# enquanto a tela de vitória está visível. Este overlay usa
	# process_mode = ALWAYS, então continua animando mesmo com a árvore
	# pausada.
	_arvore = get_tree()
	_arvore.paused = true
	tree_exited.connect(_ao_tree_exited)

	_ativo = true


func _process(delta: float) -> void:
	if not _ativo:
		return

	_tempo += delta

	# --- Fundo: fade-in escurecido --------------------------------------
	if fundo.modulate.a < 0.88:
		fundo.modulate.a = min(fundo.modulate.a + delta * 1.3, 0.88)

	# --- Mensagem: fade-in com leve "estalo" de escala ------------------
	if not _msg_iniciado and _tempo >= 1.4:
		_msg_iniciado = true
		mensagem.visible = true
	if _msg_iniciado:
		mensagem.modulate.a = min(mensagem.modulate.a + delta * 1.7, 1.0)
		if mensagem.scale.x < 1.0:
			mensagem.scale = lerp(mensagem.scale, Vector2.ONE, delta * 7.0)

	# --- Botões: aparecem depois da mensagem ----------------------------
	if not _btn_iniciado and _tempo >= 2.0:
		_btn_iniciado = true
		btn_salvar_e_sair.visible = true
		btn_proximo.visible = true
	if _btn_iniciado:
		btn_salvar_e_sair.modulate.a = min(btn_salvar_e_sair.modulate.a + delta * 1.5, 1.0)
		btn_proximo.modulate.a = min(btn_proximo.modulate.a + delta * 1.5, 1.0)
		if not _foco_grabado and btn_salvar_e_sair.modulate.a >= 0.99:
			btn_salvar_e_sair.grab_focus()
			_foco_grabado = true

	# Encerra a animação quando tudo estiver visível.
	if _tempo > 4.0:
		_ativo = false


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
	var caixa: StyleBoxFlat = StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.draw_center = desenhar_fundo
	caixa.border_color = borda
	caixa.set_border_width_all(2)
	caixa.content_margin_left = 12
	caixa.content_margin_right = 12
	caixa.content_margin_top = 8
	caixa.content_margin_bottom = 8
	return caixa


func _ao_salvar_e_sair() -> void:
	salvar_e_sair.emit()
	# TODO: persistir o progresso (GDD: persistência roguelite).
	get_tree().paused = false
	get_tree().change_scene_to_file(CAMINHO_MENU)


func _ao_proximo() -> void:
	proximo.emit()
	# Lembra para qual cena voltar após o jogador escolher o power-up.
	ConfiguracoesGlobais.salvar_proxima_cena(proxima_cena)
	# A tela de vitória pausa a árvore; precisa despausar antes de trocar de
	# cena, senão a próxima tela (seleção de power-up) não processa input.
	get_tree().paused = false
	get_tree().change_scene_to_file(CAMINHO_POWER_UP)


func _ao_tree_exited() -> void:
	# Despausa o jogo se a tela sair da árvore sem mudar de cena. Se a cena
	# foi trocada (change_scene_to_file), a árvore é recriada e isso não tem
	# efeito.
	if _arvore != null:
		_arvore.paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_ao_salvar_e_sair()
