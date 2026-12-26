extends Node

const icicles_scene = preload("res://scenes/icicles.tscn")

const SPACING = 450.0
const SPAWN_AHEAD = 1500.0
const GAP_Y_MIN = 205.0
const GAP_Y_MAX = 435.0

var next_icicle_x = 900.0
var icicle_list = []

var score = 0 #NEW
var game_over = false #NEW
var can_restart = false #NEW

@onready var player = $Player
@onready var borders = $Borders
@onready var score_label = $UI/ScoreLabel #NEW
@onready var message_label = $UI/MessageLabel #NEW

func _ready() -> void: #NEW
	for edge in [["res://good_ceiling (1).png", 32], ["res://good_floor (1).png", 608]]:
		var s := Sprite2D.new()
		s.texture = load(edge[0])
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, 4096, 64)
		s.position.y = edge[1]
		$Borders.add_child(s)
	$Parallax2D.repeat_size.x = $Parallax2D/TileMapLayer.get_used_rect().size.x * 64
	$Parallax2D.repeat_times = 3
	player.died.connect(_on_player_died)
	#whenever the player emits "died", run the function at the bottom of this script

func _process(_delta: float) -> void:
	for s in $Borders.get_children():
		if s is Sprite2D:
			s.region_rect.position.x = player.position.x
	borders.position.x = player.position.x

	#hide the "press space" message as soon as santa takes off (NEW)
	if player.started and not game_over:
		message_label.hide()

	while next_icicle_x < player.position.x + SPAWN_AHEAD:
		spawn_icicles(next_icicle_x)
		next_icicle_x += SPACING

	if icicle_list.size() > 0 and icicle_list[0].position.x < player.position.x - 1000.0:
		icicle_list.pop_front().queue_free()

	#press space to try again once we've crashed (NEW)
	if can_restart and Input.is_action_just_pressed("jump"):
		get_tree().reload_current_scene()

func spawn_icicles(x: float) -> void:
	var icicles = icicles_scene.instantiate()
	icicles.position = Vector2(x, randf_range(GAP_Y_MIN, GAP_Y_MAX))
	icicles.scored.connect(_on_scored) #NEW
	# connect each pair's "scored" signal to our function below, just like we did with the coins!
	add_child(icicles)
	icicle_list.append(icicles)

func _on_scored() -> void: #NEW
	score += 1
	score_label.text = str(score)
	player.set("SPEED", player.get("SPEED") + 10)

func _on_player_died() -> void: #NEW
	game_over = true
	message_label.text = "Ohh NO THE REINDEER ARE NOT IMPRESSED :(\nPLEASE TRY AGAIN"
	var best := 0
	if FileAccess.file_exists("user://best.save"):
		best = FileAccess.open("user://best.save", FileAccess.READ).get_32()
	if score > best:
		best = score
		FileAccess.open("user://best.save", FileAccess.WRITE).store_32(best)
	message_label.text += "\nbest: " + str(best)
	
	message_label.show()
	await get_tree().create_timer(0.5).timeout
	#"await" pauses this function for half a second so you can't instantly restart
	#by accident while you're still spamming the jump button
	can_restart = true
