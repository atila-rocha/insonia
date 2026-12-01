extends Node2D
## Mira laranja que segue o mouse na tela (para mirar o lápis).
## Também mostra a recarga do lápis: o anel vai se completando até poder
## atirar de novo. Criada sozinha pelo jogador.gd (não precisa pôr em cena).
## Com o jogo pausado (menus), some e volta a seta normal do mouse.

const COR := Color("#FF8C1A")
const COR_RECARGA := Color(1.0, 0.55, 0.1, 0.35)
const RAIO := 10.0

var jogador: Node = null
var _pausado := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	var pausado := get_tree().paused
	if pausado != _pausado:
		_pausado = pausado
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if pausado else Input.MOUSE_MODE_HIDDEN
	visible = not pausado
	position = get_viewport().get_mouse_position()
	queue_redraw()


func _draw() -> void:
	var progresso := _progresso_recarga()
	# Anel: cheio = pode atirar; incompleto = recarregando.
	if progresso < 1.0:
		draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 32, COR_RECARGA, 2.0)
		draw_arc(Vector2.ZERO, RAIO, -PI / 2.0, -PI / 2.0 + TAU * progresso, 32, COR, 2.0)
	else:
		draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 32, COR, 2.0)
	# Tracinhos da mira e ponto no centro.
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(d * (RAIO - 4.0), d * (RAIO + 5.0), COR, 2.0)
	draw_circle(Vector2.ZERO, 1.8, COR)


## 0 = acabou de atirar, 1 = pronto para atirar.
func _progresso_recarga() -> float:
	if jogador == null or not is_instance_valid(jogador):
		return 1.0
	var recarga = jogador.get_script().get_script_constant_map().get("COOLDOWN_ARREMESSO")
	var ultimo = jogador.get("ultimo_arremesso_tempo")
	if recarga == null or ultimo == null or float(recarga) <= 0.0:
		return 1.0
	var agora := Time.get_ticks_msec() / 1000.0
	return clampf((agora - float(ultimo)) / float(recarga), 0.0, 1.0)
