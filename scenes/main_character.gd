extends CharacterBody2D

@onready var ceiling_check: ShapeCast2D = $CeilingCheck
@onready var sprite_2d: AnimatedSprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

const SPEED = 400.0
const CROUCH_SPEED = 150.0
const JUMP_VELOCITY = -900.0

var is_crouching := false

var standing_size: Vector2
var standing_pos_y: float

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

func _physics_process(delta: float) -> void:
	# Crouch : seulement si on appuie sur la touche ET qu'on est au sol
	is_crouching = Input.is_action_pressed("crouch") or ceiling_check.is_colliding()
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
	if Input.is_action_just_pressed("jump") and is_on_floor() and not is_crouching:
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	var direction := Input.get_axis("left", "right")
	var current_speed = CROUCH_SPEED if is_crouching else SPEED
	if direction:
		velocity.x = direction * current_speed
		sprite_2d.flip_h = direction < 0
	else:
		velocity.x = move_toward(velocity.x, 0, 26)

	move_and_slide()
