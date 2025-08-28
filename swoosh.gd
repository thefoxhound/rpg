extends Area2D

@export var speed: float = 320.0
@export var life_time: float = 0.8
@export var damage: int = 1
@export var ground_snap: bool = true
@export var ground_offset_px: float = 16
@export var ignore_owner_time: float = 0.08

# ---- Nouveaux exports pour le WallRay ----
@export var wallray_offset_px: float = 6.0   # décalage de l'origine du ray (en avant)
@export var wallray_length_px: float = 12.0  # longueur du ray vers l'avant

@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var floor_ray: RayCast2D = get_node_or_null("FloorRay")
@onready var wall_ray: RayCast2D = get_node_or_null("WallRay")  # <<< ajoute ce RayCast2D dans la scène

signal hit(body)

var _dir := Vector2.RIGHT
var _alive := 0.0
var _owner: Node = null
var _ignore_time := 0.0
var _want_dir_right := true
var _first_frame := true

func configure(owner: Node, dir_right: bool) -> void:
	_owner = owner
	_want_dir_right = dir_right
	_dir = (Vector2.RIGHT if dir_right else Vector2.LEFT)
	if anim:
		anim.flip_h = not dir_right
	# oriente/flip le WallRay tout de suite si dispo
	_apply_wallray_orientation()

func _ready() -> void:
	if anim:
		anim.play()
		anim.flip_h = not _want_dir_right
	_ignore_time = ignore_owner_time

	# FloorRay sécurité
	if floor_ray:
		floor_ray.enabled = true
		floor_ray.hit_from_inside = true
		if floor_ray.target_position == Vector2.ZERO:
			floor_ray.target_position = Vector2(0, 24)

	# WallRay: FLIP complet (origine + target) selon la direction
	_apply_wallray_orientation()

	# Check immédiat au spawn (si collé au mur, on détruit direct)
	if wall_ray:
		wall_ray.force_raycast_update()
		if wall_ray.is_colliding():
			queue_free()

func _process(dt: float) -> void:
	# déplacement horizontal
	position += _dir * speed * dt

	_alive += dt
	if _alive >= life_time:
		queue_free()

	# Snap au sol (avec filtre par normale pour éviter les murs)
	if ground_snap and floor_ray:
		floor_ray.force_raycast_update()
		if floor_ray.is_colliding():
			var n := floor_ray.get_collision_normal()
			if n.y <= -0.7:  # seulement surfaces "vers le haut"
				var p := floor_ray.get_collision_point()
				var target_y := p.y - ground_offset_px
				if _first_frame or target_y < global_position.y:
					global_position.y = target_y
	_first_frame = false

# 1) Priorité: si un ennemi est déjà dans l'aire du projectile, on le touche d'abord
	var bodies := get_overlapping_bodies()
	for b in bodies:
		if b != _owner and b.has_method("take_damage"):
			b.take_damage(damage, _dir)
			queue_free()
			return

# 2) Sinon, on regarde le mur devant nous
	if wall_ray:
		wall_ray.target_position = Vector2(wallray_length_px * _dir.x, 0)
		wall_ray.position.x = wallray_offset_px * _dir.x
		wall_ray.force_raycast_update()
		if wall_ray.is_colliding():
			queue_free()

	# fenêtre d'ignorance pour ne pas se détruire sur l'owner
	if _ignore_time > 0.0:
		_ignore_time -= dt

# ---- Helper: FLIP WallRay selon _dir (origine ET target) ----
func _apply_wallray_orientation() -> void:
	if not wall_ray:
		return
	var side := 1 if _dir.x >= 0.0 else -1
	# origine décalée en avant (selon le sens)
	wall_ray.position = Vector2(wallray_offset_px * side, 0)
	# direction du ray vers l'avant (selon le sens)
	wall_ray.target_position = Vector2(wallray_length_px * side, 0)
	wall_ray.enabled = true
	wall_ray.hit_from_inside = true

func _on_body_entered(body: Node) -> void:
	if _ignore_time > 0.0 and body == _owner:
		return
	# On n’agit que sur les ennemis (ceux qui ont take_damage)
	if body.has_method("take_damage"):
		body.take_damage(damage, _dir)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if _ignore_time > 0.0 and area == _owner:
		return
	emit_signal("hit", area)
	queue_free()
