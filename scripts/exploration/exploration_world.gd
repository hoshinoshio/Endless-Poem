extends Node2D
signal branch_chosen(id: String, direction: int)
const ForkNavigation = preload("res://scripts/exploration/fork_navigation.gd")
var fork_navigation = ForkNavigation.new()
const ARCADE = preload("res://assets/exploration/dusk_arcade.png")
const PIER = preload("res://assets/exploration/arcade_pier.png")
const MASONRY = preload("res://assets/exploration/arcade_masonry.png")
var gallery_depth := 0.0
var _fork_bodies: Dictionary = {}
signal encounter_requested(encounter_id: String)
signal interaction_requested(event_id: String)
signal checkpoint_requested(position: Vector2, region: int)
signal enemy_attack_hit(enemy_id: String, attack_id: String, damage: int)
const ChapterProps = preload("res://scripts/story/chapter1_world_props.gd")
var story_props
var focus_cast := false
const Map = preload("res://scripts/exploration/chapter_map.gd")
const Player = preload("res://scripts/exploration/exploration_player.gd")
const Actor = preload("res://scripts/world/combat_actor.gd")
const Assets = preload("res://scripts/visuals/chapter1_assets.gd")
const Temporal = preload("res://scripts/authority/temporal_controller.gd")
const Ambient = preload("res://scripts/exploration/map_ambient.gd")
const PixelActor = preload("res://scripts/visuals/pixel_actor.gd")
const Strips = preload("res://scripts/visuals/prop_strips.gd")
const StripFX = preload("res://scripts/visuals/strip_fx.gd")
var temporal = Temporal.new()
var _fx: Array = []
var ambient: Node2D
var _enemy_states: Dictionary = {}
var _enemy_initial: Dictionary = {}
var _enemy_attack_serials: Dictionary = {}
var player: CharacterBody2D
var camera: Camera2D
var run: Dictionary = {}
signal world_advanced(delta: float)
signal forced_cancel
var world_time_scale := 1.0
var elapsed := 0.0
var paused := false
var current_region := 0
var history_region := 0
var active_encounter := ""
var nearest_interaction := ""
var time_slice := "before"
var chapter_night := false
var night_mix := 0.0
var night_transition: Tween
var terrain: Array = []
var gate_bodies: Array = []
var previews: Dictionary = {}
var branch_visits: Dictionary = {}
var missing_assets: Array = []
var _encounters := Map.encounters()
var _gates := Map.gates()
var _configured := false
var _camera_position := Vector2.ZERO
const BRIDGE_VISTA_DURATION := 1.5
var _vista_remaining := 0.0
var _vista_offset := Vector2.ZERO
var _font = preload("res://assets/fonts/SourceHanSansSC-Regular.otf")
var _module: Texture2D
var _background_material: ShaderMaterial
var _backgrounds: Array[Sprite2D] = []
func configure(value: Dictionary, story = null, session = null) -> void:
	if _configured:
		apply_run(value)
		var pos: Array = value.get("position",[200,1900])
		set_player_position(Vector2(pos[0],pos[1]))
		return
	_configured = true
	run = value.duplicate(true)
	chapter_night = bool(run.get("chapter_night",false))
	night_mix = 1.0 if chapter_night else 0.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var background_path := "res://assets/exploration/dusk_panorama.png"
	if not ResourceLoader.exists(background_path):
		background_path = "res://assets/chapter1/observatory_courtyard.png"
	var texture := load(background_path) as Texture2D
	if background_path.ends_with("observatory_courtyard.png"):
		_background_material = ShaderMaterial.new()
		_background_material.shader = preload("res://shaders/courtyard_motion.gdshader")
	else:
		_background_material = ShaderMaterial.new()
		_background_material.shader = preload("res://scripts/exploration/map_night.gdshader")
		_background_material.set_shader_parameter("night_amount",night_mix)
	var backdrop_width := 1300.0*texture.get_width()/texture.get_height()
	for i in range(ceili(24000.0/backdrop_width)+1):
		var bg := Sprite2D.new()
		bg.texture = texture
		bg.position = Vector2(i*backdrop_width+backdrop_width/2,1500)
		bg.scale = Vector2(backdrop_width+2,1300)/texture.get_size()
		bg.z_index = -30
		bg.modulate = Color(0.72,0.77,0.9)
		bg.material = _background_material
		add_child(bg)
		_backgrounds.append(bg)
	if ResourceLoader.exists("res://assets/exploration/terrace_modules.png"):
		_module = load("res://assets/exploration/terrace_modules.png")
	for section: PackedVector2Array in Map.ground_sections():
		var roof := section[0].x == 14165.0
		_add_terrain("dock_roof" if roof else "ground",section,false,70.0 if roof else 800.0)
	for path in Map.platform_paths():
		_add_terrain(path.id,path.points,true)
	for gate in _gates:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(24,2700)
		shape.shape = rect
		body.position = Vector2(gate.x,1350)
		body.add_child(shape)
		add_child(body)
		gate_bodies.append(body)
	player = Player.new()
	add_child(player)
	_sync_fork_collisions()
	camera = Camera2D.new()
	camera.position_smoothing_enabled = false
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 24000
	camera.limit_bottom = 2700
	add_child(camera)
	var position_data: Array = run.get("position",[200,1900])
	set_player_position(Vector2(position_data[0],position_data[1]))
	_create_previews()
	_setup_time_targets(story != null)
	if story != null:
		story_props = ChapterProps.new()
		add_child(story_props)
		story_props.configure(self, story, session)
		temporal.card_applied.connect(story_props.card_applied)
		temporal.boundary_probed.connect(story_props.boundary_probe)
	apply_run(value)
