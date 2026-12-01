extends Node2D

# Cutscene final do jogo — toca depois da luta contra a ema, o chefe final.
# Baseada no GDD ("O Confronto com a Mente" e "Desfecho"): ao parar e
# escutar, Leo vê a ema (Moema) revelar a forma amigável; ela se despede
# avisando Leo pra se cuidar de verdade. O fundo já vem com os dois balões
# de fala desenhados (um em cima do Leo, outro em cima da Moema); o texto
# de cada fala aparece dentro do balão de quem está falando.

const PROXIMA_CENA = "res://Cenas/UI_extras/main_menu.tscn"

## Falas curtas de propósito — o balão de cada personagem, desenhado direto
## na arte de fundo, é pequeno demais pra frases longas.
const FALAS: Array[Dictionary] = [
	{"quem": "moema", "texto": "Chega. Eu não vim te machucar, Leo."},
	{"quem": "leo", "texto": "Então por que me perseguiu esse tempo todo?"},
	{"quem": "moema", "texto": "Porque alguém precisava. Você não ia parar sozinho."},
	{"quem": "leo", "texto": "Eu só queria terminar o projeto."},
	{"quem": "moema", "texto": "De que adianta terminar tudo, se não sobra nada de você?"},
	{"quem": "leo", "texto": "Eu sei... só não sabia como parar."},
	{"quem": "moema", "texto": "Agora sabe. Pega esse fragmento e descansa de verdade."},
	{"quem": "leo", "texto": "Obrigado, Moema. Vou lembrar disso."},
]

var _indice_fala: int = 0
var _pode_avancar: bool = false

@onready var _fade: ColorRect = $FadeLayer/Fade
@onready var _balao_leo: Label = $HUD/BalaoLeo
@onready var _balao_moema: Label = $HUD/BalaoMoema
@onready var _label_continuar: Label = $HUD/Continuar
@onready var _camera: Camera2D = $CameraCutscene


func _ready() -> void:
	_camera.make_current()
	_label_continuar.visible = false
	_balao_leo.visible = false
	_balao_moema.visible = false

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
	var fala: Dictionary = FALAS[_indice_fala]

	_balao_leo.visible = fala["quem"] == "leo"
	_balao_moema.visible = fala["quem"] == "moema"

	var balao: Label = _balao_leo if fala["quem"] == "leo" else _balao_moema
	balao.text = fala["texto"]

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
	_balao_leo.visible = false
	_balao_moema.visible = false

	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 1.0)
	tween.tween_callback(func() -> void: get_tree().change_scene_to_file(PROXIMA_CENA))
