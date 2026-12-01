extends Node2D

# Cutscene de introdução ao 2º boss (o gato, Centro de Convivência da
# UNIFOR) — toca antes da luta. O gato representa, no GDD, o medo de ser
# pego desprevenido e o cansaço do alerta constante (ele faz emboscada).

const PROXIMA_CENA = "res://Cenas/Fases/arena_2.tscn"

const FALAS: Array[String] = [
	"Esse lugar costumava ser cheio de gente... agora é só eu e esse silêncio.",
	"Eu sinto que alguma coisa está me observando o tempo inteiro.",
	"Ali... os olhos brilhando no escuro. Ele está me espreitando de novo.",
	"Não dá pra baixar a guarda nem um segundo com esse aqui por perto.",
	"Tudo bem. Já enfrentei um antes. Vamos ver se eu consigo de novo.",
]

var _indice_fala: int = 0
var _pode_avancar: bool = false

@onready var _fade: ColorRect = $FadeLayer/Fade
@onready var _label_fala: Label = $HUD/CaixaDialogo/MargemDialogo/Fala
@onready var _label_continuar: Label = $HUD/CaixaDialogo/Continuar
@onready var _camera: Camera2D = $CameraCutscene


func _ready() -> void:
	_camera.make_current()
	_label_continuar.visible = false

	# Toca a música da cutscene em loop (sem isso ela tocaria só uma vez).
	if has_node("Musica"):
		$Musica.finished.connect($Musica.play)

	_fade.color.a = 1.0
	_mostrar_fala(0)

	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 0.0, 1.0)
	tween.tween_callback(func() -> void: _pode_avancar = true)


func _input(event: InputEvent) -> void:
	if not _pode_avancar:
		return

	# "skill" é o clique esquerdo do mouse; o clique é lido aqui (e não em
	# _unhandled_input) porque os Controls da HUD consomem o evento antes.
	if event.is_action_pressed("skill") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		_avancar_fala()


func _mostrar_fala(indice: int) -> void:
	_indice_fala = indice
	_label_fala.text = FALAS[_indice_fala]
	_label_continuar.visible = false

	var tween := create_tween()
	tween.tween_interval(0.3)
	tween.tween_callback(func() -> void: _label_continuar.visible = true)


func _avancar_fala() -> void:
	if _indice_fala + 1 < FALAS.size():
		_mostrar_fala(_indice_fala + 1)
	else:
		_terminar_cutscene()


func _terminar_cutscene() -> void:
	_pode_avancar = false

	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 1.0)
	tween.tween_callback(func() -> void: get_tree().change_scene_to_file(PROXIMA_CENA))
