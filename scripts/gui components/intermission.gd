extends Node2D

@export var stylebox_highlight_high: StyleBox
@export var stylebox_highlight_low: StyleBox

var gui: CanvasLayer
var events: Events
var instructions_label: Label
var health_meter: Sprite2D
var last_played_card: StaticCard
var revealed_card: StaticCard
var left_button: Button
var left_area_high: Panel
var left_area_low: Panel
var left_title_end_high: Label
var left_title_end_low: Label
var left_effect_high: Label
var left_effect_low: Label
var right_button: Button
var right_area_high: Panel
var right_area_low: Panel
var right_title_end_high: Label
var right_title_end_low: Label
var right_effect_high: Label
var right_effect_low: Label
var effect_descs: Array

var areas: Array 
var instructions1base: String = "Choose your path.
								Card range: %s – %s"
var instructions2: String = "Press Space or click to continue"
var highbase: String = " ≥ %s:"
var lowbase: String = " ≤ %s:"

func _ready() -> void:
	gui = get_node("/root/GUI")
	events = preload("uid://70ms57quwy61")
	instructions_label = $ScreenUI/InstructionsLabel
	health_meter = $ScreenUI/HealthMeter
	left_button = $ScreenUI/LeftButton
	left_area_high = $ScreenUI/LeftButton/VBoxContainer/PanelHigh
	left_area_low = $ScreenUI/LeftButton/VBoxContainer/PanelLow
	left_effect_high = $ScreenUI/LeftButton/VBoxContainer/PanelHigh/High/Desc
	left_effect_low = $ScreenUI/LeftButton/VBoxContainer/PanelLow/Low/Desc
	left_title_end_high = $ScreenUI/LeftButton/VBoxContainer/PanelHigh/High/HBoxContainer/TitleRight
	left_title_end_low = $ScreenUI/LeftButton/VBoxContainer/PanelLow/Low/HBoxContainer/TitleRight
	right_button = $ScreenUI/RightButton
	right_area_high = $ScreenUI/RightButton/VBoxContainer/PanelHigh
	right_area_low = $ScreenUI/RightButton/VBoxContainer/PanelLow
	right_effect_high = $ScreenUI/RightButton/VBoxContainer/PanelHigh/High/Desc
	right_effect_low = $ScreenUI/RightButton/VBoxContainer/PanelLow/Low/Desc
	right_title_end_high = $ScreenUI/RightButton/VBoxContainer/PanelHigh/High/HBoxContainer/TitleRight
	right_title_end_low = $ScreenUI/RightButton/VBoxContainer/PanelLow/Low/HBoxContainer/TitleRight
	last_played_card = $ScreenUI/LastPlayedCard
	revealed_card = $ScreenUI/RevealedCard
	
	effect_descs = [left_effect_high, left_effect_low, right_effect_high, right_effect_low]
	areas = [left_area_high, left_area_low, right_area_high, right_area_low]
	
	var keyno: int = 0
	var cardno: int = 0
	var infolevel = 0
	
	match AdventureState.last_round_result_str:
		
		"max":
			infolevel = 2
		"med":
			infolevel = 1
		_:
			infolevel = 0
	
	if AdventureState.predicted_cards.is_empty():
		lock_effects()
	
	for desc in effect_descs:
		
		var card1: Card
		var card2: Card
		var key = AdventureState.path_effects[keyno]
		var basetext = AdventureState.intermission_effect_dict[key][infolevel]
		var affected_card_count: int = AdventureState.intermission_effect_dict[key][-1]
			
		var desctext: String = basetext
		match affected_card_count:
			
			0:
				AdventureState.effects_and_cards[key] = []
				
				if "Double" in basetext:
					var base1: String = AdventureState.intermission_effect_dict[AdventureState.predicted_effects[0][0]][2]
					var base2: String = AdventureState.intermission_effect_dict[AdventureState.predicted_effects[1][0]][2]
					var desc1: String
					var desc2: String
					var card3: Card
					var card4: Card
					
					var affected_card_count1 = AdventureState.intermission_effect_dict[AdventureState.predicted_effects[0][0]][-1]
					match affected_card_count1:
						0:
							desc1 = base1
						1:
							
							card1 = AdventureState.predicted_cards[cardno]
							#AdventureState.effects_and_cards[key].append(card1)
							if card1:
								desc1 = base1 % card1.print_data()
							
						2:
							card1 = AdventureState.predicted_cards[cardno]
							card2 = AdventureState.predicted_cards[cardno+1]
							#AdventureState.effects_and_cards[key].append(card1)
							#AdventureState.effects_and_cards[key].append(card2)
							if card1 and card2:
								desc1 = base1 % [card1.print_data(), card2.print_data()]
								
					cardno += affected_card_count1
					
					var affected_card_count2 = AdventureState.intermission_effect_dict[AdventureState.predicted_effects[1][0]][-1]
					match affected_card_count2:
						0:
							desc2 = base2
						1:
							card3 = AdventureState.predicted_cards[cardno]
							#AdventureState.effects_and_cards[key].append(card3)
							
							if infolevel == 2 and card3:
								desc2 = base2 % card3.print_data()
						2:
							card3 = AdventureState.predicted_cards[cardno]
							card4 = AdventureState.predicted_cards[cardno+1]
							#AdventureState.effects_and_cards[key].append(card3)
							#AdventureState.effects_and_cards[key].append(card4)
							
							if infolevel == 2 and card3 and card4:
								desc2 = base2 % [card3.print_data(), card4.print_data()]
								
					cardno += affected_card_count2
					
					desctext = basetext % [desc1, desc2]
			
			1:
				card1 = AdventureState.predicted_cards[cardno]
				AdventureState.effects_and_cards[key] = [card1]
				
				if infolevel == 2 and card1:
					desctext = basetext % card1.print_data()
				
			2:
				card1 = AdventureState.predicted_cards[cardno]
				card2 = AdventureState.predicted_cards[cardno+1]
				AdventureState.effects_and_cards[key] = [card1, card2]
				
				if infolevel == 2 and card1 and card2:
					desctext = basetext % [card1.print_data(), card2.print_data()]
		
		cardno += affected_card_count
		desc.text = desctext
		keyno += 1
	
	for card: Card in AdventureState.predicted_cards:
		if card:
			print(card.print_data())
	copy_card(AdventureState.last_played_card, last_played_card)
	copy_card(AdventureState.revealed_card, revealed_card)
	
	Player.update_health.emit()
	Player.update_maxhealth.emit()
	
	left_title_end_high.text = highbase % str(last_played_card.card_data.value)
	right_title_end_high.text = highbase % str(last_played_card.card_data.value)
	left_title_end_low.text = lowbase % str(last_played_card.card_data.value)
	right_title_end_low.text = lowbase % str(last_played_card.card_data.value)
	
	match AdventureState.chosen_path:
		
		AdventureState.paths.NONE: 
			update_highlights([])
			left_button.disabled = false
			right_button.disabled = false
			revealed_card.find_child("Graphics").texture = load("res://resources/art/cards/card_back.png")
			revealed_card.find_child("Powerup1").visible = false
			revealed_card.find_child("Powerup2").visible = false
			revealed_card.find_child("ValueLabel").visible = false
			instructions_label.text = instructions1base % [
				#last_played_card.card_data.value,
				#last_played_card.card_data.value,
				int(AdventureState.difficulty_level),
				int(AdventureState.difficulty_level + 12)]
				
		AdventureState.paths.LEFT:
			var arearray = []
			if revealed_card.card_data.value >= last_played_card.card_data.value:
				arearray.append(areas[0])
			if revealed_card.card_data.value <= last_played_card.card_data.value:
				arearray.append(areas[1])
			update_highlights(arearray)
			left_button.disabled = true
			right_button.disabled = true
			instructions_label.text = instructions2
			
		AdventureState.paths.RIGHT:
			var arearray = []
			if revealed_card.card_data.value >= last_played_card.card_data.value:
				arearray.append(areas[2])
			if revealed_card.card_data.value <= last_played_card.card_data.value:
				arearray.append(areas[3])
			update_highlights(arearray)
			left_button.disabled = true
			right_button.disabled = true
			instructions_label.text = instructions2


func update_highlights(arearray):
	
	for a: Panel in areas:
		if a in arearray:
			var highlight: StyleBox 
			
			# HIGH 
			if a == areas[0] or a == areas[2]:
				highlight = stylebox_highlight_high
			
			# LOW
			else:
				highlight = stylebox_highlight_low
			
			a.add_theme_stylebox_override("panel",highlight)
		else:
			a.remove_theme_stylebox_override("panel")


func copy_card(copyfrom, copyto):
	var i = 0
	copyto.card_data = copyfrom.card_data
	
	for child in copyto.get_children():
		
		if child.is_class("Sprite2D"):
			child.texture = copyfrom.get_child(i).texture
			child.visible = true
			
		elif child.is_class("Label"):
			child.text = copyfrom.get_child(i).text
			child.visible = true
			
			match copyto.card_data.suit:
				"diamonds","hearts":
					child.modulate = Color(1, 0, 0)
				"spades","clubs":
					child.modulate = Color(0, 0, 0)
		i += 1


func reveal_card():
	copy_card(AdventureState.revealed_card, revealed_card)
	show_results()


func show_results():
	left_button.disabled = true
	right_button.disabled = true
	instructions_label.text = instructions2
	resolve_effects()


func resolve_effects():
	var happening_effects: Array
	var arearray = []
	match AdventureState.chosen_path:
		
		AdventureState.paths.LEFT:
			if revealed_card.card_data.value >= last_played_card.card_data.value:
				happening_effects.append(AdventureState.path_effects[0])
				arearray.append(areas[0])
			if revealed_card.card_data.value <= last_played_card.card_data.value:
				happening_effects.append(AdventureState.path_effects[1])
				arearray.append(areas[1])
			
		AdventureState.paths.RIGHT:
			if revealed_card.card_data.value >= last_played_card.card_data.value:
				happening_effects.append(AdventureState.path_effects[2])
				arearray.append(areas[2])
			if revealed_card.card_data.value <= last_played_card.card_data.value:
				happening_effects.append(AdventureState.path_effects[3])
				arearray.append(areas[3])
				
	update_highlights(arearray)
	
	for ef in happening_effects:
		
		if ef == "2random":
			var effect1 = AdventureState.predicted_effects[0]
			var effect2 = AdventureState.predicted_effects[1]
			var card1: Card
			var card2: Card
			
			if len(effect1) > 1:
				card1 = effect1[1]
				
				if len(effect1) > 2:
					card2 = effect1[2]
					
					resolve_single_effect(effect1[0], card1, card2)
				else: resolve_single_effect(effect1[0], card1)
			else: resolve_single_effect(effect1[0])
				
			if len(effect2) > 1:
				card1 = effect2[1]
				if len(effect2) > 2:
					card2 = effect2[2]
					
					resolve_single_effect(effect2[0], card1, card2)
				else: resolve_single_effect(effect2[0], card1)
			else: resolve_single_effect(effect2[0])
		
		else:
			match len(AdventureState.effects_and_cards[ef]):
				0:
					resolve_single_effect(ef)
				1:
					var card1: Card = AdventureState.effects_and_cards[ef][0]
					resolve_single_effect(ef, card1)
				2:
					var card1: Card = AdventureState.effects_and_cards[ef][0]
					var card2: Card = AdventureState.effects_and_cards[ef][1]
					resolve_single_effect(ef, card1, card2)


