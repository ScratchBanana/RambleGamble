extends Node2D

const POOL_CAP = 50

@onready var enemy = preload("res://scenes/enemy.tscn")
@onready var player: CharacterBody2D = $"../player"

var pool: Array = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	MessageBus.connect("spawn_enemy", spawn)
	MessageBus.connect("reallocate_enemy", recycle_enemy)
	for i in range(POOL_CAP):
		var enemy_instance = enemy.instantiate()
		add_child(enemy_instance)
		enemy_instance.hide()
		pool.append(enemy_instance)

func spawn(pos: Vector2, type: int):
	if (pool.size() == 0):
		return
	pool[0].spawn(pos, type, player)
	pool[0].show()
	pool.remove_at(0)

func recycle_enemy(enemy: CharacterBody2D):
	pool.append(enemy)
	enemy.hide()
	enemy.global_position = self.global_position
	enemy.set_active(false)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
