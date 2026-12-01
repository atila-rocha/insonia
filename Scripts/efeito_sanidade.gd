class_name EfeitoSanidade
extends Node
## Sobreposição exibida quando a sanidade(=vida) do jogador está baixa:
## - Dessatura a tela e a tinge de vermelho de forma GRADATIVA (shader em um
##   CanvasLayer próprio, dimensionado ao viewport). Intensidade progressiva:
##   começa em 55% da vida e piora cada vez mais (a partir de 35% fica mais forte).
## - Mostra frases de desprezo aleatórias, em POSIÇÕES ALEATÓRIAS do viewport e
##   com leve ROTAÇÃO, trocadas por um timer, enquanto o efeito estiver ativo.
## É dirigida pelo sinal `vida_alterada` do jogador: quando a sanidade subir
## (ex.: cura descansando no banquinho), o filtro some sozinho.

## Fração da vida/sanidade em que o efeito começa (0.55 = 55%).
const INICIO := 0.55
## Fração em que o efeito "piora" de forma visível (0.35 = 35%).
const GRAVE := 0.35
## Peso (0..1) alcançado exatamente quando a vida toca a faixa "grave".
const PESO_GRAVE := 0.5

const FONTE := preload("res://Assets/Fonts/Tiny5/Tiny5-VariableFont_BLED,JITT,ROND,wdth,wght.ttf")
const SHADER := preload("res://Assets/shaders/efeito_sanidade.gdshader")

## Camadas dos CanvasLayers internos (filtro abaixo da HUD, frase acima de tudo).
const LAYER_FILTRO := 5
const LAYER_FRASE := 20

## Frases mais suaves, exibidas entre 35% e 55% de vida.
const FRASES_LEVES: Array[String] = [
	"Você não vai conseguir...",
	"Isso não vai dar certo.",
	"Deixa quieto.",
	"Tá perdido, né?",
	"Que vergonha alheia.",
	"Precisa de ajuda pra tudo, né?",
	"É isso aí que você chama de esforço?",
	"Tanto fazer e nada sair...",
	"Nem tenta mais.",
	"Isso lá é jeito de fazer?",
]
## Frases mais agressivas, exibidas abaixo de 35% de vida.
const FRASES_GRAVES: Array[String] = [
	"LIXO!",
	"Como você não fez?",
	"vagabundo.",
	"pior trabalho que eu já vi...",
	"Desiste logo.",
	"Sem noção nenhuma.",
	"Inútil.",
	"Péssimo. PÉSSIMO.",
	"Não era pra você estar aí.",
	"Quem te ensinou assim?",
]

## Velocidade da transição do filtro (segundos^-1). Maior = mais rápido.
const VELOCIDADE_TRANSICAO := 3.0
## Intensidade máxima da tinta vermelha (0..1).
const TINTA_MAXIMA := 0.7
## Limites da rotação aleatória das frases (graus, ±).
const ROTACAO_MAX := 20.0

var _camada_filtro: CanvasLayer
var _camada_frase: CanvasLayer
var _filtro: ColorRect
var _rotulo: Label
var _material: ShaderMaterial
var _timer_frase: Timer
var _rng := RandomNumberGenerator.new()

var _peso_alvo: float = 0.0
var _peso_atual: float = 0.0
var _frases_ativas: bool = false
var _habilitado: bool = true


func _ready() -> void:
	_camada_filtro = CanvasLayer.new()
	_camada_filtro.name = "CamadaFiltroSanidade"
	_camada_filtro.layer = LAYER_FILTRO
	add_child(_camada_filtro)

	_camada_frase = CanvasLayer.new()
	_camada_frase.name = "CamadaFraseSanidade"
	_camada_frase.layer = LAYER_FRASE
	add_child(_camada_frase)

	_criar_filtro()
	_criar_rotulo()
	_criar_timer()

	_redimensionar()
	get_tree().root.size_changed.connect(_redimensionar)

	_peso_atual = 0.0
	_peso_alvo = 0.0
	_refletir_peso()


func _process(delta: float) -> void:
	if is_equal_approx(_peso_atual, _peso_alvo):
		return
	_peso_atual = lerpf(_peso_atual, _peso_alvo, minf(VELOCIDADE_TRANSICAO * delta, 1.0))
	_refletir_peso()


## Chame sempre que a sanidade/vida mudar (ex.: conectar ao `vida_alterada`).
func atualizar_vida(atual: int, maxima: int) -> void:
	_peso_alvo = _calcular_peso(clampf(atual / float(maxima), 0.0, 1.0)) if maxima > 0 else 0.0


