extends Node

# Preload Obstacles
var stump_scene = preload("res://scenes/stump.tscn")
var high_stump_scene = preload("res://scenes/high_stump.tscn")
var saw_scene = preload("res://scenes/saw.tscn")
var cut_down_scene = preload("res://scenes/cut_down.tscn")
var plane_scene = preload("res://scenes/plane.tscn")
var obstacles_types := [stump_scene, high_stump_scene, cut_down_scene]
var obstacles : Array
var plane_heights := [340, 75] # Adjusted planes heights

var coin_scene = preload("res://scenes/cherry.tscn")
var coins : Array            # To track active coins
const COIN_VALUE : int = 500 # Score reward
var cherry_count : int = 0


# Game Variables
const DINO_START_POS := Vector2i(150, 485)
const CAM_START_POS := Vector2i(576, 324)
var difficulty 
const MAX_DIFFICULTY : int = 2 
var score : int
const SCORE_MODIFIER : int = 10
const MAX_SCORE : int = 6000   #For bar progress limit
var high_score : int
var speed : float
const START_SPEED : float = 10.0
const MAX_SPEED : int = 25
const SPEED_MODIFIER : int = 5000   #Dino speed 
var screen_size : Vector2i
var ground_height : int 
var game_running : bool 
var last_obs



func _ready() -> void:
	print("Player is at: ", $Player.global_position)
	screen_size = get_window().size
	ground_height = $Ground.get_node("Sprite2D").texture.get_height()
	$GameOver/VBoxContainer/TryAgain.pressed.connect(new_game)
	
	#This is hide Score and HighScore
	$HUD.get_node("ScoreLabel").hide()
	$HUD.get_node("HighScoreLabel").hide()
	#$HUD.get_node("CherryLabel").hide()
	
	if $GameOver/VBoxContainer.has_node("MenuButton"): 
		$GameOver/VBoxContainer/MenuButton.pressed.connect(goto_main_menu)
	new_game() 
	setup_button_sounds($GameOver)
	setup_button_sounds($HUD)
	
func new_game():	
	score = 0 
	show_score()
	update_cherry_ui()
	update_progress()
	game_running = false
	get_tree().paused = false
	difficulty = 0 
	
	for obs in obstacles:
		if is_instance_valid(obs):
			obs.queue_free()
	obstacles.clear()
	
	for c in coins:
		if is_instance_valid(c):
			c.queue_free()
	coins.clear()
	
	$Player.position = DINO_START_POS
	$Player.velocity = Vector2i(0, 0)
	$Camera2D.position = CAM_START_POS
	$Ground.position = Vector2i(0, 0)

	$HUD.get_node("StartLabel").show()
	$GameOver.hide()

func _process(delta: float) -> void:
	if game_running:
		speed = START_SPEED + (float(score) / SPEED_MODIFIER)
		
		if speed > MAX_SPEED:
			speed = MAX_SPEED
			
		adjust_difficulty()
		generate_obs()	
			
		$Player.position.x += speed
		$Camera2D.position.x += speed
		
		score += speed 
		show_score()
		update_progress()
		
		if $Camera2D.position.x - $Ground.position.x > screen_size.x * 1.5:
			$Ground.position.x += screen_size.x 
			
		for obs in obstacles:
			if obs.position.x < ($Camera2D.position.x - screen_size.x):
				remove_obs(obs)
				
		for c in coins:
			if c.position.x < ($Camera2D.position.x - screen_size.x):
				remove_coin(c)
	else:
		# This only runs when the game is waiting to start
		if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_text_caret_up"):
			game_running = true
			$HUD.get_node("StartLabel").hide()

func update_progress():
	var percentage = (float(score) / MAX_SCORE) * 100
	$HUD.get_node("LevelProgress").value = clamp(percentage, 0, 100)
	if percentage >= 100:
		level_complete()

func level_complete():
	game_running = false
	# Freeze the game logic but keep it active enough to click buttons
	get_tree().paused = true 
	$GameOver.get_node("Label").text = "LEVEL COMPLETE!"
	$GameOver.show()
	$GameOver/VBoxContainer/QuitButton.pressed.connect(goto_main_menu)
	var btn = $GameOver/VBoxContainer/NextLevel
	btn.show()
	# Disconnect old restart signal and connect the scene change signal
	if btn.pressed.is_connected(new_game):
		btn.pressed.disconnect(new_game)
	btn.pressed.connect(goto_next_level)
	
