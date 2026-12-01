extends Node2D

# Cutscene de introdução ao 4º boss (a ema, chefe final, Complexo Cultural
# Yolanda e Edson Queiroz) — toca antes da luta final. Só o fundo e o
# texto: sem Leo nem o perseguidor em cena. No GDD, a ema representa a
# preocupação em excesso que, no fim, se revela cuidado.

const PROXIMA_CENA = "res://Cenas/Fases/fase_final.tscn"

const FALAS: Array[String] = [
	"Eu já reuni quase todos os fragmentos... só falta esse último pra eu conseguir acordar.",
	"Essa construção não parece ter fim, subindo cada vez mais alto na escuridão.",
	"Aquela sombra lá no topo... é maior e mais pesada que todas as outras que eu já enfrentei.",
	"Ela não para de me seguir, de me vigiar. Quase como se se importasse demais com cada passo meu.",
	"Chega de fugir. Se é isso que eu preciso enfrentar pra finalmente descansar, eu vou até o fim.",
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