func _fork_ids() -> Array:
	return Map.fork_paths().map(func(path): return path.id)

func _add_terrain(id: String, points: PackedVector2Array, platform: bool, thickness := 800.0) -> void:
	terrain.append({"id":id,"points":points,"platform":platform})
	for i in range(points.size()-1):
		var a := points[i]
		var b := points[i+1]
		var body := StaticBody2D.new()
		body.name = id+"_"+str(i)
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionPolygon2D.new()
		var depth := 45.0 if platform else thickness
		shape.polygon = PackedVector2Array([a,b,b+Vector2(0,depth),a+Vector2(0,depth)])
		shape.one_way_collision = platform
		shape.one_way_collision_margin = 10.0
		body.add_child(shape)
		add_child(body)
		if id in _fork_ids():
			if not _fork_bodies.has(id): _fork_bodies[id] = []
			_fork_bodies[id].append(body)
		body.set_meta("terrain_id",id)
func _create_previews() -> void:
	var assets := Assets.build()
	for id in _encounters:
		var actor := Actor.new()
		var kind := "afterimage"
		actor.configure("preview_"+id,assets.enemies[kind],280.0 if id == "boss" else 210.0,260.0)
		actor.set_interactive(false)
		actor.position = _encounters[id].spawns[0]
		actor.modulate.a = 0.62
		add_child(actor)
		previews[id] = actor
func apply_run(value: Dictionary) -> void:
	run = value.duplicate(true)
	for id in run.get("completed", []):
		if previews.has(id): previews[id].hide()
	if story_props != null:
		temporal.unlocked_cards.assign(story_props.story.unlocked_cards)
		set_time_slice(str(story_props.p.get("slice", "before")))
	player.set_authority_unlocked(temporal.is_unlocked)
	queue_redraw()

func _gate_open(gate: Dictionary) -> bool:
	for id in gate.interactions:
		if not id in run.get("interactions", []): return false
	return true

func set_paused(value: bool) -> void:
	if value:
		cancel_bridge_vista()
		world_time_scale = 1.0
		forced_cancel.emit()
	paused = value
	temporal.set_paused(value)
	if player != null and value:
		player.set_input(0,false)
		player.jump_queued = false
	queue_redraw()
func set_movement_input(axis: float, jump_pressed: bool, running: bool = false) -> void:
	if player != null and not paused:
		fork_navigation.manual_axis = axis
		if not fork_navigation.active.is_empty():
			if jump_pressed or (absf(axis)>0.01 and axis*float(fork_navigation.active.axis)<0):
				fork_navigation.active.clear()
			else:
				axis = float(fork_navigation.active.axis)
		player.set_input(axis,jump_pressed,running)
