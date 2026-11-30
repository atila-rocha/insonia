extends Node2D

@onready var boss = $Boss2
@onready var barra_vida_boss = $HUD/BarraVidaBoss
@onready var camera_arena = $CameraArena


func _ready() -> void:
	# Em cena de boss, a câmera fica fixa mostrando a arena inteira — não
	# segue o jogador (que tem sua própria câmera, usada nas outras cenas).
	camera_arena.make_current()

	barra_vida_boss.definir_vida_maxima(boss.vida_maxima)
	boss.vida_alterada.connect(_on_boss_vida_alterada)

	# Quando o jogador perde a sanidade, esta cena é responsável por
	# instanciar a tela de game over (antes que a câmera do jogador seja
	# destruída pelo queue_free()).
	var jogador_body := $Jogador/CharacterBody2D
	if jogador_body.has_signal("game_over"):
		jogador_body.game_over.connect(_ao_game_over_jogador)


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
	add_child(overlay)
