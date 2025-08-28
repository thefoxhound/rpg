extends CharacterBody2D

@export var max_hp: int = 100
@export var knockback_force: float = 350

var hp: int
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var dmg_label: Label = $DamageLabel

func _ready() -> void:
	hp = max_hp
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("idle"):
		anim.play("idle")
	if dmg_label:
		dmg_label.visible = false
		dmg_label.modulate.a = 0.0
		dmg_label.add_theme_color_override("font_color", Color.RED)  # texte en rouge

func take_damage(amount: int, from_dir: Vector2) -> void:
	# HP
	hp -= amount

	# Knockback IMMÉDIAT
	_knockback(from_dir)

	# Affichage du nombre en rouge (pop + fade auto)
	_show_damage(amount)

	# Animation "damage" si dispo, sinon petit flash
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("damage"):
		anim.play("damage")
		await anim.animation_finished
		if hp > 0 and anim.sprite_frames.has_animation("idle"):
			anim.play("idle")
	else:
		# fallback : flash rapide
		var t := create_tween()
		t.tween_property(anim, "modulate", Color(1, 0.7, 0.7), 0.06)
		t.tween_property(anim, "modulate", Color(1, 1, 1), 0.06)

	# Mort
	if hp <= 0:
		_die()

func _show_damage(amount: int) -> void:
	dmg_label.text = str(amount)
	dmg_label.visible = true
	dmg_label.position = Vector2(0, -16)
	dmg_label.modulate.a = 1.0

	var t := create_tween()
	t.tween_property(dmg_label, "position:y", dmg_label.position.y - 12, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(dmg_label, "modulate:a", 0.0, 0.35)
	t.finished.connect(func():
		dmg_label.visible = false
	)

func _knockback(from_dir: Vector2) -> void:
	velocity = from_dir.normalized() * knockback_force
	move_and_slide()

func _die() -> void:
	queue_free()
