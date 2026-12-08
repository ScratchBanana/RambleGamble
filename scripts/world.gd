extends Node2D

var chip_count: int = 0
@onready var chip_label: Label = $CanvasLayer/Control/MarginContainer/Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	MessageBus.connect("collect_chips", change_chip_count)
	update_ui()
	for i in range(10):
		await get_tree().create_timer(1.0).timeout
		MessageBus.emit_signal("spawn_enemy", Vector2(100, 100), 0)

func update_ui():
	chip_label.text = "Chips: " + str(chip_count)

func change_chip_count(amount: int):
	chip_count += amount
	update_ui()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
