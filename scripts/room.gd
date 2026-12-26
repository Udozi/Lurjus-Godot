class_name Room
extends Node2D

signal increase_drink_counter
signal change_menu
signal show_dialogue
signal next_dialogue
signal hide_dialogue

@export var slot_w: Slot
@export var slot_a: Slot
@export var slot_s: Slot
@export var slot_d: Slot

var bubble: Bubble
var allow_escape: bool = true
var taunting_enemies: int = 0
var rallying_enemies: int = 0
var draw_pile: DrawPile 
var discard_pile: DiscardPile

@onready var room_slots: Array[Slot] = [slot_w, slot_a, slot_s, slot_d]

@onready var slot_coordinates= {
	slot_w : CoordinatesList.ROOM_SLOTW_POS,
	slot_a : CoordinatesList.ROOM_SLOTA_POS,
	slot_s : CoordinatesList.ROOM_SLOTS_POS,
	slot_d : CoordinatesList.ROOM_SLOTD_POS
}


func update_slot_dict():
	slot_w = get_child(0)
	slot_a = get_child(1)
	slot_s = get_child(2)
	slot_d = get_child(3)
	
	room_slots = [slot_w, slot_a, slot_s, slot_d]
	
	slot_coordinates = {
	slot_w : CoordinatesList.ROOM_SLOTW_POS,
	slot_a : CoordinatesList.ROOM_SLOTA_POS,
	slot_s : CoordinatesList.ROOM_SLOTS_POS,
	slot_d : CoordinatesList.ROOM_SLOTD_POS
}


func update_card_indices():
	for card in draw_pile.cards:
		if card and !card.is_menu_card() and card.card_data.suit != "dummy":
			var index = draw_pile.cards.find(card)
			card.z_index = 50 + index
			card.form_as_deck(index, true)


func advance():
	# Draw cards from the draw pile into the room
	var top_card: Card
	
	update_slot_dict()
	update_card_indices()
	
	if draw_pile and !GameState.game_is_over:
		for slot in room_slots:
		
			if len(draw_pile.cards) > 0:
				top_card = draw_pile.cards[-1]
				top_card.update_graphics()
				
				if top_card.card_data.suit == "dummy":

					for card in draw_pile.cards:
						if card.card_data.suit != "dummy":
							card.update_position(card.target_position)
							draw_pile.cards.erase(card)
							draw_pile.cards.push_back(card)
							top_card = card
				
				if !slot.card and top_card.card_data.suit != "dummy":
					slot.card = draw_pile.cards.pop_back()
					slot.card.card_data.send_to(GameState.Location.ROOM)
					slot.card.card_data.skip_animation = false
					slot.card.update_position(slot_coordinates[slot])
					slot.card.disable()
					
					var wait_time: float = 1.0 / (Settings.animation_speed * 2)
					await get_tree().create_timer(wait_time).timeout
				
					if slot.card and not slot.card.card_played.is_connected(_on_card_played):
						slot.card.card_played.connect(_on_card_played)
		
		Player.can_heal = true
		Player.play_sound("advance")
		GameState.draw_pile_size = len(draw_pile.cards)
		
		if GameState.game_mode == GameState.game_modes.CUSTOMGAME:
			next_dialogue.emit()
		
		elif GameState.game_mode == GameState.game_modes.ADVENTURE:
			AdventureState.save_round_cards()
				
		for slot in room_slots:
			if slot.card:
				slot.card.enable()
				connect_card_signals(slot.card)
				
		for card in draw_pile.cards:
			card.enable()
			if not card.try_escape.is_connected(_on_try_escape):
				card.try_escape.connect(_on_try_escape)
				
		if Player.charge:
			play_random()


func all_cards_enabled():
	var allenabled = true
	
	for slot in room_slots:
		if slot.card and !slot.card.is_enabled():
			allenabled = false
			
	return allenabled


func balance_next_room():
	
	# Escaping from a room full of enemies guarantees at least one weapon or potion in the next room
	# if any in deck
	if GameState.game_mode != GameState.game_modes.CUSTOMGAME:
		var reds_found: bool = false

		for card in draw_pile.cards:
			if !reds_found and (card.card_data.suit == "hearts" or card.card_data.suit == "diamonds"):
				reds_found = true
				
				draw_pile.cards.pop_at(draw_pile.cards.find(card))
				draw_pile.cards.append(card)


