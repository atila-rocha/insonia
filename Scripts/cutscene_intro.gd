extends Node2D

# Cutscene de abertura do jogo — toca ao apertar "Jogar" no menu, antes da
# fase 1. Baseada no teaser oficial do jogo e no GDD (Ato 1 "O Cansaço"):
# Leo, exausto com os prazos do TCC, acaba adormecendo no computador e
# "acorda" dentro do sonho distorcido da UNIFOR.

const PROXIMA_CENA = "res://Cenas/Fases/fase_1.tscn"

const FALAS: Array[String] = [
	"Mais um prazo. Mais um trecho de código que não termina de rodar.",
	"Eu devia ter parado há horas. Mas sempre parece faltar só mais um pouco.",
	"Os olhos pesam, a tela brilha... e eu nem percebo quando as letras param de fazer sentido.",
	"...",
	"Isso não é a minha sala. Onde eu estou?",
]

var _indice_fala: int = 0
var _pode_avancar: bool = false

@onready var _fade: ColorRect = $FadeLayer/Fade
@onready var _label_fala: Label = $HUD/CaixaDialogo/MargemDialogo/Fala
@onready var _label_continuar: Label = $HUD/CaixaDialogo/Continuar


func _ready() -> void:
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
