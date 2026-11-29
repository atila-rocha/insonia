extends CanvasLayer

const CENA_CODEX := preload("res://Cenas/UI_extras/codex.tscn")
const CENA_CONFIGURACOES := preload("res://Cenas/UI_extras/configuracoes.tscn")

@onready var btn_continuar: Button = $Centro/Painel/Margem/Coluna/BotoesCima/BtnContinuar
@onready var btn_codex: Button = $Centro/Painel/Margem/Coluna/BotoesCima/BtnCodex
@onready var btn_config: Button = $Centro/Painel/Margem/Coluna/BotoesCima/btnConfig
@onready var btn_sair: Button = $Centro/Painel/Margem/Coluna/btnSair

var _overlay: Control = null
var _botao_origem: Button = null


func _ready() -> void:
	visible = false

	# Liga cada botão à sua ação
	btn_continuar.pressed.connect(fechar)
	btn_codex.pressed.connect(_ao_apertar_codex)
	btn_config.pressed.connect(_ao_apertar_config)
	btn_sair.pressed.connect(_ao_apertar_sair)

	for botao in [btn_continuar, btn_codex, btn_config, btn_sair]:
		botao.mouse_entered.connect(botao.grab_focus)  # mouse também seleciona

func _unhandled_input(event: InputEvent) -> void:
	if _overlay != null:
		return  # Codex/Configurações abertos: não fecha a pausa por baixo
	if event.is_action_pressed("pausar"):
		if visible:
			fechar()
		else:
			abrir()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	visible = true
	get_tree().paused = true
	btn_continuar.grab_focus()  # começa selecionando "Continuar"


func fechar() -> void:
	visible = false
	get_tree().paused = false



func _ao_apertar_codex() -> void:
	_abrir_overlay(CENA_CODEX, btn_codex)


func _ao_apertar_config() -> void:
	_abrir_overlay(CENA_CONFIGURACOES, btn_config)


# Codex e Configurações são overlays: abrem por cima da pausa e se fecham sozinhos.
func _abrir_overlay(cena: PackedScene, botao: Button) -> void:
	if _overlay != null:
		return
	_botao_origem = botao
	_overlay = cena.instantiate()
	add_child(_overlay)
	_overlay.fechado.connect(_ao_fechar_overlay)
	_definir_foco_botoes(false)  # o foco não escapa para os botões atrás do overlay


func _ao_fechar_overlay() -> void:
	_overlay = null
	_definir_foco_botoes(true)
	if _botao_origem != null:
		_botao_origem.grab_focus()


func _definir_foco_botoes(ativo: bool) -> void:
	for botao in [btn_continuar, btn_codex, btn_config, btn_sair]:
		botao.focus_mode = Control.FOCUS_ALL if ativo else Control.FOCUS_NONE



func _ao_apertar_sair() -> void:
	get_tree().paused = false  # sempre despausar antes de trocar de cena
	get_tree().change_scene_to_file("res://Cenas/UI_extras/main_menu.tscn")