func advance_simulation(sim_delta: float) -> void:
	if paused or focus_cast or player == null or sim_delta <= 0:
		return
	var real_delta := sim_delta
	sim_delta *= world_time_scale
	world_advanced.emit(sim_delta)
	for fx in _fx.duplicate():
		if is_instance_valid(fx): fx.advance(sim_delta)
		else: _fx.erase(fx)
	# Substeps preserve collision accuracy and external battle-clock slowdown.
	var remaining := 0.0 if _authority_mode() else sim_delta
	if _authority_mode():
		for id in previews:
			previews[id].visible = not id in run.get("completed",[]) and absf(previews[id].position.x-player.position.x)<1800
		temporal.advance(sim_delta)
	while remaining > 0.000001:
		var dt := minf(remaining,1.0/120.0)
		_advance_fork_player(dt)
		if active_encounter != "":
			var boundary: Rect2 = _encounters[active_encounter].rect
			player.position.x = clampf(player.position.x,boundary.position.x+28,boundary.end.x-28)
		player.position.x = clampf(player.position.x,30,23970)
		remaining -= dt
	elapsed += sim_delta
	if _background_material != null:
		_background_material.set_shader_parameter("battle_time",elapsed)
	for actor in previews.values():
		if actor.visible and not _authority_mode():
			actor.advance(sim_delta)
			actor.modulate.a = 0.62
	var follow_y := camera.position.y - _vista_offset.y
	var camera_y: float = player.position.y-320.0 if player.grounded else clampf(follow_y,player.position.y-370.0,player.position.y+120.0)
	if _authority_mode():
		# Keep the character and interactable scenery above the authority card panel.
		camera_y = player.position.y-170.0 if player.grounded else clampf(follow_y,player.position.y-220.0,player.position.y+120.0)
	var camera_x: float = player.position.x+100.0
	camera.zoom = Vector2.ONE
	if active_encounter != "":
		camera.zoom = Vector2.ONE * minf(1.0,1440.0/(_encounters[active_encounter].rect.size.x+260.0))
		camera_x = _encounters[active_encounter].rect.get_center().x
		camera_y = float(_encounters[active_encounter].floor_y)-100.0/camera.zoom.y if player.grounded else clampf(camera.position.y,player.position.y-100.0,player.position.y+150.0)
	camera_y = lerpf(follow_y,camera_y,1.0-exp(-sim_delta*13.0))
	_camera_position = Vector2(camera_x,camera_y)
	var had_vista := _vista_remaining > 0.0 or _vista_offset != Vector2.ZERO
	if _vista_remaining > 0.0:
		if player.position.x >= 910 and player.position.x <= 1080:
			_vista_remaining = maxf(0.0, _vista_remaining - real_delta)
			var progress := 1.0 - _vista_remaining / BRIDGE_VISTA_DURATION
			_vista_offset = Vector2(76, -42) * sin(PI * progress) ** 2 if _vista_remaining > 0.0 else Vector2.ZERO
		else:
			_vista_remaining = 0.0
	if _vista_remaining <= 0.0 and _vista_offset != Vector2.ZERO:
		_vista_offset = _vista_offset.move_toward(Vector2.ZERO, real_delta * 340.0)
	camera.position = _camera_position + _vista_offset
	if had_vista: camera.force_update_scroll()
	for bg in _backgrounds:
		bg.position.y = 1500.0+(camera.position.y-1580.0)*0.6
	if player.position.y > 2600:
		var retreat_x := 8320.0 if player.position.x > 8400 and player.position.x < 9020 else maxf(200,player.position.x-200)
		set_player_position(Vector2(retreat_x, Map.ground_y(retreat_x)-5))
	if story_props != null: story_props.advance(sim_delta)
	_update_regions_and_triggers()
	queue_redraw()

func start_bridge_vista() -> void:
	if world_time_scale < 0.99: return
	_vista_remaining = BRIDGE_VISTA_DURATION

func cancel_bridge_vista() -> void:
	_vista_remaining = 0.0
	if _vista_offset == Vector2.ZERO: return
	camera.position -= _vista_offset
	_vista_offset = Vector2.ZERO
	camera.force_update_scroll()
	for bg in _backgrounds:
		bg.position.y = 1500.0 + (camera.position.y - 1580.0) * 0.6
func _update_regions_and_triggers() -> void:
	var p := player.position
	if player.grounded and not str(player.floor_route).is_empty(): branch_visits[player.floor_route] = true
	var next_region := clampi(int(p.x / 3000.0), 0, 7)
	var next_room := 0 if p.x < 3240 else next_region
	if next_room != history_region:
		temporal.reset_room_history()
		history_region = next_room
	if next_region != current_region:
		current_region = next_region
		if player.grounded and not is_branch_travelling(): checkpoint_requested.emit(p, current_region)
	nearest_interaction = available_interaction_id()

func _interaction_position(id: String) -> Vector2:
	return story_props.hotspot_position(id) if story_props != null else Vector2.ZERO

func available_interaction_id() -> String:
	if paused or focus_cast or player == null or story_props == null: return ""
	return story_props.nearest(player.position)

func proximity_interaction() -> Dictionary:
	var id := available_interaction_id()
	if id.is_empty(): return {"visible":false,"id":"","key":"","world_position":Vector2.ZERO}
	return {"visible":true,"id":id,"key":"E","world_position":_interaction_position(id)-Vector2(0,235)}

