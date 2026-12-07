extends Node2D

var chip_count: int = 0
@onready var chip_label: Label = $CanvasLayer/Control/MarginContainer/Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_ui()

func update_ui():
	chip_label.text = "Chips: " + str(chip_count)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
