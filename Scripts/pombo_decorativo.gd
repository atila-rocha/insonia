extends AnimatedSprite2D

# Pombo puramente visual para a cutscene — esvoaça em volta de um centro
# sem nenhuma lógica de perseguição ou colisão, diferente do boss_2.

@export var centro: Vector2 = Vector2.ZERO
@export var raio: Vector2 = Vector2(70, 30)
@export var velocidade_orbita: float = 1.5
@export var fase_inicial: float = 0.0

var _tempo: float = 0.0


func _ready() -> void:
	play("voando")
	_tempo = fase_inicial


func _process(delta: float) -> void:
	_tempo += delta * velocidade_orbita
	position = centro + Vector2(cos(_tempo) * raio.x, sin(_tempo * 1.7) * raio.y)
	flip_h = cos(_tempo) < 0.0
