extends Decoration
class_name Garden
## La huerta: un cantero de maíz que los aldeanos trabajan en sus ratos libres (ver VillagerFarm).
## Siembran los lugares vacíos, la riegan cuando se seca la tierra y, cuando el maíz está maduro, lo
## cosechan y lo dejan en el canasto, de donde lo saca el que tenga hambre (ver Cob). Con la tierra
## seca las plantas casi no crecen. El diluvio la riega y la hace crecer más rápido (ver RAIN_BOOST).
## Los poderes la rompen, con todo lo plantado (ver smash).
## Lo que tiene plantado, el agua y el canasto se guardan con la partida (ver to_dict).

enum Job { NONE, SOW, WATER, HARVEST }

## Dónde está cada planta, desde la base (la fila de atrás, más arriba)
const SLOTS: Array[Vector2] = [Vector2(-49, -8), Vector2(-29, -13), Vector2(-9, -8), Vector2(11, -13), Vector2(31, -8)]
const BARE := -1.0                # Sin sembrar (si no: 0 recién sembrada .. 1 madura)
const GROW_TIME := 150.0          # Lo que tarda en madurar con la tierra mojada...
const DRY_RATE := 0.2             # ...que seca crece así de lento (veces)
const RAIN_BOOST := 2.0           # ...y con el diluvio, tanto más rápido
const DRY_TIME := 70.0            # De bien regada a seca
const RAIN_FILL := 0.4            # Lo que la moja por segundo el diluvio
const THIRSTY := 0.3              # Con menos agua que esto hay que regarla
const BASKET := Vector2(60, 0)    # El canasto, desde la base...
const BASKET_MAX := 10            # ...y los choclos que entran
const COB_FOOD := 35.0            # El hambre que saca cada uno
const TOSS_TIME := 0.45           # Lo que vuela el choclo de la planta al canasto
const BACK := 26.0                # El que la trabaja se para así de atrás de la base...
const SIDE := 16.0                # ...y así de al costado de la planta
const FRONT := 7.0                # (Si atrás no hay isla, adelante)
const NO_SLEEP := Vector2(70.0, 34.0)   # A menos de esto nadie se acuesta (encima del cantero)
const SMASH_FEAR := 8.0           # La rompió un poder: miedo para los que lo vieron

const C_DRY := Color(0.62, 0.43, 0.26)
const C_WET := Color(0.36, 0.22, 0.13)
const C_INK := Color(0.22, 0.13, 0.06)
const C_WOOD := Color(0.56, 0.36, 0.18)
const C_STEM := Color(0.3, 0.6, 0.2)
const C_LEAF := Color(0.24, 0.54, 0.2)
const C_CORN := Color(1.0, 0.82, 0.24)
const C_HUSK := Color(0.52, 0.74, 0.3)
const C_WICKER := Color(0.78, 0.57, 0.3)

var grow: Array[float] = [BARE, BARE, BARE, BARE, BARE]
var water := 0.0                  # 0 seca .. 1 bien regada
var stock := 0                    # Los choclos del canasto
var _reserved_cobs := 0           # Los que alguien viene a comer
var _workers := {}                # Tarea (Job) -> el aldeano que la está haciendo
var _tossed: Array[Vector2] = []  # Los que van volando al canasto: (planta, hace cuánto)

func _init() -> void:
	kind = "garden"

func _ready() -> void:
	super()
	if not ghost:
		add_to_group("garden")
		add_to_group("breakable")   # (Ver smash)
		add_to_group("berry_bush")   # Los que tienen hambre buscan también en el canasto (ver free_berry)

func _process(dt: float) -> void:
	super(dt)
	_sway(dt)
	if not ghost:
		advance(dt)
	queue_redraw()

## Pasan dt segundos: la tierra se seca (o la moja el diluvio) y las plantas crecen.
func advance(dt: float) -> void:
	water = clampf(water + (RAIN_FILL * Storm.rain - 1.0 / DRY_TIME) * dt, 0.0, 1.0)
	var rate := lerpf(DRY_RATE, 1.0, smoothstep(0.0, 0.15, water)) * (1.0 + (RAIN_BOOST - 1.0) * Storm.rain)
	for i in grow.size():
		if grow[i] >= 0.0:
			# (Cada una a su ritmo: no maduran todas juntas)
			grow[i] = minf(1.0, grow[i] + dt / GROW_TIME * rate * (0.88 + 0.06 * ((i * 3) % 5)))
	for i in range(_tossed.size() - 1, -1, -1):
		_tossed[i].y += dt
		if _tossed[i].y >= TOSS_TIME:
			_tossed.remove_at(i)

## Para la partida guardada (ver World.save_game).
func to_dict() -> Dictionary:
	return {"grow": Array(grow), "water": water, "stock": stock}

