extends CharacterBody2D

@onready var ceiling_check: ShapeCast2D = $CeilingCheck
@onready var sprite_2d: AnimatedSprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var camera: Camera2D = $Camera2D
@onready var jump_sound: AudioStreamPlayer = $JumpSound
@onready var land_sound: AudioStreamPlayer = $LandSound
@onready var charge_sound: AudioStreamPlayer = $ChargeSound
@onready var run_sound: AudioStreamPlayer = $RunSound

const SPEED = 400.0
const CROUCH_SPEED = 150.0
const MIN_JUMP_VELOCITY = -900.0
const MAX_JUMP_VELOCITY = -1450.0
const MAX_CHARGE_TIME = 1
const CHARGE_START_DELAY = 0.12
const GROUND_FRICTION = 80.0
const AIR_FRICTION = 20.0

var is_crouching := false
var jump_charge := 0.0
var is_charging := false
var is_boosted := false
var was_on_floor := true
var standing_size: Vector2
var standing_pos_y: float
var camera_x: float
var camera_start_y: float

# 2. Nouvelle fonction, au-dessus de _physics_process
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
	
func launch(force: float) -> void:
	velocity.y = force
	is_boosted = true
	set_collision_mask_value(2, false)

func _physics_process(delta: float) -> void:
	# Crouch : seulement si on appuie sur la touche ET qu'on est au sol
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

	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
		sprite_2d.animation = "jumping"

	# Handle jump.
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

	# Get the input direction and handle the movement/deceleration.
	var direction := 0.0 if is_charging else Input.get_axis("left", "right")
	var current_speed = CROUCH_SPEED if is_crouching else SPEED
	if direction:
		velocity.x = direction * current_speed
		sprite_2d.flip_h = direction < 0
	else:
		var friction = GROUND_FRICTION if is_on_floor() else AIR_FRICTION
		velocity.x = move_toward(velocity.x, 0, friction)

	move_and_slide()
	
	if is_on_floor() and not was_on_floor:
		land_sound.play()
		was_on_floor = is_on_floor()

	var is_running = is_on_floor() and abs(velocity.x) > 1 and not is_crouching
	if is_running and not run_sound.playing:
		run_sound.play()
	elif not is_running:
		run_sound.stop()
	
	if is_boosted and velocity.y >= 0:
		set_collision_mask_value(2, true)
		if test_move(global_transform, Vector2.ZERO, null, 0.08, true):
			set_collision_mask_value(2, false)
		else:
			is_boosted = false
		
	camera.global_position = Vector2(camera_x, min(camera_start_y, global_position.y))
