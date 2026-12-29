extends Node2D
class_name Canoe
## La canoa de un muelle (ver Dock): espera amarrada, y la lleva el que sale a pescar (ver
## VillagerCanoe). El tiburón la embiste (ver ram): al segundo golpe se da vuelta y el que iba queda en
## el agua. Dada vuelta se hunde; si queda vacía (te llevaste al que iba), vuelve sola, de a poco.
## Se dibuja en dos partes, la de atrás y la de adelante, con el que rema en el medio (por el orden por
## Y de Props): por eso el nodo queda BACK más arriba que el agua donde flota (spot). No se guarda: al
## cargar aparece amarrada.

enum State { MOORED, OUT, ADRIFT, SUNK }

const BACK := 26.0
const SEAT := -21.0               # El centro del que va, respecto al agua
const RAMS := 2                   # Los golpes que aguanta
const STUN := 0.9                 # Después de un golpe, un momento no avanza
const HEAL_TIME := 25.0           # Se olvida de un golpe después de esto
const DRIFT_SPEED := 22.0
const SINK_TIME := 4.0
const LEN := 38.0                 # Medio largo
const C_HULL := Color(0.62, 0.35, 0.17)
const C_INSIDE := Color(0.33, 0.18, 0.09)
const C_PAINT := Color(0.95, 0.86, 0.62)

var dock: Dock
var state := State.MOORED
var spot := Vector2.ZERO          # Dónde flota
var rower: Villager
var haul := 0                     # Los peces que lleva
var bumps := 0
var _heal := 0.0
var _stun := 0.0
var _side := 1.0                  # Para dónde la empujó el último golpe
var _tilt := 0.0                  # Lo que la hamacó un golpe
var _tilt_v := 0.0
var _t := randf() * TAU
var _sunk := 0.0
var _front: Node2D

func _ready() -> void:
	add_to_group("canoe")
	y_sort_enabled = true
	_front = Node2D.new()
	_front.position = Vector2(0, BACK + 2.0)
	_front.draw.connect(_draw_front)
	add_child(_front)
	if dock:   # (La de los visitantes no tiene: ver VisitorBoat)
		spot = dock.mooring()
	_place()
	modulate.a = 0.0

## Se la puede llevar alguien: amarrada en un muelle que está en su lugar.
func ready_to_go() -> bool:
	return state == State.MOORED and rower == null and is_instance_valid(dock) and dock.usable()

func board(v: Villager) -> void:
	rower = v
	state = State.OUT
	haul = 0

## La dejó: en el muelle queda amarrada, y en el agua, a la deriva.
func leave() -> void:
	rower = null
	haul = 0
	if state == State.OUT:
		state = State.ADRIFT

## Donde va sentado el que rema (su centro), con lo que se hamaca.
func seat() -> Vector2:
	return spot + Vector2(0, _bob()) + Vector2(0, SEAT).rotated(rotation)

## Donde va v (ver VisitorBoat, que lleva a varios).
func seat_of(_v: Villager) -> Vector2:
	return seat()

## El largo del dibujo, veces una canoa común (ídem).
func _length() -> float:
	return 1.0

## Va hacia to. true si llegó.
func move_to(to: Vector2, speed: float, dt: float) -> bool:
	if _stun > 0.0:
		return false   # Recién la embistieron: se hamaca
	spot = spot.move_toward(to, speed * dt)
	return spot.distance_to(to) < 1.0

## En el mar con alguien arriba (la ve el tiburón).
func at_sea() -> bool:
	return state == State.OUT and is_instance_valid(rower) and rower.boat == self

## El tiburón la embiste, nadando hacia side. true si la dio vuelta.
func ram(side: float) -> bool:
	bumps += 1
	_heal = HEAL_TIME
	_stun = STUN
	_tilt_v += side * 5.0
	_side = side
	Sea.ripple_at(self, spot, 1.0)
	if is_instance_valid(rower):
		VillagerFish.splash_at(rower, spot, 18, -8.0, 0.8)
	if bumps < RAMS:
		return false
	if is_instance_valid(rower):
		rower.overboard()
	capsize()
	return true

## La hamaca (una ráfaga, ver Gust).
func rock(amount: float) -> void:
	_tilt_v += amount

## Se da vuelta: se hunde, y al rato el muelle tiene otra.
func capsize() -> void:
	rower = null
	if state != State.SUNK:
		state = State.SUNK
		_sunk = 0.0
		if is_inside_tree():
			Sea.ripple_at(self, spot, 1.2)

