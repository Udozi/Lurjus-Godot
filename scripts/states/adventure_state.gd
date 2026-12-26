extends Node

enum scene_names {LEVEL, INTERMISSION}
enum paths {NONE, LEFT, RIGHT}

var stored_hp: int
var stored_maxhp: int
var stored_weapon: CardPile = CardPile.new()
var round_number: int = 1
var difficulty_level: float = 0
var adventure_deck: Deck 
var player_items: Array = []
var current_scene_name = scene_names.LEVEL
var chosen_path = paths.NONE

# Upon completing a level
var static_card_tscn: PackedScene = preload("res://scenes/static_card.tscn")
var last_played_card: StaticCard = static_card_tscn.instantiate()
var revealed_card: StaticCard = static_card_tscn.instantiate()
var last_round_result_str: String

# When quitting mid-round
var round_cards: Array[Card] = [] # The stored cards after an autosave.
var room_slots: Array[Slot] = [] # Stores the room cards in exact positions they were in.
var player_could_escape: bool = true

# Random effects in intermission
var effect_left_high: String = "%s"
var effect_left_low: String = "%s" 
var effect_right_high: String = "%s" 
var effect_right_low: String = "%s" 
var path_effects: Array = [effect_left_high, effect_left_low, effect_right_high, effect_right_low]
var predicted_cards: Array = []
var predicted_effects: Array = []
var effects_and_cards = {
	effect_left_high: [],
	effect_left_low: [],
	effect_right_high: [],
	effect_right_low: []
}

# Effect name: [Minimal info, default info, maximal info, favourableness, cards affected]
# Favourableness scale: -2 Worst thing, -1 Bad thing, 0 Little effect, +1 Nice thing, +2 Great thing, +3 Jackpot
var intermission_effect_dict = {
	"+1maxhp":["Gain more Maximum health", "Gain +1 Maximum health", "Gain +1 Maximum health", 0, 0],
	"+2maxhp":["Gain more Maximum health", "Gain +2 Maximum health", "Gain +2 Maximum health", 1, 0],
	"+3maxhp":["Gain more Maximum health", "Gain +3 Maximum health", "Gain +3 Maximum health", 2, 0],
	"pwr1wep":["Upgrade something", "Upgrade a random weapon", "Upgrade %s", 1, 1],
	"pwr2wep":["Upgrade something", "Upgrade 2 random weapons", "Upgrade %s\nand %s", 2, 2],
	"pwr1pot":["Upgrade something", "Upgrade a random potion", "Upgrade %s", 1, 1],
	"pwr2pot":["Upgrade something", "Upgrade 2 random potions", "Upgrade %s\nand %s", 2, 2],
	"pwr1ene":["Something bad happens", "Mutate a random enemy", "Mutate %s", -1, 1],
	"pwr2ene":["Something bad happens", "Mutate 2 random enemies", "Mutate %s\nand %s", -2, 2],
	"pwr1w1p":["Upgrade something", "Upgrade a random weapon\nUpgrade a random potion", "Upgrade %s\nand %s", 2, 2],
	"pwr1w1e":["Something good and bad happens", "Upgrade a random weapon\nMutate a random enemy", "Upgrade %s\nMutate %s", 0, 2],
	"pwr1p1e":["Something good and bad happens", "Upgrade a random potion\nMutate a random enemy", "Upgrade %s\nMutate %s", 0, 2],
	"2random":["Two random effects happen", "Two random effects happen", "Double effect!\n%s\nand\n%s", 1, 0]
	#"armrget":"Gain or replace a random armor",
	#"itemget":"Gain or replace a random item",
	#"aritget":"Gain or replace a random armor and item",
	#"armrwep":"Gain an armor and upgrade a random weapon"
	#"armrpot":"Gain an armor and upgrade a random potion"
	#"armrene":"Gain an armor and mutate a random enemy"
	#"itemwep":"Gain an item and upgrade a random weapon"
	#"itempot":"Gain an item and upgrade a random potion"
	#"itemene":"Gain an item and mutate a random enemy"
}

func reset():
	
	PlayingDeck.cards.clear()
	round_number = 1
	difficulty_level = 0
	stored_weapon.cards.clear()
	round_cards.clear()
	adventure_deck = null
	player_items.clear()
	current_scene_name = scene_names.LEVEL


