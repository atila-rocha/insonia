extends Node2D

# Cutscene de introdução ao 1º boss (a revoada de pombos, Biblioteca da
# UNIFOR) — toca antes da luta. Baseada no GDD e no storyboard do jogo:
# Leo entra na biblioteca distorcida do sonho e é cercado pelos pombos,
# manifestação dos pensamentos acelerados e da ansiedade.

const PROXIMA_CENA = "res://Cenas/Fases/arena_1.tscn"

const FALAS: Array[String] = [
	"Esse lugar... não é a biblioteca que eu conheço.",
	"Está tudo tão quieto. Silencioso demais.",
	"Por que eu não consigo nem respirar direito aqui dentro?",
	"Eles não vão parar de vir, não é? É sempre assim... um pensamento puxando o outro.",
	"Se eu quiser acordar dessa vez, vou ter que encarar isso de frente.",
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