func connect_card_signals(card: Card):
	
	if not card.effects.is_connected(resolve_effects):
		card.effects.connect(resolve_effects)
	if not card.mouseover.is_connected(show_bubble):
		card.mouseover.connect(show_bubble)
	if not card.mouseoff.is_connected(hide_bubble):
		card.mouseoff.connect(hide_bubble)
	if not card.move_to_discard.is_connected(_on_discard):
		card.move_to_discard.connect(_on_discard)
	if not card.card_played.is_connected(_on_card_played):
		card.card_played.connect(_on_card_played)


func count_cards():
	var cards_and_enemies_left : Array[int] = [] 
	var cards_left: int = 0
	var enemies_left: int = 0
	
	for slot in room_slots:
		if slot.card:
			cards_left += 1
			if slot.card.card_data.suit == "spades" or slot.card.card_data.suit == "clubs":
				enemies_left += 1
	
	cards_and_enemies_left.append(cards_left)
	cards_and_enemies_left.append(enemies_left)
	return cards_and_enemies_left


func _on_discard(card):
	draw_pile.cards.erase(card)
	discard_pile.cards.append(card)


func powerup_check():
	pass


func resolve_effects(card: Card, preview = false): # Resolve a card's effects when played
	if !card: return
	
	var card_data = card.card_data
	var suit = card_data.suit
	var value = card_data.value
	var weapon_power: int = 0
	var weapon_durability: int = 2^32
	var current_weapon_card: Card
	
	var action: String = "enemy defeated" # string to return
	
	if is_instance_valid(Player.weapon):
		
		var current_weapon_length: int = len(Player.weapon.cards)
		if current_weapon_length > 0:
			current_weapon_card = Player.weapon.cards[0]
			weapon_power = Player.weapon.cards[0].card_data.value
		if current_weapon_length > 1:
			weapon_durability = Player.weapon.cards[-1].card_data.value
	
	match suit:
		"spades","clubs":
			
			var damage = 0
			var heal = 0
			if Player.uses_weapon:
				
				if weapon_durability > value:
					damage = max(value - weapon_power,0)
					card.destination = GameState.Location.WEAPON
					action = "weapon used"
					
					if current_weapon_card.card_data.has_powerup("lifesteal"):
						heal = 1
					
				else:
					damage = value
					card.destination = GameState.Location.DISCARD_PILE
					action = "weapon broke"
					
				if !preview:
					if damage > 0:
						Player.play_sound("armed")
					else:
						Player.play_sound("armed_nodamage")
					
			else:
				if !preview:
					Player.play_sound("unarmed")
				damage = value
				card.destination = GameState.Location.DISCARD_PILE
			
			if preview:
				return heal - damage
				
			else:
				Player.take_damage(damage)
				Player.heal(max(0, min(Player.max_hp - Player.hp, heal)))
				
				if card_data.has_powerup("withering") and damage > 0:
					Player.max_hp -= 1 
				
				if GameState.drinking_rules:
					calculate_drink_rule(card_data)
	
		"hearts":
			if preview:
				if Player.can_heal or card_data.has_powerup("delicious"):
					if card_data.has_powerup("overhealing"):
						return value # When overhealing is allowed
					return max(0, min(Player.max_hp - Player.hp, value)) # When caps at max health
				else:
					return 0
			
			else:
				if GameState.drinking_rules:
					calculate_drink_rule(card_data)
				
				if Player.can_heal or card_data.has_powerup("delicious"):
					
					if card_data.has_powerup("overhealing"):
						Player.heal(value) # When overhealing is allowed
					
					else: 
						# When caps at max health, and healing is never negative
						Player.heal(max(0, min(Player.max_hp - Player.hp, value))) 
					
					if !card_data.has_powerup("delicious"):
						Player.can_heal = false
				else:
					Player.heal(0)
				
				if card_data.has_powerup("repairing") and len(Player.weapon.cards) > 1:
					Player.weapon.cards[-1].card_data.value += value
				
				card.destination = GameState.Location.DISCARD_PILE
				action = "healed"
	
		_:
			# Playing a Diamonds card
			if preview:
				return
			
			else:
				if GameState.drinking_rules:
					calculate_drink_rule(card_data)
				
				card.destination = GameState.Location.WEAPON
				action = "weapon equipped"
	
	if !preview:
		if GameState.game_mode == GameState.game_modes.ADVENTURE:
			AdventureState.copy_last_played_card(card)
		
		match action:
			"weapon equipped":
				Player.equip_new_weapon(card)
			
			"weapon used":
				Player.weapon.cards.append(card)
				
				if current_weapon_card.card_data.has_powerup("mending"):
					Player.weapon.cards[-1].card_data.value += 1
					
				if current_weapon_card.card_data.has_powerup("ravenous"):
					Player.weapon.cards[0].card_data.value += 3
				
			"weapon broke":
				Player.discard_weapon()


