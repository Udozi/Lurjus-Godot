extends VBoxContainer

@export var canheal: TextureRect
@export var canescape: TextureRect

func _ready() -> void:
	Player.update_icons.connect(update_icons)

func update_icons():
	var base_load_name: String = "res://resources/art/gameui/charinfo-%s-%s.png"
	canheal.texture = load(base_load_name % ["canheal", Player.can_heal])
	canescape.texture = load(base_load_name % ["canescape", Player.can_escape])
