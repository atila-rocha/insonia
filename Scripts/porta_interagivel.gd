extends Area2D

@onready var label_interagir: Label = $LabelInteragir

# Configurado no Inspector de CADA instância da porta na fase
@export_file("*.tscn") var proxima_cena: String = ""
# ID do Marker2D na cena de destino (deixe vazio se for para tela final / créditos / spawn padrão)
@export var id_spawn_destino: String = ""
# Tempo de espera caso o GerenciadorTransicao faça o fade sem callback próprio
@export var tempo_fade: float = 0.35

var player_na_area: bool = false
var em_transicao: bool = false

func _ready() -> void:
	if label_interagir:
		label_interagir.visible = false

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("jogador"):
		player_na_area = true
		if label_interagir and not em_transicao:
			label_interagir.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("jogador"):
		player_na_area = false
		if label_interagir:
			label_interagir.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not em_transicao and player_na_area and event.is_action_pressed("interagir"):
		_trocar_de_fase()

func _trocar_de_fase() -> void:
	if proxima_cena.is_empty():
		push_warning("Configure 'Proxima Cena' no Inspector desta instância da porta!")
		return

	em_transicao = true
	if label_interagir:
		label_interagir.visible = false

	# Salva o ID do spawn no Autoload (se não houver, limpa para não puxar spawn antigo)
	if Engine.has_singleton("EstadoFase") or get_node_or_null("/root/EstadoFase") != null:
		var estado = get_node("/root/EstadoFase")
		estado.spawn_alvo = id_spawn_destino

	if GerenciadorTransicao:
		if GerenciadorTransicao.has_method("fade_in"):
			GerenciadorTransicao.fade_in()
		elif GerenciadorTransicao.has_method("iniciar_fade"):
			GerenciadorTransicao.iniciar_fade()

		await get_tree().create_timer(tempo_fade).timeout

	get_tree().change_scene_to_file(proxima_cena)
