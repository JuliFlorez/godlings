extends RefCounted
class_name VillagerCanoe
## Salir a pescar en la canoa (ver Dock y Canoe): en un rato libre, de día, un grande agarra la lanza,
## camina hasta la punta del muelle, se sube y rema mar adentro. Ahí pesca a lanzazos, mejor que desde
## la orilla, y cuando junta unos peces (o se cansa, oscurece o larga a llover) vuelve y los tira en la
## arena, para el que tenga hambre. Si ve venir al tiburón, vuelve remando con todo; el tiburón embiste
## la canoa y, si la da vuelta, queda en el agua (ver Canoe.ram y Shark).
## Arriba de la canoa (Villager.boat, Body.ABOARD) lo mueve ella. Remar y pescar son ratos libres
## (VillagerIdle.Act.ROW y FISH); la pose de pescar es la de VillagerFish, que lee caught y caught_t de
## acá. Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda (al cargar aparece
## en la isla).

enum State { NONE, GOING, PIER, BOARD, OUT, FISHING, BACK, LAND, RETURN }

const CHANCE := 0.4               # Al quedarse quieto, si hay una canoa libre, lo que va
const FISH_LYING := 4             # Con tantos peces tirados en la isla, no hace falta
const NIGHT_MAX := 0.35
const COOL := Vector2(50.0, 110.0)
const COOL_FIRST := Vector2(5.0, 30.0)
const REACH := 4.0
const GIVE_UP := 25.0
const HOP_TIME := 0.4             # Subirse y bajarse, de un saltito
const HOP_H := 14.0
const SPEED := 52.0               # Remando...
const FLEE_SPEED := 74.0          # ...y con el tiburón atrás
const FAR := Vector2(130.0, 300.0)   # Cuánto se aleja del muelle, de costado...
const DEEP := Vector2(6.0, 34.0)  # ...y para adelante
const EDGE := 60.0                # No se va más allá de esto del borde de la pantalla
const CATCH := 0.4                # Lo que sale un pez en cada lanzazo
const HAUL := 3                   # Con tantos vuelve...
const STABS := 9                  # ...o después de tantos lanzazos
const FEAR_SHARK := 10.0
const SHARK_NEAR := 200.0         # Desde así de cerca ve al tiburón
const STROKE := 1.3               # Lo que dura una remada (ver RigIdle._row)...
const STROKE_FLEE := 0.75         # ...y escapándose
const STROKE_DB := -24.0
const DROP_X := 17.0              # Entre un pez y otro, en la arena

var state := State.NONE
var dock: Dock
var haul := 0                     # Los peces que trae
var caught := false               # Tiene un pez ensartado (ver RigIdle._fish)...
var caught_t := 0.0               # ...hace tanto
var fleeing := false
var stroke := 0.0                 # 0..1: por dónde va la remada
var _goal := Vector2.ZERO
var _stabs := 0
var _t := 0.0
var _hop_from := Vector2.ZERO
var _cool := 0.0

var v: Villager

func _init(villager: Villager) -> void:
	v = villager
	_cool = randf_range(COOL_FIRST.x, COOL_FIRST.y)

func busy() -> bool:
	return state != State.NONE

## Lleva la lanza en la mano (en el agua, remando, no).
func has_spear() -> bool:
	return state in [State.GOING, State.PIER, State.BOARD, State.FISHING, State.LAND, State.RETURN]

func rowing() -> bool:
	return state == State.OUT or state == State.BACK or (v.boat is VisitorBoat and (v.boat as VisitorBoat).rowing())

## Saltando a la canoa o al muelle.
func hopping() -> bool:
	return state == State.BOARD or state == State.LAND

## Trae pescado ensartado: recién sacado, o volviendo por el muelle.
func shows_fish() -> bool:
	return caught or (haul > 0 and (state == State.RETURN or state == State.LAND))

## Se quedó quieto (ver VillagerIdle.start): si hay una canoa libre, capaz que sale. true si fue.
func try_start() -> bool:
	if _cool > 0.0 or state != State.NONE or v.is_child() or not _good_time() or not v._idle._free() \
			or v.hunger >= VillagerHunger.HUNGRY_AT or v.flu == VillagerFlu.Stage.SICK or v.spore_shows() \
			or v._fish.busy() or v._grief.busy() or v._camp.busy() or v._play.busy() or v.working():
		return false
	var lying := v.get_tree().get_nodes_in_group("food").filter(func(f: Node) -> bool: return f is Fish)
	if lying.size() >= FISH_LYING:
		return false
	for d: Dock in v.get_tree().get_nodes_in_group("dock"):
		if is_instance_valid(d.canoe) and d.canoe.ready_to_go() and not _taken(d):
			return randf() < CHANCE and start(d)
	return false

## Alguien ya está yendo a ese muelle.
func _taken(d: Dock) -> bool:
	return v.get_tree().get_nodes_in_group("villager").any(func(o: Villager) -> bool: return o != v and o._canoe.dock == d)