func from_dict(d: Dictionary) -> void:
	var g: Array = d.get("grow", [])
	for i in mini(g.size(), grow.size()):
		grow[i] = g[i]
	water = d.get("water", 0.0)
	stock = d.get("stock", 0)

## En su lugar (no la están moviendo ni la quitaron).
func usable() -> bool:
	return is_in_group("garden") and not moving and not is_queued_for_deletion()

## Si acostado con los pies en p quedaría encima de alguna huerta (ver VillagerSleep).
static func blocks_sleep(tree: SceneTree, p: Vector2) -> bool:
	for g: Garden in tree.get_nodes_in_group("garden"):
		var d := (p - g.global_position - Vector2(0, LIFT - 10.0)).abs()
		if d.x < NO_SLEEP.x and d.y < NO_SLEEP.y:
			return true
	return false

# ---- Romperse ----
## Del cantero al canasto.
func footprint_point(p: Vector2) -> Vector2:
	return p.clamp(door() + Vector2(-66, -20), door() + Vector2(71, 0))

## La rompe un poder: vuelan los troncos, la tierra, las plantas y los choclos. No queda nada.
func smash(from: Vector2, force: float, burnt := 0.0) -> void:
	if not is_in_group("garden") or moving:
		return
	for g: String in ["garden", "berry_bush", "breakable"]:
		remove_from_group(g)
	_lament("¡Se rompió la huerta!", SMASH_FEAR)
	HutDebris.burst_garden(self, from, force, burnt)
	queue_free()

# ---- El trabajo (ver VillagerFarm) ----
## Las plantas en las que hay que hacer eso (para regar, un par: con eso alcanza para todas).
func todo(job: Job) -> Array[int]:
	var out: Array[int] = []
	match job:
		Job.SOW:
			for i in grow.size():
				if grow[i] < 0.0:
					out.append(i)
		Job.HARVEST:
			for i in grow.size():
				if grow[i] >= 1.0 and out.size() < BASKET_MAX - stock:
					out.append(i)
		Job.WATER:
			if water < THIRSTY and grow.any(func(g: float) -> bool: return g >= 0.0 and g < 1.0):
				out.assign([0, 2, 4])
	return out

## Lo que hace falta y no está haciendo nadie: primero cosechar, después regar y después sembrar.
func next_job() -> Job:
	for job: Job in [Job.HARVEST, Job.WATER, Job.SOW]:
		if not is_instance_valid(_workers.get(job)) and not todo(job).is_empty():
			return job
	return Job.NONE

func take_job(job: Job, v: Villager) -> void:
	_workers[job] = v

func leave_job(v: Villager) -> void:
	for job: Job in _workers.keys():
		if is_same(_workers[job], v):
			_workers.erase(job)

## Dónde se para v (su centro) para trabajar en la planta i, del lado side (-1: a su izquierda):
## atrás del cantero o, si ahí no hay isla, adelante. INF si no entra en ninguno.
func work_spot(i: int, side: float, v: Villager) -> Vector2:
	var base := global_position + Vector2(SLOTS[i].x + side * SIDE, LIFT - (Villager.FEET - 2.0) * v.scale.y)
	for y: float in [-BACK, FRONT]:
		var spot := base + Vector2(0, y)
		if v.island_poly.is_empty() or Geometry2D.is_point_in_polygon(spot, v.island_poly):
			return spot
	return Vector2.INF

func sow(i: int) -> void:
	if grow[i] < 0.0:
		grow[i] = 0.0

func pour(amount: float) -> void:
	water = minf(1.0, water + amount)

## Arranca el choclo de la planta i, que va al canasto.
func harvest(i: int) -> void:
	if grow[i] < 1.0 or stock >= BASKET_MAX:
		return
	grow[i] = BARE
	stock += 1
	_tossed.append(Vector2(i, 0.0))

# ---- El canasto ----
## Un choclo que nadie viene a comerse (0), o -1 (ver VillagerHunger.seek_food).
func free_berry() -> int:
	return 0 if usable() and not ghost and stock - _reserved_cobs > 0 else -1

func pick_berry() -> Food:
	if free_berry() < 0:
		return null
	var c := Cob.new()
	c.garden = self
	_reserved_cobs += 1
	add_child(c)
	return c

func fruit_point() -> Vector2:
	return global_position + Vector2(0, LIFT) + BASKET

