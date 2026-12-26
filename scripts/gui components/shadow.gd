extends Sprite2D

var imagename: String
var imagebase: String = "res://resources/art/gameui/custom/shade%s.png"


func show_shadow(i: int):
	imagename = imagebase % i
	texture = load(imagename)
	visible = true
