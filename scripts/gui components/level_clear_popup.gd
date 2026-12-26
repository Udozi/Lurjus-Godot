extends PanelContainer

var result: String

var title_min: String = "Survived"
var title_med: String = "Victory"
var title_max: String = "Perfect"

var desc_min: String = "Barely conscious, you keep crawling forward. Your senses are numb and you miss most clues about the upcoming path choice."
var desc_med: String = "Clearing the floor mostly unharmed, you wander onward. You are able to partially predict the effects of the upcoming path choice."
var desc_max: String = "As you march confident, your sparkling determination guides you, helping you see every detail of the upcoming path choice."

var titles_descs = {
	"min": [title_min, desc_min],
	"med": [title_med, desc_med],
	"max": [title_max, desc_max]
}


func show_screen():
	$VBoxContainer/HBoxContainer/Vboxright/Title.text = titles_descs[result][0]
	$VBoxContainer/HBoxContainer/Vboxright/Desc.text = titles_descs[result][1]
	
	var loadbase: String = "res://resources/art/char/inter_%s.png"
	var loadname: String = loadbase % result
	if loadname: $VBoxContainer/HBoxContainer/Vboxleft/TextureRect.texture = load(loadname)
	visible = true


func _input(_event: InputEvent) -> void:
	if visible and (Input.is_action_just_pressed("flee") or Input.is_action_just_pressed("select")):
		
		AdventureState.predicted_cards.clear()
		for ef in AdventureState.effects_and_cards:
			AdventureState.effects_and_cards[ef].clear()
		
		get_tree().change_scene_to_file("res://scenes/intermission.tscn")