# ---- El dibujo ----
func _draw() -> void:
	paint(self, kind, variant, World.anim_time, ALL_FRUIT if ghost else grow, 0.6 if ghost else water, "",
			Vector2(0, LIFT), 1.0, Vector2(_bend, _flutter))
	draw_set_transform(Vector2(0, LIFT))
	if not ghost:
		paint_cobs(self, stock - _tossed.size())
		for c in _tossed:
			var k := c.y / TOSS_TIME
			var at := (SLOTS[int(c.x)] + Vector2(0, -20)).lerp(BASKET + Vector2(0, -12), k) - Vector2(0, sin(k * PI) * 22.0)
			paint_cob(self, at, k * 7.0, 1.0)

## El cantero con las plantas (grows vacío: todas maduras, como en la tienda) y el canasto vacío.
static func paint_bed(ci: CanvasItem, t: float, grows: Array[float], wet: float, wind: Vector2) -> void:
	var soil := C_DRY.lerp(C_WET, smoothstep(0.0, 0.5, wet))
	var bed := PackedVector2Array([Vector2(-58, -20), Vector2(40, -20), Vector2(46, -4), Vector2(-64, -4)])
	ci.draw_colored_polygon(bed, soil)
	for y: float in [-15.0, -9.5]:   # Los surcos
		ci.draw_line(Vector2(-58, y), Vector2(40, y), soil.darkened(0.18), 1.4, true)
	bed.append(bed[0])
	ci.draw_polyline(bed, C_INK, 1.4, true)
	for i: int in [1, 3, 0, 2, 4]:   # Primero las de atrás
		var g: float = 1.0 if grows.is_empty() else grows[i]
		if g >= 0.0:
			_paint_plant(ci, SLOTS[i], g, i, t, wind)
	# El tronco de adelante, que tapa el pie de las plantas
	var log_box := Rect2(-66, -5, 114, 7)
	ci.draw_rect(log_box, C_WOOD)
	ci.draw_line(Vector2(-65, -3.4), Vector2(47, -3.4), C_WOOD.lightened(0.25), 1.2)
	ci.draw_rect(log_box, C_INK, false, 1.2)
	for x: float in [-64.0, 45.0]:
		ci.draw_circle(Vector2(x, -1.5), 4.4, C_INK, true, -1.0, true)
		ci.draw_circle(Vector2(x, -1.5), 3.4, C_WOOD.lightened(0.3), true, -1.0, true)
	# El canasto
	ci.draw_colored_polygon(_ellipse(BASKET + Vector2(0, 1), 13.0, 3.5), Color(0, 0, 0, 0.18))
	var body := PackedVector2Array([Vector2(-11, -11), Vector2(11, -11), Vector2(8, 1), Vector2(-8, 1)])
	body = Transform2D(0.0, BASKET) * body
	ci.draw_colored_polygon(body, C_WICKER)
	for y: float in [-7.5, -3.5]:
		ci.draw_line(BASKET + Vector2(-9.5, y), BASKET + Vector2(9.5, y), C_WICKER.darkened(0.25), 1.2)
	body.append(body[0])
	ci.draw_polyline(body, C_INK, 1.2, true)
	ci.draw_colored_polygon(_ellipse(BASKET + Vector2(0, -11), 11.5, 3.6), C_INK)
	ci.draw_colored_polygon(_ellipse(BASKET + Vector2(0, -11), 10.0, 2.6), C_WICKER.darkened(0.5))

## Una planta de maíz: del montoncito recién sembrado a la planta alta con su choclo.
static func _paint_plant(ci: CanvasItem, at: Vector2, g: float, i: int, t: float, wind: Vector2) -> void:
	ci.draw_colored_polygon(_ellipse(at + Vector2(0, 1), 6.0, 2.4), C_WET)
	if g < 0.04:
		ci.draw_circle(at, 1.4, C_CORN, true, -1.0, true)
		return
	var tall := lerpf(6.0, 38.0, smoothstep(0.0, 0.9, g))
	var k := tall / 38.0
	var push := (wind.x * 6.0 + sin(t * 1.7 + i * 1.3 + wind.y) * 1.2) * k
	var tip := at + Vector2(push, -tall)
	var mid := at.lerp(tip, 0.5) - Vector2(push * 0.2, 0)
	ci.draw_polyline(PackedVector2Array([at, mid, tip]), C_STEM.darkened(0.1), lerpf(1.4, 3.0, k), true)
	for n in 4:
		var u := 0.2 + n * 0.22
		var side := 1.0 if (n + i) % 2 == 0 else -1.0
		var from := at.lerp(mid, u * 2.0) if u < 0.5 else mid.lerp(tip, u * 2.0 - 1.0)
		var long := 15.0 * k * (1.0 - 0.12 * n)
		if long < 1.5:
			continue
		# Sale para arriba, se arquea y cae la punta
		var bend := from + Vector2(side * long * 0.5, -long * 1.0)
		var end := from + Vector2(side * long + push * 0.4, 0)
		var leaf := PackedVector2Array()
		var under := PackedVector2Array()
		for s_i in 7:
			var s := s_i / 6.0
			var p := from.lerp(bend, s).lerp(bend.lerp(end, s), s)
			var thick := long * 0.11 * sin(PI * lerpf(0.15, 1.0, s))
			leaf.append(p - Vector2(0, thick))
			if s_i < 6:   # (En la punta se juntan)
				under.append(p + Vector2(0, thick))
		under.reverse()
		leaf.append_array(under)
		ci.draw_colored_polygon(leaf, C_LEAF if n % 2 == 0 else C_LEAF.lightened(0.14))
	if g > 0.75:   # El penacho
		for a: float in [-0.5, 0.0, 0.5]:
			ci.draw_line(tip, tip + Vector2(sin(a), -cos(a)) * 6.0, Color(0.9, 0.78, 0.42), 1.3, true)
	if g > 0.6:
		var ripe := smoothstep(0.9, 1.0, g)
		paint_cob(ci, mid + Vector2(3.5 if i % 2 == 0 else -3.5, -1.0), 0.25 if i % 2 == 0 else -0.25,
				smoothstep(0.6, 0.9, g), ripe)

