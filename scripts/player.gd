extends CharacterBody2D

signal attacked

const GROUNDED_Y_POS = -16
const UP_GRAV = 0.6
const DOWN_GRAV = 1.0
const JUMP_VELOCITY = -10.0
const ACCEL = 10.0
#const MAX_JUICE = 100.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow: Sprite2D = $shadow
@onready var collider: Area2D = $hurtbox

#--- jumping ---#
var z_height: float = 0
var grounded: bool = true
var was_grounded: bool = true
var y_vel: float = 0.0
#var juice: float = 100.0

#--- movement ---#
var speed = 400.0

#--- attack ---#
@onready var cooldown_timer: Timer = $cooldown_timer
var can_shoot: bool = true
var attack: float = 1.0
var max_cool_down = 0.3 # time in sec
var bullet_speed = 700.0

var can_input = true

func _ready() -> void:
	setup_stats()
	connect("attacked", shoot)
	MessageBus.connect("pause_for_dialogue", pause_input)

#func _unhandled_input(event: InputEvent) -> void:
	#pass

func _physics_process(delta: float) -> void:
	if (!can_input):
		return
	
	# Handle jump.
	if Input.is_action_just_pressed("jump") and grounded:
		jump()
	if (!grounded):
		if (Input.is_action_just_released("jump")):
			y_vel *= 0.6
		y_vel += get_grav(y_vel)
		z_height -= y_vel
		if (z_height <= 0.0):
			y_vel = 0.0
			z_height = 0.0
			sprite.position.y = GROUNDED_Y_POS
			grounded = true
			collider.monitoring = true
	if (grounded and !was_grounded):
		sprite.scale = Vector2(0.35, 0.15)
		MessageBus.emit_signal("play_sfx", "player_land")
	sprite.position.y += y_vel
	# Get the input direction and handle the movement/deceleration.
	var dir := Vector2(Input.get_axis("left", "right"), -Input.get_axis("down", "up")).normalized()
	if dir:
		velocity = lerp(velocity, dir * speed, ACCEL * delta)
	else:
		velocity = lerp(velocity, Vector2.ZERO, ACCEL * 0.8 * delta)

	move_and_slide()
	was_grounded = grounded
	
	#--- shooting logic ---#
	if (Input.is_action_pressed("attack")):
		if (can_shoot):
			emit_signal("attacked")
			cooldown_timer.start()
			can_shoot = false

func _process(delta: float) -> void:
	if (!can_input):
		return
	
	shadow.scale = Vector2(0.3, 0.1) * ((105.0 - z_height) / 105.0)
	sprite.scale = lerp(sprite.scale, Vector2(0.25, 0.25), ACCEL * delta)

func _on_hurtbox_body_entered(body: Node2D) -> void:
	if (body is Enemy):
		print("ouch!")
		get_tree().call_deferred("change_scene_to_file", "res://scenes/upgrade_scene.tscn")

func jump():
	MessageBus.emit_signal("play_sfx", "player_jump")
	sprite.scale = Vector2(0.15, 0.5)
	collider.monitoring = false
	y_vel = JUMP_VELOCITY
	grounded = false

func get_grav(vel: float):
	if (vel < 0.0):
		return UP_GRAV
	else:
		return DOWN_GRAV

func get_grounded():
	return grounded

func shoot():
	var dir = get_global_mouse_position() - sprite.global_position
	var speed = bullet_speed# + velocity.length()
	MessageBus.emit_signal("bullet_shot", sprite.global_position, speed, dir, attack)
	MessageBus.emit_signal("play_sfx", "player_shoot")

func pause_input(flag: bool):
	can_input = !flag

func setup_stats():
	speed = GameData.speed
	attack = GameData.attack
	max_cool_down = GameData.max_cool_down
	cooldown_timer.wait_time = max_cool_down
	bullet_speed = GameData.bullet_speed

func _on_cooldown_timer_timeout() -> void:
	can_shoot = true