func start(d: Dock) -> bool:
	if not is_instance_valid(d.canoe) or not d.canoe.ready_to_go():
		return false
	dock = d
	state = State.GOING
	_t = 0.0
	haul = 0
	caught = false
	fleeing = false
	v._resting = false
	v._idle.stop()
	return true

func _good_time() -> bool:
	return v._night() < NIGHT_MAX and Storm.rain <= 0.0

func _dock_ready() -> bool:
	return is_instance_valid(dock) and dock.usable()

## Lo deja, caminando (se asustó, lo agarraron...): el pescado se le cae ahí, si está en la isla.
func cancel() -> void:
	if state == State.RETURN and v.is_inside_tree() and Geometry2D.is_point_in_polygon(v.global_position, v.island_poly):
		_drop_haul()
	_finish()

func _finish() -> void:
	if v._idle.act == VillagerIdle.Act.ROW or v._idle.act == VillagerIdle.Act.FISH:
		v._idle.stop()
	state = State.NONE
	dock = null
	haul = 0
	caught = false
	fleeing = false
	_cool = randf_range(COOL.x, COOL.y)

## Ya no está en la canoa. sunk: se dio vuelta; si no, queda a la deriva.
func lose_boat(sunk: bool) -> void:
	var b := v.boat
	v.boat = null
	if is_instance_valid(b) and b.rower == v:
		if sunk:
			b.capsize()
		else:
			b.leave()
	if state != State.NONE:
		_finish()

func _calm() -> bool:
	return v.is_alive() and v.is_idle() and v.chat_with == null and v.food == null and not v.going_home \
			and not v.on_fire and not v.is_scared() and v._flee <= 0.0 and v._scram <= 0.0 \
			and not v.is_zombie() and not v.is_fighting() and v.rig != null

# ---- Caminando ----
## Hasta el muelle, hasta la punta, y de vuelta con los peces (lo llama Villager._walk_ai). false si no va.
func walk(dt: float) -> bool:
	if state != State.GOING and state != State.PIER and state != State.RETURN:
		return false
	if not _dock_ready():
		return false   # (Lo deja update)
	_t += dt
	var to := dock.stand_at(1.0 if state == State.PIER else 0.0, v) - v.global_position
	if to.length() <= REACH:
		match state:
			State.GOING:
				state = State.PIER
				_t = 0.0
			State.PIER:
				_board()
			State.RETURN:
				_deliver()
		return true
	v.dir = to.normalized()
	v._update_sprite_flip()
	v.velocity = (v.dir * v.speed + v.shove_vel).limit_length(maxf(to.length() / dt, v.shove_vel.length()))
	var prev := v.global_position
	v.move_and_slide()
	# En el muelle anda por arriba del agua; si lo empujan, se cae
	if v.island_poly.size() > 0 and not Geometry2D.is_point_in_polygon(v.global_position, v.island_poly):
		if v.shove_timer > 0.0:
			v._fall_from_shove()
		elif state == State.GOING and Geometry2D.is_point_in_polygon(prev, v.island_poly):
			v.global_position = prev
	return true

func _board() -> void:
	if not is_instance_valid(dock.canoe) or not dock.canoe.ready_to_go():
		state = State.RETURN   # Se la ganaron, o se soltó: vuelve
		return
	v.boat = dock.canoe
	v.boat.board(v)
	v.velocity = Vector2.ZERO
	state = State.BOARD
	_t = 0.0
	_hop_from = v.global_position
	v.rig.set_facing_left(false)

## Llegó a la orilla: tira los peces en la arena, y si tiene hambre se come uno.
func _deliver() -> void:
	var n := haul
	var first := _drop_haul()
	_finish()
	v._resting = false
	v._pick_dir()
	if n > 0:
		v.add_mood(VillagerMood.MOOD_FISH, "Volvió de pescar en la canoa")
		v.say(Villager.Bubble.SMILE, 1.4, false)
		if v.hunger >= VillagerHunger.HUNGRY_AT * 0.6:
			v.go_eat(first)

func _drop_haul() -> Fish:
	var first: Fish = null
	for i in haul:
		var fish := v._fish._put_fish(v.global_position + Vector2((i + 1) * DROP_X * (-1.0 if i % 2 == 0 else 1.0), Villager.FEET - 8.0))
		if first == null:
			first = fish
	haul = 0
	return first

# ---- En la canoa ----
## Cada cuadro (lo llama el aldeano, después de los ratos libres).
func update(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)
	if v.boat != null or state in [State.BOARD, State.OUT, State.FISHING, State.BACK, State.LAND]:
		if not is_instance_valid(v.boat):
			v.boat = null
			_finish()
		elif v.body() != Villager.Body.ABOARD:
			# Lo agarraste (la canoa queda sola), o salió volando, lo mataron...: se da vuelta
			lose_boat(not v.dragging)
		else:
			_sail(dt)
		return
	if state != State.NONE and (not _dock_ready() or not _calm() or _t > GIVE_UP \
			or (state != State.RETURN and not _good_time())):
		cancel()

