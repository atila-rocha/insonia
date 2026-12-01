extends "res://Scripts/perseguidor.gd"
## Perseguidor da Fase 2: Gato (GDD).
## - Emboscada: prevê a posição HORIZONTAL futura do Leo (posição + velocidade * tempo)
##   e corre para lá, para chegar antes.
## - Ágil na vertical: pula para o andar de cima (atravessando as tábuas de madeira),
##   desce das tábuas quando o Leo está embaixo e pula buracos/paredes baixas.
## - Bote: perto do Leo, salta na direção prevista. O destino é decidido no começo
##   do salto (fraqueza do Codex: mexer para o lado engana o gato).
## Reaproveita do perseguidor.gd: FSM (patrulha, perseguição, agressivo, ignorando,
## comendo), olhos no escuro, comida, safe zone, dano por contato e lápis.

@export_group("Gato")
## Quantos segundos à frente o gato tenta prever a posição do Leo.
@export var tempo_previsao: float = 0.6
@export var forca_pulo: float = 600.0
@export var gravidade: float = 1100.0
## Aceleração horizontal (alta = vira rápido; o gato é ágil).
@export var aceleracao: float = 1400.0
## Distância em que o gato dá o bote.
@export var distancia_bote: float = 150.0
@export var velocidade_bote: float = 330.0
## Diferença de altura (px) para considerar o Leo em outro andar.
@export var diferenca_andar: float = 45.0

var _cooldown_pulo := 0.0
var _no_bote := false
var _destino_bote := 0.0
var _dir_patrulha := 1.0


func _ready() -> void:
	atravessa_paredes = false
	super()
	motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
	collision_layer = 4  # camada Inimigos (lápis e comida detectam por ela)
	collision_mask = 1   # anda no chão do mundo
	floor_snap_length = 6.0


func _physics_process(delta: float) -> void:
	_tempo += delta
	if _morrendo:
		return
	_procurar_referencias()
	_cooldown_pulo = maxf(_cooldown_pulo - delta, 0.0)

	if _alvo:
		_gravar_posicao_do_leo()
		_atualizar_estado()
	elif estado != Estado.COMENDO:
		estado = Estado.PATRULHA  # Leo sumiu (ex.: game over): volta a patrulhar

	if not is_on_floor():
		velocity.y += gravidade * delta

	match estado:
		Estado.PATRULHA, Estado.IGNORANDO:
			_no_bote = false
			_andar_patrulha(delta)
		Estado.PERSEGUICAO:
			_emboscar(velocidade, delta)
		Estado.AGRESSIVO:
			_emboscar(velocidade_agressiva, delta)
		Estado.COMENDO:
			_no_bote = false
			_ir_comer(delta)

	move_and_slide()
	if is_on_floor():
		_no_bote = false
	_verificar_contato()
	_atualizar_visual()


# ---------------- Movimento ----------------

func _emboscar(vel: float, delta: float) -> void:
	var leo := _posicao_do_leo()
	var vel_leo: Vector2 = _alvo.get("velocity") if _alvo.get("velocity") != null else Vector2.ZERO
	# Previsão só no eixo X (GDD): onde o Leo vai estar daqui a tempo_previsao.
	var x_previsto := leo.x + vel_leo.x * tempo_previsao
	var dy := leo.y - global_position.y

	if _no_bote:
		# No ar durante o bote: mantém o destino escolhido no início do salto.
		velocity.x = signf(_destino_bote - global_position.x) * velocidade_bote
		return

	var dx := x_previsto - global_position.x
	var dir := signf(dx) if absf(dx) > 10.0 else 0.0
	velocity.x = move_toward(velocity.x, dir * vel, aceleracao * delta)

	if not is_on_floor():
		return

	var mesmo_andar := absf(dy) < diferenca_andar
	if mesmo_andar and global_position.distance_to(leo) < distancia_bote and _cooldown_pulo <= 0.0:
		_dar_bote(x_previsto)
	elif dy < -diferenca_andar and absf(leo.x - global_position.x) < 260.0:
		_pular()  # Leo no andar de cima: sobe (atravessa as tábuas)
	elif dy > diferenca_andar and _em_cima_de_tabua():
		_descer_da_tabua()  # Leo embaixo: desce pela tábua
	elif dir != 0.0 and is_on_wall():
		_pular()  # parede baixa / degrau
	elif dir != 0.0 and not _tem_chao_a_frente(dir) and dy <= diferenca_andar:
		_pular()  # buraco: pula por cima em vez de cair