func goto_next_level():
	$ButtonSound.play()
	await $ButtonSound.finished
	get_tree().paused = false
	# Replace main to actual next level scene path
	get_tree().change_scene_to_file("res://scenes/Level2.tscn")
	
func generate_obs():
	if obstacles.is_empty() or last_obs.position.x < $Camera2D.position.x + 400:
		if randf() < 0.2: 
			return 
		
		if difficulty == MAX_DIFFICULTY and randf() < 0.4:
			spawn_plane()
		else:
			spawn_ground_cluster()
		
		# --- ADD THIS LINE ---
		# This gives a 50% chance to spawn a cherry whenever an obstacle spawns
		if randf() < 0.5:
			spawn_coin()

func spawn_ground_cluster():
	var obs_type = obstacles_types[randi() % obstacles_types.size()]
	var max_obs = difficulty + 1  
	var spawn_x = $Camera2D.position.x + (screen_size.x / 2) + 500

	for i in range(randi() % max_obs + 1):
		var obs = obs_type.instantiate()
		# Spread ground obstacles out enough to land between them
		var obs_x : int = spawn_x + (i * randi_range(600, 800)) 
		var obs_y : int = DINO_START_POS.y + 30
		last_obs = obs
		add_obs(obs, obs_x, obs_y)

func spawn_plane():
	var plane = plane_scene.instantiate()
	# Ensure the plane spawns far enough ahead to be reacted to
	var spawn_x = $Camera2D.position.x + screen_size.x + 200
	var spawn_y = plane_heights[randi() % plane_heights.size()]
	add_obs(plane, spawn_x, spawn_y)
	last_obs = plane

func add_obs(obs, x, y):
	obs.position = Vector2i(x, y)
	obs.body_entered.connect(hit_obs)
	add_child(obs)
	obstacles.append(obs)

func remove_obs(obs):
	if is_instance_valid(obs):
		obs.queue_free()
	obstacles.erase(obs) 

func hit_obs(body):
	if body.name == "Player":
		game_over()

func show_score():
	$HUD.get_node("ScoreLabel").text = "SCORE: " + str(int(score / SCORE_MODIFIER))

func check_high_score():
	if score > high_score:
		high_score = score
		$HUD.get_node("HighScoreLabel").text = "HIGH SCORE: " + str(int(high_score / SCORE_MODIFIER))


func game_over():
	check_high_score()
	get_tree().paused = true
	game_running = false
	GameManager.total_cherries = 0
	update_cherry_ui()
	$GameOver.get_node("Label").text = "GAME OVER"
	$GameOver.show()
	$GameOver/VBoxContainer/NextLevel.hide()
	$GameOver/VBoxContainer/QuitButton.pressed.connect(goto_main_menu)
	
func adjust_difficulty():
	difficulty = score / SPEED_MODIFIER
	if difficulty > MAX_DIFFICULTY:
		difficulty = MAX_DIFFICULTY

func exit_game():
	get_tree().quit()

func goto_main_menu():
	$ButtonSound.play() # Play sound
	await $ButtonSound.finished
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func spawn_coin():
	var coin = coin_scene.instantiate()
	var spawn_x = $Camera2D.position.x + screen_size.x + randi_range(100, 300)
	var spawn_y = DINO_START_POS.y - randi_range(50, 80) # Above ground
	coin.position = Vector2(spawn_x, spawn_y)
	
	# Connect signal and pass the coin instance as an argument
	coin.body_entered.connect(_on_coin_collected.bind(coin))
	
	add_child(coin)
	coins.append(coin)

func _on_coin_collected(body, coin_instance):
	if body.name == "Player":
		$CherrySound.play()
		GameManager.total_cherries += 1  # Save to Global
		GameManager.lifetime_cherries += 1 
		score += COIN_VALUE
		update_cherry_ui()
		remove_coin(coin_instance)
		
func update_cherry_ui():
	# This assumes you added a Label named "CherryLabel" to your HUD scene
	$HUD.get_node("CherryLabel").text = "CHERRIES: " + str(GameManager.total_cherries)
	
func remove_coin(coin):
	if is_instance_valid(coin):
		coin.queue_free()
		coins.erase(coin)
		

func setup_button_sounds(node):
	for child in node.get_children():
		if child is Button:
			child.pressed.connect(play_button_click)
		if child.get_child_count() > 0:
			# If the node has children (like a VBoxContainer), look inside it too
			setup_button_sounds(child)
			
func play_button_click():
	$ButtonSound.play()