func _sail(dt: float) -> void:
	var boat := v.boat
	_t += dt
	_watch_shark()
	if not _good_time() and (state == State.OUT or state == State.FISHING):
		_go_back()
	match state:
		State.BOARD:
			if _hop(boat.seat()):
				_goal = _fishing_spot()
				_row()
				state = State.OUT
			return
		State.OUT:
			if _paddle(_goal, dt):
				state = State.FISHING
				_stabs = 0
				v._idle.fish()
		State.FISHING:
			_fishing(dt)
		State.BACK:
			_goal = _landing()
			if _paddle(_goal, dt):
				state = State.LAND
				_t = 0.0
				_hop_from = v.global_position
				v._idle.stop()
		State.LAND:
			if _hop(_ashore()):
				_step_off()
			return
	v.global_position = boat.seat_of(v)
	v.rotation = boat.rotation

## Salta de donde estaba a to. true al llegar.
func _hop(to: Vector2) -> bool:
	var k := minf(_t / HOP_TIME, 1.0)
	v.global_position = _hop_from.lerp(to, k) - Vector2(0, sin(k * PI) * HOP_H)
	v.rotation = 0.0
	return k >= 1.0

func _row() -> void:
	v._idle.play(VillagerIdle.Act.ROW, INF)

func _go_back() -> void:
	if caught:
		_keep()
	state = State.BACK
	_row()

## Rema hacia to. true al llegar.
func _paddle(to: Vector2, dt: float) -> bool:
	if v._idle.act != VillagerIdle.Act.ROW and v._idle._free():
		_row()
	if absf(to.x - v.boat.spot.x) > 3.0:
		v.rig.set_facing_left(to.x < v.boat.spot.x)
	stroke += dt / (STROKE_FLEE if fleeing else STROKE)
	if stroke >= 1.0:
		stroke -= 1.0
		Sea.ripple_at(v, v.boat.spot, 0.3)
		VillagerIdle.sound(v, VillagerSounds.splash(), STROKE_DB, randf_range(0.75, 0.9))
	var pull := 0.75 + 0.5 * sin(stroke * PI)   # Va a tirones, con cada remada
	return v.boat.move_to(to, (FLEE_SPEED if fleeing else SPEED) * pull, dt)

## Un lugar mar adentro, a un costado del muelle (sin irse de la vista).
func _fishing_spot() -> Vector2:
	var from := v.boat.spot
	var width := v.get_viewport_rect().size.x
	var side := 1.0 if randf() < 0.5 else -1.0
	var x := from.x + side * randf_range(FAR.x, FAR.y)
	if x < EDGE or x > width - EDGE:
		x = from.x - side * randf_range(FAR.x, FAR.y)
	return Vector2(clampf(x, EDGE, width - EDGE), from.y + randf_range(DEEP.x, DEEP.y))

## A dónde vuelve: al muelle o, si no está más, a la orilla.
func _landing() -> Vector2:
	if is_instance_valid(dock) and dock.is_in_group("dock"):
		return dock.mooring()
	var p := Dock.snap_to(v.boat.spot, v.island_poly)
	return p + Vector2(0, Decoration.LIFT + 30.0)

## Dónde baja: a la punta del muelle, o a la arena.
func _ashore() -> Vector2:
	if _dock_ready():
		return dock.stand_at(1.0, v)
	return Dock.snap_to(v.boat.spot, v.island_poly)

func _step_off() -> void:
	v.boat.state = Canoe.State.MOORED
	v.boat.leave()
	v.boat = null
	fleeing = false
	_t = 0.0
	v._walk = 0.0
	if _dock_ready():
		state = State.RETURN
	else:
		_deliver()

func _fishing(dt: float) -> void:
	if v._idle.act != VillagerIdle.Act.FISH:
		_go_back()   # Lo cortó algo
		return
	if caught:
		caught_t += dt
		if caught_t >= VillagerFish.SHOW_TIME:
			_keep()
			if haul >= HAUL:
				_go_back()
			else:
				v._idle.fish()   # Sigue
				_stabs = 0
		return
	if v._idle.t >= _stabs * VillagerFish.CYCLE + VillagerFish.STAB_AT:
		_stabs += 1
		v._fish._splash()
		if randf() < CATCH:
			caught = true
			caught_t = 0.0
			v.say(Villager.Bubble.EXCLAIM, 1.2, false)
		elif _stabs >= STABS:
			_go_back()   # Hoy no pican más

## El pez, a la canoa.
func _keep() -> void:
	caught = false
	haul += 1
	v.boat.haul = haul

## Si el tiburón anda cerca, se vuelve remando con todo.
func _watch_shark() -> void:
	if fleeing or not (state == State.OUT or state == State.FISHING or state == State.BACK):
		return
	for s: Shark in v.get_tree().get_nodes_in_group("shark"):
		if s.swims_near(v.boat.spot, SHARK_NEAR):
			fleeing = true
			v.add_fear(FEAR_SHARK)
			v.say(Villager.Bubble.EXCLAIM, 1.6, true)
			if state != State.BACK:
				_go_back()
			return
