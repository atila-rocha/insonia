extends Area2D

## Baú de comida: ao interagir (E) dá +1 comida — o mesmo efeito do power-up
## "Comida" (ConfiguracoesGlobais.adicionar_comida) — e some do mapa.
##
## Por padrão o baú NÃO é persistente: ele reaparece toda vez que a fase é
## carregada (não fica gravado como "aberto"). Cenas de teste podem ligar
## `persistente` para simular um baú de run única.
##
## Os baús desenhados como tiles no TileMap são convertidos em cenas deste tipo
## por Scripts/gerenciador_baus.gd, que apaga o bloco de tiles e instancia o baú
## no mesmo lugar.

## Id único do baú (persistência). Vazio = calculado pela cena + posição.
@export var id_bau: String = ""
## Quantidade de comida entregue ao abrir (o power-up "Comida" dá 1).
@export var quantidade_comida: int = 1
## Se verdadeiro, o baú aberto fica salvo (não reaparece ao recarregar a fase).
## Padrão falso: o baú sempre reaparece ao entrar na fase.
@export var persistente: bool = false
@export var texto_interagir: String = "ABRIR BAÚ (E)"
## Duração do sumiço (o baú sobe e desvanece).
@export var tempo_sumi: float = 0.35

@onready var label_interagir: Label = $LabelInteragir
@onready var sprite: Sprite2D = $Sprite2D

var _jogador_na_area: bool = false
var _jogador: Node2D = null
var _aberto: bool = false
var _id_efetivo: String = ""


func _ready() -> void:
	add_to_group("bau")
	_id_efetivo = _calcular_id()
	if label_interagir:
		label_interagir.text = texto_interagir
		label_interagir.visible = false
	# O baú já foi aberto em outra visita: some sem nem dar tempo de aparecer.
	if persistente and ConfiguracoesGlobais.bau_ja_aberto(_id_efetivo):
		queue_free()


# Lido no _process (e não em _unhandled_input) pelo mesmo motivo da porta:
# os Control da HUD podem engolir o evento.
func _process(_delta: float) -> void:
	if _aberto or not _jogador_na_area:
		return
	if Input.is_action_just_pressed("interagir"):
		abrir()


func _on_body_entered(body: Node2D) -> void:
	if _aberto or not body.is_in_group("jogador"):
		return
	_jogador_na_area = true
	_jogador = body
	if label_interagir:
		label_interagir.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body == _jogador:
		_jogador_na_area = false
		_jogador = null
		if label_interagir:
			label_interagir.visible = false


## Abre o baú: entrega a comida, atualiza a HUD e remove o baú do mapa.
func abrir() -> void:
	if _aberto:
		return
	_aberto = true
	_jogador_na_area = false
	set_deferred("monitoring", false)
	if label_interagir:
		label_interagir.visible = false

	# Marca antes de dar a comida para o save nunca ficar sem a marca.
	if persistente and not _id_efetivo.is_empty():
		ConfiguracoesGlobais.marcar_bau_aberto(_id_efetivo)
	if quantidade_comida > 0:
		ConfiguracoesGlobais.adicionar_comida(quantidade_comida)
	_avisar_hud()

	_sumir()


## A HUD escuta o sinal comida_alterada do jogador (ver Scripts/hud.gd).
func _avisar_hud() -> void:
	var jogador = _jogador
	if jogador == null or not is_instance_valid(jogador):
		jogador = get_tree().get_first_node_in_group("jogador")
	if jogador != null and jogador.has_signal("comida_alterada"):
		jogador.comida_alterada.emit(ConfiguracoesGlobais.obter_comida())


func _sumir() -> void:
	if sprite == null:
		queue_free()
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "position:y", sprite.position.y - 10.0, tempo_sumi)
	tween.tween_property(sprite, "modulate:a", 0.0, tempo_sumi)
	tween.chain().tween_callback(queue_free)


func _calcular_id() -> String:
	if not id_bau.is_empty():
		return id_bau
	var cena := ""
	var raiz := get_tree().current_scene
	if raiz != null:
		cena = raiz.scene_file_path
	if cena.is_empty():
		cena = "cena"
	var posicao := Vector2i(roundi(global_position.x), roundi(global_position.y))
	return "%s|%s|%d,%d" % [cena, name, posicao.x, posicao.y]
