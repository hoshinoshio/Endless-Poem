extends RefCounted

const SIZE := Vector2(24000, 2700)
const NAMES := ["观测环外缘与折光止摆室", "望港灯廊", "恒温滴漏塔", "事故断桥", "桥拱检修坊与沉钟回收井", "观测环高台", "报时前廊", "主钟坛"]
const ANCHORS := {
	"observation_ring": Vector2(16040, 1620), "telescope": Vector2(15255, 1900),
	"musheng": Vector2(16600, 1900), "tower_clock": Vector2(22900, 1330),
	"time_anchor": Vector2(22900, 1900), "boss": Vector2(22150, 1900),
}
const HUBS := {
	"pendulum": Vector2(2760, 1900), "lamp": Vector2(4200, 1900), "tower": Vector2(8250, 1740),
	"bridge": Vector2(9580, 1900), "forge": Vector2(12480, 1900), "dock": Vector2(14630, 2420),
	"ring": Vector2(15550, 1900), "corridor": Vector2(18700, 1900),
}
const HUB_NAMES := {
	"pendulum":"折光止摆室", "lamp":"望港灯台", "tower":"恒温滴漏塔", "bridge":"事故断桥",
	"forge":"桥拱检修坊", "dock":"崖底船坞", "ring":"观测环高台", "corridor":"报时前廊",
}

static func _points(coords: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for pair in coords: result.append(Vector2(pair[0], pair[1]))
	return result

static func ground_sections() -> Array:
	return [
		_points([[0,1900],[1960,1900],[2030,2010],[2210,2010],[2320,1900],[4450,1900],[4650,2070],[4880,2070],[5090,1900],[8100,1900],[8200,1740],[8400,1740]]),
		_points([[9020,1900],[9880,1900],[10000,2080],[10150,2160],[10560,2160],[10720,1900],[13380,1900]]),
		_points([[13380,2480],[14080,2480],[14250,2420],[14770,2420],[14960,2380]]),
		_points([[14165,1900],[14960,1900]]),
		_points([[14960,1900],[24000,1900]]),
	]

static func ground_y(x: float) -> float:
	for section in ground_sections():
		var y := surface_y(section, x)
		if y != INF: return y
	return 1900.0

static func platform_paths() -> Array:
	return [
		_path("tutorial_upper","上行高台","",[[1300,1900],[1490,1710],[1700,1710],[1870,1900]]),
		_path("pendulum_gallery","折光室二层廊桥","",[[2220,1620],[2460,1620],[2560,1640],[2700,1900]], false),
		_path("lamp_middle","中层检修灯廊","",[[4450,1900],[4760,1860],[5120,1860],[5340,1900]]),
		_path("lamp_upper","顶层信标室","lamp_middle",[[4590,1882],[4930,1590],[5190,1590],[5300,1893]]),
		_path("wind_duct","风道检修台","",[[6510,1680],[6740,1680]], false),
		_path("tower_niche","滴漏塔高龛","",[[7540,1900],[7720,1670],[7940,1670],[8090,1900]]),
		_path("well_entry","井口踏台","",[[13380,2140],[13590,2140]], false),
		_path("well_core","沉钟井心台","",[[13875,2200],[14100,2200]], false),
		_path("well_step","井壁登梯台","",[[14130,2170],[14240,2170]], false),
		_path("dock_access","船坞井壁侧道","",[[14210,2280],[14410,2350],[14530,2420]], false),
		_path("ring_inner","观测环内径","",[[15400,1900],[15700,1730],[16050,1730],[16250,1900]]),
		_path("chime_gallery","报时侧廊","",[[18220,1900],[18420,1730],[18880,1730],[19120,1900]]),
		_path("altar_terrace","主钟坛阶台","",[[21960,1900],[22160,1760],[22560,1760],[22780,1900]]),
	]

static func _path(id: String, label: String, parent: String, coords: Array, fork := true) -> Dictionary:
	var points := _points(coords)
	return {"id":id, "label":label, "parent":parent, "points":points, "fork":fork, "landing":points[points.size()/2]}

static func fork_paths() -> Array:
	return platform_paths().filter(func(path): return path.fork)

static func parent_route(id: String) -> String:
	for path in fork_paths():
		if path.id == id: return path.parent
	return ""

static func surface_y(points: PackedVector2Array, x: float) -> float:
	if points.is_empty() or x < points[0].x or x > points[-1].x: return INF
	for i in range(points.size() - 1):
		if x <= points[i+1].x:
			return lerpf(points[i].y, points[i+1].y, inverse_lerp(points[i].x, points[i+1].x, x))
	return INF

static func encounters() -> Dictionary:
	var result := {}
	for row in [["outer_patrol",1590,1900,0,300],["narrow_bridge",3130,1900,1,220],["lamp_patrol",5570,1900,1,360],["canal_patrol",7020,1900,2,380],["bridge_patrol",11320,1900,3,440],["chime_patrol",19520,1900,6,500]]:
		var center := Vector2(row[1], row[2])
		var width := float(row[4])
		result[row[0]] = {"rect":Rect2(center-Vector2(width/2,500),Vector2(width,510)), "floor_y":center.y, "spawns":[center], "region":row[3], "trigger":center}
	return result

static func interactions() -> Dictionary:
	return {}

static func gates() -> Array:
	return []
