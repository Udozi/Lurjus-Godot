extends Node2D

@export var events: Events
@export var room: Room
@export var drink_rule_tscn: PackedScene = preload("uid://f06tv6fp21cv")

var level_clear_screen: PanelContainer
var board: CanvasLayer
var draw_pile: DrawPile
var discard_pile: DiscardPile
var dialogue
var dialoguecomic
var dialogue_text: String
var custom_file = "res://resources/art/gameui/custom/%s"
var background: Sprite2D
var foreground: Sprite2D
var lightswitch: Button
var shadow: Sprite2D

func _ready():
	
	GameState.ingame = true
	Navigation.menu_name = "N/A"
	
	GUI.layer = 1
	board = $BoardUI
	dialogue = $BoardUI/DialogueBox
	dialoguecomic = $BoardUI/DialogueBox/HBoxContainer/Comic
	lightswitch = $BoardUI/DialogueBox/HBoxContainer/Lightswitch
	background = $Background
	foreground = $BoardUI/Foreground
	shadow = $BoardUI/Shadow
	room.bubble = $BoardUI/Bubble
	var advance: bool = true
	level_clear_screen = $BoardUI/LevelClearPopup
	level_clear_screen.visible = false
	discard_pile = $BoardUI/DiscardPile

	# Only the top card of a pile will be selected
	get_viewport().physics_object_picking_sort = true
	get_viewport().physics_object_picking_first_only = true
	
	foreground.visible = false
	
	if GameState.game_mode == GameState.game_modes.QUICKGAME:
		
		background.texture = load("res://resources/art/bg/adventure_bg.png")
		foreground.visible = true
		foreground.texture = load("res://resources/art/bg/adventure_foreground.png")
		
		if GameState.drinking_rules:
			#background.texture = load("res://resources/art/bg/drinkinggame_bg.png")
			var drink_popup = drink_rule_tscn.instantiate()
			board.add_child(drink_popup)
		#else:
		#	background.texture = load("res://resources/art/bg/quickgame_bg.png")
		draw_pile = events.start_game()
	
	elif GameState.game_mode == GameState.game_modes.CUSTOMGAME:
		background.texture = load("res://resources/art/bg/tutorial-bg.png")
		foreground.visible = true
		foreground.texture = load("res://resources/art/bg/tutorial-fg.png")
		draw_pile = events.start_custom_game()
		$DialogueHandler.create_dialogue()
		
	elif GameState.game_mode == GameState.game_modes.ADVENTURE:
		background.texture = load("res://resources/art/bg/adventure_bg.png")
		foreground.visible = true
		foreground.texture = load("res://resources/art/bg/adventure_foreground.png")
		
		if AdventureState.stored_hp <= 0:
			AdventureState.reset()
		
		if AdventureState.round_cards.is_empty():
			if AdventureState.round_number > 1:
				draw_pile = events.next_level()
			else:
				draw_pile = events.start_game()
			
			# Resume an ongoing round
		else:
			advance = false
			Player.hp = AdventureState.stored_hp
			Player.max_hp = AdventureState.stored_maxhp
			draw_pile = events.resume_level()
			draw_pile.cards.clear()
			Player.weapon.cards.clear()
			
			for slot in room.get_children():
				room.remove_child(slot)
			
			for slot in AdventureState.room_slots:
				room.add_child(slot)
			
			room.update_slot_dict()
			var slot_coordinates = room.slot_coordinates
			
			for slot in room.room_slots:
				if slot.card != null:
					slot.card = AdventureState.round_cards.pop_back()
					slot.card.card_data.send_to(GameState.Location.ROOM)
					slot.card.update_position(slot_coordinates[slot])
					room.connect_card_signals(slot.card)
					slot.card.enable()
					
					if !slot.card.get_parent():
						draw_pile.add_child(slot.card)
			
			for card in AdventureState.round_cards:
				draw_pile.cards.append(card)
				if !card.try_escape.is_connected(room._on_try_escape):
					card.try_escape.connect(room._on_try_escape)
					card.enable()
				
				match card.card_data.location:
					GameState.Location.DISCARD_PILE:
						card.discard()
						draw_pile.cards.erase(card)
						discard_pile.cards.append(card)
					
					GameState.Location.WEAPON:
						draw_pile.cards.erase(card)
						Player.weapon.cards.append(card)
				
				if !card.get_parent():
					draw_pile.add_child(card)
					
				Player.can_escape = AdventureState.player_could_escape
			
		var text_format = "Round: %s   Card range: %s...%s "
		var range_high = int(AdventureState.difficulty_level) + 13
		var range_low = int(AdventureState.difficulty_level) + 1
		$"BoardUI/LevelInfo".text = text_format % [AdventureState.round_number, range_low, range_high]
		
		if len(AdventureState.stored_weapon.cards) > 0:
			for i in AdventureState.stored_weapon.cards:
				for card in draw_pile.cards:
					if card == i:
						room.connect_card_signals(card)
						card.card_data.send_to(GameState.Location.WEAPON)
						card.update_position(card.card_data.check_new_coordinates())
						card.card_data.skip_animation = false
						draw_pile.cards.erase(card)
						Player.weapon.cards.append(card)
						card.card_ui.update_graphics()
			Player.uses_weapon = true
	
	room.draw_pile = draw_pile
	room.discard_pile = discard_pile
	board.add_child(draw_pile)
	
	if Player.uses_weapon:
		var i = 0
		
		for card in Player.weapon.cards:
			
			if i < 1:
				card.update_position(CoordinatesList.WEAPON_BASE_POS)
			else:
				card.update_position(CoordinatesList.WEAPON_ENEMY_POS)
			
			Player.weapon.cards[i].z_index = -40 + i
			i += 1
	
	Player.update_maxhealth.emit()
	Player.update_character.emit()
	
	if advance:
		room.advance()
	
	room.next_dialogue.connect(next_dialogue)
	GameState.level_clear.connect(_on_level_clear)
	room.show_dialogue.connect(update_dialogue)
	room.hide_dialogue.connect(hide_dialogue)

	if lightswitch:
		lightswitch.mouseon.connect(show_shadow)
		lightswitch.mouseoff.connect(hide_shadow)
	
	for card in draw_pile.cards:
		
		if card.tween: card.prevent_tween()
		card.card_ui.update_graphics()
		card.form_as_deck(draw_pile.cards.find(card))


