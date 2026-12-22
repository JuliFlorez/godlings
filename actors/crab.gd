class_name Crab
extends Node2D
## Un cangrejo de la orilla: camina de costado por el borde de la isla, se para a chasquear las
## pinzas, escapa del que se le acerca y, si lo apuran (o viene el diluvio), se entierra en la arena
## y al rato vuelve a asomar. Los chicos los persiguen (ver VillagerPlay). Los pone la isla sola
## (ver Colony): no se compran ni se guardan.
## Como las decoraciones, el origen del nodo queda LIFT px arriba del piso, para el orden por Y.

enum State { REST, WALK, FLEE, DIG, HIDDEN, RISE }

const LIFT := 30.0
const INSET := Vector2(12.0, 30.0)     # Cuánto para adentro del borde anda cada uno (px)
# El borde de la isla es por donde andan los centros de los aldeanos: el cangrejo va más abajo, por
# donde pisan, así un chico lo puede alcanzar también en el borde de atrás
const FOOT := 18.0
const WALK_SPEED := 20.0
const FLEE_SPEED := 68.0
const SCARE_R := 34.0                  # Con alguien así de cerca, escapa...
const CORNER_R := 15.0                 # ...y así de cerca ya no corre: se entierra
const REST_TIME := Vector2(1.0, 3.5)
const WALK_TIME := Vector2(1.5, 4.0)
const FLEE_TIME := Vector2(1.6, 2.8)   # Si lo siguen todo este tiempo, se entierra
const HIDDEN_TIME := Vector2(6.0, 14.0)
const DIG_TIME := 0.5
const PEEK_TIME := 1.6                 # Antes de salir asoma los ojos

const C_SHELL := Color(0.92, 0.36, 0.2)
const C_DARK := Color(0.55, 0.16, 0.1)
const C_LIGHT := Color(1.0, 0.62, 0.42)
const C_SAND := Color(0.9, 0.74, 0.4)

var world: World
var state := State.REST
var _at := randf()                     # Por dónde anda del borde (0..1 de la vuelta)
var _inset := randf_range(INSET.x, INSET.y)
var _size := randf_range(0.85, 1.15)
var _way := 1.0                        # Para qué lado de la vuelta camina
var _t := 0.0                          # Desde que está en lo que está
var _length := 1.0
var _sunk := 0.0                       # 0 afuera .. 1 enterrado
var _step := 0.0                       # Para mover las patas
var _clock := randf() * 10.0

## Los mantiene la isla: unos pocos, más cuanto más grande es.
class Colony extends Node:
	const BASE := 2          # En la isla más chica...
	const MOST := 5          # ...y como mucho

	var world: World

	func _process(_dt: float) -> void:
		if world.island_poly_global.size() < 3:
			return
		var crabs := get_tree().get_nodes_in_group("crab")
		var want := mini(BASE + world.island_level, MOST)
		if crabs.size() < want:
			var c := Crab.new()
			c.world = world
			world.props.add_child(c)
		elif crabs.size() > want:
			crabs.back().queue_free()

func _ready() -> void:
	add_to_group("crab")
	_place()

## Dónde pisa.
func point() -> Vector2:
	return global_position + Vector2(0, LIFT)

## Está a la vista (no enterrado ni enterrándose).
func out() -> bool:
	return state == State.REST or state == State.WALK or state == State.FLEE

## Se entierra ya.
func dig() -> void:
	if out() or state == State.RISE:
		_go(State.DIG, DIG_TIME)

func _process(dt: float) -> void:
	_t += dt
	_clock += dt
	var wet := Storm.rain > 0.3 or Storm.flooded_at(point())
	match state:
		State.REST, State.WALK, State.FLEE:
			if wet:
				dig()
			else:
				_move(dt)
		State.DIG:
			_sunk = minf(1.0, _sunk + dt / DIG_TIME)
			if _sunk >= 1.0:
				_go(State.HIDDEN, randf_range(HIDDEN_TIME.x, HIDDEN_TIME.y))
		State.HIDDEN:
			if _t >= _length and not wet:
				_go(State.RISE, DIG_TIME)
		State.RISE:
			_sunk = maxf(0.0, _sunk - dt / DIG_TIME)
			if _sunk <= 0.0:
				_go(State.REST, randf_range(REST_TIME.x, REST_TIME.y))
	_place()
	queue_redraw()

func _move(dt: float) -> void:
	var threat := _threat()
	if threat != Vector2.INF:
		if threat.distance_to(point()) < CORNER_R:
			dig()
			return
		_way = away(world.island_poly_global, _at, _inset, threat)
		if state != State.FLEE:
			_go(State.FLEE, randf_range(FLEE_TIME.x, FLEE_TIME.y))
	if state == State.FLEE and _t >= _length:
		if threat != Vector2.INF:
			dig()
			return
		_go(State.REST, randf_range(REST_TIME.x, REST_TIME.y))
	if state == State.REST:
		if _t >= _length:
			_way = 1.0 if randf() < 0.5 else -1.0
			_go(State.WALK, randf_range(WALK_TIME.x, WALK_TIME.y))
		return
	if state == State.WALK and _t >= _length:
		_go(State.REST, randf_range(REST_TIME.x, REST_TIME.y))
		return
	var speed := FLEE_SPEED if state == State.FLEE else WALK_SPEED
	_at = fposmod(_at + _way * speed * dt / maxf(perimeter(world.island_poly_global), 1.0), 1.0)
	_step += dt * speed * 0.55