## Liga/desliga o efeito inteiro (usado por HUDs que não devem exibi-lo).
func set_ativo(ativo: bool) -> void:
	_habilitado = ativo
	if not ativo:
		_peso_alvo = 0.0
		_peso_atual = 0.0
		_frases_ativas = false
		if _timer_frase:
			_timer_frase.stop()
		if _filtro:
			_filtro.visible = false
		if _rotulo:
			_rotulo.visible = false


## Intensidade do efeito (0..1) para uma fração de vida. Progressiva: nada acima
## de 55%, rampa de 55%→35% e declive mais íngreme abaixo de 35%.
func _calcular_peso(frac: float) -> float:
	if frac >= INICIO:
		return 0.0
	if frac >= GRAVE:
		return lerpf(0.0, PESO_GRAVE, inverse_lerp(INICIO, GRAVE, frac))
	return lerpf(PESO_GRAVE, 1.0, inverse_lerp(GRAVE, 0.0, frac))


func _refletir_peso() -> void:
	if not _habilitado:
		return
	var ativo := _peso_atual > 0.01
	_filtro.visible = ativo
	if _material:
		_material.set_shader_parameter("intensidade", _peso_atual)
		_material.set_shader_parameter("vermelho", lerpf(0.0, TINTA_MAXIMA, _peso_atual))
	if ativo and not _frases_ativas:
		_frases_ativas = true
		_sorteiar_frase()
	elif not ativo and _frases_ativas:
		_frases_ativas = false
		_timer_frase.stop()
		_esconder_rotulo()


# ---------------- Interno ----------------

func _criar_filtro() -> void:
	_filtro = ColorRect.new()
	_filtro.name = "FiltroSanidade"
	_filtro.color = Color.WHITE
	_filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filtro.visible = false
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("intensidade", 0.0)
	_material.set_shader_parameter("vermelho", 0.0)
	_filtro.material = _material
	_camada_filtro.add_child(_filtro)


func _criar_rotulo() -> void:
	_rotulo = Label.new()
	_rotulo.name = "FraseSanidade"
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.vertical_alignment = VerticalAlignment.VERTICAL_ALIGNMENT_CENTER
	_rotulo.add_theme_font_override("font", FONTE)
	_rotulo.add_theme_font_size_override("font_size", 44)
	_rotulo.add_theme_color_override("font_color", Color(0.98, 0.86, 0.82))
	_rotulo.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.0))
	_rotulo.add_theme_constant_override("outline_size", 8)
	_rotulo.modulate.a = 0.0
	_rotulo.visible = false
	_camada_frase.add_child(_rotulo)


func _criar_timer() -> void:
	_timer_frase = Timer.new()
	_timer_frase.one_shot = true
	_timer_frase.timeout.connect(_sorteiar_frase)
	add_child(_timer_frase)


func _redimensionar() -> void:
	if _filtro == null:
		return
	var tam := get_tree().root.size if get_tree() and get_tree().root else Vector2i(1280, 720)
	_filtro.position = Vector2.ZERO
	_filtro.size = Vector2(tam)


func _sorteiar_frase() -> void:
	if not _frases_ativas:
		return
	# Quanto mais grave (abaixo de 35%), mais pesadas as frases.
	var frases := FRASES_GRAVES if _peso_atual >= PESO_GRAVE else FRASES_LEVES
	var texto := frases[_rng.randi_range(0, frases.size() - 1)]
	_mostrar_frase_animado(texto)
	_timer_frase.start(_rng.randf_range(2.6, 4.2))


func _mostrar_frase_animado(texto: String) -> void:
	_rotulo.text = texto
	# Posição aleatória dentro do viewport, com margens, e leve rotação (diagonal).
	var tam_texto := _rotulo.get_minimum_size()
	var vp := get_tree().root.size
	var margem := 30.0
	var topo_min := 120.0
	if tam_texto.x > 0.0 and vp.x > tam_texto.x + margem * 2.0:
		_rotulo.position.x = _rng.randf_range(margem, vp.x - tam_texto.x - margem)
	else:
		_rotulo.position.x = (vp.x - tam_texto.x) * 0.5
	if tam_texto.y > 0.0 and vp.y > tam_texto.y + topo_min + margem:
		_rotulo.position.y = _rng.randf_range(topo_min, vp.y - tam_texto.y - margem)
	else:
		_rotulo.position.y = (vp.y - tam_texto.y) * 0.5
	_rotulo.rotation_degrees = _rng.randf_range(-ROTACAO_MAX, ROTACAO_MAX)

	_rotulo.visible = true
	_rotulo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_rotulo, "modulate:a", 1.0, 0.35)
	tw.tween_interval(1.7)
	tw.tween_property(_rotulo, "modulate:a", 0.0, 0.6)


func _esconder_rotulo() -> void:
	_timer_frase.stop()
	if _rotulo:
		_rotulo.modulate.a = 0.0
		_rotulo.visible = false