## Un choclo parado (la punta para arriba), size veces su tamaño: verde, en su chala, o maduro (ripe).
## eaten: lo que ya se comieron (0..1).
static func paint_cob(ci: CanvasItem, at: Vector2, angle: float, size: float, ripe := 1.0, eaten := 0.0) -> void:
	if size < 0.1:
		return
	var xf := Transform2D(angle, Vector2.ONE * size, 0.0, at)
	var cob := xf * _ellipse(Vector2(0, -3), 3.3, 6.5)
	ci.draw_colored_polygon(cob, C_HUSK.lerp(C_CORN, ripe).lerp(Color(0.9, 0.84, 0.62), eaten))
	cob.append(cob[0])
	ci.draw_polyline(cob, C_INK, 0.9 * size, true)
	if ripe > 0.5 and eaten < 0.9:
		for j in 3:
			var y := -6.5 + j * 2.6
			ci.draw_line(xf * Vector2(-2.0, y), xf * Vector2(2.0, y), C_CORN.darkened(0.25 * (1.0 - eaten)), 0.7 * size, true)
	for side: float in [-1.0, 1.0]:   # La chala, abierta
		ci.draw_colored_polygon(xf * PackedVector2Array([Vector2(0, 4.5), Vector2(side * 4.6, -0.5), Vector2(side * 1.6, 0.5)]), C_HUSK)

## Los choclos que asoman del canasto.
static func paint_cobs(ci: CanvasItem, n: int) -> void:
	for i in mini(n, 6):
		var back := i >= 3
		var x := (i - 1) * 5.6 if not back else (i - 4) * 5.6 + 2.0
		paint_cob(ci, BASKET + Vector2(x, -17.0 if back else -13.0), x * 0.06, 0.95)
	if n > 0:   # El borde de adelante, que los tapa
		ci.draw_colored_polygon(Transform2D(0.0, BASKET) * PackedVector2Array([Vector2(-11, -10), Vector2(0, -7.6),
				Vector2(11, -10), Vector2(10, -5), Vector2(-10, -5)]), C_WICKER)

## Un choclo del canasto (ver Food): el que viene a comerlo lo saca y se lo come al costado.
class Cob extends Food:
	const HAND := Vector2(12.0, -27.0)   # Adelante de él, desde los pies

	var garden: Garden
	var _eaten := 0.0

	func _init() -> void:
		nutrition = COB_FOOD

	func _process(dt: float) -> void:
		if not garden.usable():
			release_eater()
			return
		super(dt)
		if _eaten > 0.0 and is_instance_valid(eater):
			var side := -1.0 if eater.rig and eater.rig.facing() < 0.0 else 1.0
			z_index = 1
			global_position = eater.global_position + (Vector2(0, Villager.BODY_BOTTOM) + Vector2(HAND.x * side, HAND.y)) * eater.scale.y
			queue_redraw()

	func point() -> Vector2:
		return garden.fruit_point()

	func nibble(progress: float) -> void:
		if _eaten <= 0.0:
			garden.stock -= 1   # Lo sacó del canasto
			garden._reserved_cobs -= 1
		_eaten = clampf(progress, 0.01, 1.0)

	func _lost_eater() -> void:
		if _eaten <= 0.0:
			garden._reserved_cobs -= 1   # No llegó a sacarlo
		queue_free()

	func _draw() -> void:
		if _eaten > 0.0:
			Garden.paint_cob(self, Vector2.ZERO, 0.3, 1.1, 1.0, _eaten)
