extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_start_pressed() -> void:
	$ButtonSound.play()
	await $ButtonSound.finished
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	
	
func _on_settings_pressed() -> void:	
	$ButtonSound.play()
	await $ButtonSound.finished

func _on_exit_pressed() -> void:
	$ButtonSound.play()
	await $ButtonSound.finished
	get_tree().quit()
	
	
