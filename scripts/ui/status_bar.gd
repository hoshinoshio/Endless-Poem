extends Control
## Character status bar (top-left): portrait medallion in a gear ring, name,
## region and a segmented life gauge. Updated by signals, never polled.
const Brass = preload("res://scripts/ui/brass/brass.gd")
const PORTRAIT = "res://assets/menu/moonli_prayer_v1.png"
## Face crop inside the portrait texture, in texture pixels.
const FACE := Rect2(372, 150, 378, 378)
const MEDAL := 46.0
const GAUGE := Rect2(174, 59, 216, 16)
var mana := 1.0
var reserved := 0.0
var magic_unlocked := false
var hp := 0.0
var hp_max := 1.0
var trail := 0.0
var region := ""
var character := "月璃"
var _gear_angle := 0.0
var _gear_target := 0.0
var _flash := 0.0
var _texture: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(430, 118)
	size = custom_minimum_size
	if ResourceLoader.exists(PORTRAIT): _texture = load(PORTRAIT)
	set_process(false)

func set_hp(current: float, maximum: float) -> void:
	var drop := current < hp
	hp_max = maxf(1.0, maximum)
	if drop:
		_flash = 1.0
		_gear_target -= TAU / 12.0
	else:
		trail = current
	hp = current
	set_process(true)
	queue_redraw()

func set_region(text: String) -> void:
	region = text
	queue_redraw()

func _process(delta: float) -> void:
	trail = move_toward(trail, hp, delta * hp_max * 0.45) if _flash < 0.6 else trail
	_flash = maxf(0.0, _flash - delta * 1.6)
	_gear_angle = lerpf(_gear_angle, _gear_target, minf(1.0, delta * 8.0))
	queue_redraw()
	if trail == hp and _flash == 0.0 and absf(_gear_angle - _gear_target) < 0.001: set_process(false)

func _draw() -> void:
	var c := Vector2(58, 56)
	# Plaque behind the text, cut like every other brass plate.
	var plaque := Rect2(Vector2(70, 14), Vector2(350, 98))
	var pts := Brass.bevel(plaque, 12)
	Brass.fill_gradient(self, pts, Color(Brass.INK_RAISED, 0.9), Color(Brass.INK_DEEP, 0.9))
	Brass.brass_stroke(self, pts, 1.5, 0.85)
	# Medallion: gear ring, polished bezel, portrait clipped to a circle.
	Brass.gear(self, c, MEDAL + 9, 18, _gear_angle, Brass.BRASS_MID, 1.8, 0, true)
	draw_circle(c, MEDAL + 2, Brass.BRASS_DK)
	draw_arc(c, MEDAL, 0, TAU, 96, Brass.BRASS, 3.0, true)
	draw_arc(c, MEDAL + 1, PI * 0.95, PI * 1.8, 48, Color(Brass.BRASS_HI, 0.9), 1.5, true)
	_draw_portrait(c, MEDAL - 3)
	if _flash > 0.0: draw_circle(c, MEDAL - 3, Color(Brass.EMBER, _flash * 0.35))
	# Name and region.
	var f := Brass.FONT
	draw_string(f, Vector2(121, 44), character, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Brass.TEXT)
	draw_string(f, Vector2(194, 44), region, HORIZONTAL_ALIGNMENT_LEFT, GAUGE.size.x - 64, 18, Brass.TEXT_MUTED)
	# Life gauge: sunk groove, trail, fill, segment ribs, readout.
	var groove := Brass.bevel(GAUGE, 4)
	Brass.fill_gradient(self, groove, Brass.INK_SUNK, Brass.INK_RAISED)
	var inner := GAUGE.grow(-3)
	var ratio := clampf(hp / hp_max, 0.0, 1.0)
	var trail_ratio := clampf(trail / hp_max, 0.0, 1.0)
	if trail_ratio > ratio:
		draw_rect(Rect2(inner.position + Vector2(inner.size.x * ratio, 0), Vector2(inner.size.x * (trail_ratio - ratio), inner.size.y)), Color(Brass.BRASS_HI, 0.55))
	if ratio > 0.0:
		var low := ratio < 0.3
		var top := Color("f69c74") if low else Color("dc7973")
		var bottom := Color("8c3138")
		Brass.fill_gradient(self, Brass.bevel(Rect2(inner.position, Vector2(inner.size.x * ratio, inner.size.y)), 2), top, bottom)
		draw_line(inner.position + Vector2(1, 1), inner.position + Vector2(inner.size.x * ratio - 1, 1), Color(1, 1, 1, 0.25), 1.0, true)
	for i in range(1, 5):
		var x := inner.position.x + inner.size.x * i / 5.0
		draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(Brass.INK_SUNK, 0.85), 2.0)
	draw_polyline(Brass.closed(groove), Brass.BRASS_LINE, 1.0, true)
	draw_string(f, Vector2(120, 73), "生命", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Brass.TEXT_MUTED)
	draw_string(f, Vector2(178, 72), "%d / %d" % [int(hp), int(hp_max)], HORIZONTAL_ALIGNMENT_CENTER, 208, 13, Color.WHITE)
	var bar := Rect2(174, 85, 216, 14)
	draw_rect(bar, Brass.INK_SUNK)
	var available := maxf(0.0, mana - reserved) if magic_unlocked else 0.0
	if magic_unlocked and mana > 0.0:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * mana, bar.size.y)), Color("688892"))
	if available > 0.0:
		Brass.fill_gradient(self, Brass.bevel(Rect2(bar.position, Vector2(bar.size.x * available, bar.size.y)), 1), Color("67bada"), Color("286399"))
	draw_rect(bar, Brass.BRASS_LINE, false)
	draw_string(f, Vector2(120, 98), "魔力", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Brass.TEXT_MUTED)
	var value := "%d / 100" % roundi(available * 100.0) if magic_unlocked else "未觉醒"
	draw_string(f, Vector2(178, 97), value, HORIZONTAL_ALIGNMENT_CENTER, 208, 13, Color.WHITE)

func set_mana(current: float, channelled: float, unlocked: bool) -> void:
	if mana == current and reserved == channelled and magic_unlocked == unlocked: return
	mana = current
	reserved = channelled
	magic_unlocked = unlocked
	queue_redraw()

func _draw_portrait(c: Vector2, r: float) -> void:
	if _texture == null:
		draw_circle(c, r, Brass.INK)
		return
	var ts := _texture.get_size()
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 48:
		var d := Vector2.from_angle(TAU * i / 48.0)
		pts.append(c + d * r)
		uvs.append((FACE.get_center() + d * FACE.size.x * 0.5) / ts)
	draw_circle(c, r, Color("2a3550"))
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, _texture)
