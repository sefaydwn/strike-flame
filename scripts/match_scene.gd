extends Node3D
## Bootstrap scene for an active match. Connects MatchManager, HUDController, and PauseMenu.

func _ready() -> void:
	var mm := MatchManager.new()
	mm.name = "MatchManager"
	add_child(mm)

	var canvas := CanvasLayer.new()
	canvas.name = "UILayer"
	add_child(canvas)

	var hud := HUDController.new()
	hud.name = "HUD"
	canvas.add_child(hud)

	var pause := PauseMenu.new()
	pause.name = "PauseMenu"
	canvas.add_child(pause)

	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	await mm.start_match(ProfileData.selected_mode, ProfileData.selected_map)
	hud.bind_match(mm, mm.player, pause)
