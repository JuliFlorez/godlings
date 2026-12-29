extends Decoration
class_name Dock
## El muelle: sale de la orilla de adelante de la isla hacia el mar (se coloque donde se coloque, se
## acomoda ahí, y la sigue si la isla crece: ver snap) y tiene una canoa amarrada al costado (ver Canoe).
## De día los grandes salen a pescar mar adentro (ver VillagerCanoe). Si la canoa se hunde, al rato
## aparece otra.

const LENGTH := 50.0              # De la orilla a la punta
const HALF_W := 17.0              # Medio ancho en la orilla...
const HALF_W_END := 20.0          # ...y en la punta, que está más cerca de la cámara
const INSET := 22.0               # Lo que queda el origen adentro de la isla (la base, justo en la orilla)
const SPAN := 0.55                # Hasta esta parte del medio ancho de la isla (más allá, la orilla mira al costado)
const GAP := 110.0                # Entre un muelle y otro (tiene que entrar la canoa)
const MOORING := Vector2(54, LENGTH + 2.0)   # Dónde flota la canoa amarrada, desde la base
const REBUILD := 45.0             # Lo que tarda en haber otra canoa

const C_PLANK := Color(0.7, 0.48, 0.26)
const C_POST := Color(0.45, 0.28, 0.14)

var canoe: Canoe
var _rebuild := 0.0

func _init() -> void:
	kind = "dock"
	_fruit_size.assign([0.0])   # (Para el dibujo: la canoa va aparte)

func _ready() -> void:
	super()
	if not ghost:
		add_to_group("dock")

func _process(dt: float) -> void:
	super(dt)
	if ghost or not is_in_group("dock"):
		return
	if not moving:
		global_position = snap(global_position, Coconut.island_poly)
	if is_instance_valid(canoe):
		return
	_rebuild -= dt
	if _rebuild <= 0.0:
		_rebuild = REBUILD
		canoe = Canoe.new()
		canoe.dock = self
		get_parent().add_child(canoe)

## En su lugar (no lo están moviendo ni lo quitaron).
func usable() -> bool:
	return is_in_group("dock") and not moving and not is_queued_for_deletion()

## Dónde queda la canoa amarrada (en el agua).
func mooring() -> Vector2:
	return door() + MOORING

## Dónde se para v (su centro) en el muelle: 0 en la orilla, en la arena, y 1 en la punta.
func stand_at(k: float, v: Villager) -> Vector2:
	return door() + Vector2(0, lerpf(-4.0, LENGTH - 6.0, k) - (Villager.FEET - 2.0) * v.scale.y)

# ---- Dónde va ----
func snap(p: Vector2, poly: PackedVector2Array) -> Vector2:
	return snap_to(p, poly)

## El lugar para el muelle más cerca de p: en la orilla de adelante, lejos de las puntas.
static func snap_to(p: Vector2, poly: PackedVector2Array) -> Vector2:
	if poly.size() < 3:
		return p
	var left := INF
	var right := -INF
	for q in poly:
		left = minf(left, q.x)
		right = maxf(right, q.x)
	var mid := (left + right) * 0.5
	var reach := (right - left) * 0.5 * SPAN
	var x := clampf(p.x, mid - reach, mid + reach)
	return Vector2(x, front_y(poly, x) - INSET)

## El borde de adelante de la isla en x (-INF si ahí no hay isla).
static func front_y(poly: PackedVector2Array, x: float) -> float:
	var y := -INF
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if minf(a.x, b.x) <= x and x <= maxf(a.x, b.x) and not is_equal_approx(a.x, b.x):
			y = maxf(y, lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
	return y

func gap_to(other: Decoration) -> float:
	return GAP if other is Dock else super(other)

# ---- El dibujo ----
## El muelle, desde la orilla (el origen) para adelante. with_canoe: también la canoa (en la tienda y
## colocándolo).
static func paint_dock(ci: CanvasItem, v: float, with_canoe: bool) -> void:
	var ink := C_HUT_INK
	for side: float in [-1.0, 1.0]:   # Las patas de la punta, metidas en el agua
		var x := side * (HALF_W_END - 3.0)
		ci.draw_rect(Rect2(x - 3.0, LENGTH - 2.0, 6, 14), C_POST.darkened(0.15))
		ci.draw_rect(Rect2(x - 3.0, LENGTH - 2.0, 6, 14), ink, false, 1.0)
		ci.draw_line(Vector2(x - 6.0, LENGTH + 12.0), Vector2(x + 6.0, LENGTH + 12.0), Color(1, 1, 1, 0.55), 1.6, true)
	var n := 8
	for i in n:   # Las tablas
		var a := i / float(n)
		var b := (i + 1) / float(n)
		var y0 := a * LENGTH
		var y1 := b * LENGTH - 0.8
		var w0 := lerpf(HALF_W, HALF_W_END, a) + sin(i * 2.7 + v * 9.0) * 1.2
		var pts := PackedVector2Array([Vector2(-w0, y0), Vector2(w0, y0), Vector2(w0 + 0.3, y1), Vector2(-w0 - 0.3, y1)])
		var col := C_PLANK.lerp(C_PLANK.darkened(0.22), fposmod(i * 0.37 + v, 1.0))
		ci.draw_colored_polygon(pts, col)
		ci.draw_line(Vector2(-w0 + 1.0, y0 + 1.0), Vector2(w0 - 1.0, y0 + 1.0), col.lightened(0.2), 1.0)
		pts.append(pts[0])
		ci.draw_polyline(pts, ink, 1.0, true)
	ci.draw_rect(Rect2(-HALF_W_END - 0.5, LENGTH, HALF_W_END * 2.0 + 1.0, 4), C_POST)   # El canto
	ci.draw_rect(Rect2(-HALF_W_END - 0.5, LENGTH, HALF_W_END * 2.0 + 1.0, 4), ink, false, 1.0)
	for p: Vector2 in [Vector2(-HALF_W, 8), Vector2(HALF_W, 8), Vector2(-HALF_W_END, LENGTH), Vector2(HALF_W_END, LENGTH)]:   # Los postes
		ci.draw_rect(Rect2(p.x - 3.0, p.y - 13.0, 6, 15), C_POST)
		ci.draw_rect(Rect2(p.x - 3.0, p.y - 13.0, 6, 15), ink, false, 1.0)
		ci.draw_line(Vector2(p.x - 3.0, p.y - 7.0), Vector2(p.x + 3.0, p.y - 7.0), Color(0.86, 0.76, 0.5), 2.0)
	if with_canoe:
		Canoe.paint_back(ci, MOORING)
		Canoe.paint_front(ci, MOORING)
