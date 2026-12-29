extends Canoe
class_name VisitorBoat
## Los visitantes (un evento al azar, ver Calamities): una canoa larga que llega remando de otra isla con
## uno a tres aldeanos, para en la orilla de adelante y ellos miran un rato. Si hay lugar, capaz que se
## quedan a vivir (cuanto más contenta está tu gente, más seguido); si no, dejan unas ofrendas y siguen
## viaje. En el camino les puede pasar de todo: los ven el tiburón y el kraken, la ola les da vuelta la
## canoa, y vos podés agarrarlos y bajarlos vos (ahí ya son de tu isla).
## Mientras van arriba no cuentan como de la isla ni se guardan (ver Villager.visiting). El que rema adelante
## es rower (ver Canoe). Cuando queda vacía se la lleva el mar.

enum Trip { COMING, LOOKING, LANDING, LEAVING }

const CREW := Vector2i(1, 3)
const LONG := 1.4                 # El largo, veces una canoa común
const SEATS := 25.0               # Entre uno y otro
const ROW_SPEED := 58.0
const STROKE := 1.7               # Lo que dura una remada
const START := 90.0               # Sale desde esto afuera de la pantalla
const LOOK_TIME := 3.5            # Lo que miran la isla antes de decidir
const HOP_EVERY := 0.8            # Bajan de a uno
const HOP_TIME := 0.55
const INLAND := 26.0              # Hasta dónde saltan, adentro de la isla
const STAY := Vector2(0.3, 0.95)  # Las chances de que se queden, con tu gente deprimida o feliz
const GIFT := 6                   # Las ofrendas que deja cada uno si se van
const FAITH := Vector2(20.0, 45.0)   # Todavía no te conocen
const AGE := Vector2(2.0, 5.0)
const BOND := 45.0                # Lo que se quieren entre ellos

var world: World
var crew: Array[Villager] = []
var trip := Trip.COMING
var _wait := 0.0
var _landing := Vector2.ZERO
var _from_side := -1.0            # De qué lado vino

## Una canoa con n visitantes, que sale de afuera de la pantalla.
static func arrive(w: World, n := randi_range(CREW.x, CREW.y)) -> VisitorBoat:
	var b := VisitorBoat.new()
	b.world = w
	b._from_side = 1.0 if randf() < 0.5 else -1.0
	b._landing = b._find_landing()
	var width := w.get_viewport_rect().size.x
	b.spot = Vector2(-START if b._from_side < 0.0 else width + START, b._landing.y + 16.0)
	w.props.add_child(b)
	b.state = State.OUT
	for i in n:
		var v := w.add_villager(b.spot)
		v.set_age(randf_range(AGE.x, AGE.y))
		v.faith = randf_range(FAITH.x, FAITH.y)
		v.fear = 0.0
		v.boat = b
		b.crew.append(v)
		for o in b.crew:
			if o != v:
				Relations.change(v, o, BOND)
	b.rower = b.crew[0]
	return b

## Un lugar de la orilla de adelante, lejos de los muelles.
func _find_landing() -> Vector2:
	var poly := world.island_poly_global
	var best := Vector2.ZERO
	var best_d := -1.0
	for i in 8:
		var at := Dock.snap_to(world._island_point(), poly)
		var d := INF
		for dock_node: Dock in world.get_tree().get_nodes_in_group("dock"):
			d = minf(d, absf(dock_node.door().x - at.x))
		if d > best_d:
			best = at
			best_d = d
	return Vector2(best.x, Dock.front_y(poly, best.x) + Villager.FEET + 12.0)

func seat_of(v: Villager) -> Vector2:
	var i := crew.find(v)
	return spot + Vector2(0, _bob()) + Vector2(((crew.size() - 1) * 0.5 - i) * SEATS * _heading(), SEAT).rotated(rotation)

## Para dónde va: 1 a la derecha.
func _heading() -> float:
	return _from_side if trip == Trip.LEAVING else -_from_side

## Está remando (ver VillagerCanoe.rowing).
func rowing() -> bool:
	return state == State.OUT and (trip == Trip.COMING or trip == Trip.LEAVING)

