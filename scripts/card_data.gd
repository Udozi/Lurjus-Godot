class_name CardData
extends Resource

signal value_changed
signal powerup_gained

const SUITS = ["clubs","spades","hearts","diamonds"]

@export_group("Card Attributes")
@export var suit : String = SUITS[0]
@export var index : int = 0
@export var skip_animation: bool = true
@export var animation_going: bool = false
@export var menu_function: String = ""

@export var powerup_handler: Powerup
var powerups: Array[Array] = []

var location = GameState.Location.DRAW_PILE
var value: int = index + 2: 
	set(new_value):
		value = new_value
		value_changed.emit()
	
var temporary_value: int = value
var playable: bool = true
var original_suit = suit
var menu_order = 1


func send_to(new_location):
	GameState.z += 1
	
	self.location = new_location


func check_new_coordinates() -> Vector2:
	
	match location:
		
		GameState.Location.DRAW_PILE:
			return CoordinatesList.DRAW_PILE_POS
			
		GameState.Location.WEAPON:
			if is_instance_valid(Player.weapon) and len(Player.weapon.cards) > 1:
				return CoordinatesList.WEAPON_ENEMY_POS
				
			else:
				return CoordinatesList.WEAPON_BASE_POS
		
		GameState.Location.DISCARD_PILE:
			return CoordinatesList.DISCARD_PILE_POS
			
		_:
			return CoordinatesList.DRAW_PILE_POS


func add_random_powerup():

	var new_powerup: Array
	var done: bool = false
	
	while !done:
		match suit:
			"spades","clubs":
				new_powerup = powerup_handler.randomize_powerup(powerup_handler.types.MUTATION)
			"hearts":
				new_powerup = powerup_handler.randomize_powerup(powerup_handler.types.BOON_POTION)
			"diamonds":
				new_powerup = powerup_handler.randomize_powerup(powerup_handler.types.BOON_WEAPON)
		if !has_powerup(new_powerup[0]):
			done = true
	
	powerups.append(new_powerup)
	powerup_gained.emit()


func has_powerup(pwup: String):
	var result = false
	
	for p in powerups:
		if p[0] == pwup:
			result = true
	
	return result
