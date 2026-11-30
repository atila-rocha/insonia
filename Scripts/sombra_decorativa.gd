extends AnimatedSprite2D

# Silhueta puramente visual pra cutscene — balanço lento e ameaçador, sem
# nenhuma lógica de perseguição ou colisão, diferente do boss de verdade.

@export var centro: Vector2 = Vector2.ZERO
@export var amplitude: float = 40.0
@export var velocidade: float = 0.4

var _tempo: float = 0.0


func _ready() -> void:
	play("correr")


func _process(delta: float) -> void:
	_tempo += delta * velocidade
	position = centro + Vector2(sin(_tempo) * amplitude, 0.0)
	flip_h = sin(_tempo) < 0.0
