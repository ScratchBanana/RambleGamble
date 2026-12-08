extends CharacterBody2D

const SPEED = 600.0
const ACCEL = 2.5
const OFFSET_MAX = 75.0

@onready var sprite: Sprite2D = $Sprite2D

var health: float = 3.0
var chips_amount: float = 10

enum types {
	CHASER,
	RUNNER
}

var type = types.RUNNER

var active: bool = false

#--- chaser variables ---#
var target_pos: Vector2 = Vector2.ZERO
var target_offset: Vector2 = Vector2.ZERO
var player: CharacterBody2D = null
var old_dir: Vector2 = Vector2.ZERO

func spawn(pos: Vector2, t: int, p: CharacterBody2D):
	set_physics_process(true)
	# type 0 is a chaser, tpe 1 is a runner
	self.global_position = pos
	var random_offset_dist = OFFSET_MAX * randf_range(0.0, 1.0)
	target_offset = Vector2.ONE.rotated(deg_to_rad(randf_range(0.0, 360.0))).normalized() * random_offset_dist
	type = types.values()[t]
	if (type == types.CHASER):
		player = p
		velocity = Vector2.ZERO
		old_dir = Vector2.ZERO

func set_active(value: bool):
	self.set_physics_process(value)

func _physics_process(delta: float) -> void:
	if (type == types.CHASER):
		if (self.global_position.distance_to(player.global_position) < OFFSET_MAX + 5.0):
			target_pos = player.global_position
		else:
			target_pos = player.global_position + target_offset
		var dir = old_dir
		if (player.get_grounded()):
			dir = (target_pos - self.global_position).normalized()
		velocity.x = lerp(velocity.x, dir.x * SPEED, ACCEL * delta)
		velocity.y = lerp(velocity.y, dir.y * SPEED, ACCEL * delta)
		old_dir = dir
	else:
		# runner logic!
		pass
	move_and_slide()

func _on_hurtbox_body_entered(body: Node2D) -> void:
	if (body is Bullet):
		MessageBus.emit_signal("reallocate_bullet", body)
		health -= body.get_dmg()
		sprite_flash()
		if (type == types.CHASER):
			velocity = Vector2.ZERO
			velocity += body.velocity
		if (health <= 0):
			MessageBus.emit_signal("reallocate_enemy", self)
			MessageBus.emit_signal("collect_chips", chips_amount)
			return
		MessageBus.emit_signal("collect_chips", chips_amount / 2)

func sprite_flash() -> void:
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(sprite, "modulate:v", 1, 0.05).from(15)
