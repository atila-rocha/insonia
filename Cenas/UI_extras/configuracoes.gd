extends Control

## Tela de configurações: remapeamento das teclas do jogo.
## Abre como overlay (menu principal ou pausa), aplica na hora via InputMap
## e o ConfiguracoesGlobais grava em user://configuracoes.cfg.

signal fechado

const COR_BORDA := Color("a8b8c8")
const COR_DESTAQUE := Color("f0a030")
const COR_FUNDO_BOTAO := Color("121820")
const COR_FUNDO_APAGADO := Color("0a0f16")

@onready var lista: VBoxContainer = %ListaAcoes
@onready var mensagem: Label = %Mensagem
@onready var botao_restaurar: Button = %BotaoRestaurar
@onready var botao_voltar: Button = %BotaoVoltar

# acao -> botão que mostra a tecla
var _botoes: Dictionary = {}
var _acao_aguardando: String = ""


func _ready() -> void:
	botao_restaurar.pressed.connect(_restaurar_padroes)
	botao_voltar.pressed.connect(_fechar)

	_estilizar(botao_restaurar)
	_estilizar(botao_voltar)

	_criar_linhas()

	if _botoes.size() > 0:
		_botoes[ConfiguracoesGlobais.acoes()[0]].grab_focus()


func _criar_linhas() -> void:
	for acao in ConfiguracoesGlobais.acoes():
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 16)

		var rotulo := Label.new()
		rotulo.text = ConfiguracoesGlobais.nome_acao(acao)
		rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		linha.add_child(rotulo)

		var botao := Button.new()
		botao.custom_minimum_size = Vector2(220, 36)
		botao.pressed.connect(_comecar_captura.bind(acao, botao))
		botao.mouse_entered.connect(botao.grab_focus)
		_estilizar(botao)
		linha.add_child(botao)

		lista.add_child(linha)
		_botoes[acao] = botao

	_atualizar_rotulos()


func _atualizar_rotulos() -> void:
	for acao in _botoes:
		_botoes[acao].text = _texto_tecla(acao)


func _texto_tecla(acao: String) -> String:
	if acao == _acao_aguardando:
		return "PRESSIONE UMA TECLA"
	var evento := ConfiguracoesGlobais.evento_atual(acao)
	return "[ %s ]" % ConfiguracoesGlobais.nome_evento(evento)


func _comecar_captura(acao: String, botao: Button) -> void:
	_acao_aguardando = acao
	_atualizar_rotulos()
	botao.grab_focus()
	mensagem.text = "ESC CANCELA"


func _input(event: InputEvent) -> void:
	if _acao_aguardando == "":
		return

	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE:
			_cancelar_captura()
			return
		_aplicar_controle(_tecla_limpa(event))
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		_aplicar_controle(_mouse_limpo(event))


# Guarda só o necessário: sem modificadores nem estado de "pressionado".
func _tecla_limpa(event: InputEventKey) -> InputEventKey:
	var tecla := InputEventKey.new()
	tecla.physical_keycode = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	return tecla


func _mouse_limpo(event: InputEventMouseButton) -> InputEventMouseButton:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = event.button_index
	return mouse


func _aplicar_controle(evento: InputEvent) -> void:
	var acao := _acao_aguardando
	var conflito := ConfiguracoesGlobais.definir_evento(acao, evento)
	_acao_aguardando = ""
	_atualizar_rotulos()

	if conflito != "":
		mensagem.text = "TROCADO COM %s" % ConfiguracoesGlobais.nome_acao(conflito)
	else:
		mensagem.text = "SALVO"

	if _botoes.has(acao):
		_botoes[acao].grab_focus()


func _cancelar_captura() -> void:
	_acao_aguardando = ""
	_atualizar_rotulos()
	mensagem.text = "CANCELADO"


func _restaurar_padroes() -> void:
	ConfiguracoesGlobais.restaurar_padroes()
	_acao_aguardando = ""
	_atualizar_rotulos()
	mensagem.text = "CONTROLES PADRÃO RESTAURADOS"


func _estilizar(botao: Button) -> void:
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
	caixa.content_margin_left = 10
	caixa.content_margin_right = 10
	caixa.content_margin_top = 4
	caixa.content_margin_bottom = 4
	return caixa


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fechar()


func _fechar() -> void:
	_acao_aguardando = ""
	fechado.emit()
	queue_free()
