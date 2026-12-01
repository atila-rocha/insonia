extends CharacterBody2D

signal vida_alterada(atual: int, maxima: int)
signal comida_alterada(quantidade: int)
signal sprint_alterado(ativo: bool, tempo_restante: float, em_cooldown: bool, tempo_cooldown: float)
signal game_over

const SPEED = 300.0
const JUMP_VELOCITY = -530.0
const VIDA_MAXIMA = 100
## Tempo de recarga entre um lápis e outro (segundos).
const COOLDOWN_ARREMESSO = 0.5
const DANO_PULO = 8

## Velocidade quando o Sprint está ativo (maior que SPEED).
const SPEED_SPRINT = 500.0
## Duração do Sprint em segundos (deve bater com sprint.tres).
const DURACAO_SPRINT = 5.0
## Cooldown/descanso após o Sprint esgotar, em segundos (deve bater com sprint.tres).
const COOLDOWN_SPRINT = 30.0

# Bit da camada de fÃ­sica "Inimigos" (ver Projeto > ConfiguraÃ§Ãµes do Projeto
# > Camadas de FÃ­sica 2D). Usado para tirar o jogador da detecÃ§Ã£o de
# inimigos durante a invencibilidade, sem afastÃ¡-lo do chÃ£o.
const CAMADA_INIMIGOS = 4

# Quanto tempo o jogador fica "imune" depois de levar um dano, para nÃ£o
# tomar vÃ¡rios hits seguidos ficando encostado no inimigo (igual ao Mario
# piscando depois de ser atingido).
const DURACAO_INVENCIVEL = 1.0

@export var cena_lapis: PackedScene = preload("res://Cenas/Habilidades/lapis.tscn")
@export var velocidade_lancamento_vertical: float = 650.0

## Comida arremessada para distrair o perseguidor (consome 1 da carga salva).
@export var cena_comida: PackedScene = preload("res://Cenas/Habilidades/comida.tscn")

## Deslocamento (local, em pixels) do centro do sprite atÃ© a mÃ£o levantada
## na animaÃ§Ã£o "arremesso_vertical" â€” Ã© de onde o lÃ¡pis sai nesse arremesso.
## O X Ã© espelhado conforme o lado que o jogador estÃ¡ olhando.
@export var offset_mao_vertical: Vector2 = Vector2(10.0, -45.0)

## Desliga pra cenas de boss/cutscene que não devem mostrar a HUD de
## sanidade, power-ups e comida (ela é pensada pra fase de verdade).
@export var mostrar_hud: bool = true

## O sprite de "arremesso_vertical" vem de um canvas bem mais alto (466px)
## que os outros (idle/pulo/corrida, ~214-304px). Como o AnimatedSprite2D
## usa uma escala sÃ³ para todas as animaÃ§Ãµes, sem isso o personagem ficava
## enorme ao jogar pra cima. Essa escala Ã© aplicada sÃ³ durante essa animaÃ§Ã£o.
@export var escala_arremesso_vertical: Vector2 = Vector2(0.19, 0.14)

var vida: int = VIDA_MAXIMA
var direcao_olhando: float = 1.0
var ultimo_arremesso_tempo: float = -COOLDOWN_ARREMESSO
var invencivel: bool = false
var _camada_colisao_original: int
var _mascara_colisao_original: int

# Janela curta logo depois de pular em cima de um inimigo, pra ignorar o
# dano de contato que a mesma colisão dispararia (ver _ignorar_dano_de_contato).
var _protegido_contra_pulo: bool = false

# Se o Pulo Duplo foi desbloqueado (via power-up, persistido entre fases).
var tem_pulo_duplo: bool = false
# Se o pulo duplo já foi usado no pulo atual (no ar). Reseta ao tocar o chão.
var pulo_duplo_usado: bool = false

# Se o Sprint foi desbloqueado (via power-up, persistido entre fases).
var tem_sprint: bool = false
# Se o Sprint está ativo agora (jogador correndo mais rápido).
var sprint_ativo: bool = false
# Tempo restante do Sprint ativo (segundos).
var tempo_sprint_restante: float = 0.0
# Tempo restante do cooldown/descanso do Sprint (segundos).
var tempo_cooldown_restante: float = 0.0

# Enquanto uma animaÃ§Ã£o de aÃ§Ã£o (ex.: o arremesso vertical) estÃ¡ tocando,
# a troca automÃ¡tica de idle/run/jump fica pausada atÃ© ela terminar.
var _acao_em_andamento: bool = false
var _escala_normal: Vector2

