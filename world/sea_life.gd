class_name SeaLife
extends Node2D
## Lo que anda por el mar sin que hagas nada: peces que saltan cerca de la isla, de vez en cuando
## una tanda de delfines que pasa saltando y, más de vez en cuando, una ballena que asoma en el
## horizonte, larga su chorro y se hunde con la cola en alto. No se tocan ni se guardan.
## Va encima del mar y debajo de la isla (ver World), así pasan por detrás de ella.

const FISH_EVERY := Vector2(2.0, 6.0)
const FIRST_DOLPHINS := Vector2(15.0, 35.0)
const DOLPHINS_EVERY := Vector2(50.0, 110.0)
const FIRST_WHALE := Vector2(30.0, 60.0)
const WHALE_EVERY := Vector2(100.0, 200.0)

const FISH_SCALE := 1.3
const FISH_TIME := 0.75              # Lo que dura el salto de un pez...
const FISH_JUMP := Vector2(30.0, 24.0)   # ...y lo que avanza y sube
const DOLPHIN_CYCLE := 1.7           # Cada delfín salta una vez por ciclo...
const DOLPHIN_AIR := 0.55            # ...y esta parte la pasa en el aire
const DOLPHIN_JUMP := 30.0
const DOLPHIN_SPEED := 80.0
const DOLPHIN_GAP := 52.0
const WHALE_TIME := 12.0
const WHALE_HALF := 50.0             # Medio largo (px)
const WHALE_SCALE := 1.15
const DROP_TIME := 0.4

const C_DOLPHIN := Color(0.36, 0.48, 0.64)
const C_DOLPHIN_BELLY := Color(0.82, 0.88, 0.94)
const C_WHALE := Color(0.2, 0.28, 0.42)
const C_WHALE_LIGHT := Color(0.34, 0.45, 0.6)
const C_FOAM := Color(0.93, 0.97, 1.0)

const DOLPHIN_BODY: Array[Vector2] = [Vector2(-20, 0), Vector2(-12, -6), Vector2(-2, -8), Vector2(8, -7), Vector2(16, -4),
		Vector2(21, -2), Vector2(28, 0), Vector2(21, 2), Vector2(14, 4), Vector2(4, 6), Vector2(-7, 5), Vector2(-15, 2)]

var _fish: Array[Dictionary] = []       # {at, way, t, size}
var _dolphins: Array[Dictionary] = []   # {x, y, way, t, size}
var _drops: Array[Vector3] = []         # Salpicaduras: x, y, edad
var _whale_t := -1.0                    # Desde que asomó (-1: no hay)
var _whale_x := 0.0
var _fish_in := 1.0
var _dolphins_in := randf_range(FIRST_DOLPHINS.x, FIRST_DOLPHINS.y)
var _whale_in := randf_range(FIRST_WHALE.x, FIRST_WHALE.y)

func _process(dt: float) -> void:
	var sea := get_tree().get_first_node_in_group("sea") as Sea
	if sea == null or sea.shore_radii.size() != Sea.BINS:
		return
	# Con el diluvio no asoma nada (lo que ya estaba afuera termina)
	if Storm.rain <= 0.3:
		_fish_in -= dt
		_dolphins_in -= dt
		_whale_in -= dt
		if _fish_in <= 0.0:
			_fish_in = randf_range(FISH_EVERY.x, FISH_EVERY.y)
			jump_fish(sea)
		if _dolphins_in <= 0.0 and _dolphins.is_empty():
			_dolphins_in = randf_range(DOLPHINS_EVERY.x, DOLPHINS_EVERY.y)
			pass_dolphins(sea)
		if _whale_in <= 0.0 and _whale_t < 0.0:
			_whale_in = randf_range(WHALE_EVERY.x, WHALE_EVERY.y)
			show_whale(sea)
	var busy := not (_fish.is_empty() and _dolphins.is_empty() and _drops.is_empty()) or _whale_t >= 0.0
	_update_fish(dt, sea)
	_update_dolphins(dt, sea)
	for i in range(_drops.size() - 1, -1, -1):
		_drops[i].z += dt
		if _drops[i].z >= DROP_TIME:
			_drops.remove_at(i)
	if _whale_t >= 0.0:
		_whale_t += dt
		if _whale_t >= WHALE_TIME:
			_whale_t = -1.0
	if busy:
		queue_redraw()   # (Uno de más al terminar, para borrar lo último)

## El horizonte: donde empieza el mar.
func _horizon(sea: Sea) -> float:
	return sea.global_position.y

## Cuánto se achica lo que está en y: lo de cerca del horizonte se ve más chico.
func _depth(sea: Sea, y: float) -> float:
	return clampf(remap(y, _horizon(sea), _horizon(sea) + 180.0, 0.55, 1.2), 0.55, 1.2)

