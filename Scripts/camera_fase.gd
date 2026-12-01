extends Camera2D
## Câmera que segue o Leo nas fases. Ao entrar na fase, calcula sozinha os
## limites a partir dos TileMapLayers do mapa, para não mostrar a área vazia
## fora do cenário. Assim funciona em qualquer fase sem configurar nada.

## Margem extra (px) além do mapa que a câmera pode mostrar.
@export var margem: float = 0.0


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 6.0
	_ajustar_limites.call_deferred()


func _ajustar_limites() -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var area := Rect2()
	var achou := false
	for mapa in cena.find_children("*", "TileMapLayer", true, false):
		var usado: Rect2i = mapa.get_used_rect()
		if usado.size == Vector2i.ZERO or mapa.tile_set == null:
			continue
		var tamanho := Vector2(mapa.tile_set.tile_size)
		var canto_a: Vector2 = mapa.to_global(Vector2(usado.position) * tamanho)
		var canto_b: Vector2 = mapa.to_global(Vector2(usado.end) * tamanho)
		var r := Rect2(canto_a, canto_b - canto_a).abs()
		area = r if not achou else area.merge(r)
		achou = true
	if not achou:
		return
	area = area.grow(margem)
	limit_left = int(area.position.x)
	limit_top = int(area.position.y)
	limit_right = int(area.end.x)
	limit_bottom = int(area.end.y)
	reset_smoothing()
