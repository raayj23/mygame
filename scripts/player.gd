extends CharacterBody2D

const GRAVITY : int = 4200
const JUMP_SPEED : int = -1800
const FAST_FALL_MULTIPLIER : float = 4.0 # How much faster to fall

func _physics_process(delta):
	# Apply Gravity
	var current_gravity = GRAVITY
	
	# FAST FALL: If in the air and pressing down, increase gravity
	if not is_on_floor() and Input.is_action_pressed("ui_down"):
		current_gravity = GRAVITY * FAST_FALL_MULTIPLIER
		# Optional: Play a specific "falling" animation or keep the jump one
	
	velocity.y += current_gravity * delta
	
	if is_on_floor():
		if not get_parent().game_running:
			$AnimatedSprite2D.play("idle")
		else:
			$RunCol.disabled = false
			if $DuckCol: $DuckCol.disabled = true
			
			if Input.is_action_pressed("ui_accept") or Input.is_action_just_pressed("ui_text_caret_up"):
				velocity.y = JUMP_SPEED
				$JumpSound.play()
			elif Input.is_action_pressed("ui_down"):
				$AnimatedSprite2D.play("duck")
				$RunCol.disabled = true
				if $DuckCol: $DuckCol.disabled = false 
			else:
				$AnimatedSprite2D.play("run")
	else:
		# Player is in the air (Jumping or Falling)
		$AnimatedSprite2D.play("jump")
		$RunCol.disabled = false
		if $DuckCol: $DuckCol.disabled = true

	move_and_slide()
