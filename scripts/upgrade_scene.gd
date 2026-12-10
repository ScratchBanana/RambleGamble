extends Node2D

const CRANK_THRESH = 0.0
const CRANK_LEN = 80.0
const AMP = 10.0
const FREQ = 1.4

@onready var cam: Camera2D = $Camera2D

@onready var box: Node2D = $box
@onready var crank_sprite: Sprite2D = $box/crank

@onready var crank_sfx: AudioStreamPlayer = $crank_sfx
@onready var click_sfx: AudioStreamPlayer = $click_sfx
@onready var flip_sfx: AudioStreamPlayer = $flip_sfx
@onready var wow_sfx: AudioStreamPlayer = $wow_sfx
@onready var button_click_sfx: AudioStreamPlayer = $button_click_sfx

@onready var chip_icon: TextureRect = $CanvasLayer/Control/HBoxContainer/TextureRect
@onready var chip_indicator: HBoxContainer = $CanvasLayer/Control/HBoxContainer
@onready var chip_count_label: RichTextLabel = $CanvasLayer/Control/HBoxContainer/chip_count
@onready var white_flash: ColorRect = $CanvasLayer/Control/white_flash

#--- upgrade card ---#
@onready var upgrade: Panel = $CanvasLayer/Control/upgrade
@onready var card_back: Panel = $CanvasLayer/Control/upgrade/card_back
@onready var button_vbox: VBoxContainer = $CanvasLayer/Control/button_vbox
@onready var upgrade_name_label: RichTextLabel = $CanvasLayer/Control/upgrade/MarginContainer/VBoxContainer/upgrade_name
@onready var upgrade_desc: RichTextLabel = $CanvasLayer/Control/upgrade/MarginContainer/VBoxContainer/Panel/MarginContainer/RichTextLabel
@onready var upgrade_icon: TextureRect = $CanvasLayer/Control/upgrade/MarginContainer/VBoxContainer/TextureRect

@onready var hit_cost_label: Label = $CanvasLayer/Control/button_vbox/hit_cost_label
@onready var bust_chance_label: Label = $CanvasLayer/Control/button_vbox/bust_chance_label
@onready var redraw_cost_label: Label = $CanvasLayer/Control/button_vbox/redraw_cost_label

#--- upgrades ---#
var stat_to_upgrade: String = ""
var upgrade_value
var bust_chance: float = 0.4
var hit_cost: int
var redraw_cost: int
var busted: bool = false

#--- hit, take, redraw functionality ---#
var hit_upgrade_chance: float = 0.5

#--- screen shake ---#
var rand_strength: float = 50.0
var shake_fade: float = 5.0
var rng = RandomNumberGenerator.new()
var shake_strength: float = 0.0

#--- cranking ---#
var crank_start_pos: Vector2
var old_mouse_pos: Vector2
var mouse_speed: float
var cranked: bool = false
var cranking: bool = false
var old_sprite_frame: int

#--- animations ---#
var tween: Tween
@onready var box_anims: AnimationPlayer = $box_anims
var tick: float = 0.0
var tick2: float = 0.0
var paused: bool = false

func _unhandled_input(event: InputEvent) -> void:
	if (cranked == true):
		return
	if (Input.is_action_just_pressed("attack")):
		if (tween):
			tween.kill()
		cranking = true
		crank_start_pos = get_local_mouse_position()
	if (Input.is_action_just_released("attack")):
		var dist = (get_local_mouse_position() - crank_start_pos).length()
		if (mouse_speed > CRANK_THRESH and dist > CRANK_LEN):
			if (!cranked):
				crank_sfx.play()
				cranked = true
				camera_shake()
				tween = get_tree().create_tween()
				white_flash.modulate.a = 0.0
				white_flash.show()
				tween.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CIRC).tween_property(white_flash, "modulate:a", 1.0, 0.1).from(0.0)
				box.hide()
				card_back.show()
				update_ui()
				upgrade.show()
				upgrade.scale = Vector2.ZERO
				tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).tween_property(upgrade, "scale", Vector2.ONE, 0.25).from(Vector2.ZERO)
				tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CIRC).tween_property(white_flash, "modulate:a", 0.0, 0.8).from(1.0)
				wow_sfx.play()
				
				var upgrade_data: Array = GameData.select_upgrade()
				set_card_data(upgrade_data[0], upgrade_data[1])
				
				await tween.finished
				flip_upgrade()
		var frame = crank_sprite.frame
		tween = get_tree().create_tween()
		tween.tween_property(crank_sprite, "frame", 0, 0.15).from(frame)
		tween.tween_property(box, "scale", Vector2.ONE, 0.2)
		cranking = false

