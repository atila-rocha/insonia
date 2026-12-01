class_name Holofote
extends PointLight2D
## Holofote circular ao redor do jogador (GDD: "Visão limitada a um holofote").
## - Luz uniforme do centro até a borda, cor #FFC27A, sem sombras.
## - Escurece o mapa com um CanvasModulate (#1E2230).
## - Filtro cinza: com sanidade baixa, a luz vai para #BDBDBD e o ambiente para #2A2A2A (lerp, sem shader).
## - Detecção: esta_iluminado() compara a distância ao raio (distance_to).
## - Power-up: aumentar_raio().

@export_group("Holofote")
## Liga/desliga o holofote por completo (luz + escurecimento do ambiente).
## Cenas como cutscenes que não devem escurecer a tela desligam isto.
@export var ativo: bool = true
## Raio da luz em pixels.
@export var raio: float = 160.0:
	set(valor):
		raio = maxf(valor, 1.0)
		_aplicar_raio()
@export var cor_normal: Color = Color("#FFC27A")
@export var cor_sanidade_baixa: Color = Color("#BDBDBD")

@export_group("Ambiente")
@export var ambiente_normal: Color = Color("#3C4466")
@export var ambiente_sanidade_baixa: Color = Color("#2A2A2A")
## Escurece o fundo (ParallaxBackground), que fica em outra camada e não recebe
## a luz: uma máscara escura com um "furo" redondo onde está o holofote.
@export var escurecer_fundo: bool = true
@export var cor_fundo: Color = Color(0.02, 0.02, 0.05, 0.85)
## Fração da sanidade em que o filtro cinza começa (0.5 = começa em 50%).
@export_range(0.0, 1.0) var inicio_filtro_cinza: float = 0.5
## Velocidade da transição de cor (maior = mais rápido).
@export var velocidade_transicao: float = 2.0

@export_group("Seguir")
## Atraso, em segundos, ao acompanhar o alvo. 0 = cola no alvo (sem atraso).
## Maior = a luz "arrasta" mais atrás do personagem.
@export_range(0.0, 1.0, 0.01) var atraso_seguir: float = 0.2

const TAMANHO_TEXTURA := 256

var _ambiente: CanvasModulate
var _sanidade_alvo := 1.0
var _sanidade_atual := 1.0
var _alvo_seguir: Node2D = null
var _posicao_seguir := Vector2.ZERO


func _ready() -> void:
	add_to_group("holofote")
	if not ativo:
		visible = false
		return
	shadow_enabled = false
	energy = 1.0
	color = cor_normal
	_criar_textura()
	_aplicar_raio()
	_configurar_ambiente()


func _process(delta: float) -> void:
	if not ativo:
		return
	_sanidade_atual = lerpf(_sanidade_atual, _sanidade_alvo, minf(velocidade_transicao * delta, 1.0))
	var peso := _peso_cinza(_sanidade_atual)
	color = cor_normal.lerp(cor_sanidade_baixa, peso)
	if _ambiente:
		_ambiente.color = ambiente_normal.lerp(ambiente_sanidade_baixa, peso)
	_seguir_alvo(delta)
	_atualizar_mascara()


## Suaviza a posição em direção ao alvo (atraso independente do framerate).
## Usa uma posição própria em coordenadas de mundo: como o holofote é filho
## do jogador, lerp em global_position não geraria atraso (os dois andam juntos).
func _seguir_alvo(delta: float) -> void:
	if _alvo_seguir == null or not is_instance_valid(_alvo_seguir):
		return
	var alvo := _alvo_seguir.global_position
	if atraso_seguir <= 0.0:
		_posicao_seguir = alvo
	else:
		# Constante de tempo: 63% da distância a cada `atraso_seguir` segundos.
		var fator := 1.0 - exp(-delta / atraso_seguir)
		_posicao_seguir = _posicao_seguir.lerp(alvo, fator)
	global_position = _posicao_seguir


# ---------------- Funções públicas (para o resto do grupo usar) ----------------

## Chamar sempre que a sanidade mudar. Ex.: holofote.atualizar_sanidade(sanidade, sanidade_max)
func atualizar_sanidade(atual: float, maxima: float) -> void:
	_sanidade_alvo = clampf(atual / maxima, 0.0, 1.0) if maxima > 0.0 else 0.0