# Tamanho (em pixels) da animação de referência — usado para que as outras
# animações (pulo, corrida etc.) não apareçam maior/menor que o idle na tela.
var _tamanho_referencia: Vector2

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_criar_mira()
	add_to_group("jogador")
	_camada_colisao_original = collision_layer
	_mascara_colisao_original = collision_mask
	_escala_normal = _sprite.scale

	# Guarda o tamanho do frame de referência (idle) pra normalizar as outras animações.
	if _sprite.sprite_frames and _sprite.sprite_frames.get_frame_count("idle") > 0:
		var tex := _sprite.sprite_frames.get_frame_texture("idle", 0)
		if tex:
			_tamanho_referencia = Vector2(tex.get_width(), tex.get_height())

	# Sempre que a animação muda, reajusta a escala para não encolher/alongar o sprite.
	_sprite.animation_changed.connect(_normalizar_escala_animacao)
	_normalizar_escala_animacao()

	if has_node("BarraVida"):
		$BarraVida.definir_vida_maxima(VIDA_MAXIMA)

	# Pulo duplo: desbloqueado persistido em ConfiguracoesGlobais (entre fases).
	tem_pulo_duplo = ConfiguracoesGlobais.obter_pulo_duplo()

	# Sprint: desbloqueado persistido em ConfiguracoesGlobais (entre fases).
	tem_sprint = ConfiguracoesGlobais.obter_sprint()

	# A HUD é irmã deste nó (filha do Node2D raiz da cena do jogador), não
	# filha dele — por isso a busca precisa passar pelo pai, não por $HUD.
	var hud := get_parent().get_node_or_null("HUD")
	if hud:
		hud.visible = mostrar_hud

	# A HUD escuta este sinal para atualizar a sanidade sem substituir a
	# barra flutuante usada pelo personagem na cena.
	vida_alterada.emit(vida, VIDA_MAXIMA)


func _physics_process(delta: float) -> void:
	# Guarda se jÃ¡ estava caindo antes deste frame, para saber depois do
	# move_and_slide() se o que aconteceu foi um "pulo em cima" do inimigo.
	var estava_caindo := velocity.y > 0.0

	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("jump"):
		if is_on_floor():
			velocity.y = JUMP_VELOCITY
			pulo_duplo_usado = false  # novo pulo a partir do chão: libera o duplo
		elif tem_pulo_duplo and not pulo_duplo_usado:
			# Pulo duplo: jogador já está no ar e ainda não usou o segundo pulo.
			velocity.y = JUMP_VELOCITY
			pulo_duplo_usado = true
			_fazer_efeito_pulo_duplo()

	# Get the input direction and handle the movement/deceleration.
	var direction := Input.get_axis("left", "right")

	# --- Gerenciamento do Sprint -----------------------------------------
	# Ativa o Sprint quando Shift está pressionado, o power-up foi desbloqueado,
	# não está em cooldown e o jogador está se movendo.
	var queria_sprint := tem_sprint and not sprint_ativo and tempo_cooldown_restante <= 0.0
	queria_sprint = queria_sprint and Input.is_action_pressed("run") and direction != 0.0

	var sprint_ativo_anterior := sprint_ativo

	if queria_sprint and not sprint_ativo:
		sprint_ativo = true
		tempo_sprint_restante = DURACAO_SPRINT
		tempo_cooldown_restante = 0.0

	# Enquanto o Sprint estiver ativo, consome o tempo de duração.
	if sprint_ativo:
		tempo_sprint_restante -= delta
		if tempo_sprint_restante <= 0.0:
			sprint_ativo = false
			tempo_sprint_restante = 0.0
			tempo_cooldown_restante = COOLDOWN_SPRINT

	# Enquanto estiver em cooldown, consome o tempo de descanso.
	var estava_em_cooldown := tempo_cooldown_restante > 0.0
	if tempo_cooldown_restante > 0.0:
		tempo_cooldown_restante -= delta
		if tempo_cooldown_restante < 0.0:
			tempo_cooldown_restante = 0.0

	# Emite o sinal quando o estado do Sprint muda (para a HUD atualizar),
	# incluindo a transição cooldown -> disponível (para mostrar o DISPONÍVEL).
	# Sem isso, o HUD ficaria preso mostrando "RECARREGANDO" quando o cooldown
	# terminasse. Também emite durante o tempo ativo (sprint_ativo) para o HUD
	# mostrar o contador descendo (SPRINT: 5 -> 1); a condição antiga só emitia
	# na mudança de estado ou durante o cooldown.
	if sprint_ativo \
			or sprint_ativo_anterior != sprint_ativo \
			or estava_em_cooldown != (tempo_cooldown_restante > 0.0) \
			or tempo_cooldown_restante > 0.0:
		sprint_alterado.emit(
			sprint_ativo,
			tempo_sprint_restante,
			tempo_cooldown_restante > 0.0,
			tempo_cooldown_restante
		)

	# Velocidade: Sprint mais rápido quando ativo.
	var velocidade_atual := SPEED_SPRINT if sprint_ativo else SPEED

	if direction:
		velocity.x = direction * velocidade_atual
		direcao_olhando = sign(direction)
	else:
		velocity.x = move_toward(velocity.x, 0, velocidade_atual)

