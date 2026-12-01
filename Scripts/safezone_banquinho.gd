extends Area2D

@onready var label_interagir: Label = $LabelInteragir
@onready var sprite_sentado: AnimatedSprite2D = $SpriteSentado
@onready var ponto_levantar: Marker2D = get_node_or_null("PontoLevantar")

@export var texto_sentar: String = "INTERAGIR/SAIR (E)"
@export var texto_levantar: String = "INTERAGIR/SAIR (E)"
#Adicionar a animação do player sentado por aqui "Onde tá o default"!
@export var nome_animacao_sentado: String = "default"

var player_na_area: bool = false
var player_referencia: CharacterBody2D = null
var esta_sentado: bool = false
var em_transicao: bool = false

## Quanto de sanidade(=vida) o jogador recupera por "tick" enquanto descansa.
const CURA_POR_TICK := 4
## Intervalo entre curas enquanto sentado (segundos).
const INTERVALO_CURA := 0.9

var _timer_cura: Timer

func _ready() -> void:
	_cria_timer_cura()
	if sprite_sentado:
		sprite_sentado.visible = false
	_atualizar_label()

func _cria_timer_cura() -> void:
	_timer_cura = Timer.new()
	_timer_cura.one_shot = false
	_timer_cura.wait_time = INTERVALO_CURA
	_timer_cura.timeout.connect(_curar_jogador)
	add_child(_timer_cura)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("jogador") and body is CharacterBody2D:
		player_na_area = true
		player_referencia = body
		_atualizar_label()

func _on_body_exited(body: Node2D) -> void:
	if body == player_referencia and not esta_sentado:
		player_na_area = false
		player_referencia = null
		_atualizar_label()

func _unhandled_input(event: InputEvent) -> void:
	if em_transicao or player_referencia == null:
		return

	if event.is_action_pressed("interagir"):
		# Permite sentar se estiver na área ou levantar se já estiver sentado
		if esta_sentado or player_na_area:
			_alternar_descanso()

func _alternar_descanso() -> void:
	em_transicao = true
	if label_interagir:
		label_interagir.visible = false

	if GerenciadorTransicao:
		GerenciadorTransicao.fade_e_teleportar(self)
	else:
		executar_teleporte()

func executar_teleporte() -> void:
	esta_sentado = not esta_sentado

	if esta_sentado:
		_entrar_modo_sentado()
	else:
		_sair_modo_sentado()

	_atualizar_label()
	em_transicao = false

func _entrar_modo_sentado() -> void:
	# Enquanto sentado, o jogador recupera sanidade aos poucos (cura).
	if _timer_cura:
		_timer_cura.start()
	if player_referencia:
		if player_referencia.has_method("definir_descanso"):
			player_referencia.definir_descanso(true)
		else:
			player_referencia.velocity = Vector2.ZERO
			player_referencia.visible = false
			player_referencia.set_physics_process(false)

	if sprite_sentado:
		sprite_sentado.visible = true
		if sprite_sentado.sprite_frames and sprite_sentado.sprite_frames.has_animation(nome_animacao_sentado):
			sprite_sentado.play(nome_animacao_sentado)

func _sair_modo_sentado() -> void:
	if _timer_cura:
		_timer_cura.stop()
	if sprite_sentado:
		sprite_sentado.stop()
		sprite_sentado.visible = false

	if player_referencia:
		# A origem do CharacterBody2D fica nos pés; o ponto de levantar marca
		# onde o CENTRO do corpo deve ficar, então compensa o deslocamento.
		var offset := Vector2.ZERO
		if player_referencia.has_method("obter_offset_colisao"):
			offset = player_referencia.obter_offset_colisao()
		if ponto_levantar:
			player_referencia.global_position = ponto_levantar.global_position - offset
		else:
			player_referencia.global_position = global_position - offset

		if player_referencia.has_method("definir_descanso"):
			player_referencia.definir_descanso(false)
		else:
			player_referencia.velocity = Vector2.ZERO
			player_referencia.visible = true
			player_referencia.set_physics_process(true)

	if not overlaps_body(player_referencia):
		player_na_area = false
		player_referencia = null


## Aplica um tick de cura no jogador sentado, se ele ainda existir e estiver aí.
func _curar_jogador() -> void:
	if not esta_sentado:
		_timer_cura.stop()
		return
	if player_referencia == null or not is_instance_valid(player_referencia):
		_timer_cura.stop()
		return
	if player_referencia.has_method("recuperar_sanidade"):
		player_referencia.recuperar_sanidade(CURA_POR_TICK)

func _atualizar_label() -> void:
	if not label_interagir:
		return

	if esta_sentado:
		label_interagir.text = texto_levantar
		label_interagir.visible = true
	elif player_na_area:
		label_interagir.text = texto_sentar
		label_interagir.visible = true
	else:
		label_interagir.visible = false