func interact() -> void:
	var id := available_interaction_id()
	if not id.is_empty(): interaction_requested.emit(id)

func get_player_position() -> Vector2:
	return player.position if player != null else Vector2(200,1900)
func set_player_position(value: Vector2) -> void:
	cancel_bridge_vista()
	if player == null:
		return
	fork_navigation.adopt_position(value)
	_sync_fork_collisions()
	player.position = value
	_set_gallery_depth(_floor_depth() if not fork_navigation.selected.is_empty() else 0.0)
	current_region = clampi(int(value.x/3000.0),0,7)
	history_region = 0 if value.x < 3240 else current_region
	player.velocity = Vector2.ZERO
	player.grounded = false
	if camera != null:
		camera.position = value+Vector2(100,-170 if _authority_mode() else -320)
func get_player_hitbox() -> Rect2:
	return player.hitbox() if player != null else Rect2()
func get_encounter_spec(id: String) -> Dictionary:
	return _encounters.get(id,{}).duplicate(true)
func set_encounter_active(id: String, active: bool) -> void:
	active_encounter = id if active else ""
	if active and camera != null and _encounters.has(id):
		camera.zoom = Vector2.ONE * minf(1.0,1440.0/(_encounters[id].rect.size.x+260.0))
		camera.position = Vector2(_encounters[id].rect.get_center().x,float(_encounters[id].floor_y)-100.0/camera.zoom.y)
	if previews.has(id):
		previews[id].visible = not active and not id in run.get("completed",[])
	queue_redraw()
func finish_encounter(id: String) -> void:
	var complete: Array = run.get("completed",[]).duplicate()
	if not id in complete:
		complete.append(id)
	run.completed = complete
	active_encounter = ""
	camera.zoom = Vector2.ONE
	apply_run(run)
func leave_encounter(id: String) -> void:
	active_encounter = ""
	camera.zoom = Vector2.ONE
	apply_run(run)
func get_player_visual():
	return player.visual if player != null else null
func play_player_action(action: String) -> void:
	if player != null:
		player.play_action(action)
func get_gate_state() -> Array:
	var out := []
	for gate in _gates:
		out.append({"x":gate.x,"open":_gate_open(gate),"label":gate.label})
	return out
func presentation_state() -> Dictionary:
	return {"region":current_region,"region_name":Map.NAMES[current_region],"position":get_player_position(),"grounded":player.grounded if player!=null else false,"animation":(player.visual.animation_state if player.action_remaining>0 else player.animation) if player!=null else "idle","platforms":terrain.size(),"branches":branch_visits.duplicate(),"nearest_interaction":nearest_interaction,"active_encounter":active_encounter,"gates":get_gate_state(),"missing_resources":missing_assets,"elapsed":elapsed,"paused":paused,"side_frame":player.side_frame if player!=null else -1,"side_motion":player.side_sprite!=null if player!=null else false,"authored_terrain":_module!=null,"time_slice":time_slice,"chapter_night":chapter_night,"night_mix":night_mix,"npc_ready":story_props != null and story_props.actors.has("musheng"),"camera_position":camera.position if camera!=null else Vector2.ZERO}
func _draw() -> void:
	# Stone silhouettes follow exactly the physics surfaces, including slopes.
	_draw_arcades()
	if active_encounter != "":
		var boundary: Rect2 = _encounters[active_encounter].rect
		for x in [boundary.position.x,boundary.end.x]:
			draw_line(Vector2(x,boundary.position.y),Vector2(x,boundary.end.y),Color(0.65,0.85,1,0.5),4)
	# Dust/star drift belongs to the same supplied clock as all other motion.
	if player != null:
		for i in 20:
			var x := floorf(player.position.x/1440)*1440+fmod(i*127+elapsed*13,1440)
			var y := player.position.y-600+sin(elapsed*.7+i)*180
			draw_circle(Vector2(x,y),1.5,Color(0.77,0.86,1,0.3+0.2*sin(elapsed+i)))
	_draw_interaction_key()

func _draw_interaction_key() -> void:
	var prompt := proximity_interaction()
	if not prompt.visible: return
	var center: Vector2 = prompt.world_position
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.035,0.065,0.105,0.88)
	box.border_color = Color("dce6ef")
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	draw_style_box(box,Rect2(center-Vector2(19,19),Vector2(38,38)))
	draw_string(_font,center+Vector2(-18,8),"E",HORIZONTAL_ALIGNMENT_CENTER,36,23,Color("eff4fa"))
	if story_props != null:
		var text: String = story_props.hotspot_label(prompt.id)
		draw_string(_font,center+Vector2(-180,46),text,HORIZONTAL_ALIGNMENT_CENTER,360,19,Color("#ffe0a2"))