func next_dialogue():
	$DialogueHandler.row_number += 1
	var row: String = $DialogueHandler.give_row()
	var splitrow = row.split("/")
	dialogue_text = splitrow[0]

	if len(splitrow) > 1:
		var allow_escape = splitrow[1]

		match allow_escape:
			"false":
				room.allow_escape = false
			"true":
				room.allow_escape = true
		
		var image_name = splitrow[2]
		dialogue.visible = true
		dialoguecomic.visible = true
		if image_name != "": dialoguecomic.texture = load(custom_file % image_name)
		
		if allow_escape == "false": Player.can_escape = false
		elif allow_escape == "true": Player.can_escape = true


func update_dialogue(str1: String, str2: String = "", str3: String = "", str4: String = "",
					 img1: Sprite2D = null, img2: Sprite2D = null):
	
	dialogue.visible = true
	var label1: Label = $BoardUI/DialogueBox/GridContainer/Dialogue1
	var label2: Label = $BoardUI/DialogueBox/GridContainer/Dialogue2
	var basetext1: String 
	var basetext2: String
	var image1: TextureRect = $BoardUI/DialogueBox/GridContainer/Image1
	var image2: TextureRect = $BoardUI/DialogueBox/GridContainer/Image2
	
	if str2 != "" and img1:
		image1.visible = true
		label1.visible = true
		basetext1 = "%s — %s"
		label1.text = basetext1 % [str1.to_upper(), str2]
		image1.texture = img1.texture
		
		if str3 != "" and str4 != "" and img2:
			image2.visible = true
			label2.visible = true
			basetext2 = "%s — %s"
			label2.text = basetext2 % [str3.to_upper(), str4]
			image2.texture = img2.texture
			
		else:
			image2.visible = false
			label2.visible = false

	elif str1 != "":
		label1.text = str1
		image1.visible = true
		label1.visible = true
		image2.visible = false
		label2.visible = false
		
	else: 
		label1.text = ""
		label2.text = ""
		image1.texture = null
		image2.texture = null
		image1.visible = false
		label1.visible = false
		image2.visible = false
		label2.visible = false
		
		hide_dialogue()


