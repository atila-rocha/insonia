extends RigidBody2D
## Comida arremessada pelo jogador para distrair o perseguidor.
## Cai no chão por gravidade (sempre em arco, mesmo jogada no ar), continua
## visível e, quando o perseguidor encosta, para para comer (contrato
## comer_comida(posicao, duracao)) e a comida some.
## O jogador ganha comida escolhendo o power-up "Comida"; arremessar (F) usos 1.

## Velocidade horizontal do arremesso — lida pelo jogador ao lançar.
@export var velocidade_horizontal: float = 420.0
## Componente vertical inicial do arremesso (negativo = sobe; garante o arco
## que faz a comida cair de volta no chão).
@export var velocidade_inicial_y: float = -260.0
## Tempo que o perseguidor fica parado comendo ao chegar na comida.
@export var duracao_comer: float = 5.0
## Se nenhum perseguidor vier, a comida some depois deste tempo.
@export var tempo_vida_solo: float = 20.0

@onready var detector: Area2D = $Detector

var _consumida := false


func _ready() -> void:
	add_to_group("comida")
	# Corpo quadrado: não rola quando pousa, fica fixo no chão.
	lock_rotation = true
	detector.body_entered.connect(_ao_detectar)
	_sumir_apos(tempo_vida_solo)


## true quando a comida já assentou no chão (parou de cair/rolar). Usado pelo
## perseguidor para priorizar comida que já pousou (não a que ainda voa).
func esta_assentada() -> bool:
	return sleeping or linear_velocity.length_squared() < 100.0


func _ao_detectar(corpo: Node2D) -> void:
	if _consumida or not corpo.is_in_group("perseguidor"):
		return
	# Perseguidor comeu a comida: ele para de perseguir por um tempo.
	_consumida = true
	if corpo.has_method("comer_comida"):
		corpo.comer_comida(global_position, duracao_comer)
	queue_free()


func _sumir_apos(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout
	if is_instance_valid(self) and not _consumida:
		queue_free()
