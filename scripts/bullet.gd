extends CharacterBody2D

@onready var on_screen_notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D
var active = false

func shoot(pos: Vector2, vel: float, dir: Vector2):
	self.position = pos
	self.velocity = dir.normalized() * vel
	set_active(true)

func set_active(value: bool):
	active = value

func _physics_process(delta: float) -> void:
	move_and_slide()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	if (!active):
		return
	MessageBus.emit_signal("reallocate_bullet", self)
	set_active(false)
	velocity = Vector2.ZERO