## El borde de la isla para el lado angle, k veces más lejos del centro.
static func around(center: Vector2, radii: PackedFloat32Array, angle: float, k: float) -> Vector2:
	var i := int(round(fposmod(angle / TAU + 0.5, 1.0) * radii.size())) % radii.size()
	var r := radii[i] * k
	return center + Vector2(cos(angle) * r, sin(angle) * r * Sea.SQUASH)

func _splash(sea: Sea, at: Vector2, size: float) -> void:
	sea.ripple(at, size)
	_drops.append(Vector3(at.x, at.y, 0.0))

# ---- Peces ----
## Un pez salta en algún lado del agua alrededor de la isla.
func jump_fish(sea: Sea) -> void:
	var width := get_viewport_rect().size.x
	for attempt in 12:
		var at := around(sea.shore_center, sea.shore_radii, randf_range(-PI, PI), randf_range(1.12, 1.6))
		if at.y < _horizon(sea) + 10.0 or at.x < 20.0 or at.x > width - 20.0:
			continue
		var way := 1.0 if randf() < 0.5 else -1.0
		_fish.append({"at": at, "way": way, "t": 0.0, "size": _depth(sea, at.y) * FISH_SCALE})
		_splash(sea, at, 0.25)
		return

func _update_fish(dt: float, sea: Sea) -> void:
	for i in range(_fish.size() - 1, -1, -1):
		var f := _fish[i]
		f.t += dt
		if f.t >= FISH_TIME:
			_splash(sea, f.at + Vector2(FISH_JUMP.x * f.way * f.size, 0), 0.3)
			_fish.remove_at(i)

# ---- Delfines ----
## Dos o tres delfines cruzan de lado a lado, cerca del horizonte: en el medio los tapa la isla.
func pass_dolphins(sea: Sea) -> void:
	var width := get_viewport_rect().size.x
	var way := 1.0 if randf() < 0.5 else -1.0
	var y := _horizon(sea) + randf_range(14.0, 48.0)
	var size := maxf(_depth(sea, y), 0.85)
	var x := -60.0 if way > 0.0 else width + 60.0
	for i in randi_range(2, 3):
		_dolphins.append({"x": x - way * i * DOLPHIN_GAP * size, "y": y + randf_range(-4.0, 4.0), "way": way,
				"t": -0.3 * i, "size": size})

func _update_dolphins(dt: float, sea: Sea) -> void:
	var width := get_viewport_rect().size.x
	for i in range(_dolphins.size() - 1, -1, -1):
		var d := _dolphins[i]
		var before := fposmod(d.t / DOLPHIN_CYCLE, 1.0)
		d.t += dt
		var now := fposmod(d.t / DOLPHIN_CYCLE, 1.0)
		d.x += d.way * DOLPHIN_SPEED * d.size * dt
		# Al salir del agua y al volver a entrar
		if now < before or (before < DOLPHIN_AIR and now >= DOLPHIN_AIR):
			_splash(sea, Vector2(d.x, d.y), 0.5 * d.size)
		if (d.way > 0.0 and d.x > width + 200.0) or (d.way < 0.0 and d.x < -200.0):
			_dolphins.remove_at(i)

# ---- La ballena ----
## Asoma en el horizonte, a un costado: en el medio la taparía la isla, que llega casi hasta ahí.
func show_whale(sea: Sea) -> void:
	_whale_t = 0.0
	_whale_x = beside_island(get_viewport_rect().size.x, around(sea.shore_center, sea.shore_radii, PI, 1.0).x,
			around(sea.shore_center, sea.shore_radii, 0.0, 1.0).x, randf())

## Un lugar (x) a la izquierda de left o a la derecha de right, en una pantalla de ancho width;
## pick (0..1) elige cuál. Si la isla no deja lugar, en la punta de la pantalla.
static func beside_island(width: float, left: float, right: float, pick: float) -> float:
	var a := maxf(0.0, left - WHALE_HALF * 2.0)             # Lo que hay libre de cada lado
	var b := maxf(0.0, width - right - WHALE_HALF * 2.0)
	if a + b <= 0.0:
		return WHALE_HALF if pick < 0.5 else width - WHALE_HALF
	var at := pick * (a + b)
	return WHALE_HALF + at if at < a else right + WHALE_HALF + (at - a)

