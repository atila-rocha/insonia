extends Node2D

## Cena de teste da comida: o jogador ganha comida escolhendo o power-up
## "Comida" (não coleta no chão). Aqui damos uma carga inicial para você
## conseguir arremessar com F e ver o perseguidor parar para comer.


func _ready() -> void:
	ConfiguracoesGlobais.definir_comida(3)
	# Sincroniza a HUD com a carga inicial do teste (a HUD lê do autoload na
	# hora do _ready; como este script roda depois, emitimos o sinal no jogador).
	for jogador in get_tree().get_nodes_in_group("jogador"):
		if jogador.has_signal("comida_alterada"):
			jogador.comida_alterada.emit(ConfiguracoesGlobais.obter_comida())