func _draw_arcades() -> void:
	var view_x := camera.position.x if camera != null else 0.0
	# Far galleries first. The near road masks their feet at shared junctions.
	for index in range(terrain.size()-1,-1,-1):
		var entry: Dictionary = terrain[index]
		var points: PackedVector2Array = entry.points
		var recessed: bool = entry.id in _fork_bodies
		var scale_factor := 0.77 if recessed else 1.0
		var span := ARCADE.get_width()*scale_factor
		var tint := Color(0.79,0.83,0.95) if recessed else Color.WHITE
		if recessed:
			var spacing := 230.0
			var left := maxf(points[0].x,view_x-1650)
			var right := minf(points[-1].x,view_x+1650)
			for j in range(ceili(left/spacing),floori(right/spacing)+1):
				var x := j*spacing
				var y := Map.surface_y(points,x)+40.0
				var foot := Map.ground_y(x)+5.0
				if foot > y:
					draw_texture_rect(PIER,Rect2(x-17,y,34,foot-y),false,Color(0.65,0.69,0.82))
		var height := (68.0 if entry.platform or entry.id == "dock_roof" else 311.0)*scale_factor
		for i in range(points.size()-1):
			var a := points[i]
			var b := points[i+1]
			var start := maxf(a.x,view_x-1600)
			var limit := minf(b.x,view_x+1600)
			for tile in range(floori(start / span), ceili(limit / span)):
				var x := maxf(start, tile * span)
				var end := minf(limit, (tile + 1) * span)
				if end - x <= 0.01: continue
				var l := a.lerp(b,inverse_lerp(a.x,b.x,x))
				var r := a.lerp(b,inverse_lerp(a.x,b.x,end))
				var u := (x-tile*span)/span
				var v := (end-tile*span)/span
				var bottom := height/(311.0*scale_factor)
				var drop := Vector2(0,height)
				draw_polygon(PackedVector2Array([l,r,r+drop,l+drop]),PackedColorArray([tint]),PackedVector2Array([Vector2(u,0),Vector2(v,0),Vector2(v,bottom),Vector2(u,bottom)]),ARCADE)
				if not entry.platform and entry.id != "dock_roof":
					for row in 5:
						var base := drop+Vector2(0,row*120)
						draw_polygon(PackedVector2Array([l+base,r+base,r+base+Vector2(0,120),l+base+Vector2(0,120)]),PackedColorArray([Color(0.63,0.64,0.75).darkened(row*0.08)]),PackedVector2Array([Vector2(u,0),Vector2(v,0),Vector2(v,1),Vector2(u,1)]),MASONRY)
func _on_card_applied(card_id: String, target_id: String, _category: String) -> void:
	if not Strips.has("fx_cast_bolt"): return
	var rect: Rect2 = temporal.get_presentation().targets.get(target_id,{}).get("screen_rect",Rect2())
	var target := get_canvas_transform().affine_inverse()*rect.get_center()
	var origin := player.position-Vector2(0,150)
	_fx.append(StripFX.spawn(self,"fx_cast_burst",origin,18.0))
	var effect: String = {"stop":"fx_time_stop","fast_forward":"fx_fast_forward","reverse":"fx_rewind"}.get(card_id,"fx_hit")
	var bolt = StripFX.spawn(self,"fx_cast_bolt",origin,16.0)
	bolt.fly_to(target,clampf(origin.distance_to(target)/1800.0,0.12,0.4),func():
		_fx.append(StripFX.spawn(self,"fx_hit",target,16.0))
		_fx.append(StripFX.spawn(self,effect,target,12.0)))
	_fx.append(bolt)
func set_time_slice(slice: String) -> void:
	time_slice = "after" if slice in ["after","bridge_after","钟鸣后"] else "anchored" if slice in ["anchored","anchor","锚定时"] else "before"
	queue_redraw()
func set_chapter_night(value: bool = true) -> void:
	chapter_night = value
	run.chapter_night = value
	if value: temporal.reset_target("beacon_counter")
	if night_transition != null: night_transition.kill()
	night_transition = create_tween()
	night_transition.tween_method(_set_night_mix, night_mix, 1.0 if value else 0.0, 3.0)
	queue_redraw()

func _set_night_mix(value: float) -> void:
	night_mix = value
	if _background_material != null: _background_material.set_shader_parameter("night_amount", value)
	if ambient != null: ambient.queue_redraw()
	queue_redraw()

