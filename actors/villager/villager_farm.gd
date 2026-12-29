extends RefCounted
class_name VillagerFarm
## La huerta (ver Garden): al quedarse quieto (ver VillagerIdle.start), un grande capaz que se pone a
## trabajar en la que tenga algo para hacer. Una tarea por vez, planta por planta: sembrar (agachado,
## tapando la semilla), regar (primero va a la orilla a llenar la calabaza, ver Gourd) o cosechar
## (arranca los choclos y los tira al canasto). De cada tarea se ocupa uno solo.
## De noche, con el diluvio, con hambre, enfermo o muy cansado no trabaja, y si algo lo interrumpe lo
## deja: lo que hizo queda hecho y lo sigue cualquiera. Trabajando es un rato libre más
## (VillagerIdle.Act.BUILD, WATER y PICK), así lo corta lo mismo que a los demás.
## Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda.

enum State { NONE, TO_SHORE, FILLING, GOING, WORKING }

const CHANCE := 0.6               # Si hay algo para hacer, se pone
const COOL := Vector2(8.0, 20.0)  # Después de trabajar (o de dejarlo), por este rato no vuelve
const NIGHT_MAX := 0.5
const WALK_SPEED := 1.25          # Veces speed
const REACH := 4.0
const GIVE_UP := 20.0             # Si no llega en este tiempo (trabado), lo deja
const FILL_TIME := 1.8            # Llenando la calabaza en la orilla
const FILL_SPLASH := 0.9          # (Cuándo salpica)
const FILL_DB := -20.0
const SOW_TIME := 2.0
const SOW_AT := 1.5               # La semilla queda sembrada en este momento
const WATER_TIME := 1.9
const POUR := Vector2(0.45, 1.6)  # Cae agua entre estos momentos...
const POURED := 0.36              # ...y moja esto en cada parada
const PICK_TIME := 1.3
const PICK_AT := 0.72             # El choclo se suelta en este momento (ver RigIdle._pick)

var state := State.NONE
var garden: Garden
var job := Garden.Job.NONE
var full := false                 # La calabaza tiene agua
var _slots: Array[int] = []       # Las plantas que le faltan
var _side := 1.0                  # De qué lado de la planta se para
var _spot := Vector2.ZERO         # La orilla, para llenar la calabaza
var _left := false                # (El agua le queda a la izquierda)
var _t := 0.0                     # Desde que empezó lo de ahora
var _did := false                 # Ya hizo lo de esta planta (o ya salpicó)
var _cool := 0.0

var v: Villager

func _init(villager: Villager) -> void:
	v = villager
	_cool = randf_range(0.0, COOL.x)

func busy() -> bool:
	return state != State.NONE

## Lleva la calabaza (yendo a llenarla, volviendo o regando).
func has_gourd() -> bool:
	return busy() and job == Garden.Job.WATER

## Le está cayendo agua de la calabaza.
func pouring() -> bool:
	return state == State.WORKING and job == Garden.Job.WATER and _t >= POUR.x and _t < POUR.y

## Se quedó quieto (ver VillagerIdle.start): si en alguna huerta hay algo para hacer, capaz que va.
func try_start() -> bool:
	if _cool > 0.0 or state != State.NONE or v.is_child() or not _can_work() or not v._idle._free() \
			or v._fish.busy() or v._grief.busy() or v._camp.busy() or v._build.busy():
		return false
	var best: Garden = null
	var best_d := INF
	for g: Garden in v.get_tree().get_nodes_in_group("garden"):
		var d := g.global_position.distance_to(v.global_position)
		if d < best_d and g.usable() and g.next_job() != Garden.Job.NONE:
			best = g
			best_d = d
	return best != null and randf() < CHANCE and start(best, best.next_job())

## Se pone a hacer esa tarea. false si no puede llegar.
func start(g: Garden, what: Garden.Job) -> bool:
	var slots := g.todo(what)
	_side = -1.0 if v.global_position.x < g.global_position.x else 1.0
	if _side > 0.0:
		slots.reverse()   # Empieza por la que le queda más cerca
	slots = slots.filter(func(i: int) -> bool: return g.work_spot(i, _side, v) != Vector2.INF)
	if slots.is_empty():
		return false
	if what == Garden.Job.WATER:
		var shore := VillagerFish.find_spot(v.island_poly, v.global_position)
		if shore.is_empty():
			return false
		_spot = shore[0]
		_left = shore[1]
	garden = g
	job = what
	_slots = slots
	full = false
	g.take_job(what, v)
	v._idle.stop()
	v._resting = false
	_go(State.TO_SHORE if what == Garden.Job.WATER else State.GOING)
	return true

func _go(s: State) -> void:
	state = s
	_t = 0.0
	_did = false

