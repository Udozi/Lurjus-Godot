extends Node

signal game_over
signal level_clear

var ingame: bool = false
var game_mode = game_modes.QUICKGAME
var game_is_over: bool = false
var clear_conditions = {
	"min" : round_result.FINALE,
	"med" : round_result.VICTORY,
	"max" : round_result.FULLVICTORY
}
var clear_result
var drinking_rules: bool = false
var total_drink_count: int = 0

var z: int = 100
var cards_returned: int = 0
var draw_pile_size: int = 0

enum game_modes {QUICKGAME, CUSTOMGAME, ADVENTURE}
enum round_result {FULLVICTORY, VICTORY, FINALE, DEFEAT}
enum Location {DRAW_PILE, ROOM, WEAPON, DISCARD_PILE} # For logical transitions


func reset():
	clear_result = null
	game_is_over = false
	z = 100 # For ordering visible cards
	cards_returned = 0
	total_drink_count = 0


func give_clear_condition():
	for key in clear_conditions:
		if clear_result == clear_conditions[key]:
			AdventureState.last_round_result_str = key
			return key


func end_round():
	
	Player.charge = false
	game_is_over = true
	var result = round_result.VICTORY
	
	if Player.hp >= Player.max_hp:
		result = round_result.FULLVICTORY
		Player.play_sound("perfect")
	
	elif Player.hp <= 0:
		if draw_pile_size == 0:
			result = round_result.FINALE
			Player.play_sound("finale")
			
		else:
			result = round_result.DEFEAT
			Player.play_sound("defeat")
			
	else:
		Player.play_sound("victory")
	
	if game_mode == game_modes.ADVENTURE:
		
		match result:
			round_result.FULLVICTORY:
				pass
				
			round_result.VICTORY:
				pass
				
			round_result.FINALE:
				pass
				
			round_result.DEFEAT:
				game_over.emit(result)
				return
		
		clear_result = result
		Player.update_character.emit()
		level_clear.emit()
	
	else:
		game_over.emit(result)