func _andar_patrulha(delta: float) -> void:
	if not is_on_floor():
		return
	if is_on_wall() or not _tem_chao_a_frente(_dir_patrulha) \
			or absf(global_position.x - _origem.x) > distancia_patrulha \
			and signf(global_position.x - _origem.x) == _dir_patrulha:
		_dir_patrulha = -_dir_patrulha
	velocity.x = move_toward(velocity.x, _dir_patrulha * velocidade * 0.5, aceleracao * delta)


func _ir_comer(delta: float) -> void:
	var dx := _comida_pos.x - global_position.x
	if absf(dx) > 10.0:
		velocity.x = move_toward(velocity.x, signf(dx) * velocidade, aceleracao * delta)
		if is_on_floor() and (_comida_pos.y < global_position.y - diferenca_andar) and _cooldown_pulo <= 0.0:
			_pular()
		return
	velocity.x = 0.0
	_tempo_comendo -= delta
	if _tempo_comendo <= 0.0:
		_origem = global_position
		estado = Estado.PATRULHA


func _pular() -> void:
	if _cooldown_pulo > 0.0:
		return
	velocity.y = -forca_pulo
	_cooldown_pulo = 0.5


func _dar_bote(x_destino: float) -> void:
	_no_bote = true
	_destino_bote = x_destino
	velocity.y = -forca_pulo * 0.55
	_cooldown_pulo = 1.2


func _tem_chao_a_frente(dir: float) -> bool:
	var inicio := global_position + Vector2(dir * 24.0, 0.0)
	var consulta := PhysicsRayQueryParameters2D.create(inicio, inicio + Vector2(0, 60), collision_mask)
	consulta.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()


## true se o chão embaixo do gato é uma tábua de madeira (colisão one-way).
func _em_cima_de_tabua() -> bool:
	return _tabua_sob_os_pes() != null


func _tabua_sob_os_pes() -> PhysicsBody2D:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > -0.7:
			continue
		var forma = c.get_collider_shape()
		if forma is CollisionShape2D and forma.one_way_collision and c.get_collider() is PhysicsBody2D:
			return c.get_collider()
	return null


func _descer_da_tabua() -> void:
	var tabua := _tabua_sob_os_pes()
	if tabua == null:
		return
	add_collision_exception_with(tabua)
	position.y += 2.0
	_cooldown_pulo = 0.4
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(tabua) and is_inside_tree():
		remove_collision_exception_with(tabua)


# ---------------- Visual ----------------

func _atualizar_visual() -> void:
	if _sprite is AnimatedSprite2D:
		var anim := "run"
		if _no_bote:
			anim = "attack"
		elif absf(velocity.x) < 5.0 and is_on_floor():
			anim = "idle"
		if _sprite.animation != anim and _sprite.sprite_frames.has_animation(anim):
			_sprite.play(anim)
		if absf(velocity.x) > 1.0:
			var indo_para_esquerda := velocity.x < 0.0
			_sprite.flip_h = indo_para_esquerda if sprite_olha_para_direita else not indo_para_esquerda

	if _holofote == null or not _holofote.has_method("esta_iluminado"):
		return
	var iluminado: bool = _holofote.esta_iluminado(global_position)
	if _sprite:
		_sprite.visible = iluminado
	if _olhos:
		_olhos.visible = not iluminado
		if _sprite is AnimatedSprite2D:
			var olhando_direita: bool = _sprite.flip_h != sprite_olha_para_direita
			_olhos.position.x = absf(posicao_olhos.x) * (1.0 if olhando_direita else -1.0)