func view_story_shot(point: Vector2) -> void:
	camera.position = point
	camera.force_update_scroll()
	for bg in _backgrounds:
		bg.position.y = 1500.0 + (point.y - 1580.0) * 0.6
	queue_redraw()
	if ambient != null: ambient.queue_redraw()
	if story_props != null: story_props.queue_redraw()


func _authority_mode() -> bool:
	return true

func _screen_rect(rect: Rect2) -> Rect2:
	var transform := get_canvas_transform()
	var screen := Rect2(transform*rect.position, rect.size*transform.get_scale())
	return screen if get_viewport_rect().grow(40).intersects(screen) else Rect2()

func _setup_time_targets(chapter_story: bool) -> void:
	temporal.project_world_point = func(point: Vector2): return get_canvas_transform() * point
	ambient = Ambient.new()
	ambient.world = self
	ambient.z_index = -10
	add_child(ambient)
	for id in previews:
		var actor = previews[id]
		var surface := _enemy_surface(actor.position)
		_enemy_states[id] = {"origin":actor.position,"phase":0.0,"velocity":Vector2.ZERO,"facing":-1.0,"state":"patrol","state_time":0.0,"serial":0,"hit":false,"patrol_direction":-1.0,"surface":surface}
		_enemy_attack_serials[id] = 0
		actor.set_motion_state("idle",Vector2.ZERO,-1.0)
		_enemy_initial[id] = _capture_enemy(id)
		temporal.register_target("enemy_"+id,"巡逻者 · "+id,func(): return _screen_rect(Rect2(actor.position-Vector2(90,220),Vector2(180,220))) if actor.visible and not focus_cast else Rect2(),func(): return _capture_enemy(id),func(state): _restore_enemy(id,state),func(dt): _advance_enemy(id,dt),"monster")
	for id in ambient.objects:
		if chapter_story and id == "telescope":
			ambient.objects[id].hidden = true
			continue
		temporal.register_target(id,ambient.objects[id].label,func(): return Rect2() if focus_cast else _screen_rect(ambient.object_rect(id)),func(): return ambient.capture(id),func(state): ambient.restore(id,state),func(dt): ambient.advance_local(id,dt),"scene")
	temporal.card_applied.connect(_on_card_applied)
	temporal.register_target("player","月璃",func(): return Rect2() if focus_cast else _screen_rect(player.hitbox()),func(): return _capture_player(),func(state): _restore_player(state),func(dt): _advance_player_local(dt),"hero")

func _capture_player() -> Dictionary:
	var state := {}
	for key in ["position","velocity","grounded","facing","stride_phase","elapsed","run_blend","animation","jump_elapsed","landing_remaining","idle_authority_phase","idle_authority_pulse","action_remaining","action_animation","authority_idle_elapsed","authority_gesture_elapsed","authority_intensity"]:
		state[key] = player.get(key)
	state["trace_position"] = player.hitbox().get_center()
	state["gallery_depth"] = gallery_depth
	state["fork_navigation"] = fork_navigation.capture()
	if player.continuous_motion != null: state["rig"] = _capture_rig(player.continuous_motion)
	return state

func _restore_player(state: Dictionary) -> void:
	for key in state:
		if key not in ["rig","fork_navigation","gallery_depth","trace_position"]: player.set(key,state[key])
	_set_gallery_depth(float(state.get("gallery_depth",0.0)))
	if state.has("rig") and player.continuous_motion != null:
		_restore_rig(player.continuous_motion,state.rig)
	if state.has("fork_navigation"):
		fork_navigation.restore(state.fork_navigation)
		_sync_fork_collisions()
	player.refresh_authority_presentation()

func _advance_player_local(delta: float) -> void:
	var remaining := delta
	while remaining > 0.000001:
		var dt := minf(remaining,1.0/120.0)
		_advance_fork_player(dt)
		player.position.x = clampf(player.position.x,30,23970)
		remaining -= dt

func _capture_enemy(id: String) -> Dictionary:
	var state: Dictionary = _enemy_states[id].duplicate(true)
	state.position = previews[id].position
	state.trace_position = state.position - Vector2(0,110)
	state.feedback = {}
	for key in ["motion_state","motion_velocity","motion_facing","animation_state","animation_elapsed","feedback_remaining","_frame_clock","_frame_index","_idle_clock","_idle_index"]:
		state.feedback[key] = previews[id].get(key)
	if previews[id].continuous_motion != null: state.rig = _capture_rig(previews[id].continuous_motion)
	return state

func _restore_enemy(id: String,state: Dictionary) -> void:
	_enemy_states[id] = state.duplicate(true)
	var actor = previews[id]
	actor.position = state.position
	if state.has("feedback"):
		for key in state.feedback: actor.set(key,state.feedback[key])
	else: actor.set_motion_state("idle",state.velocity,state.facing)
	if actor.continuous_motion != null and state.has("rig"):
		_restore_rig(actor.continuous_motion,state.rig)

