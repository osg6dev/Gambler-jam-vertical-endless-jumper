class_name Player
extends CharacterBody2D

signal lives_changed(current: int, maximum: int)
signal died

@onready var ceiling_check: ShapeCast2D = $CeilingCheck
@onready var sprite_2d: AnimatedSprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var camera: Camera2D = $Camera2D
@onready var jump_sound: AudioStreamPlayer = $JumpSound
@onready var land_sound: AudioStreamPlayer = $LandSound
@onready var charge_sound: AudioStreamPlayer = $ChargeSound
@onready var run_sound: AudioStreamPlayer = $RunSound
@onready var hurt_sound: AudioStreamPlayer = $HurtSound
@onready var heal_sound: AudioStreamPlayer = $HealSound
@onready var healslot_sound: AudioStreamPlayer = $HealSlotPickupSound

const SPEED = 400.0
const CROUCH_SPEED = 150.0
const MIN_JUMP_VELOCITY = -900.0
const MAX_JUMP_VELOCITY = -1450.0
const MAX_CHARGE_TIME = 1
const CHARGE_START_DELAY = 0.12
const GROUND_FRICTION = 80.0
const AIR_FRICTION = 20.0
const START_LIVES = 3
const MAX_LIVES_LIMIT = 6
const INVINCIBILITY_TIME = 1.5

var is_crouching := false
var jump_charge := 0.0
var is_charging := false
var is_boosted := false
var was_on_floor := true

var max_lives := START_LIVES
var lives := START_LIVES
var is_invincible := false

var standing_size: Vector2
var standing_pos_y: float

var camera_x: float
var camera_start_y: float


func _ready() -> void:
	collision_shape.shape = collision_shape.shape.duplicate()
	standing_size = collision_shape.shape.size
	standing_pos_y = collision_shape.position.y
	var check_shape := RectangleShape2D.new()
	check_shape.size = Vector2(standing_size.x - 4, 2)
	ceiling_check.shape = check_shape
	ceiling_check.position = Vector2(collision_shape.position.x, standing_pos_y)
	ceiling_check.target_position = Vector2(0, -standing_size.y / 2)
	camera_x = camera.global_position.x
	camera_start_y = camera.global_position.y
	camera.top_level = true


# --- Bonus et dégâts ---
func launch(force: float) -> void:
	velocity.y = force
	is_boosted = true
	set_collision_mask_value(2, false)

func take_damage() -> void:
	if is_invincible:
		return
	lives -= 1
	lives_changed.emit(lives, max_lives)
	hurt_sound.play()
	shake_camera()
	if lives <= 0:
		died.emit()
		return
	is_invincible = true
	var tween := create_tween().set_loops(7)
	tween.tween_property(sprite_2d, "modulate:a", 0.3, 0.1)
	tween.tween_property(sprite_2d, "modulate:a", 1.0, 0.1)
	await get_tree().create_timer(INVINCIBILITY_TIME).timeout
	is_invincible = false


# Cœur de vie : rend des vies, sans dépasser le maximum
func heal(amount: int = 1) -> bool:
	if lives >= max_lives:
		return false
	lives = min(lives + amount, max_lives)
	lives_changed.emit(lives, max_lives)
	if lives < max_lives:
		heal_sound.play()
	return true


# Emplacement de cœur permanent : +1 au maximum pour le reste de la run
func add_heart_slot() -> bool:
	if max_lives >= MAX_LIVES_LIMIT:
		return false
	max_lives += 1
	lives_changed.emit(lives, max_lives)
	healslot_sound.play()
	return true


func shake_camera(strength := 15.0, duration := 0.3) -> void:
	var steps := 6
	var tween := create_tween()
	for i in steps:
		var fade := 1.0 - float(i) / steps
		var random_offset := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * fade
		tween.tween_property(camera, "offset", random_offset, duration / steps)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.03)


# --- Mouvement ---

func _physics_process(delta: float) -> void:
	# Crouch
	is_crouching = not is_boosted and (Input.is_action_pressed("crouch") or ceiling_check.is_colliding())
	var new_height = standing_size.y * (0.5 if is_crouching else 1.0)
	collision_shape.shape.size.y = new_height
	collision_shape.position.y = standing_pos_y + (standing_size.y - new_height) / 2

	# Animations
	if is_crouching:
		sprite_2d.animation = "crouching"
	elif (velocity.x > 1 || velocity.x < -1):
		sprite_2d.animation = "running"
	else:
		sprite_2d.animation = "idle"

	# Gravité
	if not is_on_floor():
		velocity += get_gravity() * delta
		sprite_2d.animation = "jumping"

	# Saut chargé
	is_charging = false
	if is_on_floor() and not is_crouching:
		if Input.is_action_pressed("jump"):
			jump_charge = min(jump_charge + delta, MAX_CHARGE_TIME)
			is_charging = jump_charge > CHARGE_START_DELAY
		if Input.is_action_just_released("jump"):
			velocity.y = lerp(MIN_JUMP_VELOCITY, MAX_JUMP_VELOCITY, jump_charge / MAX_CHARGE_TIME)
			jump_sound.play()
			jump_charge = 0.0
	else:
			jump_charge = 0.0
	if is_charging and not charge_sound.playing:
			charge_sound.play()
	elif not is_charging:
			charge_sound.stop()
	if is_charging: 
			sprite_2d.animation = "crouching"
		jump_charge = 0.0

	if is_charging and not charge_sound.playing:
		charge_sound.play()
	elif not is_charging:
		charge_sound.stop()

	# Déplacement horizontal
	var direction := 0.0 if is_charging else Input.get_axis("left", "right")
	var current_speed = CROUCH_SPEED if is_crouching else SPEED
	if direction:
		velocity.x = direction * current_speed
		sprite_2d.flip_h = direction < 0
	else:
		var friction = GROUND_FRICTION if is_on_floor() else AIR_FRICTION
		velocity.x = move_toward(velocity.x, 0, friction)

	move_and_slide()

	# Sons d'atterrissage et de course
	if is_on_floor() and not was_on_floor:
		land_sound.play()
	was_on_floor = is_on_floor()

	var is_running = is_on_floor() and abs(velocity.x) > 1 and not is_crouching
	if is_running and not run_sound.playing:
		run_sound.play()
	elif not is_running:
		run_sound.stop()

	# Fin de l'effet trampoline
	if is_boosted and velocity.y >= 0:
		set_collision_mask_value(2, true)
		if test_move(global_transform, Vector2.ZERO, null, 0.08, true):
			set_collision_mask_value(2, false)
		else:
			is_boosted = false

	# Caméra
	camera.global_position = Vector2(camera_x, min(camera_start_y, global_position.y))

#Test
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_K: take_damage()
		if event.keycode == KEY_H: heal()
		if event.keycode == KEY_L: add_heart_slot()
