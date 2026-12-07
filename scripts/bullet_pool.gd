extends Node2D

const POOL_CAP = 100

@onready var projectile = preload("res://scenes/bullet.tscn")

var pool: Array = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	MessageBus.connect("bullet_shot", shoot)
	MessageBus.connect("reallocate_bullet", recycle_bullet)
	for i in range(100):
		var bullet_instance = projectile.instantiate()
		add_child(bullet_instance)
		bullet_instance.hide()
		pool.append(bullet_instance)

func shoot(pos: Vector2, vel: float, dir: Vector2):
	pool[0].shoot(pos, vel, dir)
	pool[0].show()
	pool.remove_at(0)

func recycle_bullet(bullet: CharacterBody2D):
	pool.append(bullet)
	bullet.hide()
	bullet.set_active(false)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