# --- DESCER DA TÁBUA DE MADEIRA (plataforma one-way) ---
	# S ou seta para baixo em cima de uma tábua: o Leo atravessa ela por
	# um instante. No chão normal não faz nada (antes ele afundava 2px por frame).
	if is_on_floor() and (Input.is_action_just_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S) and not _descendo_tabua):
		_descer_da_tabua()
	# -----------------------------------------------

	move_and_slide()

	# Ao tocar o chão, libera o pulo duplo para o próximo pulo.
	if is_on_floor():
		pulo_duplo_usado = false

	if estava_caindo:
		_verificar_pulo_em_inimigo()

	_atualizar_animacao()


var _descendo_tabua := false


## Tábua (corpo com colisão one-way) em que o Leo está pisando, ou null.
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
	_descendo_tabua = true
	add_collision_exception_with(tabua)
	position.y += 2.0
	velocity.y = maxf(velocity.y, 60.0)
	await get_tree().create_timer(0.3).timeout
	if is_instance_valid(tabua) and is_inside_tree():
		remove_collision_exception_with(tabua)
	_descendo_tabua = false


## Mira laranja no lugar da seta do mouse (Scripts/mira.gd).
func _criar_mira() -> void:
	var camada := CanvasLayer.new()
	camada.name = "CamadaMira"
	camada.layer = 100
	var mira := Node2D.new()
	mira.name = "Mira"
	mira.set_script(load("res://Scripts/mira.gd"))
	mira.jogador = self
	camada.add_child(mira)
	add_child(camada)


func _atualizar_animacao() -> void:
	if _acao_em_andamento:
		return  # nÃ£o interrompe a animaÃ§Ã£o de aÃ§Ã£o (ex.: arremesso) em andamento

	_sprite.flip_h = direcao_olhando < 0.0

	if not is_on_floor():
		_tocar_animacao("jump")
	elif velocity.x != 0.0:
		_tocar_animacao("run")
	else:
		_tocar_animacao("idle")


func _tocar_animacao(nome: String) -> void:
	var animacao_alvo := nome

	# "run" ainda nÃ£o tem frames importados. Sem isso, ao pousar andando o
	# pedido de trocar pra "run" falhava em silÃªncio e o sprite ficava
	# travado no Ãºltimo frame do pulo (parecendo agachado/pulando parado).
	# Cai pra "idle" nesse caso, em vez de simplesmente nÃ£o trocar nada.
	if _sprite.sprite_frames and _sprite.sprite_frames.get_frame_count(animacao_alvo) == 0:
		animacao_alvo = "idle"

	if _sprite.animation == animacao_alvo:
		return

	if _sprite.sprite_frames and _sprite.sprite_frames.get_frame_count(animacao_alvo) == 0:
		return

	_sprite.play(animacao_alvo)


# Ajusta a scale do AnimatedSprite2D pra que a animacao atual ocupe o mesmo
# tamanho visual da animacao de referencia (idle). Impede que o pulo, por
# exemplo, apareca menor que o idle so porque seus frames sao menores.
func _normalizar_escala_animacao() -> void:

	var frames := _sprite.sprite_frames
	if frames == null or _tamanho_referencia == Vector2.ZERO:
		return

	var textura := frames.get_frame_texture(_sprite.animation, _sprite.frame)
	if textura == null:
		return

	var tamanho_atual := Vector2(textura.get_width(), textura.get_height())
	if tamanho_atual == Vector2.ZERO:
		return

	# Fator uniforme (com base na largura) pra nao distorcer o sprite.
	var fator := _tamanho_referencia.x / tamanho_atual.x
	_sprite.scale = _escala_normal * Vector2(fator, fator)


