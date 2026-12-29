extends Food
class_name Fish
## Un pez que sacó un aldeano pescando (ver VillagerFish): cae en la arena, coletea un rato y se lo
## come el que lo pescó (o cualquiera con hambre, si queda tirado). Saca más hambre que media
## cáscara de coco. Cuando se lo terminan quedan las espinas, que se van borrando. No se guarda.
## El dibujo (paint) lo usa también la lanza (ver Spear), con el pez ensartado.

const NUTRITION := 40.0
const FLOP_TIME := 3.0            # Coletea en la arena este rato...
const FLOP_RATE := 9.0            # ...así de rápido
const BONES_TIME := 8.0           # Las espinas se borran en este rato
const LEN := 15.0                 # Largo del pez (px del mundo)

const C_BACK := Color(0.32, 0.52, 0.68)
const C_BELLY := Color(0.78, 0.86, 0.9)
const C_FIN := Color(0.95, 0.6, 0.3)
const C_LINE := Color(0.13, 0.17, 0.24)
const C_BONE := Color(0.95, 0.93, 0.85)
const C_ROAST := Color(0.66, 0.36, 0.14)   # Asado (ver Campfire.Roast)

var _flop := FLOP_TIME
var _eaten := 0.0                 # 0..1 lo que ya se comieron
var _bones := -1.0                # Desde que quedaron las espinas (-1: todavía es un pez)
var _seed := 0.0

func _ready() -> void:
	nutrition = NUTRITION
	add_to_group("food")
	_seed = randf() * TAU

func available() -> bool:
	return _bones < 0.0 and is_free()

func _process(dt: float) -> void:
	super(dt)
	_flop = maxf(0.0, _flop - dt)
	if _bones >= 0.0:
		_bones += dt
		modulate.a = 1.0 - smoothstep(BONES_TIME * 0.5, BONES_TIME, _bones)
		if _bones >= BONES_TIME:
			queue_free()
	queue_redraw()

func nibble(progress: float) -> void:
	_eaten = clampf(progress, 0.0, 1.0)

## Se lo terminó: le saca el hambre y quedan las espinas.
func finish_eating(v: Villager) -> void:
	v.feed(nutrition)
	eater = null
	remove_from_group("food")
	_bones = 0.0

func _draw() -> void:
	if _bones >= 0.0:
		paint_bones(self, Vector2(0, -2.0), 1.0)
		return
	# Coleteando: salta de costado y se dobla
	var k := _flop / FLOP_TIME
	var t := World.anim_time * FLOP_RATE + _seed
	var hop := absf(sin(t)) * 3.0 * k
	paint(self, Vector2(0, -2.5 - hop), 1.0, sin(t * 0.5) * 0.25 * k, sin(t) * k, _eaten)

## Dibuja un pez en ci, con el centro en at (size: 1 = LEN), girado angle, doblado bend (-1..1;
## coletea), comido eaten (0..1, desde la cabeza: lo que queda es la cola y las espinas) y asado
## cooked (0..1).
static func paint(ci: CanvasItem, at: Vector2, size: float, angle: float, bend: float, eaten := 0.0, cooked := 0.0) -> void:
	var s := LEN * size / 2.0   # Medio largo
	var xf := Transform2D(angle, at)
	var body := PackedVector2Array()
	var n := 10
	var cut := lerpf(1.0, -0.55, eaten)   # Hasta dónde llega de la cabeza (1) a la cola (-1)
	for i in n + 1:   # Lomo, de la cola a la cabeza
		var u := lerpf(-0.7, cut, float(i) / n)
		body.append(xf * Vector2(u * s, -_half(u) * s + _wag(u, bend) * s))
	for i in n + 1:   # Panza, de la cabeza a la cola
		var u := lerpf(cut, -0.7, float(i) / n)
		body.append(xf * Vector2(u * s, _half(u) * s + _wag(u, bend) * s))
	var tail_w := _wag(-1.0, bend) * s
	var tail := PackedVector2Array([xf * Vector2(-0.62 * s, _wag(-0.62, bend) * s), xf * Vector2(-1.0 * s, -0.42 * s + tail_w),
			xf * Vector2(-0.88 * s, tail_w), xf * Vector2(-1.0 * s, 0.42 * s + tail_w)])
	ci.draw_colored_polygon(tail, C_FIN.lerp(C_ROAST.darkened(0.2), cooked))
	ci.draw_polyline(_closed(tail), C_LINE, 0.12 * s, true)
	if eaten < 0.97:
		ci.draw_colored_polygon(body, C_BACK.lerp(C_ROAST, cooked))
		var belly := PackedVector2Array()
		for i in n + 1:
			var u := lerpf(cut, -0.7, float(i) / n)
			belly.append(xf * Vector2(u * s, _half(u) * s + _wag(u, bend) * s))
		for i in n + 1:
			var u := lerpf(-0.7, cut, float(i) / n)
			belly.append(xf * Vector2(u * s, _half(u) * 0.15 * s + _wag(u, bend) * s))
		ci.draw_colored_polygon(belly, C_BELLY.lerp(C_ROAST.lightened(0.3), cooked))
		ci.draw_polyline(_closed(body), C_LINE, 0.12 * s, true)
	if eaten < 0.15:
		var eye := xf * Vector2(0.62 * s, -0.08 * s + _wag(0.62, bend) * s)
		ci.draw_circle(eye, 0.13 * s, Color.WHITE)
		ci.draw_circle(eye, 0.07 * s, C_LINE)
	elif eaten < 0.97:
		# Mordido: asoman las espinas donde termina
		for j in 3:
			var u := cut - 0.04 - j * 0.12
			var c := xf * Vector2(u * s, _wag(u, bend) * s)
			ci.draw_line(c - xf.basis_xform(Vector2(0, _half(u) * s * 0.8)), c + xf.basis_xform(Vector2(0, _half(u) * s * 0.8)),
					C_BONE, 0.1 * s, true)

## Las espinas: la cabeza no, la columna con las costillas y la cola.
static func paint_bones(ci: CanvasItem, at: Vector2, size: float) -> void:
	var s := LEN * size / 2.0
	ci.draw_line(at + Vector2(-0.7 * s, 0), at + Vector2(0.55 * s, 0), C_BONE, 0.12 * s, true)
	for j in 5:
		var x := lerpf(-0.45, 0.4, j / 4.0) * s
		var h := _half(x / s) * s * 0.85
		ci.draw_line(at + Vector2(x, -h), at + Vector2(x + 0.12 * s, h), C_BONE, 0.08 * s, true)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.62 * s, 0), at + Vector2(-1.0 * s, -0.4 * s),
			at + Vector2(-1.0 * s, 0.4 * s)]), C_BONE)

## Medio alto del cuerpo en u (-1 la cola, 1 la punta de la cabeza).
static func _half(u: float) -> float:
	if u > 0.0:
		return 0.42 * sqrt(maxf(0.0, 1.0 - pow(u, 2.2)))
	return lerpf(0.42, 0.12, clampf(-u / 0.7, 0.0, 1.0))

## Cuánto se dobla en u (la cola se mueve más que la cabeza).
static func _wag(u: float, bend: float) -> float:
	return bend * 0.35 * pow((1.0 - u) / 2.0, 2.0)

static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out
