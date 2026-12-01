extends Node2D

## Converte os baús desenhados no TileMap em baús interativos de comida.
##
## O sprite "Sprite do bau 2.png.png" está no atlas do TileSet/tile_set2.tres e
## cada baú ocupa um bloco 3x2 de tiles (10x10 px cada, total 30x20 px). Para
## cada bloco encontrado, este nó:
##   1. apaga as células do baú da camada (senão ficariam dois desenhos);
##   2. instancia Cenas/Itens/bau_comida.tscn no centro do bloco.
##
## Os baús não são persistentes: reaparecem toda vez que a fase é carregada
## (só a quantidade de comida ganha com eles fica salva em power_ups.cfg).
##
## Roda automaticamente em toda fase que usa Scripts/fase.gd.

const CENA_BAU := preload("res://Cenas/Itens/bau_comida.tscn")
const SUFIXO_TEXTURA := "Sprite do bau 2.png.png"


func _ready() -> void:
	# Espera os TileMapLayers e o jogador entrarem na árvore.
	_converter.call_deferred()


func _converter() -> void:
	var raiz := get_tree().current_scene
	if raiz == null:
		return
	for no in raiz.find_children("*", "TileMapLayer", true, false):
		_converter_camada(no as TileMapLayer)


func _converter_camada(camada: TileMapLayer) -> void:
	if camada == null or camada.tile_set == null:
		return
	var fontes := _fontes_do_bau(camada.tile_set)
	if fontes.is_empty():
		return

	# Células do baú que ainda não foram agrupadas.
	var restantes: Dictionary = {}
	for celula in camada.get_used_cells():
		if fontes.has(camada.get_cell_source_id(celula)):
			restantes[celula] = true

	# Cada baú é um bloco conectado de células; separa por vizinhança 4-direções.
	while not restantes.is_empty():
		var inicio: Vector2i = restantes.keys()[0]
		var bloco: Dictionary = {}
		var fila: Array[Vector2i] = [inicio]
		restantes.erase(inicio)
		while not fila.is_empty():
			var atual: Vector2i = fila.pop_back()
			bloco[atual] = true
			for passo in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var vizinho: Vector2i = atual + passo
				if restantes.has(vizinho):
					restantes.erase(vizinho)
					fila.append(vizinho)
		_criar_bau(camada, bloco)


func _criar_bau(camada: TileMapLayer, bloco: Dictionary) -> void:
	var min_x: int = 1 << 30
	var min_y: int = 1 << 30
	var max_x: int = -(1 << 30)
	var max_y: int = -(1 << 30)
	for celula: Vector2i in bloco.keys():
		min_x = mini(min_x, celula.x)
		min_y = mini(min_y, celula.y)
		max_x = maxi(max_x, celula.x)
		max_y = maxi(max_y, celula.y)

	# O bloco deixa de ser desenho do TileMap; o baú interativo assume o lugar.
	for celula: Vector2i in bloco.keys():
		camada.erase_cell(celula)

	var tamanho: Vector2i = camada.tile_set.tile_size
	var centro_local := Vector2(
		(float(min_x) + float(max_x + 1)) * 0.5 * tamanho.x,
		(float(min_y) + float(max_y + 1)) * 0.5 * tamanho.y
	)
	var posicao := camada.to_global(centro_local)

	# O baú é sempre recriado (não é persistente): reaparece a cada entrada na fase.
	var bau = CENA_BAU.instantiate()
	add_child(bau)
	bau.global_position = posicao


func _fontes_do_bau(tileset: TileSet) -> Dictionary:
	var fontes: Dictionary = {}
	for i in tileset.get_source_count():
		var id: int = tileset.get_source_id(i)
		var fonte := tileset.get_source(id)
		if fonte is TileSetAtlasSource:
			var textura := (fonte as TileSetAtlasSource).texture
			if textura != null and textura.resource_path.ends_with(SUFIXO_TEXTURA):
				fontes[id] = true
	return fontes
