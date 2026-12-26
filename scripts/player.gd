extends Node2D

signal update_character
signal update_icons
signal update_health
signal update_maxhealth
signal has_jumped
signal say_lurjus

@export var initial_maxhp : int = 20
@export var drunkeness : float
@export var bubble : Sprite2D

var audio_player1: AudioStreamPlayer2D
var audio_player2: AudioStreamPlayer2D
var audio_player3: AudioStreamPlayer2D

var previous_hp

var max_hp : int = initial_maxhp:
	set(new_value):
		max_hp = new_value
		#print("MAX HP SET: ", str(new_value))
		update_maxhealth.emit()

var hp : int = max_hp:
	set(new_value):
		hp = new_value
		
		update_character.emit()
		update_health.emit()
		
		previous_hp = hp

var charge : bool = false:
	set(new_value):
		charge = new_value
		
		if new_value:
			update_character.emit()

var weapon_tscn : PackedScene = preload("uid://83itocesu6hg")
var weapon : CardPile = weapon_tscn.instantiate()

var uses_weapon : bool = false:
	set(new_value):
		uses_weapon = new_value
		
		if uses_weapon: play_sound("equip")
		else: play_sound("unequip")
		
var can_escape : bool = true:
	set(new_value):
		can_escape = new_value
		update_icons.emit()

var can_heal : bool = true:
	set(new_value):
		can_heal = new_value
		update_icons.emit()

func _ready() -> void:

	audio_player1 = AudioStreamPlayer2D.new()
	add_child(audio_player1)
	audio_player2 = AudioStreamPlayer2D.new()
	add_child(audio_player2)
	audio_player3 = AudioStreamPlayer2D.new()
	add_child(audio_player3)


func end_speech():
	if !GameState.ingame:
		say_lurjus.emit("menu")


func play_sound(soundname: String):
	
	if Settings.sound:
		var audio: AudioStreamWAV
		var loadbase: String = "res://resources/sounds/%s.wav"
		
		if soundname == "lurjus": # Plays a random LURJUS! grunt
			var randint = randi_range(1,9)
			loadbase = "res://resources/sounds/lurjus/lurjus%s.wav"
			audio = load(loadbase % str(randint))
			say_lurjus.emit("menu_lurjus")
			if !audio_player1.playing:
				audio_player1.stream = audio
				audio_player1.play()
				if !audio_player1.finished.is_connected(end_speech):
					audio_player1.finished.connect(end_speech)
			
		else:
			audio = load(loadbase % soundname)
			
			if get_child(0):
				#print("Playing: ",soundname)
				if !audio_player1.playing:
					audio_player1.stream = audio
					audio_player1.play()
				elif !audio_player2.playing:
					audio_player2.stream = audio
					audio_player2.play()
				elif !audio_player3.playing:
					audio_player3.stream = audio
					audio_player3.play()
				else:
					audio_player1.stop()
					audio_player1.stream = audio
					audio_player1.play()


func update_menu_sprite():
	update_character.emit("menu")
	
	if Navigation.menu_name == "jump in":
		await get_tree().create_timer(1.0).timeout
		has_jumped.emit()


func update_weapon_alpha():
	var alpha: float = 1.0
	if !uses_weapon:
		alpha = 0.3
	
	for card in weapon.cards:
		card.graphics.self_modulate.a = alpha


func show_bubble():
	bubble.visible = true
	
	
func hide_bubble():
	bubble.visible = false


func equip_new_weapon(card):
	if is_instance_valid(weapon) and len(weapon.cards) > 0:
		discard_weapon()
	
	weapon.cards.append(card)
	uses_weapon = true


func discard_weapon():
	
	for card in weapon.cards:
		card.discard()
		
	if GameState.game_mode == GameState.game_modes.ADVENTURE:
		AdventureState.stored_weapon.cards.clear()
	
	weapon.cards.clear()
	uses_weapon = false


func take_damage(damage: int):
	hp -= damage
	
	
func heal(amount: int):
	hp += amount
	if amount > 0:
		play_sound("healsome")
	else:
		play_sound("healnone")
	
	
func reset():
	
	max_hp = initial_maxhp
	hp = max_hp
	previous_hp = hp
	uses_weapon = false
	can_escape = true
	can_heal = true
	charge = false
	weapon.cards.clear()
	drunkeness = Settings.initial_drunkeness
	update_character.emit()
	update_health.emit()


func next_level():
	hp = max(hp, ceil(max_hp * 0.5)) # Heals to at least 50% 
	previous_hp = hp
	weapon.cards.clear()
	uses_weapon = false
	can_escape = true
	can_heal = true
	charge = false
	update_character.emit()
	update_health.emit()