func set_card_data(upgrade_name: String, data: Array):
	upgrade_name_label.text = "[u color=midnight_blue][wave amp=50.0 freq=5.0 connected=1][rainbow freq=1.0 sat=0.6 val=0.83 speed=1.0]{0}[/rainbow][/wave][/u]"
	upgrade_name_label.text = upgrade_name_label.text.format([upgrade_name])
	upgrade_desc.text = data[0]
	upgrade_icon.texture = data[1]
	stat_to_upgrade = data[2]
	upgrade_value = data[3]
	
	upgrade_desc.text += GameData.format_upgrade(stat_to_upgrade, upgrade_value)

func _ready() -> void:
	chip_indicator.show()
	GameData.connect("update_ui", update_ui)
	MessageBus.connect("pause_for_dialogue", pause_buttons)
	reset_scene()

func pause_buttons(flag: bool):
	for child in button_vbox.get_children():
		if (child is Button):
			child.disabled = flag
			if (flag):
				child.mouse_filter = Control.MOUSE_FILTER_IGNORE
			else:
				child.mouse_filter = Control.MOUSE_FILTER_STOP

func reset_scene():
	busted = false
	box.position = float_anim(tick)
	cranked = false
	box_anims.speed_scale = 0.6
	box_anims.play("sparkle")
	upgrade.hide()
	white_flash.hide()
	white_flash.modulate.a = 0.0
	disable_buttons(true)
	update_ui()

func disable_buttons(flag: bool):
	button_vbox.modulate.a = 1.0 - int(flag)
	button_vbox.scale = Vector2.ZERO
	for child in button_vbox.get_children():
		if (child is Button):
			child.disabled = flag
	

func update_ui():
	chip_count_label.text = "[wave amp=50.0 freq=5.0 connected=1]" + str(GameData.chip_count) + "[/wave]"

func float_anim(t: float) -> Vector2:
	# trefoil knot?? -- pretty interesting!
	#box.position.x = AMP * (sin(FREQ * t) + 2 * sin(FREQ * 2 * t))
	#box.position.y = AMP * (cos(FREQ * t) - 2 * cos(FREQ * 2 * t))
	# infinity pattern
	var pos: Vector2
	pos.x = AMP * cos(FREQ * t)
	pos.y = box.position.x * sin(FREQ * t)
	return pos

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if (!cranked):
		box.position = Vector2.ZERO + float_anim(tick)
		tick += delta
	tick2 += delta
	
	if (cranking):
		var crank_vector = get_local_mouse_position() - crank_start_pos
		var cranked_dist = crank_vector.y
		mouse_speed = (get_local_mouse_position() - old_mouse_pos).length()
		if (cranked_dist > CRANK_LEN):
			cranked_dist = CRANK_LEN
		if (sign(crank_vector.y) < 0):
			cranked_dist = 0
		crank_sprite.frame = floor(7 - 7 * (CRANK_LEN - cranked_dist) / CRANK_LEN)
		var ratio = 1 - (CRANK_LEN - cranked_dist) / CRANK_LEN
		box.scale = Vector2.ONE * Vector2(max(1.0, 1.0 + 0.2 * ratio), min(1.0 - 0.2 * ratio, 1.0))
		if (crank_sprite.frame % 1 == 0
			and get_local_mouse_position() != old_mouse_pos
			and old_sprite_frame != crank_sprite.frame
			and !cranked):
			click_sfx.pitch_scale = 1.0 + 0.05 * crank_sprite.frame
			click_sfx.play()
		old_mouse_pos = get_local_mouse_position()
		old_sprite_frame = crank_sprite.frame
	
	if (shake_strength > 0):
		shake_strength = lerpf(shake_strength, 0, shake_fade * delta)
		cam.offset = random_offset()
	
	chip_icon.offset_transform_rotation = 0.0 + AMP / 60 * sin(FREQ * 2 * tick2)

