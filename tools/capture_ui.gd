extends SceneTree
## Screenshots of every UI screen at the current window size.
## godot --path . --resolution 1920x1080 -s tools/capture_ui.gd -- out=res://../archive/verification/ui/1920x1080/
## Uses its own save file so the player's progress is never touched.
const Main = preload("res://scripts/ui/main.gd")
const SAVE := "user://ui_capture.json"
var out := "res://../archive/verification/ui/"
var main
var focus_report: Array = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.trim_prefix("out=")
	if not out.ends_with("/"): out += "/"
	call_deferred("capture")

func wait(frames := 6) -> void:
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw

func shot(name: String) -> void:
	await wait()
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out + name + ".png"))
	print("SHOT ", name, " ", root.get_visible_rect().size)
	var owner := root.gui_get_focus_owner()
	var needs_focus := not name.begins_with("07")
	if needs_focus and owner == null: focus_report.append(name)
	print("  focus: ", owner.text if owner is Button else str(owner))

func capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	main = Main.new()
	main.save_path = SAVE
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(main)
	await wait(30)
	await shot("01_start_menu")
	var start_button = main.start_menu.buttons.get("new")
	if start_button: start_button.grab_focus()
	main.start_menu.buttons["journal"].emit_signal("mouse_entered")
	await shot("02_start_menu_hover")
	main.show_time_authority_collection()
	await shot("03_collection")
	main.show_help()
	await shot("04_help")
	main.show_journal()
	await shot("05_journal")
	if main.has_method("show_settings"):
		main.close_overlay()
		main.show_settings()
		await shot("06_settings")
	main.close_overlay()
	main.start_exploration_session(true)
	await wait(10)
	var s = main.exploration_session
	if is_instance_valid(s.opening): s._accept_opening()
	await wait(10)
	s.run.authority_unlocked = true
	s.run.hp = 32
	s._build_hud()
	await wait(40)
	await shot("07_explore_hud")
	s.show_pause()
	await shot("08_pause")
	if s.has_method("show_settings"):
		s.show_settings()
		await shot("09_pause_settings")
		s.close_settings()
	s._resume_dialog()
	s.mode = "explore"
	s._interact("tutorial_lantern")
	await shot("10_dialog")
	s._resume_dialog()
	s._show_device()
	await shot("11_device")
	s._resume_dialog()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if focus_report.is_empty(): print("FOCUS CHECK PASSED")
	else: printerr("FOCUS CHECK FAILED: ", focus_report)
	quit(0 if focus_report.is_empty() else 1)
