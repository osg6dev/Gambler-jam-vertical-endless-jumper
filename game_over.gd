extends Control

@export var player: Player
@export var title_texture: Texture2D
@export var retry_texture: Texture2D
@export var menu_texture: Texture2D

var retry_button: BaseButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.7)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	center.add_child(box)

	if title_texture:
		var title_image := TextureRect.new()
		title_image.texture = title_texture
		title_image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(title_image)
	else:
		var title_label := Label.new()
		title_label.text = "GAME OVER"
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.add_theme_font_size_override("font_size", 64)
		box.add_child(title_label)

	retry_button = _make_button(retry_texture, "Rejouer")
	retry_button.pressed.connect(_on_retry)
	box.add_child(retry_button)

	var menu_button := _make_button(menu_texture, "Menu")
	menu_button.pressed.connect(_on_menu)
	box.add_child(menu_button)

	player.died.connect(_on_died)


func _make_button(texture: Texture2D, text: String) -> BaseButton:
	var button: BaseButton
	if texture:
		var texture_button := TextureButton.new()
		texture_button.texture_normal = texture
		button = texture_button
	else:
		var text_button := Button.new()
		text_button.text = text
		text_button.add_theme_font_size_override("font_size", 32)
		button = text_button
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return button


func _on_died() -> void:
	visible = true
	get_tree().paused = true
	retry_button.grab_focus()


func _on_retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu() -> void:
	pass # à remplir quand le menu existera
