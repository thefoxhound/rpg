extends CharacterBody2D

# --- Réglages mouvement / saut
@export var speed: float = 220.0              # vitesse horizontale
@export var accel_ground: float = 2000.0
@export var accel_air: float = 1400.0
@export var friction_ground: float = 1800.0

@export var jump_velocity: float = -320.0     # impulsion vers le haut (négatif)
@export var gravity_scale: float = 1.0
@export var coyote_time: float = 0.12         # délai après avoir quitté le sol où le saut reste possible
@export var jump_buffer: float = 0.12         # délai après l’appui saut qui “attend” un atterrissage
@export var variable_jump_cut: float = 0.5    # coupe le saut si on relâche tôt (0.5 = moitié)

@export var sprint_multiplier: float = 1.50   # optionnel

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var col_stand: CollisionShape2D = $ColliderStanding
@onready var col_crouch: CollisionShape2D = $ColliderCrouch

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _facing_right: bool = true
var _wants_crouch: bool = false

func _physics_process(dt: float) -> void:
	# --- GRAVITÉ ---
	var gravity := ProjectSettings.get_setting("physics/2d/default_gravity") as float
	velocity.y += gravity * gravity_scale * dt

	# --- INPUTS (utilise tes actions perso OU celles-ci) ---
	var move_input := (
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
		if InputMap.has_action("move_right") and InputMap.has_action("move_left")
		else Input.get_action_strength("right") - Input.get_action_strength("left")
	)
	_wants_crouch = (
		Input.is_action_pressed("crouch")
		if InputMap.has_action("crouch")
		else Input.is_action_pressed("down")
	)
	var want_jump := (
		Input.is_action_just_pressed("jump")
		if InputMap.has_action("jump")
		else Input.is_action_just_pressed("up")
	)
	var is_sprinting := Input.is_action_pressed("sprint") if InputMap.has_action("sprint") else false

	# --- COYOTE / BUFFER ---
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = max(_coyote_timer - dt, 0.0)

	if want_jump:
		_jump_buffer_timer = jump_buffer
	else:
		_jump_buffer_timer = max(_jump_buffer_timer - dt, 0.0)

	# --- ACCROUPI ---
	if _wants_crouch and is_on_floor():
		_set_crouch(true)
		# En accroupi on freine fort et on bloque un peu la vitesse
		velocity.x = move_toward(velocity.x, 0.0, friction_ground * dt)
	else:
		# On tente de se relever si possible (pas de plafond)
		if col_crouch.disabled == false and _can_stand_up():
			_set_crouch(false)

	# --- HORIZONTAL ---
	var target_speed := speed * (sprint_multiplier if is_sprinting and not _wants_crouch else 1.0)
	var accel := accel_ground if is_on_floor() else accel_air

	if abs(move_input) > 0.01 and not _wants_crouch:
		velocity.x = move_toward(velocity.x, move_input * target_speed, accel * dt)
	else:
		# friction au sol seulement
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, friction_ground * dt)

	# Orientation sprite
	if velocity.x != 0.0:
		_facing_right = velocity.x > 0.0
	anim.flip_h = not _facing_right

	# --- SAUT ---
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not _wants_crouch:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	# Saut variable : si on relâche tôt, on “coupe” l’ascension
	var jump_released := (
		Input.is_action_just_released("jump")
		if InputMap.has_action("jump")
		else Input.is_action_just_released("up")
	)
	if jump_released and velocity.y < 0.0:
		velocity.y *= variable_jump_cut

	move_and_slide()

	_update_anims()

func _update_anims() -> void:
	if not is_on_floor():
		if velocity.y < 0.0:
			anim.play("jump")
		else:
			anim.play("fall")
		return

	if _wants_crouch:
		anim.play("crouch")
		return

	if abs(velocity.x) > 10.0:
		anim.play("run")
	else:
		anim.play("idle")

# Active/désactive les 2 colliders
func _set_crouch(enable: bool) -> void:
	col_stand.disabled = enable
	col_crouch.disabled = not enable

# On vérifie qu’on peut se relever (pas de plafond juste au-dessus)
func _can_stand_up() -> bool:
	# On simule un déplacement vertical de la forme "debout"
	var space_state := get_world_2d().direct_space_state
	# On utilise test_move pour la forme "standing"
	var shape := col_stand.shape
	if shape == null:
		return true
	# Décalage léger vers le haut (ajuste au besoin)
	var up_offset := Vector2(0, -4)
	return not test_move(global_transform, up_offset)