# Toca uma animaÃ§Ã£o de aÃ§Ã£o (que nÃ£o deve ser interrompida pelo idle/run/jump
# atÃ© terminar sozinha) â€” usada no arremesso vertical.
func _tocar_animacao_acao(nome: String) -> void:
	if _sprite.sprite_frames == null or _sprite.sprite_frames.get_frame_count(nome) == 0:
		return

	_acao_em_andamento = true

	_sprite.play(nome)
	_sprite.animation_finished.connect(_on_animacao_acao_concluida, CONNECT_ONE_SHOT)


func _on_animacao_acao_concluida() -> void:
	_acao_em_andamento = false
	_sprite.scale = _escala_normal


func _verificar_pulo_em_inimigo() -> void:
	for i in get_slide_collision_count():
		var colisao := get_slide_collision(i)
		var corpo := colisao.get_collider()

		# SÃ³ conta como "pulo em cima" se o contato veio de cima do inimigo
		# (normal apontando para cima), nÃ£o de um encontrÃ£o pela lateral.
		if corpo and corpo.is_in_group("inimigo") and colisao.get_normal().y < -0.5:
			if corpo.has_method("recebe_dano"):
				corpo.recebe_dano(DANO_PULO)
				# Pequeno quique pra cima, pra nÃ£o ficar "grudado" em pÃ© em
				# cima do inimigo â€” fica mais parecido com o pulo do Mario.
				velocity.y = JUMP_VELOCITY * 0.5
				# Esse mesmo toque tambÃ©m entra na Ã¡rea de contato do inimigo
				# (que chamaria receber_dano); pular em cima nÃ£o deve tirar
				# sanidade do jogador, sÃ³ machucar quem recebeu o pulo.
				_ignorar_dano_de_contato()


func _ignorar_dano_de_contato() -> void:
	_protegido_contra_pulo = true
	await get_tree().create_timer(0.15).timeout
	_protegido_contra_pulo = false


## Efeito visual do pulo duplo: reinicia a animação de "jump" existente (para
## tocar do início) e dá um flash branco piscando + um estalo de escala no
## personagem. Não exige novos assets — só reusa o que já está no jogo.
func _fazer_efeito_pulo_duplo() -> void:
	# Reinicia a animação de pulo existente para tocar do início.
	if _sprite.sprite_frames and _sprite.sprite_frames.get_frame_count("jump") > 0:
		_sprite.play("jump")
		_sprite.frame = 0

	var cor_original := _sprite.modulate
	var scale_original := _sprite.scale

	# Piscar branco duas vezes rápido + estalo de escala, tudo sem novos assets.
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", Color.WHITE, 0.0)
	tween.tween_property(_sprite, "scale", scale_original * 1.15, 0.05)
	tween.tween_property(_sprite, "modulate", cor_original, 0.05)
	tween.tween_property(_sprite, "scale", scale_original * 0.9, 0.05)
	tween.tween_property(_sprite, "modulate", Color.WHITE, 0.05)
	tween.tween_property(_sprite, "scale", scale_original * 1.15, 0.05)
	tween.tween_property(_sprite, "modulate", cor_original, 0.05)
	tween.tween_property(_sprite, "scale", scale_original, 0.1)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("skill"):
		arremessar()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skill"):
		arremessar()
	if event.is_action_pressed("comida"):
		usar_comida()


func arremessar() -> void:
	if cena_lapis == null:
		return

	var agora := Time.get_ticks_msec() / 1000.0
	if agora - ultimo_arremesso_tempo < COOLDOWN_ARREMESSO:
		return
	ultimo_arremesso_tempo = agora

	var lapis = cena_lapis.instantiate()
	get_tree().current_scene.add_child(lapis)

	if Input.is_action_pressed("cima"):
		# Arremesso vertical: toca a animaÃ§Ã£o de braÃ§o erguido e o lÃ¡pis sai
		# da posiÃ§Ã£o da mÃ£o nessa pose, nÃ£o do centro genÃ©rico do corpo.
		_sprite.flip_h = direcao_olhando < 0.0
		_tocar_animacao_acao("arremesso_vertical")
		lapis.global_position = _sprite.global_position + Vector2(
			offset_mao_vertical.x * direcao_olhando, offset_mao_vertical.y
		)

		# Sobe reto pra cima com velocidade prÃ³pria e, depois de um tempo,
		# a gravidade vence e ele cai de volta.
		lapis.direcao = 0.0
		lapis.usar_gravidade = true
		lapis.velocidade_y = -velocidade_lancamento_vertical
		lapis.rotation = -PI / 2.0
	else:
		# Mira com o mouse: o lápis sai do centro do corpo e voa em linha reta
		# na direção do cursor. O Leo vira para o lado em que está mirando.
		var origem := _sprite.global_position
		var mira := get_global_mouse_position() - origem
		if mira.length() < 4.0:
			mira = Vector2(direcao_olhando, 0.0)
		mira = mira.normalized()
		if absf(mira.x) > 0.05:
			direcao_olhando = signf(mira.x)
			_sprite.flip_h = direcao_olhando < 0.0
		lapis.global_position = origem + mira * 15.0
		lapis.velocidade_vetor = mira * lapis.velocidade
		lapis.rotation = mira.angle()