func prepare_next_level():
	save_deck()
	round_cards.clear()
	round_number += 1
	difficulty_level += 1


func copy_card(copyfrom, copyto):
	var i = 0
	copyto.card_data = copyfrom.card_data

	for child in copyto.get_children():

		if child.is_class("Sprite2D"):
			child.texture = copyfrom.get_child(i).texture
		elif child.is_class("Label"):
			child.text = copyfrom.get_child(i).text
			
			match copyto.card_data.suit:
				"diamonds","hearts":
					child.modulate = Color(1, 0, 0)
				"spades","clubs":
					child.modulate = Color(0, 0, 0)
		i += 1


func copy_last_played_card(card: Card):
	copy_card(card, last_played_card)


func copy_revealed_card(card: Card):
	copy_card(card, revealed_card)


func pick_card_by_suit(suit1: String, suit2: String = "") -> Array:
	adventure_deck.cards.shuffle()
	var chosen_card1: Card = null
	var chosen_card2: Card = null
	var i = 0
	var done: bool = false
	
	while !done and i < len(adventure_deck.cards):
		var card_candidate: Card = adventure_deck.cards[i]
		
		if suit2 == "" or !chosen_card1:
			if card_candidate.card_data.suit == suit1 and (len(card_candidate.card_data.powerups)) < 2:
				chosen_card1 = adventure_deck.cards[i]
				if suit2 == "":
					done = true
		
		elif suit2 != "" and chosen_card1:
			if card_candidate.card_data.suit == suit2 and (len(card_candidate.card_data.powerups)) < 2 and card_candidate != chosen_card1:
				chosen_card2 = adventure_deck.cards[i]
				done = true
		i += 1
	
	var returnarray = [chosen_card1, chosen_card2]
	if suit2 != "":
		return returnarray
	
	else:
		returnarray.pop_back()
		return returnarray


func save_round_cards():
	
	round_cards.clear()
	room_slots.clear()
	stored_hp = Player.hp
	stored_maxhp = Player.max_hp
	player_could_escape = Player.can_escape
	
	var discard_pile: DiscardPile = get_node("/root/Level/BoardUI/DiscardPile")
	var weapon = Player.weapon
	var room: Room = get_node("/root/Level/BoardUI/Room")
	var draw_pile: DrawPile = get_node("/root/Level/BoardUI/DrawPile")
	
	if discard_pile:
		for card in discard_pile.cards:
			round_cards.append(card)
	
	if weapon:
		for card in weapon.cards:
			round_cards.append(card)
	
	if room:
		for slot in room.room_slots:
			room_slots.append(slot)
	
	if draw_pile:
		for card in draw_pile.cards:
			if card.is_class("Area2D"):
				round_cards.append(card)


func exit_adventure():
	
	if current_scene_name == scene_names.LEVEL:
		var discard_pile: DiscardPile = get_node("/root/Level/BoardUI/DiscardPile")
		var weapon = Player.weapon
		var room: Room = get_node("/root/Level/BoardUI/Room")
		var draw_pile: DrawPile = get_node("/root/Level/BoardUI/DrawPile")
		
		save_round_cards()
		
		# Remove all cards and room slots from the scene tree to store them in memory during scene change.
		if discard_pile:
			for card in discard_pile.cards:
				draw_pile.remove_child(card)
		else:
			return
		
		for card in weapon.cards:
			if card.get_parent():
				draw_pile.remove_child(card)
		
		room.room_slots.reverse()
		for slot in room.room_slots:
			if slot.get_parent():
				if slot.card: round_cards.append(slot.card)
				room.remove_child(slot)
		
		for child in draw_pile.get_children():
			if child.is_class("Area2D"):
				draw_pile.remove_child(child)
		
		for card in draw_pile.cards:
			if card.get_parent():
				draw_pile.remove_child(card)


func save_deck():
	adventure_deck = PlayingDeck.duplicate()
	
	var draw_pile = get_node("/root/Level/BoardUI/DrawPile")
	var discard_pile = get_node("/root/Level/BoardUI/DiscardPile")

	for card: Card in discard_pile.cards:
		
		adventure_deck.cards.append(card)
		draw_pile.remove_child(card)
		
	for card: Card in Player.weapon.cards:
		
		stored_weapon.cards.append(card)
		adventure_deck.cards.append(card)
		draw_pile.remove_child(card)


func load_deck():
	return adventure_deck
