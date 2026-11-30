class_name PowerUpData
extends Resource

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var icone: Texture2D
## Bônus de raio (pixels) aplicado ao holofote quando este power-up é equipado.
## Usado pela Lanterna (light). 0 = não altera o raio.
@export var bonus_raio: float = 0.0
