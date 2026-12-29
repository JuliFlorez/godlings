extends Manna
class_name Fruit
## Una fruta de la lluvia de comida (ver FoodRain): cae del cielo como el pan (ver Manna) y se la come el
## que tenga hambre. Llena un poco menos que el pan y sube menos la fe: son muchas a la vez.

enum Sort { BANANA, MANGO, PINEAPPLE, GRAPES }

const FOOD := 32.0
const FRUIT_FAITH := 3.0
const KEEP := 9.0                # Lo que se la guardan al que le tocaba, si estaba ocupado
const C_LEAF := Color(0.3, 0.62, 0.24)
const C_INK := Color(0.28, 0.15, 0.08)

var sort := Sort.BANANA

func _init() -> void:
	nutrition = FOOD
	faith_gain = FRUIT_FAITH
	sort = randi() % Sort.size() as Sort

## La que le toca a uno no se la come otro, así alcanza para todos. Pasado un rato, el que quiera.
func available() -> bool:
	return super() and not _kept()

func _process(dt: float) -> void:
	super(dt)
	if state == State.GROUND and is_free() and _kept() and meant_for.chat_with == null and meant_for.is_idle() and not meant_for.on_fire:
		meant_for.go_eat(self)

func _kept() -> bool:
	return _t < KEEP and is_instance_valid(meant_for) and meant_for.is_alive() and not meant_for.is_zombie() \
			and meant_for.food == null and meant_for.hunger >= VillagerHunger.HUNGRY_AT * FoodRain.PECKISH

func _paint_food(c: Vector2, s: float) -> void:
	paint(self, c, s, sort)

## La fruta, centrada en c (s: escala; 1 mide unos 20 px).
static func paint(ci: CanvasItem, c: Vector2, s: float, which: Sort) -> void:
	match which:
		Sort.BANANA:
			var out := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in 11:
				var u := i / 10.0
				var a := lerpf(PI * 0.95, PI * 0.1, u)
				var mid := c + Vector2(cos(a) * 10.0, sin(a) * 8.0 - 3.5) * s
				var w := (0.8 + 3.2 * sin(u * PI)) * s
				var d := Vector2(cos(a), sin(a))
				out.append(mid + d * w)
				inner.append(mid - d * w)
			inner.reverse()
			out.append_array(inner)
			ci.draw_colored_polygon(out, Color(1.0, 0.84, 0.24))
			out.append(out[0])
			ci.draw_polyline(out, C_INK, maxf(1.0, 1.2 * s), true)
		Sort.MANGO:
			_ball(ci, c, Vector2(8.5, 7.5) * s, Color(0.96, 0.42, 0.24), s)
			ci.draw_colored_polygon(Coconut._ellipse(c + Vector2(2.5, 1.5) * s, 5.0 * s, 4.5 * s), Color(1.0, 0.68, 0.24))
			_leaf(ci, c + Vector2(0, -7.0) * s, 0.5, s)
		Sort.PINEAPPLE:
			for a: float in [-0.7, 0.0, 0.7]:
				_leaf(ci, c + Vector2(a * 2.0, -6.0) * s, a - 0.9, s * 1.1)
			_ball(ci, c + Vector2(0, 1.5) * s, Vector2(6.5, 8.0) * s, Color(0.94, 0.66, 0.2), s)
			for i in 3:
				var y := -3.0 + i * 4.0
				ci.draw_line(c + Vector2(-5.0, y + 2.0) * s, c + Vector2(5.0, y - 1.0) * s, Color(0.68, 0.4, 0.12), maxf(1.0, s), true)
				ci.draw_line(c + Vector2(-5.0, y - 1.0) * s, c + Vector2(5.0, y + 2.0) * s, Color(0.68, 0.4, 0.12), maxf(1.0, s), true)
		Sort.GRAPES:
			for p: Vector2 in [Vector2(-5, -3), Vector2(0, -4), Vector2(5, -3), Vector2(-2.6, 1.2), Vector2(2.6, 1.2), Vector2(0, 5.5)]:
				_ball(ci, c + p * s, Vector2(3.4, 3.4) * s, Color(0.58, 0.3, 0.7), s * 0.8)
				ci.draw_circle(c + (p + Vector2(-1.0, -1.2)) * s, 0.9 * s, Color(1, 1, 1, 0.6), true, -1.0, true)
			_leaf(ci, c + Vector2(0, -7.0) * s, 0.2, s)

static func _ball(ci: CanvasItem, c: Vector2, r: Vector2, col: Color, s: float) -> void:
	ci.draw_colored_polygon(Coconut._ellipse(c, r.x + 1.0 * s, r.y + 1.0 * s), C_INK)
	ci.draw_colored_polygon(Coconut._ellipse(c, r.x, r.y), col)

static func _leaf(ci: CanvasItem, at: Vector2, angle: float, s: float) -> void:
	var d := Vector2.RIGHT.rotated(angle - 0.6) * 8.0 * s
	var n := d.orthogonal() * 0.3
	ci.draw_colored_polygon(PackedVector2Array([at, at + d * 0.5 + n, at + d, at + d * 0.5 - n]), C_LEAF)
