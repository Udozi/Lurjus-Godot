extends Button

signal mouseon
signal mouseoff

func _on_mouse_entered() -> void:
	mouseon.emit()


func _on_mouse_exited() -> void:
	mouseoff.emit()
