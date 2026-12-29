extends Decoration
class_name Statue
## La estatua del dios: tu cara tallada en piedra. A los que te temen o ya creen en vos les va subiendo
## la fe mientras andan cerca (ver aura), y cada tanto alguno se le arrodilla a rezar; los herejes van y
## la escupen (ver VillagerStatue). Cada escupida la ensucia (stains, que se guarda con la partida) y
## convence menos, hasta que uno que reza la limpia o la lava el diluvio. Los mismos poderes que rompen
## las chozas la hacen pedazos (ver smash): a los que creen y lo ven se les cae la fe, y a los herejes
## les da risa.

const SCALE := 1.15               # Se dibuja en sus medidas y se agranda esto
const AURA_RADIUS := 130.0        # Así de cerca (de los pies a la base) hace efecto...
const AURA := 0.15                # ...y sube tanta fe por segundo...
const AURA_MAX := 85.0            # ...hasta esta (más, solo con milagros)
const DIRT_MAX := 3               # Las escupidas que se le ven...
const DIRT_PENALTY := 0.25        # ...y lo que pierde de efecto con cada una
const WASH_TIME := 2.0            # Cada cuánto el diluvio le saca una
const SPIT_TIME := 0.3            # Lo que vuela la escupida
const SPIT_DB := -26.0
const HALF_W := 26.0              # Medio ancho del pedestal
## Dónde se paran los que le rezan o la escupen, desde la base
const SPOTS: Array[Vector2] = [Vector2(-64, 6), Vector2(64, 6), Vector2(-104, 24), Vector2(104, 24)]
const SMASH_FAITH := -8.0         # Verla romperse bien de cerca, creyendo...
const SMASH_FEAR := 8.0           # ...y el susto

const C_STONE := Color(0.62, 0.61, 0.58)
const C_MOSS := Color(0.42, 0.55, 0.28)
const C_EYES := Color(1.0, 0.8, 0.25)
const C_SPIT := Color(0.86, 0.97, 0.82, 0.9)
## Dónde queda cada escupida (en sus medidas)
const DIRT_AT: Array[Vector2] = [Vector2(-9, -52), Vector2(12, -66), Vector2(2, -30)]

var _spots := {}                  # Lugar (índice de SPOTS) -> el que está ahí (o va yendo)
var _spits: Array[Vector3] = []   # Escupidas volando: de dónde salió (x, y, desde la base) y hace cuánto
var _wash := 0.0
var _spit_layer: Node2D           # Donde se dibujan volando: por delante del que escupe

func _init() -> void:
	kind = "statue"

func _ready() -> void:
	super()
	if not ghost:
		add_to_group("statue")
		add_to_group("breakable")   # (Ver smash)
		_spit_layer = Node2D.new()
		_spit_layer.z_index = 1
		_spit_layer.draw.connect(_draw_spits)
		add_child(_spit_layer)

func _process(dt: float) -> void:
	super(dt)
	if not ghost:
		_update_spits(dt)
		if Storm.wet() and stains > 0:
			_wash += dt
			if _wash >= WASH_TIME:
				_wash = 0.0
				clean()
	queue_redraw()

## En su lugar (no la están moviendo ni la quitaron).
func usable() -> bool:
	return is_in_group("statue") and not moving and not is_queued_for_deletion()

# ---- La fe ----
## Lo que le sube la fe por segundo a v por andar cerca de alguna estatua (dos no hacen más que una).
static func aura(v: Villager) -> float:
	if not v.is_inside_tree() or v.inside or v.is_sleeping() or v.creed() == VillagerFaith.Creed.HERETIC \
			or v.faith >= AURA_MAX:
		return 0.0
	var best := 0.0
	for s: Statue in v.get_tree().get_nodes_in_group("statue"):
		if s.usable() and s.reaches(v.ground_point()):
			best = maxf(best, s.power())
	return best * AURA

func reaches(p: Vector2) -> bool:
	return p.distance_to(door()) <= AURA_RADIUS

## Cuánto convence: 1 limpia, y menos con cada escupida.
func power() -> float:
	return 1.0 - DIRT_PENALTY * mini(stains, DIRT_MAX)

func clean() -> void:
	stains = maxi(0, stains - 1)

## Alguien la escupió desde from (la boca, en coordenadas del mundo).
func spit(from: Vector2) -> void:
	var at := from - door()
	_spits.append(Vector3(at.x, at.y, 0.0))