func _capture_rig(rig) -> Dictionary:
	var value := {}
	for key in ["clock","phase","state","speed","facing","state_time","movement_blend","vertical_speed","authority_pulse"]:
		value[key] = rig.get(key)
	if rig is PixelActor:
		value["transition"] = rig.transition
		value["transition_time"] = rig.transition_time
	return value

func _restore_rig(rig,value: Dictionary) -> void:
	for key in value: rig.set(key,value[key])
	# Restore has no simulation delta. Resample the recorded mesh or authored frame.
	rig.visual_accumulator = 1.0
	rig._sample()

func _advance_enemy(id: String,delta: float) -> void:
	var actor = previews[id]
	if delta <= 0 or not actor.visible or absf(actor.position.x-player.position.x)>1800: return
	# All hostile simulation, hit resolution and animation share this local clock.
	var remaining := delta
	while remaining > 0.000001 and not paused:
		var step := minf(remaining,1.0/120.0)
		_step_enemy(id,step)
		remaining -= step
	actor.modulate.a = 0.9

func _enemy_surface(origin: Vector2) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_distance := INF
	for entry in terrain:
		var points: PackedVector2Array = entry.points
		if origin.x < points[0].x or origin.x > points[-1].x: continue
		var distance := absf(_surface_y(points,origin.x)-origin.y)
		if distance < best_distance:
			best = points
			best_distance = distance
	return best

func _surface_y(points: PackedVector2Array,x: float) -> float:
	for i in range(points.size()-1):
		if x >= points[i].x and x <= points[i+1].x:
			return lerpf(points[i].y,points[i+1].y,(x-points[i].x)/(points[i+1].x-points[i].x))
	return INF

func _enemy_bounds(state: Dictionary) -> Vector2:
	var points: PackedVector2Array = state.surface
	var reach: float = 100.0 if state.origin.x > 3000 and state.origin.x < 3240 else 245.0 if state.origin.x < 1850 else 460.0
	var bounds := Vector2(maxf(points[0].x+28,float(state.origin.x)-reach),minf(points[-1].x-28,float(state.origin.x)+reach))
	for gate in _gates:
		if _gate_open(gate): continue
		if float(gate.x)<float(state.origin.x): bounds.x = maxf(bounds.x,float(gate.x)+42)
		else: bounds.y = minf(bounds.y,float(gate.x)-42)
	return bounds

func _enemy_transition(id: String,next: String) -> void:
	var state: Dictionary = _enemy_states[id]
	state.state = next
	state.state_time = 0.0
	state.velocity = Vector2.ZERO
	if next == "windup":
		state.facing = 1.0 if player.position.x>=previews[id].position.x else -1.0
		_enemy_attack_serials[id] += 1
		state.serial = _enemy_attack_serials[id]
		state.hit = false
	if next in ["windup","strike","recover"]:
		previews[id].play_animation("attack" if next == "strike" else next)

func _step_enemy(id: String,delta: float) -> void:
	var actor = previews[id]
	var state: Dictionary = _enemy_states[id]
	state.state_time += delta
	var bounds := _enemy_bounds(state)
	var player_surface := _surface_y(state.surface,player.position.x)
	var same_layer := is_finite(player_surface) and absf(player.position.y-player_surface)<100.0
	var visible_player: bool = same_layer and player.position.x>=bounds.x and player.position.x<=bounds.y and absf(player.position.x-actor.position.x)<=580.0
	var distance: float = player.position.x-actor.position.x
	state.velocity = Vector2.ZERO
	match str(state.state):
		"patrol":
			if visible_player: _enemy_transition(id,"chase")
			else:
				var left := maxf(bounds.x,float(state.origin.x)-170)
				var right := minf(bounds.y,float(state.origin.x)+170)
				if actor.position.x<=left: state.patrol_direction = 1.0
				elif actor.position.x>=right: state.patrol_direction = -1.0
				state.velocity.x = float(state.patrol_direction)*48.0
		"chase":
			if not visible_player: _enemy_transition(id,"leash")
			elif absf(distance)<=125.0: _enemy_transition(id,"windup")
			else:
				state.facing = signf(distance)
				state.velocity.x = float(state.facing)*(62.0 if id=="boss" else 82.0)
		"windup":
			if float(state.state_time)>=0.65: _enemy_transition(id,"strike")
		"strike":
			if not state.hit and float(state.state_time)>=0.08:
				# Low directional swipe: jumping clear or crossing behind avoids it.
				state.hit = true
				var left: float = actor.position.x+20 if state.facing>0 else actor.position.x-165
				var swipe := Rect2(left,actor.position.y-75,145,65)
				if same_layer and player.position.x>=bounds.x and player.position.x<=bounds.y and swipe.intersects(get_player_hitbox()):
					enemy_attack_hit.emit(id,id+":"+str(state.serial),2 if id=="outer_patrol" else 3)
					if paused: return
			if float(state.state_time)>=0.32: _enemy_transition(id,"recover")
		"recover":
			if float(state.state_time)>=0.75: _enemy_transition(id,"chase" if visible_player else "leash")
		"leash":
			if visible_player: _enemy_transition(id,"chase")
			elif absf(actor.position.x-float(state.origin.x))<4: _enemy_transition(id,"patrol")
			else:
				state.facing = signf(float(state.origin.x)-actor.position.x)
				state.velocity.x = float(state.facing)*65.0
	var next_x := clampf(actor.position.x+float(state.velocity.x)*delta,bounds.x,bounds.y)
	actor.position = Vector2(next_x,_surface_y(state.surface,next_x))
	var motion := "walk" if absf(state.velocity.x)>0.1 else "idle"
	if state.state in ["windup","strike","recover"]:
		motion = "attack" if state.state == "strike" else str(state.state)
	actor.set_motion_state(motion,state.velocity,state.facing)
	actor.advance(delta)