## Arremessa 1 comida para distrair o perseguidor (que para para comer).
## Consome da carga persistida em ConfiguracoesGlobais; sem comida, não faz nada.
## A comida sempre é lançada em arco e cai no chão, mesmo jogada no ar.
func usar_comida() -> void:
	if cena_comida == null:
		return
	# Consome 1 comida (persistido); falha se a carga estiver zerada.
	if not ConfiguracoesGlobais.usar_comida():
		return
	comida_alterada.emit(ConfiguracoesGlobais.obter_comida())

	var comida = cena_comida.instantiate()
	get_tree().current_scene.add_child(comida)
	comida.global_position = _sprite.global_position + Vector2(direcao_olhando * 15.0, 0.0)

	# Sempre em arco (sobe um pouco e cai): garante que a comida termine no chão,
	# mesmo se o jogador estiver no ar ou parado.
	comida.linear_velocity = Vector2(
		direcao_olhando * comida.velocidade_horizontal,
		comida.velocidade_inicial_y - (velocidade_lancamento_vertical * 0.1 if is_on_floor() else 0.0)
	)


func receber_dano(dano: int) -> void:
	# Enquanto estiver invencÃ­vel, ignora novos hits â€” evita levar vÃ¡rios
	# danos seguidos sÃ³ por ficar encostado no inimigo.
	if invencivel or _protegido_contra_pulo:
		return

	vida = max(vida - dano, 0)
	vida_alterada.emit(vida, VIDA_MAXIMA)
	print("Vida do jogador: ", vida)

	if has_node("BarraVida"):
		$BarraVida.definir_vida(vida, VIDA_MAXIMA)

	if vida <= 0:
		print("Jogador perdeu a sanidade")
		game_over.emit()
		queue_free()
		return

	_ativar_invencibilidade()


func obter_vida_maxima() -> int:
	return VIDA_MAXIMA


## Recupera sanidade(=vida) até o máximo. Emite vida_alterada (o HUD e o efeito
## de "pouca sanidade" reagem sozinhos quando a vida sobe e sai da zona crítica).
func recuperar_sanidade(pontos: int) -> void:
	if vida <= 0:
		return
	var novo := mini(vida + pontos, VIDA_MAXIMA)
	if novo == vida:
		return
	vida = novo
	vida_alterada.emit(vida, VIDA_MAXIMA)
	if has_node("BarraVida"):
		$BarraVida.definir_vida(vida, VIDA_MAXIMA)


## Retorna o estado atual do Sprint para a HUD sincronizar ao conectar.
func obter_estado_sprint() -> Dictionary:
	return {
		"ativo": sprint_ativo,
		"tempo_restante": tempo_sprint_restante,
		"em_cooldown": tempo_cooldown_restante > 0.0,
		"tempo_cooldown": tempo_cooldown_restante
	}


func _ativar_invencibilidade() -> void:
	invencivel = true

	# Desliga de verdade a colisÃ£o do jogador com inimigos durante esse
	# tempo: zera a prÃ³pria camada (ninguÃ©m o detecta) e tira dos inimigos
	# da sua mÃ¡scara (ele nÃ£o empurra/Ã© empurrado por eles). O chÃ£o continua
	# na mÃ¡scara, entÃ£o ele nÃ£o cai por baixo do mundo.
	collision_layer = 0
	collision_mask = _mascara_colisao_original & ~CAMADA_INIMIGOS

	var tween := create_tween()
	tween.set_loops(int(DURACAO_INVENCIVEL / 0.16))
	tween.tween_property(self, "modulate:a", 0.25, 0.08)
	tween.tween_property(self, "modulate:a", 1.0, 0.08)

	await get_tree().create_timer(DURACAO_INVENCIVEL).timeout
	invencivel = false
	collision_layer = _camada_colisao_original
	collision_mask = _mascara_colisao_original
	modulate.a = 1.0






var esta_descansando: bool = false

func definir_descanso(ativo: bool) -> void:
	esta_descansando = ativo

	if esta_descansando:
		velocity = Vector2.ZERO
		visible = false
		set_physics_process(false)
	else:
		visible = true
		set_physics_process(true)
