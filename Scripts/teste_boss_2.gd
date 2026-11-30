extends Node2D

const CENA_HOLOFOTE := preload("res://Cenas/holofote.tscn")

@onready var boss = $Boss2
@onready var barra_vida_boss = $HUD/BarraVidaBoss
@onready var camera_arena = $CameraArena

var _raio_base := 0.0


func _ready() -> void:
	# Em cena de boss, a câmera fica fixa mostrando a arena inteira — não
	# segue o jogador (que tem sua própria câmera, usada nas outras cenas).
	camera_arena.make_current()

	barra_vida_boss.definir_vida_maxima(boss.vida_maxima)
	boss.vida_alterada.connect(_on_boss_vida_alterada)

	# Garante o holofote mesmo que a cena tenha sido salva sem o nó.
	_garantir_holofote()
	_seguir_jogador()

	# Guarda o raio base antes de aplicar o bônus da Lanterna.
	var holofotes := get_tree().get_nodes_in_group("holofote")
	if not holofotes.is_empty():
		_raio_base = holofotes[0].raio

	# Aplica o power-up escolhido anteriormente (ex.: lanterna aumenta raio do holofote).
	_aplicar_power_up_salvo()

	# Quando o jogador perde a sanidade, esta cena é responsável por
	# instanciar a tela de game over (antes que a câmera do jogador seja
	# destruída pelo queue_free()).
	var jogador_body := $Jogador/CharacterBody2D
	if jogador_body.has_signal("game_over"):
		jogador_body.game_over.connect(_ao_game_over_jogador)


## Se a cena perdeu o nó do holofote (ex.: editor sobrescreveu o .tscn),
## cria um em runtime ligado ao jogador para o teste continuar válido.
func _garantir_holofote() -> void:
	if not get_tree().get_nodes_in_group("holofote").is_empty():
		return
	var corpo := get_node_or_null("Jogador/CharacterBody2D")
	if corpo == null:
		push_warning("Holofote ausente e Jogador/CharacterBody2D não encontrado.")
		return
	corpo.add_child(CENA_HOLOFOTE.instantiate())


## Faz a luz seguir o personagem com atraso (sprite como referência visual;
## o colisor como reserva). Funciona mesmo se o sprite estiver deslocado.
func _seguir_jogador() -> void:
	var holofotes := get_tree().get_nodes_in_group("holofote")
	if holofotes.is_empty():
		return
	var corpo := get_node_or_null("Jogador/CharacterBody2D")
	if corpo == null:
		return
	var centro := corpo.get_node_or_null("AnimatedSprite2D") as Node2D
	if centro == null:
		centro = corpo.get_node_or_null("CollisionShape2D") as Node2D
	if centro != null and holofotes[0].has_method("seguir"):
		holofotes[0].seguir(centro)


func _aplicar_power_up_salvo() -> void:
	# O bônus da Lanterna é permanente e independe da escolha atual.
	ConfiguracoesGlobais.carregar_power_ups()
	var bonus := ConfiguracoesGlobais.obter_bonus_raio()
	if bonus <= 0.0:
		return
	var holofotes := get_tree().get_nodes_in_group("holofote")
	if not holofotes.is_empty():
		# Aplicado direto no total acumulado, sem tween.
		holofotes[0].raio = _raio_base + bonus


func _ao_game_over_jogador() -> void:
	# Garante que a câmera da arena esteja ativa antes de mostrar o overlay.
	# A câmera do jogador (current) será destruída pelo queue_free() no
	# jogador.gd, então precisamos redefinir qual câmera está corrente.
	camera_arena.make_current()

	var overlay := preload("res://Cenas/UI_extras/game_over.tscn").instantiate()
	add_child(overlay)


func _on_boss_vida_alterada(atual: int, maxima: int) -> void:
	barra_vida_boss.definir_vida(atual, maxima)
	if atual <= 0:
		_ao_vitoria_boss()


func _ao_vitoria_boss() -> void:
	# Garante que a câmera da arena esteja ativa antes de mostrar o overlay.
	# A câmera do jogador (current) será destruída pelo queue_free() no
	# jogador.gd se ele morrer, então precisamos redefinir qual câmera está
	# corrente antes de adicionar a tela de vitória.
	camera_arena.make_current()

	var overlay := preload("res://Cenas/UI_extras/vitoria.tscn").instantiate()
	# Depois de escolher o power-up, vai para o próximo teste de boss.
	overlay.proxima_cena = "res://Cenas/Fase_1/teste_boss_3.tscn"
	add_child(overlay)