func _on_card_played(card: Card):
	
	hide_bubble()
	
	if card.is_menu_card():
		Player.play_sound("menu")
		flee(0, card.card_data.menu_function)
		
	var slot: Slot
	
	for roomslot in room_slots:
		if roomslot.has_the_card(card):
			slot = roomslot
	
	if slot:
		slot.card = null
		var cards_and_enemies_left: Array[int] = count_cards()
		var cards_left: int = cards_and_enemies_left[0]
	
		if Player.hp <= 0: 
			
			GameState.end_round()
			Player.update_character.emit()
		
		elif cards_left < 2:
			Player.can_escape = allow_escape
		
			if cards_left == 0:
				if draw_pile and len(draw_pile.cards) > 0:
					advance()
					
				else:
					GameState.end_round()
		
		else: 
			Player.can_escape = false


func _on_try_escape():
	if Player.can_escape:
		
		var cards_and_enemies_left: Array[int] = count_cards()
		var cards_left: int = cards_and_enemies_left[0]
		var enemies_left: int = cards_and_enemies_left[1]
		
		if cards_left < 2:
			advance()
			
		elif room_slots[0].card and room_slots[0].card.is_menu_card():
			flee(0,"cancel")
			
		else:
			flee(enemies_left)


func flee(enemy_count: int, menu_function = ""):
	
	Player.play_sound("escape")
	var returning_cards: Array[Card]
	
	for slot in room_slots:
		
		var card = slot.card
		
		if card:
			
			if card.card_data.has_powerup("stealing"):
				steal_reds()
		
			if !card.card_data.has_powerup("stalking"):
				card.disable()
				returning_cards.append(card)
				card.card_data.send_to(GameState.Location.DRAW_PILE)
				card.update_position(card.card_data.check_new_coordinates())
				card.z_index = 0
				slot.card = null
		
		elif !card:
			slot.card = null
		
		var wait_time: float = 1.0 / (Settings.animation_speed * 2)
		if get_tree():
			await get_tree().create_timer(wait_time).timeout
		
	returning_cards.shuffle()
	
	for card in returning_cards:
		draw_pile.cards.push_front(card)
	
	if menu_function:
		
		resolve_menu_command(menu_function)
	
	# To fix top card collision after fleeing
	for card in draw_pile.cards:
		card.z_index = draw_pile.cards.find(card)
	
	if !menu_function:
		if enemy_count == len(room_slots):
			balance_next_room()
		
		advance()
		Player.can_escape = false


func play_random():
	var card_played = false
	
	while !card_played:
		var rand = randi_range(0,len(room_slots) - 1)
		if room_slots[rand].card: 
			room_slots[rand].card.play()
			
			card_played = true
			
			for slot in room_slots:
				if slot.card:
					slot.card.discard()
					slot.card = null
	
	if len(draw_pile.cards) > 0:
		advance()
		
	else:
		if count_cards()[0] == 0:
			GameState.end_round()


func steal_reds():

	var stolen_cards: Array
	stolen_cards = pick_card_by_suit("diamonds","hearts")
	
	for card: Card in stolen_cards:
		if card:
			card.card_data.skip_animation = false
			card.discard()
			draw_pile.cards.erase(card)
			discard_pile.cards.append(card)
			card.update_position(card.card_data.check_new_coordinates())


func pick_card_by_suit(suit1: String, suit2: String):
	var chosen_card1: Card = null
	var chosen_card2: Card = null
	var i = 0
	var done: bool = false
	
	while !done and i < len(draw_pile.cards):
		var card_candidate: Card = draw_pile.cards[i]
		
		if suit2 == "" or !chosen_card1:
			if card_candidate.card_data.suit == suit1 and (len(card_candidate.card_data.powerups)) < 2:
				chosen_card1 = draw_pile.cards[i]
				if suit2 == "":
					done = true
		
		elif suit2 != "":
			if card_candidate.card_data.suit == suit2 and (len(card_candidate.card_data.powerups)) < 2 and card_candidate != chosen_card1:
				chosen_card2 = draw_pile.cards[i]
				done = true
		i += 1
		
	var returnarray = [chosen_card1, chosen_card2]
	if suit2 != "":
		return returnarray
	
	return chosen_card1


