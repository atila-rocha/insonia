extends Area2D
## Lápis arremessado pelo Leo.
## - Mira: segue o vetor `velocidade_vetor` (direção do mouse) ou, no modo
##   antigo, `direcao` (-1/1) na horizontal e `velocidade_y` com gravidade.
## - Acerta quem está no grupo "inimigo" (chama recebe_dano).
## - Quebra ao bater em paredes/chão do mapa. As tábuas de madeira
##   (colisão one-way) e o próprio Leo são ignorados.

@export var dano: int = 15
@export var velocidade: float = 700.0
@export var gravidade: float = 500.0
@export var tempo_vida: float = 3.0

var direcao: float = 1.0
var usar_gravidade: bool = false
var velocidade_y: float = 0.0
## Quando diferente de zero, o lápis voa nessa direção/velocidade (mira do mouse).
var velocidade_vetor: Vector2 = Vector2.ZERO

const CAMADA_MUNDO := 1
const CAMADA_INIMIGOS := 4


func _ready() -> void:
	# Detecta inimigos (camada 3) e também o mundo (camada 1) para quebrar nas paredes.
	collision_mask = CAMADA_MUNDO | CAMADA_INIMIGOS
	body_entered.connect(_on_body_entered)
	await get_tree().create_timer(tempo_vida).timeout
	if is_inside_tree():
		queue_free()


func _physics_process(delta: float) -> void:
	if velocidade_vetor != Vector2.ZERO:
		# Tiro mirado: linha reta na direção do mouse, com o lápis apontando para lá.
		position += velocidade_vetor * delta
		rotation = velocidade_vetor.angle()
	else:
		# Modo antigo: horizontal (com gravidade se jogado no ar) ou vertical (W).
		position.x += velocidade * direcao * delta
		if usar_gravidade:
			velocidade_y += gravidade * delta
			position.y += velocidade_y * delta

	# Some quando sai da área visível (usa a câmera, se houver).
	var visivel := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not visivel.grow(200.0).has_point(global_position):
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("jogador"):
		return
	if body.is_in_group("inimigo") and body.has_method("recebe_dano"):
		body.recebe_dano(dano)
		queue_free()
		return
	if _eh_tabua(body):
		return  # passa pelas tábuas de madeira
	if body is TileMapLayer or body is StaticBody2D:
		_quebrar()


## Tábua de madeira = corpo cujas colisões são todas one-way.
func _eh_tabua(body: Node) -> bool:
	var achou := false
	for filho in body.get_children():
		if filho is CollisionShape2D:
			if not filho.one_way_collision:
				return false
			achou = true
	return achou


func _quebrar() -> void:
	set_deferred("monitoring", false)
	set_physics_process(false)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.12)
	t.tween_callback(queue_free)