func has_hostile_attention() -> bool:
	for id in _enemy_states:
		if previews[id].visible and _enemy_states[id].state in ["chase","windup","strike","recover"]: return true
	return false

func reset_enemy_encounters() -> void:
	for id in _enemy_initial:
		_enemy_attack_serials[id] = 0
		_restore_enemy(id,_enemy_initial[id].duplicate(true))
		temporal.reset_target_history("enemy_"+id)

func proximity_fork() -> Dictionary:
	if paused or player == null or active_encounter != "": return {"visible":false}
	var hint: Dictionary = fork_navigation.proximity(player.position,player.grounded)
	hint["route_active"] = is_branch_travelling()
	return hint

func choose_branch(direction: int) -> bool:
	var hint := proximity_fork()
	if player == null or not hint.get("visible",false): return false
	if not fork_navigation.begin(hint,direction,player.position): return false
	_sync_fork_collisions()
	player.set_input(float(fork_navigation.active.axis),false)
	branch_chosen.emit(str(hint.id),direction)
	return true

func _sync_fork_collisions() -> void:
	if player == null: return
	for id in _fork_bodies:
		for body in _fork_bodies[id]:
			if fork_navigation.selected.has(id) or fork_navigation.selected.keys().any(func(route): return Map.parent_route(route) == id):
				player.remove_collision_exception_with(body)
			else: player.add_collision_exception_with(body)

func _advance_fork_player(delta: float) -> void:
	if paused: return
	if player.jump_queued and player.grounded:
		fork_navigation.jumping = true
	if fork_navigation.jumping and player.velocity.y >= 0 and not player.grounded:
		var id: String = fork_navigation.landing_route(player.position)
		if fork_navigation.select(id): _sync_fork_collisions()
	player.advance(delta)
	if player.grounded:
		var landed: String = player.floor_route
		if fork_navigation.jumping and landed in _fork_bodies: branch_chosen.emit(landed,-1)
		fork_navigation.jumping = false
		if not fork_navigation.active.is_empty():
			var route: Dictionary = fork_navigation.active
			if (player.position.x-float(route.target_x))*float(route.axis)>=0:
				if route.lower:
					landed = Map.parent_route(route.id)
				fork_navigation.active.clear()
				player.set_input(fork_navigation.manual_axis,false)
		if fork_navigation.active.is_empty() and fork_navigation.select(landed if landed in _fork_bodies else ""):
			_sync_fork_collisions()

	if player.grounded:
		var target := _floor_depth() if player.floor_route in _fork_bodies else 0.0
		_set_gallery_depth(move_toward(gallery_depth,target,delta*2.5))

func _floor_depth() -> float:
	return smoothstep(0.0,340.0,Map.ground_y(player.position.x)-player.position.y)

func _set_gallery_depth(depth: float) -> void:
	gallery_depth = depth
	player.presentation.scale = Vector2.ONE*lerpf(1.0,0.78,depth)
	player.presentation.modulate = Color.WHITE.lerp(Color(0.87,0.90,1.0),depth)

func is_branch_travelling() -> bool:
	return fork_navigation.jumping or not fork_navigation.active.is_empty()