func _update_spits(dt: float) -> void:
	if _spit_layer and not _spits.is_empty():
		_spit_layer.queue_redraw()
	for i in range(_spits.size() - 1, -1, -1):
		_spits[i].z += dt
		if _spits[i].z >= SPIT_TIME:
			_spits.remove_at(i)
			stains = mini(stains + 1, DIRT_MAX)

# ---- Los lugares (ver VillagerStatue) ----
func stand_at(i: int, v: Villager) -> Vector2:
	return door() + SPOTS[i] - Vector2(0, (Villager.FEET - 2.0) * v.scale.y)

## El lugar libre que le queda más cerca a v, o -1 (los que quedan afuera de la isla no cuentan).
func free_spot(v: Villager) -> int:
	var best := -1
	var best_d := INF
	for i in SPOTS.size():
		var at := stand_at(i, v)
		if is_instance_valid(_spots.get(i)) or (v.island_poly.size() > 0 and not Geometry2D.is_point_in_polygon(at, v.island_poly)):
			continue
		var d := at.distance_to(v.global_position)
		if d < best_d:
			best_d = d
			best = i
	return best

func take_spot(i: int, v: Villager) -> void:
	_spots[i] = v

func leave_spot(v: Villager) -> void:
	for i: int in _spots.keys():
		if is_same(_spots[i], v):
			_spots.erase(i)

# ---- Romperse ----
func footprint_point(p: Vector2) -> Vector2:
	var half := HALF_W * SCALE
	var base := door()
	return Vector2(clampf(p.x, base.x - half, base.x + half), clampf(p.y, base.y - 14.0, base.y))

func smash(from: Vector2, force: float, burnt := 0.0) -> void:
	if not usable():
		return
	remove_from_group("statue")
	for v: Villager in get_tree().get_nodes_in_group("villager"):
		var seen := v.witness(door()) if v.is_alive() and not v.is_zombie() else 0.0
		if seen <= 0.0:
			continue
		if v.creed() == VillagerFaith.Creed.HERETIC:
			v.say(Villager.Bubble.LAUGH, 1.8, false)
		else:
			v.add_faith(SMASH_FAITH * seen)
			v.add_fear(SMASH_FEAR * seen)
	Game.say("¡Se rompió la estatua!", get_global_transform_with_canvas().origin + Vector2(0, -70), UiStyle.C_WARN)
	HutDebris.burst_statue(self, from, force, burnt)
	queue_free()

# ---- El dibujo ----
func _draw_over() -> void:
	draw_set_transform(Vector2(0, LIFT), 0.0, Vector2.ONE * SCALE)
	for i in mini(stains, DIRT_MAX):   # Las escupidas, chorreando
		var at := DIRT_AT[i]
		draw_line(at, at + Vector2(0.5, 9.0), C_SPIT, 2.0, true)
		draw_circle(at, 3.4, C_SPIT, true, -1.0, true)
		draw_circle(at + Vector2(2.6, 1.6), 1.8, C_SPIT, true, -1.0, true)

func _draw_spits() -> void:
	_spit_layer.draw_set_transform(Vector2(0, LIFT))
	for s in _spits:
		var k := s.z / SPIT_TIME
		var to := Vector2(signf(s.x) * 12.0, -58.0)
		var at := Vector2(s.x, s.y).lerp(to, k) - Vector2(0, sin(k * PI) * 7.0)
		_spit_layer.draw_circle(at, 3.0, C_SPIT, true, -1.0, true)
		_spit_layer.draw_circle(at + Vector2(signf(s.x) * 5.0, 1.0), 1.8, C_SPIT, true, -1.0, true)

