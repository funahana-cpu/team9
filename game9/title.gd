extends Control
const PUZZLE_SCENE := "res://puzzle.tscn"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_button_1_pressed() -> void:
	State.selected_stage = 1
	print("選択ステージ:", State.selected_stage)
	get_tree().change_scene_to_file(PUZZLE_SCENE)
func _on_button_2_pressed() -> void:
	State.selected_stage = 2
	print("選択ステージ:", State.selected_stage)
	get_tree().change_scene_to_file(PUZZLE_SCENE)