## true se a posição (global) estiver dentro da luz. Usado pelos perseguidores
## para trocar "olhos brilhantes" pelo sprite do animal.
func esta_iluminado(posicao_global: Vector2) -> bool:
	return ativo and global_position.distance_to(posicao_global) <= raio


## Power-up "Aumento do raio de visão".
func aumentar_raio(quantidade: float, duracao: float = 0.5) -> void:
	var tween := create_tween()
	tween.tween_property(self, "raio", raio + quantidade, duracao)


## Faz a luz acompanhar `no` (ex.: AnimatedSprite2D do jogador) com o atraso
## definido em `atraso_seguir`. Chame depois que o holofote entra na árvore.
func seguir(no: Node2D) -> void:
	_alvo_seguir = no
	if no != null:
		_posicao_seguir = no.global_position
		global_position = _posicao_seguir


# ---------------- Interno ----------------

func _criar_textura() -> void:
	# Círculo branco uniforme com borda quase dura (só 2% de suavização).
	var gradiente := Gradient.new()
	gradiente.offsets = PackedFloat32Array([0.0, 0.98, 1.0])
	gradiente.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0, 0, 0, 0)])

	var textura := GradientTexture2D.new()
	textura.gradient = gradiente
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(1.0, 0.5)
	textura.width = TAMANHO_TEXTURA
	textura.height = TAMANHO_TEXTURA
	texture = textura


func _aplicar_raio() -> void:
	if texture:
		texture_scale = raio * 2.0 / TAMANHO_TEXTURA


func _configurar_ambiente() -> void:
	# Usa o CanvasModulate da fase se ele estiver no grupo "ambiente_escuro";
	# se não existir, cria um automaticamente.
	_ambiente = get_tree().get_first_node_in_group("ambiente_escuro") as CanvasModulate
	if _ambiente == null:
		_ambiente = CanvasModulate.new()
		_ambiente.name = "AmbienteEscuro"
		_ambiente.add_to_group("ambiente_escuro")
		# current_scene pode ser nulo ao carregar a cena manualmente (testes).
		var alvo: Node = get_tree().current_scene
		if alvo == null:
			alvo = get_tree().root
		alvo.add_child.call_deferred(_ambiente)
	_ambiente.color = ambiente_normal
	if escurecer_fundo:
		_escurecer_fundos.call_deferred()


const SHADER_MASCARA := """
shader_type canvas_item;
uniform vec2 centro = vec2(0.5);
uniform float raio = 0.2;
uniform vec2 tamanho = vec2(1152.0, 648.0);
uniform vec4 cor : source_color = vec4(0.0, 0.0, 0.0, 0.85);
void fragment() {
	vec2 d = (SCREEN_UV - centro) * vec2(tamanho.x / tamanho.y, 1.0);
	float a = smoothstep(raio * 0.96, raio, length(d));
	COLOR = vec4(cor.rgb, cor.a * a);
}
"""

var _mascara: ColorRect


func _escurecer_fundos() -> void:
	var raiz: Node = get_tree().current_scene
	if raiz == null or raiz.find_children("*", "ParallaxBackground", true, false).is_empty():
		return
	var camada := CanvasLayer.new()
	camada.name = "MascaraFundo"
	camada.layer = -1  # acima do fundo (-100), abaixo da fase (0)
	_mascara = ColorRect.new()
	_mascara.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mascara.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_MASCARA
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_mascara.material = mat
	camada.add_child(_mascara)
	raiz.add_child(camada)


func _atualizar_mascara() -> void:
	if _mascara == null or not is_instance_valid(_mascara):
		return
	var vp := get_viewport()
	var tam := vp.get_visible_rect().size
	var xf := vp.get_canvas_transform()
	var pos_tela := xf * global_position
	var mat := _mascara.material as ShaderMaterial
	mat.set_shader_parameter("centro", pos_tela / tam)
	mat.set_shader_parameter("raio", raio * xf.get_scale().y / tam.y)
	mat.set_shader_parameter("tamanho", tam)
	mat.set_shader_parameter("cor", cor_fundo)


func _peso_cinza(sanidade: float) -> float:
	if inicio_filtro_cinza <= 0.0:
		return 0.0
	return clampf(1.0 - sanidade / inicio_filtro_cinza, 0.0, 1.0)
