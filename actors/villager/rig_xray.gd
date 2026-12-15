extends Node2D
class_name RigXRay
## Esqueleto que se le ve al electrocutarse, en los cuadros en que el cuerpo se pone oscuro
## (ver waterline.gdshader). Uno por hueso, así cada parte sigue a su miembro; en px de
## villager.png relativos al pivote de cada hueso.
const BONE := Color(0.92, 0.97, 1.0)
const GLOW := Color(0.5, 0.78, 1.0, 0.45)
const HOLE := Color(0.05, 0.08, 0.22)   # Cuencas y huecos: el color de la silueta
const W := 30.0       # Grosor de los huesos
const HALO := 22.0    # Resplandor alrededor
var part := ""

var _lines: Array[PackedVector2Array] = []   # Huesos largos
var _widths: Array[float] = []
var _knobs: Array[Vector3] = []              # Articulaciones: x, y, radio
var _blobs: Array[PackedVector2Array] = []   # Partes rellenas (cráneo, pelvis)
var _holes: Array[PackedVector2Array] = []   # Huecos encima de lo relleno
var _cuts: Array[PackedVector2Array] = []    # Rayitas de hueco (dientes, vértebras)

func _ready() -> void:
	match part:
		"head": _skull()
		"torso": _torso()
		"arm_l": _arm(-1.0, 138.0, 228.0)
		"arm_r": _arm(1.0, 152.0, 232.0)
		"leg_l": _leg(1.0)   # (Los dos pies apuntan para adelante, ver VillagerRig._ready)
		"leg_r": _leg(1.0)

func _draw() -> void:
	for b in _blobs:
		var halo := Geometry2D.offset_polygon(b, HALO)
		if not halo.is_empty():
			draw_colored_polygon(halo[0], GLOW)
	for i in _lines.size():
		draw_polyline(_lines[i], GLOW, _widths[i] + HALO * 2.0, true)
	for k in _knobs:
		draw_circle(Vector2(k.x, k.y), k.z + HALO, GLOW, true, -1.0, true)
	for b in _blobs:
		draw_colored_polygon(b, BONE)
	for i in _lines.size():
		draw_polyline(_lines[i], BONE, _widths[i], true)
	for k in _knobs:
		draw_circle(Vector2(k.x, k.y), k.z, BONE, true, -1.0, true)
	for h in _holes:
		draw_colored_polygon(h, HOLE)
	for c in _cuts:
		draw_polyline(c, HOLE, 9.0, true)

func _line(pts: Array, w := W) -> void:
	_lines.append(PackedVector2Array(pts))
	_widths.append(w)

func _skull() -> void:
	var cranium := _ellipse(Vector2(0, -250), Vector2(225, 200))
	var jaw := PackedVector2Array([Vector2(-150, -140), Vector2(150, -140), Vector2(132, -32),
			Vector2(60, -6), Vector2(-60, -6), Vector2(-132, -32)])
	var merged := Geometry2D.merge_polygons(cranium, jaw)
	_blobs.append(merged[0] if not merged.is_empty() else cranium)
	_holes.append(_ellipse(Vector2(-139, -185), Vector2(68, 62)))   # Cuencas de los ojos
	_holes.append(_ellipse(Vector2(154, -193), Vector2(64, 62)))
	_holes.append(PackedVector2Array([Vector2(8, -152), Vector2(-20, -106), Vector2(36, -106)]))   # Nariz
	_cuts.append(PackedVector2Array([Vector2(-105, -66), Vector2(115, -66)]))   # Dientes
	for x in range(-90, 111, 33):
		_cuts.append(PackedVector2Array([Vector2(x, -92), Vector2(x, -42)]))

func _torso() -> void:
	_line([Vector2(0, -262), Vector2(0, 30)], W * 1.1)   # Columna
	for i in 9:
		var y := -238.0 + i * 32.0
		_cuts.append(PackedVector2Array([Vector2(-14, y), Vector2(14, y)]))
	for side: float in [-1.0, 1.0]:
		_line([Vector2(side * 10, -246), Vector2(side * 100, -226)], W * 0.8)   # Clavícula
		for i in 4:   # Costillas: salen de la columna, se abren y vuelven hacia adelante
			var y0 := -196.0 + i * 38.0
			var rx := 128.0 - i * 12.0
			var rib := []
			for s in 9:
				var a := lerpf(-PI * 0.5, PI * 0.32, s / 8.0)
				rib.append(Vector2(side * rx * cos(a), y0 + 30.0 * sin(a)))
			_line(rib, W * 0.75)
		# Pelvis
		_blobs.append(_ellipse(Vector2(side * 60, 15), Vector2(62, 42)))
		_holes.append(_ellipse(Vector2(side * 58, 22), Vector2(20, 16)))
	_blobs.append(PackedVector2Array([Vector2(-26, -12), Vector2(26, -12), Vector2(0, 42)]))   # Sacro

## side: -1 el brazo izquierdo (va hacia -x), 1 el derecho. wrist / tip: x de la muñeca y
## de la punta de los dedos.
func _arm(side: float, wrist: float, tip: float) -> void:
	var elbow := wrist * 0.52
	_line([Vector2(side * 8, 0), Vector2(side * elbow, 2)])   # Húmero
	_line([Vector2(side * elbow, -6), Vector2(side * (wrist - 6), -8)], W * 0.6)   # Antebrazo
	_line([Vector2(side * elbow, 8), Vector2(side * (wrist - 6), 9)], W * 0.6)
	_knobs.append(Vector3(side * 8, 0, 19))
	_knobs.append(Vector3(side * elbow, 1, 16))
	_knobs.append(Vector3(side * wrist, 0, 15))
	for f: float in [-1.0, -0.35, 0.35, 1.0]:   # Dedos
		_line([Vector2(side * (wrist + 8), f * 12), Vector2(side * tip, f * 22)], W * 0.4)
	_line([Vector2(side * (wrist + 10), -12), Vector2(side * (wrist + 40), -30)], W * 0.4)   # Pulgar

func _leg(side: float) -> void:
	_line([Vector2(-side * 2, 4), Vector2(side * 4, 62)])    # Fémur
	_line([Vector2(side * 4, 66), Vector2(side * 2, 112)], W * 0.8)   # Tibia
	_knobs.append(Vector3(side * 4, 64, 17))
	_knobs.append(Vector3(side * 2, 116, 15))
	_line([Vector2(side * 5, 122), Vector2(side * 68, 130)], W * 0.6)   # Pie

static func _ellipse(c: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts
