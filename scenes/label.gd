extends Label

@export var player: Player

func _ready() -> void:
	player.lives_changed.connect(_on_lives_changed)
	_on_lives_changed(player.lives, player.max_lives)

func _on_lives_changed(lives: int, maximum: int) -> void:
	text = "Vies : %d / %d" % [lives, maximum]
