class_name Bubble
extends PanelContainer

@export var thought : RichTextLabel
@export var textmargin : MarginContainer
@export var numberfont : FontVariation

#@export var weapon_equip_texture: Texture2D
#@export var weapon_discard_texture: Texture2D
#@export var weapon_equip_lethal_texture: Texture2D
#@export var weapon_discard_lethal_texture: Texture2D


#func _ready() -> void:
#	thought.add_image(weapon_equip_texture, 128, 128, Color(1,1,1,1), INLINE_ALIGNMENT_CENTER, Rect2(), "weapon_equip")
#	thought.add_image(weapon_discard_texture, 128, 128, Color(1,1,1,1), INLINE_ALIGNMENT_CENTER, Rect2(), "weapon_discard")
#	thought.add_image(weapon_equip_lethal_texture, 128, 128, Color(1,1,1,1), INLINE_ALIGNMENT_CENTER, Rect2(), "weapon_equip_lethal")
#	thought.add_image(weapon_discard_lethal_texture, 128, 128, Color(1,1,1,1), INLINE_ALIGNMENT_CENTER, Rect2(), "weapon_discard_lethal")


func appear(text: String, lethal: bool, card_preview = true):
	thought.text = text
	
	if card_preview:
		thought.autowrap_mode = TextServer.AUTOWRAP_OFF
		thought.add_theme_font_override("normal_font", numberfont)
		thought.add_theme_font_size_override("normal_font_size", 128)
		textmargin.position[1] = -10
		
		if lethal:
			thought.add_theme_color_override("default_color", "FF0000")
			if "w" in text:
				thought.text = thought.text.replace("w", "[img]res://resources/art/gameui/weapon_equip_lethal.png[/img]")
			if "d" in text:
				thought.text = thought.text.replace("d","[img]res://resources/art/gameui/weapon_discard_lethal.png[/img]")
			
		else: # non-lethal
			thought.remove_theme_color_override("default_color")
			
			if "w" in text:
				thought.text = thought.text.replace("w", "[img]res://resources/art/gameui/weapon_equip.png[/img]")
			if "d" in text:
				thought.text = thought.text.replace("d", "[img]res://resources/art/gameui/weapon_discard.png[/img]")
		
	else: # Tutorial message
		thought.autowrap_mode = TextServer.AUTOWRAP_WORD
		thought.size[0] = 600
		thought.remove_theme_font_override("normal_font")
		thought.remove_theme_font_size_override("normal_font_size")
		thought.remove_theme_color_override("default_color")
		textmargin.position[1] = 0
	
	visible = true
	var new_size: Vector2 = textmargin.size

	new_size[0] = max(thought.get_content_width() + 50, 160)
	new_size[1] = max(thought.get_content_height() + 200, 320)
	size = new_size


func disappear():
	visible = false
