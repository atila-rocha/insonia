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
