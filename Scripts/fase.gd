extends Node2D

## Controlador de game over das fases normais. Vai no nó raiz de cada fase.
## Quando o jogador perde a sanidade (sinal game_over), mostra a tela de game
## over por cima da fase; "RECOMEÇAR" recarrega a própria fase — morrer na fase
## renasce na fase, assim como morrer no chefe (arena) renasce no chefe.

const CENA_GAME_OVER := preload("res://Cenas/UI_extras/game_over.tscn")

var _perdeu := false


func _ready() -> void:
	# O jogador entra no grupo "jogador" durante o próprio _ready(); ligar no
	# próximo quadro garante que ele já esteja localizável.
	_ligar_game_over.call_deferred()


func _ligar_game_over() -> void:
	var jogador := get_tree().get_first_node_in_group("jogador")
	if jogador == null or not jogador.has_signal("game_over"):
		return
	if not jogador.game_over.is_connected(_ao_game_over):
		jogador.game_over.connect(_ao_game_over)


func _ao_game_over() -> void:
	if _perdeu:
		return
	_perdeu = true
	add_child(CENA_GAME_OVER.instantiate())
