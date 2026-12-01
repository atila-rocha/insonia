extends CanvasLayer

## Tela de "game over": sobreposição que aparece quando a sanidade/vida do
## jogador chega a zero. Fade-in escurecido, a mensagem final e dois botões.
## A animação é toda rodada por _process (nós animados por propriedade), então
## não depende de _draw/create_tween nem do estado de pausa da árvore.

signal reiniciar
signal sair

const CAMINHO_MENU := "res://Cenas/UI_extras/main_menu.tscn"

# Cores padronizadas com as demais telas de UI (configuracoes.gd /
# menu_pausa.tscn).
const COR_BORDA := Color("a8b8c8")
const COR_DESTAQUE := Color("f0a030")
const COR_FUNDO_BOTAO := Color("121820")
const COR_FUNDO_APAGADO := Color("0a0f16")

@onready var fundo: ColorRect = $Fundo
@onready var mensagem: Label = $Conteudo/Coluna/Mensagem
@onready var botoes: VBoxContainer = $Conteudo/Coluna/Botoes
@onready var btn_recomecar: Button = $Conteudo/Coluna/Botoes/BtnRecomecar
@onready var btn_sair: Button = $Conteudo/Coluna/Botoes/BtnSair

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

	btn_recomecar.visible = false
	btn_recomecar.modulate.a = 0.0
	btn_sair.visible = false
	btn_sair.modulate.a = 0.0

	# Estilo dos botões igual às telas de menu e pausa.
	_estilizar_botao(btn_recomecar)
	_estilizar_botao(btn_sair)

	btn_recomecar.pressed.connect(_ao_recomecar)
	btn_sair.pressed.connect(_ao_sair)

	# Pausa o jogo de fundo: chefes, inimigos, jogador, etc. ficam parados
	# enquanto a tela de game over está visível. Este overlay usa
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
		btn_recomecar.visible = true
		btn_sair.visible = true
	if _btn_iniciado:
		btn_recomecar.modulate.a = min(btn_recomecar.modulate.a + delta * 1.5, 1.0)
		btn_sair.modulate.a = min(btn_sair.modulate.a + delta * 1.5, 1.0)
		if not _foco_grabado and btn_recomecar.modulate.a >= 0.99:
			btn_recomecar.grab_focus()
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


func _ao_recomecar() -> void:
	reiniciar.emit()

	# A tela de game over pausa a árvore; o SceneTree continua pausado depois
	# da troca de cena, então despausa antes de recarregar. Recarregar a cena
	# atual garante que morrer na fase renasça na fase e morrer no chefe
	# (arena) renasça no chefe.
	get_tree().paused = false
	get_tree().reload_current_scene()


func _ao_sair() -> void:
	sair.emit()
	get_tree().paused = false
	get_tree().change_scene_to_file(CAMINHO_MENU)


func _ao_tree_exited() -> void:
	# Despausa o jogo se a tela sair da árvore sem mudar de cena. Se a cena
	# foi trocada (change_scene_to_file / reload_current_scene), a árvore é
	# recriada e isso não tem efeito.
	if _arvore != null:
		_arvore.paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_ao_sair()
