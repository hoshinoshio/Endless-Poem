extends SceneTree
## Screenshots of the props_v2 set pieces in the real exploration world.
## godot --path . -s tools/capture_props_v2.gd   -> ../archive/verification/props_v2/*.png
const World = preload("res://scripts/exploration/exploration_world.gd")
const OUT := "res://../archive/verification/props_v2/"
var world

func _initialize() -> void: call_deferred("capture")

func shot(name: String, position: Vector2, slice := "before", seconds := 1.0) -> void:
	world.set_time_slice(slice)
	world.set_player_position(position)
	for i in int(seconds*30):
		world.advance_simulation(1.0/30.0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name+".png")
	print("SHOT ",name)

func capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(1440,900)
	world = World.new()
	root.add_child(world)
	world.configure({"ruleset":"time_authority_v2","authority_unlocked":true,"authority_tutorial_step":9,"tutorial_step":9,"position":[1700,1900]})
	await shot("01_device",Vector2(1700,1900))
	await shot("02_bridge_before",Vector2(6700,1900))
	await shot("03_bridge_after",Vector2(6700,1900),"after")
	await shot("04_lamp_afterimage",Vector2(10000,2100))
	world.temporal.apply_card("stop","enemy_lamp")
	await shot("05_cast_stop",Vector2(10000,2100),"before",0.3)
	await shot("06_ring_telescope",Vector2(13200,1900))
	world.temporal.apply_card("fast_forward","observation_ring")
	await shot("07_cast_ff_ring",Vector2(13200,1900),"before",0.35)
	await shot("08_clock_anchor",Vector2(22500,1900))
	world.temporal.apply_card("reverse","tower_clock")
	await shot("09_cast_rewind",Vector2(22500,1900),"before",0.35)
	quit()
