extends Node2D

@onready var chip_label: Label = $player_UI/Control/MarginContainer/Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameData.connect("update_ui", update_ui)
	update_ui()
	
	var test_arr: Array[String] = [
		"Ohohoho you dare challenge me you bug?",
		"You may have been able to stand your ground...",
		"But let's see if you can handle my attacks when they're...",
		"CRANKED",
		"TO",
		"ELEVEN!"
	]
	#await DialogueManager.open_dialogue("The Dealer", test_arr)
	
	for i in range(10):
		await get_tree().create_timer(1.0).timeout
		MessageBus.emit_signal("spawn_enemy", Vector2(100, 100), 0)

func update_ui():
	chip_label.text = "Chips: " + str(GameData.chip_count)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