func _process(dt: float) -> void:
	super(dt)
	crew = crew.filter(func(v: Variant) -> bool: return is_instance_valid(v) and (v as Villager).boat == self)
	if state != State.OUT:
		return
	if crew.is_empty():
		leave()
		return
	rower = crew[0]
	_pose(dt)
	match trip:
		Trip.COMING:
			if move_to(_landing, ROW_SPEED, dt):
				trip = Trip.LOOKING
				_wait = LOOK_TIME
				_greet()
		Trip.LOOKING:
			_wait -= dt
			if _wait <= 0.0:
				_decide()
		Trip.LANDING:
			_wait -= dt
			if _wait <= 0.0:
				_wait = HOP_EVERY
				_hop_ashore(crew[-1])
		Trip.LEAVING:
			var x := -START - 20.0 if _from_side < 0.0 else get_viewport_rect().size.x + START + 20.0
			if move_to(Vector2(x, _landing.y + 16.0), ROW_SPEED, dt):
				for v in crew:
					v.queue_free()   # Siguieron viaje
				queue_free()

func _pose(dt: float) -> void:
	for v in crew:
		var row := rowing()
		if v.rig:
			v.rig.set_facing_left(_heading() < 0.0)
		if row:
			v._canoe.stroke = fposmod(v._canoe.stroke + dt / STROKE, 1.0)
			if v.activity.act != VillagerIdle.Act.ROW and v.activity._free():
				v.activity.play(VillagerIdle.Act.ROW, INF)
		elif v.activity.act == VillagerIdle.Act.ROW:   # Llegaron: a mirar
			v.activity.stop()
	if rowing() and fposmod(_t, STROKE) < dt:
		Sea.ripple_at(self, spot, 0.35)

## Llegaron: saludan, y los que los ven, también.
func _greet() -> void:
	for v in crew:
		v.say(Villager.Bubble.SMILE, 1.8, false)
	for node in get_tree().get_nodes_in_group("villager"):
		var o := node as Villager
		if o and o.is_alive() and not o.visiting() and o.witness(spot) > 0.0 and o.activity._free():
			o.say(Villager.Bubble.SMILE, 1.6, false)
			if randf() < 0.5:
				o.activity.react(VillagerIdle.Act.CHEER, randf_range(0.1, 0.8))

## Lo contenta que está tu gente: 0 .. 1.
func _island_mood() -> float:
	var total := 0.0
	var n := 0
	for node in get_tree().get_nodes_in_group("villager"):
		var v := node as Villager
		if v and v.is_alive() and not v.visiting():
			total += v.mood
			n += 1
	return total / n / 100.0 if n > 0 else 0.5

func _decide() -> void:
	if room_for(crew.size(), world.capacity(), world.alive_villagers()) and randf() < lerpf(STAY.x, STAY.y, _island_mood()):
		settle()
	else:
		sail_away()

## Si entran n más en la isla.
static func room_for(n: int, capacity: int, alive: int) -> bool:
	return alive + n <= capacity

## Se quedan: bajan de a uno.
func settle() -> void:
	trip = Trip.LANDING
	_wait = 0.0
	Game.announce("¡Los visitantes se quedan a vivir!", UiStyle.C_SHOP)

func sail_away() -> void:
	trip = Trip.LEAVING
	var gift := GIFT * crew.size()
	Game.add_offerings(gift)
	Game.announce(tr("Los visitantes siguieron viaje y te dejaron %d ofrendas") % gift, UiStyle.C_OFFERING)

func _hop_ashore(v: Villager) -> void:
	crew.erase(v)
	v.boat = null
	v.activity.stop()
	v.rotation = 0.0
	var to := Vector2(spot.x + randf_range(-20.0, 20.0), 0.0)
	to.y = Dock.front_y(world.island_poly_global, to.x) - INLAND
	var way := to - v.global_position
	v._launch(Vector2(way.x / HOP_TIME, way.y / HOP_TIME - Villager.GRAVITY * HOP_TIME * 0.5), false)
	v.swing_vel = 0.0
	v.add_mood(VillagerMood.MOOD_ARRIVED, "Llegó de otra isla")

# ---- Lo que cambia de la canoa ----
## Se fue el que rema (lo agarraste): sigue otro, o queda vacía.
func leave() -> void:
	crew.erase(rower)
	if crew.is_empty():
		super()
	else:
		rower = crew[0]

func capsize() -> void:
	var all := crew.duplicate()
	crew.clear()
	super()
	for v: Villager in all:
		if is_instance_valid(v) and v.boat == self:
			v.overboard()

func _length() -> float:
	return LONG