func camera_shake():
	shake_strength = rand_strength

func random_offset() -> Vector2:
	return Vector2(rng.randf_range(-shake_strength, shake_strength), rng.randf_range(-shake_strength, shake_strength))

func flip_upgrade():
	if (tween):
		tween.kill()
	tween = get_tree().create_tween()
	tween.tween_property(upgrade, "scale:x", 0, 0.15).from(1.0)
	await tween.finished
	tween.kill()
	tween = get_tree().create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	card_back.hide()
	flip_sfx.play()
	tween.set_parallel(true).tween_property(upgrade, "scale:x", 1.1, 0.2).from(0.0)
	tween.tween_property(upgrade, "scale:y", 1.1, 0.2).from(1.0)
	tween.chain().tween_property(upgrade, "scale", Vector2.ONE, 0.2).from(Vector2(1.1, 1.1))
	disable_buttons(false)
	tween.chain().tween_property(button_vbox, "scale", Vector2.ONE, 0.2).from(Vector2.ZERO)
	tween.tween_property(button_vbox, "modulate:a", 1.0, 0.2).from(0.0)
	await tween.finished
	tween.kill()

func _on_hit_button_pressed() -> void:
	button_click_sfx.play()
	if (busted):
		DialogueManager.open_dialogue("Shopkeep", ["Can't hit anymore. You've busted."])
		return
	var rand = RandomNumberGenerator.new()
	var p = rand.randf_range(0.0, 1.0)
	if (tween):
		tween.kill()
	tween = get_tree().create_tween()
	tween.tween_property(upgrade, "modulate:v", 1, 0.25).from(15)
	await tween.finished
	tween.kill()
	if (p <= bust_chance):
		upgrade.modulate = Color.BLACK
		busted = true
		print("busted!! oof man i'm sorry")
	else:
		print("yippee!! It worked!")

func _on_redraw_button_pressed() -> void:
	button_click_sfx.play()
	if (busted):
		DialogueManager.open_dialogue("Shopkeep", ["You've busted. Can't re-draw, bud."])
		return
	
	if (tween):
		tween.kill()
	tween = get_tree().create_tween().set_parallel(true)
	
	#--- tween card ---#
	tween.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK).tween_property(upgrade, "scale:x", 0, 0.15).from(1.0)
	
	#--- tween buttons ---#
	tween.tween_property(button_vbox, "scale", Vector2.ZERO, 0.2).from(Vector2.ONE)
	tween.tween_property(button_vbox, "modulate:a", 0.0, 0.2).from(1.0)
	
	tween.chain().set_ease(Tween.EASE_OUT).tween_property(box, "scale", Vector2.ONE, 0.8).from(Vector2.ZERO)
	box.position.y = -500.0
	var targ_y = float_anim(tick).y
	box.position.x = float_anim(tick).x
	box.show()
	tween.set_trans(Tween.TRANS_BOUNCE).tween_property(box, "position:y", targ_y, 1.0).from(-500.0)
	await tween.finished
	reset_scene()

func _on_take_button_pressed() -> void:
	button_click_sfx.play()
	if (!busted):
		GameData.upgrade_stat(stat_to_upgrade, upgrade_value)
	if (tween):
		tween.kill()
	tween = get_tree().create_tween().set_parallel(true)
	
	#--- tween card ---#
	tween.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK).tween_property(upgrade, "scale:x", 0, 0.15).from(1.0)
	
	#--- tween buttons ---#
	tween.tween_property(button_vbox, "scale", Vector2.ZERO, 0.2).from(Vector2.ONE)
	tween.tween_property(button_vbox, "modulate:a", 0.0, 0.2).from(1.0)
	await tween.finished
	tween.kill()
	get_tree().change_scene_to_file("res://scenes/world.tscn")
