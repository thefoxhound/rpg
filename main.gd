extends Node2D

@onready var tile_map: TileMap = $Ground      # ou $Ground selon ce que tu utilises
@onready var cam: Camera2D = get_node_or_null("Player/Camera2D")

func _ready() -> void:
	if cam == null:
		push_error('Camera2D introuvable à "Player/Camera2D". Vérifie l’arbre de la scène (noms et casse).')
		return
	cam.enabled = true  # au cas où

	var used: Rect2i = tile_map.get_used_rect()         # en cellules (peut être négatif si tu as peint à gauche/haut de 0,0)
	var cell: Vector2i = tile_map.tile_set.tile_size    # px par cellule

	cam.limit_left   = used.position.x * cell.x
	cam.limit_top    = used.position.y * cell.y
	cam.limit_right  = (used.position.x + used.size.x) * cell.x
	cam.limit_bottom = (used.position.y + used.size.y) * cell.y
