extends HBoxContainer

@export var player: Player
@export var full_texture: Texture2D
@export var empty_texture: Texture2D
@export var slot_size := Vector2(48, 48)

func _ready() -> void:
	player.lives_changed.connect(_update)
	_update(player.lives, player.max_lives)

func _update(lives: int, maximum: int) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for i in maximum:
		var slot := TextureRect.new()
		slot.custom_minimum_size = slot_size
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if i < lives:
			slot.texture = full_texture
		elif empty_texture:
			slot.texture = empty_texture
		else:
			slot.texture = full_texture
			slot.modulate = Color(0.25, 0.25, 0.25, 0.6)
		add_child(slot)
