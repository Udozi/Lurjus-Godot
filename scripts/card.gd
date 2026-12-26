class_name Card
extends Area2D

signal mouseover
signal mouseoff
signal move_to_discard

signal effects
signal card_played
signal try_escape

@export var card_data: CardData
@export var graphics: Sprite2D
@export var value_label: Label

var animation_length = 1.0 / Settings.animation_speed
var card_ui_tscn: PackedScene = preload("uid://dm40migfgra3b")
var card_ui: CardUI = card_ui_tscn.instantiate()
var target_position = CoordinatesList.DRAW_PILE_POS
var destination = GameState.Location.DRAW_PILE
var powerup1_sprite: Sprite2D
var powerup2_sprite: Sprite2D
var tween: Tween


func _ready() -> void:
	var card_state: CardState = CardState.new()
	
	if !card_ui:
		card_ui = card_ui_tscn.instantiate()
	
	var pressed_state: CardState = card_ui.card_state_machine.states[card_state.State.PRESSED]
	pressed_state.card_activated.connect(_on_card_activated)
	
	#if !is_menu_card() and card_data.suit != "dummy":
		#card_data.add_random_powerup()
		#card_data.add_random_powerup()
		
	card_data.value_changed.connect(update_graphics)
	card_data.powerup_gained.connect(update_graphics)
	GameState.level_clear.connect(prevent_tween)


func update_graphics():
	if len(card_data.powerups) > 0 and len(card_data.powerups[0]) > 0:
		var loadpath = "res://resources/art/powerups/%s.png"
		var spritename = card_data.powerups[0][0] 
		powerup1_sprite = $Powerup1
		powerup1_sprite.texture = load(loadpath % spritename)
	
		if len(card_data.powerups) > 1:
			spritename = card_data.powerups[1][0] 
			powerup2_sprite = $Powerup2
			powerup2_sprite.texture = load(loadpath % spritename)
	
	if card_data.location == GameState.Location.DRAW_PILE:
		if powerup1_sprite: powerup1_sprite.visible = false
		if powerup2_sprite: powerup2_sprite.visible = false
	else:
		if powerup1_sprite: powerup1_sprite.visible = true
		if powerup2_sprite: powerup2_sprite.visible = true
	card_ui.update_graphics()


func copy_over(copycard: Card):
	card_data = copycard.card_data
	card_ui.update_graphics()
	disable()


func add_randomness():
	var offsets: Array[float] = [
		Player.drunkeness * 3, # x max offset (px)
		Player.drunkeness * 3, # y max offset (px)
	 	Player.drunkeness * 3] # max rotation (deg)
	
	var rand_offx = randf_range(-offsets[0], offsets[0])
	var rand_offy = randf_range(-offsets[1], offsets[1])
	var rand_offset = Vector2(rand_offx, rand_offy)
	var rand_rotation = randf_range(-offsets[2], offsets[2])
	
	return [rand_offset, rand_rotation]


func update_position(new_position: Vector2):
	
	z_index = GameState.z
	
	if !card_data.skip_animation:
		disable()
		card_data.animation_going = true	
		tween = create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		var tweenarray = add_randomness()
		var pos: Vector2 = new_position + tweenarray[0]
		var rot: int = tweenarray[1]
		var ske: float = 0
		
		tween.tween_property(self, "position", new_position, animation_length)
		
		if !is_menu_card():
			if card_data.location == GameState.Location.DRAW_PILE:
				rot += 60
				ske += deg_to_rad(30)
			
			else:
				if card_data.location == GameState.Location.DISCARD_PILE:
					if GameState.game_mode != GameState.game_modes.CUSTOMGAME:
						rot += 90
					else:
						new_position = CoordinatesList.DISCARD_PILE_TUTORIAL_POS
						pos = new_position + tweenarray[0]
			
			tween.parallel().tween_property(self, "position", pos, animation_length)
			tween.parallel().tween_property(self, "rotation_degrees", rot, animation_length)
			tween.parallel().tween_property(self, "skew", ske, animation_length)
			
		else: # if card is menu card
			tween.parallel().tween_property(self, "rotation", 0, animation_length)
			tween.parallel().tween_property(self, "skew", 0, animation_length)
		
		card_data.animation_going = false
		enable()
	
	else:
		position = new_position
		
	card_ui.update_graphics()


func form_as_deck(index: int, random = true):
	rotation = deg_to_rad(60)
	skew = deg_to_rad(30)
	position = 	Vector2(CoordinatesList.DRAW_PILE_POS.x,
						CoordinatesList.DRAW_PILE_POS.y - 2 * index)
	if random:
		add_randomness()


func prevent_tween():
	tween.kill()


func discard():
	
	card_data.location = GameState.Location.DISCARD_PILE
	graphics.self_modulate.a = 1.0
	
	update_position(card_data.check_new_coordinates())
	move_to_discard.emit(self)


func play():
	
	if !is_menu_card():
		effects.emit(self)
		
	else:
		destination = GameState.Location.DISCARD_PILE
	
	card_data.send_to(destination)
	if card_data.location == GameState.Location.DISCARD_PILE:
		discard()
	
	# These also happen to menu cards
	card_played.emit(self)
	card_ui.update_graphics()

	update_position(card_data.check_new_coordinates())


func _on_mouse_entered() -> void:
		
	if card_data.location == GameState.Location.ROOM:
		
		mouseover.emit(self)
		
	card_ui.card_state_machine.current_state.on_mouse_entered()
		
		
func _on_mouse_exited() -> void:
		
	if card_data.location == GameState.Location.ROOM:
		mouseoff.emit()
			
	card_ui.card_state_machine.current_state.on_mouse_exited()


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	card_ui.card_state_machine.on_input(event)


func _on_card_activated():

	if !GameState.game_is_over:
		match card_data.location:
			GameState.Location.ROOM:
				play()
				
			GameState.Location.DRAW_PILE:
				try_escape.emit()
				
			GameState.Location.WEAPON:
				Player.uses_weapon = !Player.uses_weapon
				Player.update_weapon_alpha()


func enable():
	#print("Enabled: ", card_data.suit, card_data.value)
	if card_ui.card_state_machine:
		card_ui.card_state_machine.current_state = card_ui.card_state_machine.find_child("PassiveState")
	
	
func disable():
	#print("Disabled: ", card_data.suit, card_data.value)
	if card_ui.card_state_machine:
		card_ui.card_state_machine.current_state = card_ui.card_state_machine.find_child("SleepingState")


func print_data():
	return(str(card_data.suit.capitalize(), " ",str(card_data.value)))


func is_menu_card():
	return card_data.menu_function != ""
	

func is_enabled():
	if card_ui.card_state_machine:
		var enabled: bool = false
		var state: CardState = card_ui.card_state_machine.current_state
		
		match state.state:
			state.State.PASSIVE, state.State.MOUSEOVER:
				enabled = true
		
		return enabled