# ---- Dibujo ----
func _draw() -> void:
	var sea := get_tree().get_first_node_in_group("sea") as Sea
	if sea == null:
		return
	if _whale_t >= 0.0:
		_draw_whale(Vector2(_whale_x, _horizon(sea) + 5.0))
	for d in _dolphins:
		_draw_dolphin(d)
	for f in _fish:
		var u: float = f.t / FISH_TIME
		var hop: Vector2 = Vector2(FISH_JUMP.x * f.way * u, -FISH_JUMP.y * sin(PI * u)) * f.size
		var vel := Vector2(FISH_JUMP.x * f.way, -FISH_JUMP.y * PI * cos(PI * u))
		draw_set_transform(Vector2.ZERO)
		Fish.paint(self, f.at + hop, f.size, vel.angle(), sin(f.t * 22.0))
	draw_set_transform(Vector2.ZERO)
	for drop in _drops:
		var u := drop.z / DROP_TIME
		for i in 5:
			var off := Vector2(lerpf(-10.0, 10.0, i / 4.0) * (0.4 + u), -14.0 * sin(PI * u) * (1.0 - absf(i - 2) * 0.22))
			draw_circle(Vector2(drop.x, drop.y) + off, 1.4 * (1.0 - u * 0.6), Color(C_FOAM, 1.0 - u))

func _draw_dolphin(d: Dictionary) -> void:
	var u: float = fposmod(d.t / DOLPHIN_CYCLE, 1.0) / DOLPHIN_AIR
	if d.t < 0.0 or u >= 1.0:
		return   # Abajo del agua
	var height: float = DOLPHIN_JUMP * sin(PI * u) * d.size
	var tilt := atan2(-DOLPHIN_JUMP * PI * cos(PI * u), DOLPHIN_SPEED * DOLPHIN_CYCLE * DOLPHIN_AIR)
	draw_set_transform(Vector2(d.x, d.y - height), tilt * d.way, Vector2(d.way * d.size, d.size))
	draw_colored_polygon(PackedVector2Array([Vector2(-17, 0), Vector2(-28, -8), Vector2(-23, 0), Vector2(-28, 6)]), C_DOLPHIN)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -7), Vector2(-1, -16), Vector2(8, -7)]), C_DOLPHIN)
	draw_colored_polygon(PackedVector2Array(DOLPHIN_BODY), C_DOLPHIN)
	draw_polyline(PackedVector2Array([Vector2(24, 1.5), Vector2(14, 3), Vector2(4, 4.5), Vector2(-7, 3.5)]), C_DOLPHIN_BELLY, 2.6, true)
	draw_colored_polygon(PackedVector2Array([Vector2(4, 3), Vector2(1, 12), Vector2(11, 4)]), C_DOLPHIN.darkened(0.15))
	draw_circle(Vector2(16, -1.5), 1.3, Color(0.08, 0.1, 0.16))

func _draw_whale(at: Vector2) -> void:
	var t := _whale_t
	# Sale de a poco, se queda y se hunde
	var up := smoothstep(0.0, 1.8, t) * (1.0 - smoothstep(8.0, 9.6, t))
	draw_set_transform(at, 0.0, Vector2.ONE * WHALE_SCALE)
	if up > 0.02:
		var back := PackedVector2Array()
		for i in 17:
			var a := PI * i / 16.0
			# La cabeza (a la derecha) más redonda y alta; hacia la cola se afina
			back.append(Vector2(-cos(a) * 40.0, -sin(a) * (14.0 + 6.0 * i / 16.0) * up))
		draw_colored_polygon(back, C_WHALE)
		draw_polyline(back.slice(4, 15), C_WHALE_LIGHT, 2.0, true)
		if up > 0.6:
			draw_circle(Vector2(30, -7 * up), 1.6, Color(0.05, 0.07, 0.12))
		draw_line(Vector2(-46, 1), Vector2(46, 1), Color(C_FOAM, 0.6 * up), 2.0, true)
	# El chorro, dos veces: se abre para los dos lados y cae
	for start: float in [2.4, 5.2]:
		var s := (t - start) / 1.6
		if s <= 0.0 or s >= 1.0:
			continue
		var from := Vector2(20, -19)
		var rise := 34.0 * sin(minf(s * 1.6, 1.0) * PI * 0.5)
		draw_line(from, from + Vector2(0, -rise * 0.8), Color(C_FOAM, 0.85 * (1.0 - s)), 3.0, true)
		for side: float in [-1.0, 1.0]:
			for i in 4:
				var k := (i + 1) / 4.0
				var p := from + Vector2(side * 17.0 * k * s, -rise + 14.0 * k * k * s * 2.0)
				draw_circle(p, 3.2 * (1.0 - k * 0.5), Color(C_FOAM, 0.9 * (1.0 - s)))
	# La cola, al zambullirse
	var dive := (t - 9.0) / (WHALE_TIME - 9.0)
	if dive > 0.0:
		var lift := sin(PI * dive) * 30.0
		var tip := Vector2(-30, -lift)
		draw_line(Vector2(-30, 2), tip, C_WHALE, 7.0, true)
		if lift > 8.0:
			draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 3), tip + Vector2(-19, -8), tip + Vector2(-7, -9),
					tip + Vector2(0, -3), tip + Vector2(7, -9), tip + Vector2(19, -8)]), C_WHALE)
		draw_line(Vector2(-44, 1), Vector2(-16, 1), Color(C_FOAM, 0.6), 2.0, true)