func lock_effects():
	var effects: Array
	for ef in AdventureState.path_effects:
		effects.append(ef)
	
	for ef in effects:
		lock_single_effect(ef)


func lock_single_effect(effect, return_cards = false):
	print("Locking effect: ",effect)
	var enemy_suits: Array = ["spades","clubs"]
	var cards_to_powerup: Array = []
	var returnarray = []

	match effect:
		"+1maxhp","+2maxhp","+3maxhp":
			return_cards = false
		"pwr1wep":
			cards_to_powerup.append(AdventureState.pick_card_by_suit("diamonds"))
		"pwr2wep":
			cards_to_powerup.append(AdventureState.pick_card_by_suit("diamonds","diamonds"))
		"pwr1pot":
			cards_to_powerup.append(AdventureState.pick_card_by_suit("hearts"))
		"pwr2pot":
			cards_to_powerup.append(AdventureState.pick_card_by_suit("hearts","hearts"))
		"pwr1ene":
			var suit = enemy_suits.pick_random()
			cards_to_powerup.append(AdventureState.pick_card_by_suit(suit))
		"pwr2ene":
			var suit1 = enemy_suits.pick_random()
			var suit2 = enemy_suits.pick_random()
			cards_to_powerup.append(AdventureState.pick_card_by_suit(suit1, suit2))
		"pwr1w1p":
			cards_to_powerup.append(AdventureState.pick_card_by_suit("diamonds","hearts"))
		"pwr1w1e":
			var suit2 = enemy_suits.pick_random()
			cards_to_powerup.append(AdventureState.pick_card_by_suit("diamonds", suit2))
		"pwr1p1e":
			var suit2 = enemy_suits.pick_random()
			cards_to_powerup.append(AdventureState.pick_card_by_suit("hearts", suit2))
		"2random":
			print("Double effect! Locking 2 new effects")
			AdventureState.predicted_effects.clear()
			var effect1: String = "2random"
			var effect2: String = "2random"
			while effect1 == "2random" or effect2 == "2random" or effect2 == effect1:
				effect1 = AdventureState.intermission_effect_dict.keys().pick_random()
				effect2 = AdventureState.intermission_effect_dict.keys().pick_random()
			
			AdventureState.predicted_effects.append([effect1])
			AdventureState.predicted_effects.append([effect2])
			
			var cards1 = lock_single_effect(effect1, true)
			var cards2 = lock_single_effect(effect2, true)
			
			if cards1:
				for c in cards1:
					AdventureState.predicted_effects[0].append(c)
			if cards2:
				for c in cards2:
					AdventureState.predicted_effects[1].append(c)
	
	for ar in cards_to_powerup:
		for card in ar:
			AdventureState.predicted_cards.append(card)
			
	if return_cards:
		for ar in cards_to_powerup:
			for card in ar:
				returnarray.append(card)
		return returnarray