## La estatua entera, con la base en el origen y en sus medidas.
static func paint_statue(ci: CanvasItem, v: float, t: float) -> void:
	var ink := C_HUT_INK
	var dark := C_STONE.darkened(0.2)
	for r: Rect2 in [Rect2(-26, -9, 52, 9), Rect2(-21, -16, 42, 7)]:   # El pedestal
		ci.draw_rect(r, dark if r.position.y > -10.0 else C_STONE)
		ci.draw_line(r.position + Vector2(1, 1.2), Vector2(r.end.x - 1.0, r.position.y + 1.2), C_STONE.lightened(0.2), 1.0)
		ci.draw_rect(r, ink, false, 1.2)
	# El cuerpo, con los brazos tallados y las manos en la panza
	_outlined(ci, PackedVector2Array([Vector2(-15, -16), Vector2(-18, -42), Vector2(18, -42), Vector2(15, -16)]), C_STONE, ink)
	for side: float in [-1.0, 1.0]:
		var arm := PackedVector2Array([Vector2(side * 15.0, -39), Vector2(side * 13.5, -26), Vector2(side * 4.0, -24)])
		ci.draw_polyline(arm, ink, 6.0, true)
		ci.draw_polyline(arm, C_STONE.lightened(0.08), 3.8, true)
		ci.draw_circle(Vector2(side * 4.0, -24), 3.0, ink, true, -1.0, true)
		ci.draw_circle(Vector2(side * 4.0, -24), 2.1, C_STONE.lightened(0.08), true, -1.0, true)
	paint_head(ci, Vector2.ZERO, t)
	# Musgo
	for i in 4:
		var at := Vector2(lerpf(-20.0, 20.0, fposmod(v * 3.1 + i * 0.37, 1.0)), -16.0 if i % 2 == 0 else -9.0)
		ci.draw_colored_polygon(_ellipse(at, 4.5, 1.7), C_MOSS)

## La cabeza (también sale rodando al romperse, ver HutDebris): la corona de rayos, la hoja de tres
## puntas en la frente, los ojos dorados y los dientes. offset: corrida desde su lugar en la estatua.
static func paint_head(ci: CanvasItem, offset: Vector2, t: float) -> void:
	var ink := C_HUT_INK
	var dark := C_STONE.darkened(0.25)
	for i in 5:   # Los rayos
		var a := lerpf(-0.75, 0.75, i / 4.0)
		var up := Vector2(sin(a), -cos(a))
		var root := offset + Vector2(up.x * 20.0, -70.0 + up.y * 8.0)
		var side := up.orthogonal() * 4.6
		_outlined(ci, PackedVector2Array([root - side, root + up * (17.0 if i % 2 == 0 else 12.0), root + side]), C_EYES.lerp(C_STONE, 0.45), ink)
	var head := PackedVector2Array([Vector2(-17, -39), Vector2(-22, -48), Vector2(-22, -70), Vector2(-16, -79),
			Vector2(16, -79), Vector2(22, -70), Vector2(22, -48), Vector2(17, -39)])
	_outlined(ci, Transform2D(0.0, offset) * head, C_STONE, ink)
	for a: float in [-0.6, 0.0, 0.6]:   # La hoja de la frente (la misma que llevan pintada ellos)
		var tip := offset + Vector2(sin(a), -cos(a)) * 8.0 + Vector2(0, -68)
		ci.draw_line(offset + Vector2(0, -68), tip, dark, 2.6, true)
	ci.draw_line(offset + Vector2(-18, -65), offset + Vector2(-3, -62), dark, 3.4, true)   # El ceño
	ci.draw_line(offset + Vector2(18, -65), offset + Vector2(3, -62), dark, 3.4, true)
	var shine := 0.75 + 0.25 * sin(t * 2.0)
	for side: float in [-1.0, 1.0]:
		var eye := offset + Vector2(side * 10.0, -58.5)
		ci.draw_circle(eye, 7.5, Color(C_EYES, 0.22 * shine), true, -1.0, true)
		ci.draw_circle(eye, 4.6, ink, true, -1.0, true)
		ci.draw_circle(eye, 3.4, C_EYES.darkened(0.25 * (1.0 - shine)), true, -1.0, true)
	_outlined(ci, Transform2D(0.0, offset) * PackedVector2Array([Vector2(-2.5, -61), Vector2(2.5, -61), Vector2(4.5, -51), Vector2(-4.5, -51)]),
			C_STONE.lightened(0.12), ink)   # La nariz
	var mouth := Rect2(offset + Vector2(-11, -48), Vector2(22, 6))
	ci.draw_rect(mouth, ink)
	for i in 5:
		ci.draw_rect(Rect2(mouth.position + Vector2(1.0 + i * 4.1, 1.0), Vector2(3.5, 4.0)), C_STONE.lightened(0.35))

static func _outlined(ci: CanvasItem, pts: PackedVector2Array, color: Color, ink: Color) -> void:
	ci.draw_colored_polygon(pts, color)
	var line := pts.duplicate()
	line.append(pts[0])
	ci.draw_polyline(line, ink, 1.4, true)
