extends Area2D

@onready var label_interagir: Label = $LabelInteragir

# Aqui criamos uma caixinha no Inspector para você arrastar o destino específico de cada escada
@export var destino: Marker2D 

var player_na_area: bool = false
var player_referencia: Node2D = null

func _ready() -> void:
	if label_interagir:
		label_interagir.visible = false

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("jogador"):
		player_na_area = true
		player_referencia = body
		if label_interagir:
			label_interagir.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("jogador"):
		player_na_area = false
		player_referencia = null
		if label_interagir:
			label_interagir.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir") and _jogador_perto():
		interagir()


# Além do body_entered, confere a posição do Leo: quando ele toma dano fica
# invencível e some da camada de colisão, e a escada deixava de enxergá-lo.
# Escadas sem destino também aceitam o Leo um pouco ao lado da ponta de cima
# (é onde ele chega depois de subir, já que no buraco não tem chão).
func _process(_delta: float) -> void:
	var perto := _jogador_perto()
	if label_interagir:
		label_interagir.visible = perto


func _jogador_perto() -> bool:
	if player_na_area and player_referencia:
		return true
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	var forma := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if jogador == null or forma == null or not forma.shape is RectangleShape2D:
		return false
	var tam: Vector2 = (forma.shape as RectangleShape2D).size * forma.global_scale.abs()
	var area := Rect2(forma.global_position - tam * 0.5, tam)
	if destino == null:
		area = area.grow_individual(90.0, 30.0, 90.0, 0.0)
	else:
		area = area.grow_individual(40.0, 0.0, 40.0, 0.0)  # um pouco de folga para os lados
	var col := jogador.get_node_or_null("CollisionShape2D") as Node2D
	var p: Vector2 = col.global_position if col else jogador.global_position
	if area.has_point(p):
		player_referencia = jogador
		return true
	return false

func interagir() -> void:
	if GerenciadorTransicao:
		GerenciadorTransicao.fade_e_teleportar(self)
	else:
		executar_teleporte()

func executar_teleporte() -> void:
	if player_referencia == null:
		return
	if destino:
		# Teleporta o player para a posição exata do Marker2D de destino.
		# O marcador é onde o CENTRO do corpo (colisão) deve ficar; a origem
		# do CharacterBody2D fica nos pés, então compensa o deslocamento.
		player_referencia.global_position = destino.global_position - _offset_do_jogador()
	else:
		# Escada sem destino configurado: leva para a outra ponta da escada
		# (quem está embaixo sobe, quem está em cima desce).
		var alvo = _ponto_na_outra_ponta()
		if alvo != null:
			player_referencia.global_position = alvo
			if "velocity" in player_referencia:
				player_referencia.velocity = Vector2.ZERO


## Centro do corpo (colisão) do jogador — a origem do CharacterBody2D fica nos pés.
func _centro_do_jogador() -> Vector2:
	var col := player_referencia.get_node_or_null("CollisionShape2D") as Node2D
	return col.global_position if col else player_referencia.global_position


## Deslocamento entre a origem do jogador e o centro da colisão.
func _offset_do_jogador() -> Vector2:
	if player_referencia.has_method("obter_offset_colisao"):
		return player_referencia.obter_offset_colisao()
	var col := player_referencia.get_node_or_null("CollisionShape2D") as Node2D
	if col:
		return col.global_position - player_referencia.global_position
	return Vector2.ZERO


## Procura chão firme na outra ponta da escada. Tenta primeiro bem na escada
## e depois dos lados (o buraco da escada no andar de cima não tem chão).
func _ponto_na_outra_ponta():
	var forma := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if forma == null or not forma.shape is RectangleShape2D:
		return null
	var meia_altura: float = (forma.shape as RectangleShape2D).size.y * 0.5 * absf(forma.global_scale.y)
	var centro := forma.global_position
	var topo := centro.y - meia_altura
	var base := centro.y + meia_altura
	# Quem decide "subir ou descer" é o centro do corpo (colisão), não a origem.
	var subir := _centro_do_jogador().y > centro.y
	var y_ponta := topo if subir else base
	# Distância entre a origem do Leo e o chão em que ele está agora.
	# A origem fica nos pés, então é centro da colisão + meia altura.
	var altura_pes := 18.0
	var col := player_referencia.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null and col.shape is RectangleShape2D:
		altura_pes = (col.global_position - player_referencia.global_position).y + (col.shape as RectangleShape2D).size.y * 0.5
	var espaco := get_world_2d().direct_space_state
	for dx in [0.0, -30.0, 30.0, -45.0, 45.0, -60.0, 60.0, -80.0, 80.0]:
		var x: float = centro.x + dx
		var consulta := PhysicsRayQueryParameters2D.create(Vector2(x, y_ponta - 45.0), Vector2(x, y_ponta + 45.0), 1)
		consulta.exclude = [player_referencia.get_rid()]
		var hit := espaco.intersect_ray(consulta)
		if hit.is_empty():
			continue
		# Precisa de espaço livre acima do chão encontrado (não pode ser dentro de parede).
		var livre := PhysicsRayQueryParameters2D.create(hit.position + Vector2(0, -2), hit.position + Vector2(0, -40), 1)
		livre.exclude = [player_referencia.get_rid()]
		if not espaco.intersect_ray(livre).is_empty():
			continue
		return Vector2(x, hit.position.y - altura_pes)
	return null
