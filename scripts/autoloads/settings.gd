extends Node

@export var sound: bool = true:
	set(new_value):
		sound = new_value
		if new_value:
			Player.play_sound("menu")

@export var animation_speed: float = 4.0

@export var popup_duration: float = 2.0
@export var initial_drunkeness: float = 1.0
