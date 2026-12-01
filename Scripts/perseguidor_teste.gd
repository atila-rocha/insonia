extends CharacterBody2D
## Perseguidor de teste para validar a mecânica da comida: persegue o jogador
## e, ao receber comida arremessada (contrato comer_comida), para de perseguir,
## anda até a comida e fica "comendo" por um tempo — dando chance de fuga.
## O perseguidor de verdade da fase deve implementar o mesmo contrato:
##   add_to_group("perseguidor")
##   func comer_comida(posicao: Vector2, duracao: float) -> void

const VELOCIDADE := 150.0

## Raio em que o perseguidor "sente" uma comida já pousada no chão e prioriza
## ir comê-la em vez de perseguir o jogador (hierarquia: comida vence a caça).
@export_range(0.0, 800.0, 10.0) var raio_deteccao_comida: float = 400.0

enum Estado { PERSEGUINDO, INDO_COMER, COMENDO }

var estado: int = Estado.PERSEGUINDO

var _posicao_comida := Vector2.ZERO
var _tempo_comendo := 0.0
var _tempo_visual := 0.0

@onready var _visual: Polygon2D = $Visual
@onready var _rotulo: Label = $Rotulo

const COR_PERSEGUINDO := Color(0.35, 0.1, 0.1)
const COR_INDO_COMER := Color(0.55, 0.45, 0.1)
const COR_COMENDO := Color(0.25, 0.55, 0.25)


func _ready() -> void:
	add_to_group("perseguidor")
	_rotulo.visible = false
	_visual.color = COR_PERSEGUINDO


## Contrato chamado pela comida: para de perseguir, vai até a posição e fica
## comendo por `duracao` segundos.
func comer_comida(posicao: Vector2, duracao: float) -> void:
	_posicao_comida = posicao
	_tempo_comendo = duracao
	estado = Estado.INDO_COMER
	_rotulo.visible = true


## true enquanto estiver a caminho da comida ou comendo (não perseguindo).
func esta_comendo() -> bool:
	return estado == Estado.INDO_COMER or estado == Estado.COMENDO


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	match estado:
		Estado.PERSEGUINDO:
			# Hierarquia: comida no chão perto tem prioridade sobre a caça.
			if not _procurar_comida():
				_perseguir_jogador()
			_atualizar_visual(COR_PERSEGUINDO, 0.0)
		Estado.INDO_COMER:
			var dx := _posicao_comida.x - global_position.x
			if absf(dx) <= 6.0:
				velocity.x = 0.0
				estado = Estado.COMENDO
			else:
				velocity.x = signf(dx) * VELOCIDADE
				_visual.scale.x = absf(_visual.scale.x) * (1.0 if dx >= 0.0 else -1.0)
			_atualizar_visual(COR_INDO_COMER, 0.0)
		Estado.COMENDO:
			velocity.x = 0.0
			_tempo_comendo -= delta
			# Enquanto come, balança de leve (visual só).
			_tempo_visual += delta
			_atualizar_visual(COR_COMENDO, sin(_tempo_visual * 15.0) * 0.12)
			if _tempo_comendo <= 0.0:
				estado = Estado.PERSEGUINDO
				_rotulo.visible = false
				_visual.rotation = 0.0

	move_and_slide()


func _perseguir_jogador() -> void:
	var jogadores := get_tree().get_nodes_in_group("jogador")
	if jogadores.is_empty():
		velocity.x = move_toward(velocity.x, 0.0, 20.0)
		return
	var alvo: Node2D = jogadores[0]
	var dx := alvo.global_position.x - global_position.x
	velocity.x = signf(dx) * VELOCIDADE
	_visual.scale.x = absf(_visual.scale.x) * (1.0 if dx >= 0.0 else -1.0)


## Procura a comida assentada mais próxima dentro do raio. Se achar, troca o
## estado para ir comê-la (a caça ao jogador fica em segundo plano). Retorna
## true se passou a ir comer.
func _procurar_comida() -> bool:
	var alvo: Node2D = null
	var menor := raio_deteccao_comida * raio_deteccao_comida
	for comida in get_tree().get_nodes_in_group("comida"):
		if not is_instance_valid(comida):
			continue
		# Só se importa com comida já pousada no chão, não a que ainda voa.
		if comida.has_method("esta_assentada") and not comida.esta_assentada():
			continue
		var d := global_position.distance_squared_to(comida.global_position)
		if d <= menor:
			menor = d
			alvo = comida
	if alvo == null:
		return false
	# Prioriza a comida: para de caçar e vai comer (mesmo comportamento do
	# contrato comer_comida; o contato com a comida redefine o tempo ao chegar).
	_posicao_comida = alvo.global_position
	_tempo_comendo = 0.0
	estado = Estado.INDO_COMER
	_rotulo.visible = true
	return true


func _atualizar_visual(cor: Color, rotacao: float) -> void:
	_visual.color = cor
	_visual.rotation = rotacao