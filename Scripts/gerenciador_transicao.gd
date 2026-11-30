extends CanvasLayer

@onready var animation_player: AnimationPlayer = $AnimationPlayer

# Função chamada pela escada quando o player interage
func fade_e_teleportar(escada_origem: Area2D) -> void:
	# 1. Toca a animação para escurecer a tela
	animation_player.play("fade_in")
	await animation_player.animation_finished # Espera a animação terminar (tela totalmente preta)
	
	# 2. Executa o teleporte enquanto o jogador não vê nada
	if escada_origem.has_method("executar_teleporte"):
		escada_origem.executar_teleporte()
	
	# 3. Toca a animação para clarear a tela de volta revelando o novo local
	animation_player.play("fade_out")
