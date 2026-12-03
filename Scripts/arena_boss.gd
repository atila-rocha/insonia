extends Node2D
## Arena do chefe (GDD: "a porta leva a uma batalha direta com o perseguidor;
## ao derrotá-lo, ela é desbloqueada").
## - Coloca o chefe na arena e mostra a barra de vida dele.
## - A porta da arena fica trancada (escondida) até o chefe morrer.
## - Ao vencer: destranca a porta e abre a tela de vitória (escolha de power-up),
##   que leva para a próxima fase da porta.
## Basta colocar este script no nó raiz da arena e escolher a cena do chefe.

@export var cena_boss: PackedScene
@export var posicao_boss: Vector2 = Vector2(600, 150)
## Limites horizontais do voo do chefe (0 = usa o tamanho da tela).
@export var limite_esquerdo: float = 80.0
@export var limite_direito: float = 1070.0
## Tamanho do chefe (1 = original). Útil quando o andar é baixo para ele.
@export var escala_boss: float = 1.0

const CENA_BARRA := preload("res://Cenas/UI_extras/barra_vida_boss.tscn")
const CENA_VITORIA := preload("res://Cenas/UI_extras/vitoria.tscn")
const CENA_GAME_OVER := preload("res://Cenas/UI_extras/game_over.tscn")

var _boss: Node
var _barra: Control
var _porta: Area2D
var _venceu := false


func _ready() -> void:
	_porta = find_child("Porta_Interagivel", true, false) as Area2D
	_ligar_game_over.call_deferred()

	# Se o chefe já morreu nesta sessão (jogador voltou da tela de vitória /
	# power-up), não recria a luta: só deixa a porta destrancada esperando
	# o jogador ir até ela e interagir.
	if ConfiguracoesGlobais.chefe_foi_derrotado(scene_file_path):
		_venceu = true
		_trancar_porta(false)
		_mostrar_dica_porta()
		return

	_trancar_porta(true)
	_criar_boss()


func _criar_boss() -> void:
	if cena_boss == null:
		_trancar_porta(false)
		return
	_boss = cena_boss.instantiate()
	_boss.position = posicao_boss
	_boss.scale = Vector2(escala_boss, escala_boss)
	if "limite_esquerdo" in _boss:
		_boss.limite_esquerdo = limite_esquerdo
		_boss.limite_direito = limite_direito
	add_child(_boss)

	var camada := CanvasLayer.new()
	camada.name = "HUDBoss"
	add_child(camada)
	_barra = CENA_BARRA.instantiate()
	camada.add_child(_barra)
	_barra.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_barra.offset_left = -260.0
	_barra.offset_right = 260.0
	_barra.offset_top = -40.0
	_barra.offset_bottom = -16.0
	if _barra.has_method("definir_vida_maxima") and "vida_maxima" in _boss:
		_barra.definir_vida_maxima(_boss.vida_maxima)
	if _boss.has_signal("vida_alterada"):
		_boss.vida_alterada.connect(_ao_vida_boss)


func _ao_vida_boss(atual: int, maxima: int) -> void:
	if _barra and _barra.has_method("definir_vida"):
		_barra.definir_vida(atual, maxima)
	if atual <= 0 and not _venceu:
		_venceu = true
		_vitoria()


func _vitoria() -> void:
	_trancar_porta(false)
	if _barra:
		_barra.get_parent().queue_free()
	ConfiguracoesGlobais.marcar_chefe_derrotado(scene_file_path)

	await get_tree().create_timer(1.0).timeout

	# Depois do power-up, volta pra esta mesma cena (não direto pra porta):
	# o chefe já morreu e a porta já está destrancada, então o jogador anda
	# até ela e interage por conta própria pra seguir pra próxima fase.
	var tela := CENA_VITORIA.instantiate()
	tela.proxima_cena = scene_file_path
	add_child(tela)


## Porta trancada = invisível e sem detectar o Leo.
func _trancar_porta(trancada: bool) -> void:
	if _porta == null:
		return
	_porta.visible = not trancada
	_porta.set_deferred("monitoring", not trancada)
	_porta.set_process(not trancada)
	_porta.set_process_unhandled_input(not trancada)


## Dica exibida quando o jogador volta da tela de vitória/power-up para a
## arena: o chefe já morreu e a porta está destrancada, então mostra para
## onde ele deve ir. Usa a mesma paleta das telas de UI.
const COR_FUNDO_DICA := Color("121820")
const COR_BORDA_DICA := Color("a8b8c8")
const COR_TEXTO_DICA := Color("d8e0e8")


func _mostrar_dica_porta() -> void:
	var camada := CanvasLayer.new()
	camada.name = "DicaPorta"
	camada.layer = 5  # acima do mundo, abaixo do menu de pausa
	add_child(camada)

	var painel := PanelContainer.new()
	painel.name = "PainelDica"
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = COR_FUNDO_DICA
	caixa.border_color = COR_BORDA_DICA
	caixa.set_border_width_all(2)
	caixa.content_margin_left = 26
	caixa.content_margin_right = 26
	caixa.content_margin_top = 8
	caixa.content_margin_bottom = 8
	painel.add_theme_stylebox_override("panel", caixa)

	var label := Label.new()
	label.name = "TextoDica"
	label.text = "CHEFE DERROTADO! VÁ ATÉ A PORTA PARA SEGUIR PARA A PRÓXIMA FASE"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fonte: Font = load("res://Assets/Fonts/Pixelify_Sans/static/PixelifySans-Bold.ttf")
	if fonte != null:
		var fs := LabelSettings.new()
		fs.font = fonte
		fs.font_size = 20
		fs.font_color = COR_TEXTO_DICA
		fs.outline_size = 2
		fs.outline_color = Color(0.043137256, 0.0627451, 0.1254902, 1)
		label.label_settings = fs
	painel.add_child(label)

	# Barra centralizada na parte inferior da tela.
	camada.add_child(painel)
	painel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	painel.offset_left = -300.0
	painel.offset_right = 300.0
	painel.offset_top = -36.0
	painel.offset_bottom = -10.0


func _ligar_game_over() -> void:
	var jogador := get_tree().get_first_node_in_group("jogador")
	if jogador and jogador.has_signal("game_over") and not jogador.game_over.is_connected(_ao_game_over):
		jogador.game_over.connect(_ao_game_over)


var _perdeu := false

func _ao_game_over() -> void:
	if _perdeu:
		return
	_perdeu = true
	add_child(CENA_GAME_OVER.instantiate())