func resolve_menu_command(menu_function):

	match menu_function:
		
		# Lower menu
		"quickgame","extras","adventure":
			Navigation.go_to_menu(menu_function)
		
		"new adventure", "continue", "normal mode", "drinking game", "tutorial":
			Navigation.go_to_menu(menu_function)
			var confirm_text = Navigation.menu_confirms[Navigation.menu_name]
			GUI.confirm_menu.show_menu(confirm_text)

		# Upper menu
		_:  
			if Navigation.menu_name == "main" and menu_function == "cancel":
				var confirm_text = Navigation.menu_confirms["exit"]
				GUI.confirm_menu.show_menu(confirm_text)
				return 
			
			Navigation.get_upper_menu()
			
			var upper_menu_card: Card = discard_pile.cards.pop_back()
			
			if menu_function != "cancel":
				upper_menu_card = discard_pile.cards.pop_back()
			
			if upper_menu_card:
				draw_pile.cards.append(upper_menu_card)
				upper_menu_card.update_position(CoordinatesList.DRAW_PILE_POS)
				Navigation.go_to_menu(Navigation.menu_name)
			
			else:
				Navigation.go_to_menu("main")
	
	# Change to lower or upper menu
	change_menu.emit()


func calculate_drink_rule(cd: CardData):
	var sips: int = 0
	var game_lost: bool = false
	
	match cd.suit:
		"hearts": # 1 sip for each wasted HP
			if Player.can_heal:
				sips = max(Player.hp + cd.value - Player.max_hp, 0)
			else:
				sips = cd.value
		"diamonds": # Sips equal to unused discarded weapon's value
			if len(Player.weapon.cards) == 1:
				sips = Player.weapon.cards[0].card_data.value
			
	if Player.hp <= 0 and len(draw_pile.cards) > 0:
		game_lost = true
		
	if sips > 0 or game_lost:
		increase_drink_counter.emit(sips, game_lost)
		print("signal sent")


func calculate_thought(card: Card):
	if !card:
		return
	
	var result: String = ""
	var lethal: bool = false
	var effect = resolve_effects(card, true)
	
	match card.card_data.suit:
		
		"clubs","spades":
			var base: String = "%s%s"
			var prefix: String = ""
			#if effect == 0:
			#	prefix = "±"
			if effect > 0:
				prefix = "+"
				
			result = base % [prefix, effect]
			if Player.uses_weapon and len(Player.weapon.cards) > 1 and card.card_data.value >= Player.weapon.cards[-1].card_data.value:
				result = result.insert(0, "d")
			
			if effect <= -Player.hp: lethal = true
			
		"hearts":
			var base: String = "%s%s"
			var prefix: String = ""
			#if effect == 0:
			#	prefix = "±"
			if effect > 0:
				prefix = "+"
			result = base % [prefix, effect]
			
		"diamonds":
			if len(Player.weapon.cards) > 0:
				result = "d w"
			else:
				result = "w"
			
	var return_array: Array
	return_array.append(result)
	return_array.append(lethal)
	return return_array


func show_bubble(card: Card, custom_text = ""):
	if bubble:
		var thought: String = ""
		var lethal: bool = false
		var card_preview: bool = true
		
		var dialogue1a: String
		var dialogue1b: String
		var dialogue2a: String
		var dialogue2b: String
		var image1: Sprite2D
		var image2: Sprite2D
		
		if custom_text != "":
			card_preview = false
			thought = custom_text
		
		if !GameState.game_is_over and card_preview:
			var result_array = calculate_thought(card)
			if result_array:
				thought = result_array[0]
				lethal = result_array[1]
				
				if len(card.card_data.powerups) > 0:
					dialogue1a = card.card_data.powerups[0][0]
					dialogue1b = card.card_data.powerups[0][1]
					image1 = card.powerup1_sprite
					
					if len(card.card_data.powerups) > 1:
						dialogue2a = card.card_data.powerups[1][0]
						dialogue2b = card.card_data.powerups[1][1]
						image2 = card.powerup2_sprite
					
		if thought != "":
			show_dialogue.emit(dialogue1a, dialogue1b, dialogue2a, dialogue2b, image1, image2)
			bubble.appear(thought, lethal, card_preview)


func hide_bubble():
	
	if bubble:
		bubble.disappear()
		hide_dialogue.emit()