func _process(dt: float) -> void:
	_t += dt
	_heal -= dt
	_stun -= dt
	if _heal <= 0.0:
		bumps = 0
	_tilt_v += (-60.0 * _tilt - 3.0 * _tilt_v) * dt
	_tilt += _tilt_v * dt
	var home := is_instance_valid(dock) and dock.is_in_group("dock")
	modulate.a = move_toward(modulate.a, 1.0 if home or state == State.OUT else 0.0, 2.5 * dt)
	match state:
		State.MOORED:
			if home:
				spot = dock.mooring()
			elif modulate.a <= 0.0:
				queue_free()
		State.OUT:
			if not is_instance_valid(rower):
				leave()
		State.ADRIFT:
			if home:
				if move_to(dock.mooring(), DRIFT_SPEED, dt):
					state = State.MOORED
			elif modulate.a <= 0.0:
				queue_free()
		State.SUNK:
			_sunk += dt
			spot.x += _side * 60.0 * maxf(0.0, 1.0 - _sunk) * dt   # Se corre: no tapa al que se cayó
			modulate.a = 1.0 - smoothstep(SINK_TIME * 0.5, SINK_TIME, _sunk)
			if _sunk >= SINK_TIME:
				queue_free()
	_place()
	queue_redraw()
	_front.queue_redraw()

func _bob() -> float:
	return sin(_t * 1.9) * 1.6

func _place() -> void:
	global_position = spot - Vector2(0, BACK)
	rotation = sin(_t * 1.3) * 0.025 + _tilt

func _draw() -> void:
	if state == State.SUNK:
		return
	var at := Vector2(0, BACK + _bob()).rotated(-rotation)
	draw_set_transform(at, 0.0, Vector2(_length(), 1.0))
	paint_back(self, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	for i in haul:   # Lo que pescó, asomando
		Fish.paint(self, at + Vector2(-24.0 + i * 7.0, -11.0), 0.8, -1.1 - i * 0.2, 0.0)

func _draw_front() -> void:
	var at := (Vector2(0, BACK + _bob()).rotated(-rotation)) - _front.position
	_front.draw_set_transform(at, 0.0, Vector2(_length(), 1.0))
	if state == State.SUNK:
		paint_flipped(_front, Vector2(0, _sunk * 2.0))
	else:
		paint_front(_front, Vector2.ZERO)

# ---- El dibujo (el origen, en la línea del agua) ----
## La borda de arriba, de punta a punta.
static func _rim(at: Vector2, sag: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var u := i / 6.0 - 1.0
		pts.append(at + Vector2(u * LEN, -8.0 - 9.0 * pow(absf(u), 3.0) + sag * (1.0 - u * u)))
	return pts

## El lado de atrás, por adentro.
static func paint_back(ci: CanvasItem, at: Vector2) -> void:
	var back := _rim(at, -4.0)
	var pts := back.duplicate()
	var front := _rim(at, 2.0)
	front.reverse()
	pts.append_array(front.slice(1, 12))
	ci.draw_colored_polygon(pts, C_INSIDE)
	ci.draw_polyline(back, Decoration.C_HUT_INK, 3.6, true)
	ci.draw_polyline(back, C_HULL.lightened(0.12), 2.0, true)

## El casco, que tapa las piernas del que va.
static func paint_front(ci: CanvasItem, at: Vector2) -> void:
	var ink := Decoration.C_HUT_INK
	var rim := _rim(at, 2.0)
	var pts := rim.duplicate()
	for i in range(1, 12):
		var u := 1.0 - i / 6.0
		pts.append(at + Vector2(u * LEN * 0.94, 5.0 - 6.0 * pow(absf(u), 4.0)))
	ci.draw_colored_polygon(pts, C_HULL)
	for i in 7:   # La guarda pintada
		var x := (i - 3) * 8.0
		ci.draw_polyline(PackedVector2Array([at + Vector2(x - 4.0, 0.5), at + Vector2(x, -3.5), at + Vector2(x + 4.0, 0.5)]), C_PAINT, 1.4, true)
	pts.append(pts[0])
	ci.draw_polyline(pts, ink, 1.3, true)
	ci.draw_polyline(rim, ink, 3.6, true)
	ci.draw_polyline(rim, C_HULL.lightened(0.2), 2.0, true)
	ci.draw_line(at + Vector2(-LEN * 0.8, 5.0), at + Vector2(LEN * 0.8, 5.0), Color(1, 1, 1, 0.6), 1.6, true)   # Espuma

## Dada vuelta: el lomo, asomando.
static func paint_flipped(ci: CanvasItem, at: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var u := i / 6.0 - 1.0
		pts.append(at + Vector2(u * LEN, 4.0 - 11.0 * (1.0 - pow(absf(u), 3.0))))
	ci.draw_colored_polygon(pts, C_HULL.darkened(0.15))
	pts.append(pts[0])
	ci.draw_polyline(pts, Decoration.C_HUT_INK, 1.4, true)
	ci.draw_line(at + Vector2(-LEN * 0.9, 4.0), at + Vector2(LEN * 0.9, 4.0), Color(1, 1, 1, 0.6), 1.8, true)