func hide_dialogue():
	if GameState.game_mode != GameState.game_modes.CUSTOMGAME:
		dialogue.visible = false


func _on_level_clear() -> void:
	
	var revealed_card: Card
	
	revealed_card = pick_random_discarded()
	AdventureState.copy_revealed_card(revealed_card)
	AdventureState.prepare_next_level()
	AdventureState.chosen_path = AdventureState.paths.NONE
	AdventureState.current_scene_name = AdventureState.scene_names.INTERMISSION
	
	var i = 0
	while i < len(AdventureState.path_effects):
		AdventureState.path_effects[i] = "%s"
		var rolled_effect: String = AdventureState.intermission_effect_dict.keys().pick_random()
		
		if rolled_effect not in AdventureState.path_effects:
		
			AdventureState.path_effects[i] = AdventureState.path_effects[i] % rolled_effect
			i += 1
			
	show_level_clear_screen()


func show_level_clear_screen():

	level_clear_screen.result = GameState.give_clear_condition()
	level_clear_screen.show_screen()


func show_shadow():
	
	room.show_bubble(null, dialogue_text)
	
	var i: int = $DialogueHandler.row_number
	if i < 6:
		shadow.show_shadow(i)
	else:
		shadow.show_shadow(6)


func hide_shadow():
	shadow.visible = false
	room.hide_bubble()


func pick_random_discarded():
	var card = discard_pile.cards.pick_random()
	return card


func handle_inputs(_input: Input):
	
	if Input.is_action_just_pressed("new_game"):
		GameState.game_mode = GameState.game_modes.QUICKGAME
		get_tree().change_scene_to_file("res://scenes/level.tscn")
		
	elif Input.is_action_just_pressed("custom_game"):
		GameState.game_mode = GameState.game_modes.CUSTOMGAME
		get_tree().change_scene_to_file("res://scenes/level.tscn")
		
	elif Input.is_action_just_pressed("new_adventure"):
		GameState.game_mode = GameState.game_modes.ADVENTURE
		AdventureState.reset()
		get_tree().change_scene_to_file("res://scenes/level.tscn")
		
	elif not GameState.game_is_over:
		if Input.is_action_just_pressed("play_slot_w"):
			var card: Card = room.room_slots[0].card
			if card and card.is_enabled(): card.play()
			
		elif Input.is_action_just_pressed("play_slot_a"):
			var card: Card = room.room_slots[1].card
			if card and card.is_enabled(): card.play()
			
		elif Input.is_action_just_pressed("play_slot_s"):
			var card: Card = room.room_slots[2].card
			if card and card.is_enabled(): card.play()
			
		elif Input.is_action_just_pressed("play_slot_d"):
			var card: Card = room.room_slots[3].card
			if card and card.is_enabled(): card.play()
			
		elif Input.is_action_just_pressed("flee") and GameState.draw_pile_size > 0:
			room._on_try_escape()
			
		elif Input.is_action_just_pressed("toggle_weapon") and is_instance_valid(Player.weapon) and len(Player.weapon.cards) > 0:
			Player.uses_weapon = !Player.uses_weapon
			Player.update_weapon_alpha()
			
		elif Input.is_action_just_pressed("discard_draw_pile"):
			room.advance()
			for i in range(len(room.draw_pile.cards)):
				if !room.draw_pile.cards[0].move_to_discard.is_connected(room._on_discard):
					room.draw_pile.cards[0].move_to_discard.connect(room._on_discard)
				room.draw_pile.cards[0].card_data.skip_animation = false
				room.draw_pile.cards[0].discard()
				
		elif Input.is_action_just_pressed("charge"):
			
			if !Player.charge and room.all_cards_enabled():
				Player.charge = true
				room.play_random()


func _on_settings_menu_button_pressed() -> void:
	GUI.toggle_settings_menu()
	

func _process(_delta: float) -> void:
	
	if Input.is_anything_pressed():
		var action = Input
		handle_inputs(action)