func resolve_single_effect(effect, card1: Card = null, card2: Card = null):
	
	print("RESOLVING EFFECT: ",effect)
	match effect:
		"+1maxhp":
			Player.max_hp += 1
			Player.hp += 1
		"+2maxhp":
			Player.max_hp += 2
			Player.hp += 2
		"+3maxhp":
			Player.max_hp += 3
			Player.hp += 3
		"pwr1wep","pwr1pot","pwr1ene":
			card1.card_data.add_random_powerup()
		"pwr2wep", "pwr2pot", "pwr2ene", "pwr1w1p", "pwr1w1e", "pwr1p1e":
			card1.card_data.add_random_powerup()
			card2.card_data.add_random_powerup()
		#"armrget":"Gain or replace a random armor",
		#"itemget":"Gain or replace a random item",
		#"aritget":"Gain or replace a random armor and item",
		#"armrwep":"Gain an armor and bless 1 weapon"
		#"armrpot":"Gain an armor and bless 1 potion"
		#"armrene":"Gain an armor and mutate 1 enemy"
		#"itemwep":"Gain an item and bless 1 weapon"
		#"itempot":"Gain an item and bless 1 potion"
		#"itemene":"Gain an item and mutate 1 enemy"


func _input(_event: InputEvent) -> void:
	if visible and (Input.is_action_just_pressed("play_slot_a")) and AdventureState.chosen_path == AdventureState.paths.NONE:
		_on_left_button_pressed()
	elif visible and (Input.is_action_just_pressed("play_slot_d")) and AdventureState.chosen_path == AdventureState.paths.NONE:
		_on_right_button_pressed()
	
	elif visible and (Input.is_action_just_pressed("flee") or Input.is_action_just_pressed("select")):
		match AdventureState.chosen_path: 
			AdventureState.paths.LEFT, AdventureState.paths.RIGHT:
				AdventureState.current_scene_name = AdventureState.scene_names.LEVEL
				get_tree().change_scene_to_file("res://scenes/level.tscn")


func _on_left_button_pressed() -> void:
	AdventureState.chosen_path = AdventureState.paths.LEFT
	reveal_card()


func _on_right_button_pressed() -> void:
	AdventureState.chosen_path = AdventureState.paths.RIGHT
	reveal_card()


func _on_settings_menu_button_pressed() -> void:
	gui.toggle_settings_menu()
