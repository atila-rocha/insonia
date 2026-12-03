extends Control

## Tela de tutorial exibida no início de um novo jogo.
## Fluxo: main_menu -> tutorial -> cutscene_intro -> fase_1.
## Mostra controles, sanidade/escuro, plataformas atravessáveis, portas,
## escadas, baús e power-ups. Navegação: botões VOLTAR/PRÓXIMO (mouse ou
## teclado, foco no PRÓXIMO) e também Espaço / clique esquerdo para avançar
## (como nas cutscenes — o clique nos botões é consumido pelos próprios
## botões, então não há dupla ativação).

const CENA_PROXIMA := "res://Cenas/Cutscenes/cutscene_intro.tscn"

const COR_DESTAQUE := "#f0a030"  # laranja dos destaques (mesma paleta do menu_pausa)

const PAGINAS: Array[String] = [
	# 1 — CONTROLES
	("CONTROLES\n\n"
	+ "[b][color=%s]A / D[/color][/b] — mover para a esquerda / direita\n"
	+ "[b][color=%s]Espaço[/color][/b] — pular; no ar, um segundo pulo (após o Pulo Duplo)\n"
	+ "[b][color=%s]Shift[/color][/b] — correr (após o power-up Corrida)\n"
	+ "[b][color=%s]Clique esquerdo[/color][/b] — arremessar o lápis na direção do mouse\n"
	+ "[b][color=%s]F[/color][/b] — arremessar comida (distrai perseguidores)\n"
	+ "[b][color=%s]E[/color][/b] — interagir: porta, escada, baú, banquinho\n"
	+ "[b][color=%s]Esc[/color][/b] — pausar: Codex, configurações e sair") % [
		COR_DESTAQUE, COR_DESTAQUE, COR_DESTAQUE, COR_DESTAQUE,
		COR_DESTAQUE, COR_DESTAQUE, COR_DESTAQUE
	],
	# 2 — SANIDADE E O ESCURO
	("SANIDADE E O ESCURO\n\n"
	+ "A sua [b]sanidade[/b] é a sua vida: a barra no topo da tela.\n"
	+ "O escuro e o contato com [b]inimigos[/b] reduzem ela.\n"
	+ "Com pouca sanidade, a tela fica avermelhada e frases aparecem.\n\n"
	+ "[b]Banquinho:[/b] aproxime e aperte [b][color=%s]E[/color][/b] para sentar e descansar — "
	+ "a sanidade se recupera aos poucos. Aperte [b][color=%s]E[/color][/b] de novo para levantar.") % [
		COR_DESTAQUE, COR_DESTAQUE
	],
	# 3 — PLATAFORMAS, PORTAS E BAÚS
	("PLATAFORMAS, PORTAS E BAÚS\n\n"
	+ "[b]Plataformas atravessáveis[/b] (tábuas de madeira): você passa por cima, "
	+ "mas não atravessa por baixo. Em cima de uma tábua, aperte [b][color=%s]S[/color][/b] "
	+ "(ou seta para baixo) para atravessá-la.\n"
	+ "[b]Escadas:[/b] aproxime e aperte [b][color=%s]E[/color][/b] para subir ou descer.\n"
	+ "[b]Portas:[/b] com o Leo perto, aperte [b][color=%s]E[/color][/b] (ou W / ↑) para ir à próxima fase.\n"
	+ "[b]Baús:[/b] aperte [b][color=%s]E[/color][/b] para abrir e ganhar comida.") % [
		COR_DESTAQUE, COR_DESTAQUE, COR_DESTAQUE, COR_DESTAQUE
	],
	# 4 — POWER-UPS E INIMIGOS
	("POWER-UPS E INIMIGOS\n\n"
	+ "Depois de derrotar um chefe, escolha 1 de 2 power-ups:\n"
	+ "[b]Lanterna[/b] — ilumina mais (bônus permanente)\n"
	+ "[b]Comida[/b] — +1 de comida na carga\n"
	+ "[b]Pulo Duplo[/b] — pule uma segunda vez no ar\n"
	+ "[b]Corrida[/b] — segure Shift para correr\n\n"
	+ "Derrube inimigos pisando neles ou atire o [b]lápis[/b] (clique esquerdo).\n"
	+ "Perseguidores: a [b]comida[/b] ([b][color=%s]F[/color][/b]) distrai e faz eles pararem para comer.") % [
		COR_DESTAQUE
	],
]

@onready var titulo: Label = %Titulo
@onready var pagina: RichTextLabel = %Pagina
@onready var indicador: Label = %Indicador
@onready var btn_voltar: Button = %BtnVoltar
@onready var btn_proximo: Button = %BtnProximo

var _indice: int = 0


func _ready() -> void:
	btn_voltar.pressed.connect(_voltar)
	btn_proximo.pressed.connect(_proximo)
	for botao in [btn_voltar, btn_proximo]:
		botao.mouse_entered.connect(botao.grab_focus)  # mouse também seleciona
	_mostrar(0)


func _mostrar(indice: int) -> void:
	_indice = clampi(indice, 0, PAGINAS.size() - 1)
	titulo.text = "TUTORIAL"
	pagina.text = PAGINAS[_indice]
	indicador.text = "Página %d de %d" % [_indice + 1, PAGINAS.size()]
	btn_voltar.disabled = _indice == 0
	btn_proximo.text = "COMEÇAR JOGO" if _indice == PAGINAS.size() - 1 else "PRÓXIMO"
	btn_proximo.grab_focus()


func _voltar() -> void:
	_mostrar(_indice - 1)


func _proximo() -> void:
	if _indice == PAGINAS.size() - 1:
		_comecar()
	else:
		_mostrar(_indice + 1)


## Espaço (jump) ou clique esquerdo (skill) também avança de página.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") or event.is_action_pressed("skill"):
		get_viewport().set_input_as_handled()
		_proximo()


func _comecar() -> void:
	get_tree().change_scene_to_file(CENA_PROXIMA)