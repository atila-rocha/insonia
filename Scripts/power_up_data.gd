class_name PowerUpData
extends Resource

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var icone: Texture2D
## Bônus de raio (pixels) aplicado ao holofote quando este power-up é equipado.
## Usado pela Lanterna (light). 0 = não altera o raio.
@export var bonus_raio: float = 0.0
## Bônus de comida (unidades) somado à carga do jogador ao equipar.
## Usado pela Comida (food). 0 = não dá comida.
@export var bonus_comida: int = 0
## Desbloqueia o pulo duplo para o jogador quando este power-up é equipado.
## Usado pelo Pulo Duplo (double). true = ativa o pulo duplo.
@export var bonus_pulo_duplo: bool = false
## Duração (segundos) que o Sprint fica ativo quando usado.
## Usado pelo Sprint (sprint). 0 = não altera.
@export var duracao_sprint: float = 0.0
## Tempo de descanso/cooldown (segundos) após o Sprint esgotar.
## Usado pelo Sprint (sprint). 0 = não altera.
@export var cooldown_sprint: float = 0.0