## Lo deja (lo agarraron, se asustó, le dio hambre...).
func cancel() -> void:
	if state == State.NONE:
		return
	if v._idle.act in [VillagerIdle.Act.BUILD, VillagerIdle.Act.WATER, VillagerIdle.Act.PICK]:
		v._idle.stop()
	if is_instance_valid(garden):
		garden.leave_job(v)
	garden = null
	job = Garden.Job.NONE
	state = State.NONE
	full = false
	_cool = randf_range(COOL.x, COOL.y)

## Nada que se lo impida: ni la noche, ni el diluvio, ni el hambre, ni el sueño, ni enfermo.
func _can_work() -> bool:
	return v._night() <= NIGHT_MAX and Storm.rain <= 0.0 and v.hunger < VillagerHunger.HUNGRY_AT \
			and v.tiredness < VillagerSleep.SLEEPY_AT and v.flu != VillagerFlu.Stage.SICK and not v.spore_shows()

func _calm() -> bool:
	return v.is_alive() and v.is_idle() and v.chat_with == null and v.food == null and not v.going_home \
			and not v.on_fire and not v.is_scared() and v._flee <= 0.0 and v._scram <= 0.0 \
			and v.pose == VillagerFaith.Pose.NONE and not v.is_zombie() and not v.is_fighting() and v.rig != null

## Cada cuadro (lo llama el aldeano, después de los ratos libres).
func update(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)
	if state == State.NONE:
		return
	if not is_instance_valid(garden) or not garden.usable() or not _can_work() or not _calm():
		cancel()
		return
	_t += dt
	match state:
		State.TO_SHORE, State.GOING:
			if _t > GIVE_UP or v._idle.busy():   # (Trabado, o se puso a festejar)
				cancel()
		State.FILLING:
			_filling()
		State.WORKING:
			_working()

## Camina (lo llama Villager._walk_ai). false si no está trabajando.
func walk(dt: float) -> bool:
	if state == State.NONE or not is_instance_valid(garden):
		return false
	if state == State.FILLING or state == State.WORKING:
		v._hold_still()
		return true
	var spot := _spot if state == State.TO_SHORE else garden.work_spot(_slots[0], _side, v)   # (La pueden mover)
	if spot == Vector2.INF:
		cancel()
		return false
	var to := spot - v.global_position
	if to.length() <= REACH:
		_arrived()
		return true
	v.dir = to.normalized()
	v._update_sprite_flip()
	v.velocity = (v.dir * v.speed * WALK_SPEED + v.shove_vel).limit_length(maxf(to.length() / dt, v.shove_vel.length()))
	var prev := v.global_position
	v.move_and_slide()
	if v.island_poly.size() > 0 and not Geometry2D.is_point_in_polygon(v.global_position, v.island_poly):
		if v.shove_timer > 0.0:
			v._fall_from_shove()
			return true
		v.global_position = prev
	return true

func _arrived() -> void:
	v.velocity = Vector2.ZERO
	if state == State.TO_SHORE:
		v.rig.set_facing_left(_left)
		v._idle.play(VillagerIdle.Act.BUILD, INF)   # Agachado, llenando la calabaza
		_go(State.FILLING)
		return
	v.rig.set_facing_left(_side > 0.0)   # Mirando la planta
	v._idle.play(_act(), INF)
	_go(State.WORKING)

func _act() -> VillagerIdle.Act:
	match job:
		Garden.Job.WATER: return VillagerIdle.Act.WATER
		Garden.Job.HARVEST: return VillagerIdle.Act.PICK
	return VillagerIdle.Act.BUILD

func _filling() -> void:
	if v._idle.act != VillagerIdle.Act.BUILD:
		cancel()   # Lo cortó algo
		return
	if _t >= FILL_SPLASH and not _did:
		_did = true
		full = true
		var side := -1.0 if _left else 1.0
		VillagerFish.splash_at(v, v.global_position + Vector2(side * 24.0, Villager.FEET), 8, FILL_DB, 1.2)
	if _t >= FILL_TIME:
		v._idle.stop()
		_go(State.GOING)

## En la planta: hace lo suyo en su momento y pasa a la que sigue.
func _working() -> void:
	if v._idle.act != _act():
		cancel()
		return
	var i := _slots[0]
	var time := SOW_TIME
	match job:
		Garden.Job.SOW:
			if _t >= SOW_AT and not _did:
				_did = true
				garden.sow(i)
		Garden.Job.WATER:
			time = WATER_TIME
			if _t >= POUR.y and not _did:
				_did = true
				garden.pour(POURED)
		Garden.Job.HARVEST:
			time = PICK_TIME
			if _t >= PICK_AT and not _did:
				_did = true
				garden.harvest(i)
	if _t < time:
		return
	v._idle.stop()
	_slots.pop_front()
	if _slots.is_empty():
		_finish()
	else:
		_go(State.GOING)

func _finish() -> void:
	v.add_mood(VillagerMood.MOOD_FARM, "Trabajó en la huerta")
	v.say(Villager.Bubble.SMILE, 1.4, false)
	cancel()
	v._idle._done()   # Sigue paseando