## El aldeano más cercano de los que lo asustan, o Vector2.INF.
func _threat() -> Vector2:
	var best := Vector2.INF
	var best_d := SCARE_R
	for v: Villager in get_tree().get_nodes_in_group("villager"):
		if not v.is_alive():
			continue
		var p := v.ground_point()
		var d := p.distance_to(point())
		if d < best_d:
			best_d = d
			best = p
	return best

func _go(s: State, length: float) -> void:
	state = s
	_t = 0.0
	_length = length

func _place() -> void:
	if world and world.island_poly_global.size() >= 3:
		global_position = shore_point(world.island_poly_global, _at, _inset) + Vector2(0, FOOT - LIFT)

# ---- La orilla ----
static func perimeter(poly: PackedVector2Array) -> float:
	var total := 0.0
	for i in poly.size():
		total += poly[i].distance_to(poly[(i + 1) % poly.size()])
	return total

## El punto que está a at (0..1) de la vuelta del borde, inset px para adentro.
static func shore_point(poly: PackedVector2Array, at: float, inset: float) -> Vector2:
	var center := Vector2.ZERO
	for p in poly:
		center += p
	center /= float(poly.size())
	var left := fposmod(at, 1.0) * perimeter(poly)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var side := a.distance_to(b)
		if left <= side and side > 0.0:
			var edge := a.lerp(b, left / side)
			return edge + (center - edge).normalized() * inset
		left -= side
	return poly[0] + (center - poly[0]).normalized() * inset

## Para qué lado de la vuelta (1 o -1) se aleja más de threat.
static func away(poly: PackedVector2Array, at: float, inset: float, threat: Vector2) -> float:
	var step := 12.0 / maxf(perimeter(poly), 1.0)
	var ahead := shore_point(poly, at + step, inset).distance_to(threat)
	return 1.0 if ahead >= shore_point(poly, at - step, inset).distance_to(threat) else -1.0

# ---- Dibujo ----
func _draw() -> void:
	var feet := Vector2(0, LIFT)
	draw_set_transform(feet, 0.0, Vector2.ONE * _size)
	if _sunk > 0.0:
		# El montoncito de arena que deja
		draw_colored_polygon(_ellipse(Vector2(0, -1), 10.0 * _sunk, 3.5 * _sunk), C_SAND)
	if state == State.HIDDEN:
		if _t > _length - PEEK_TIME:
			_draw_eyes(Vector2(0, 7))   # Asoma los ojos
		return
	if _sunk <= 0.0:
		draw_colored_polygon(_ellipse(Vector2(0, 0), 10.0, 2.6), Color(0, 0, 0, 0.16))
	# Hundiéndose, se achata contra el piso
	draw_set_transform(feet + Vector2(0, _sunk * 2.0), 0.0, Vector2(1.0, 1.0 - 0.85 * _sunk) * _size)
	var walking := state == State.WALK or state == State.FLEE
	var legs := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var lift := maxf(0.0, sin(_step + i * 2.1 + side)) * 2.0 if walking else 0.0
			var hip := Vector2(side * 5.0, -5.0 + i * 1.2)
			var knee := Vector2(side * (9.0 + i * 0.8), -5.5 + i * 1.6 - lift)
			legs.append_array([hip, knee, knee, Vector2(side * (10.5 + i), -0.5 + i * 0.4 - lift)])
	draw_multiline(legs, C_DARK, 1.4)
	draw_colored_polygon(_ellipse(Vector2(0, -5), 7.6, 5.2), C_DARK)
	draw_colored_polygon(_ellipse(Vector2(0, -5), 6.6, 4.3), C_SHELL)
	draw_colored_polygon(_ellipse(Vector2(-1.8, -6.8), 2.6, 1.4), C_LIGHT)
	_draw_eyes(Vector2.ZERO)
	# Las pinzas: en alto si escapa; parado, cada tanto chasquea
	var up := 2.5 if state == State.FLEE else 0.0
	var snap := 0.7 if state == State.REST and fposmod(_clock, 2.6) < 0.35 and fposmod(_clock, 0.18) < 0.09 else 0.25
	for side: float in [-1.0, 1.0]:
		var claw := Vector2(side * 10.0, -9.0 - up)
		draw_line(Vector2(side * 5.5, -6.0), claw, C_DARK, 2.0, true)
		draw_circle(claw, 3.4, C_DARK, true, -1.0, true)
		draw_circle(claw, 2.6, C_SHELL, true, -1.0, true)
		# La boca de la pinza
		var tip := claw + Vector2(side * 1.0, -3.4)
		draw_colored_polygon(PackedVector2Array([claw, tip + Vector2(-snap * 2.6, 0), tip + Vector2(snap * 2.6, 0)]), C_DARK)

func _draw_eyes(sink: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var eye := Vector2(side * 2.6, -12.5) + sink
		draw_line(Vector2(side * 2.0, -8.5) + sink, eye, C_DARK, 1.2, true)
		draw_circle(eye, 1.9, Color.WHITE, true, -1.0, true)
		draw_circle(eye + Vector2(0, -0.2), 0.9, Color(0.08, 0.05, 0.05), true, -1.0, true)

static func _ellipse(c: Vector2, rx: float, ry: float, n := 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
