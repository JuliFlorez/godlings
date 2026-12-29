extends RefCounted
class_name VillagerBuild
## Construir chozas: la choza recién comprada es una obra (ver Hut.start_building), y los grandes que
## andan libres dejan lo que estaban haciendo, van con un palo al hombro y la levantan a martillazos,
## hasta 4 a la vez (ver Hut.SPOTS). Cada golpe la hace avanzar un poco (ver Hut.hammer), así que
## entre varios tardan mucho menos. Al terminar, los que ayudaron festejan.
## De noche, con el diluvio, con hambre, enfermo o con sueño no construye, y si algo lo interrumpe lo
## deja: lo que se avanzó queda. Martillando es un rato libre más (VillagerIdle.Act.HAMMER), así lo
## corta lo mismo que a los demás. Es una parte del aldeano (Villager la crea en _init): v es él. No
## se guarda (lo que se guarda es la obra, con la choza).

enum State { NONE, GOING, HAMMERING }

const CHECK := Vector2(0.4, 1.4)  # Cada cuánto se fija si hay una obra (no salen todos a la vez)
const COOL := 6.0                 # Después de dejarlo, por este rato no vuelve
const NIGHT_MAX := 0.5
const WALK_SPEED := 1.35          # Veces speed
const REACH := 4.0
const PUSHED := 14.0              # Si lo corrieron más que esto de su lugar, vuelve
const GIVE_UP := 20.0             # Si no llega en este tiempo (trabado), lo deja
const CYCLE := 0.85               # Un martillazo cada tanto...
const HIT_AT := 0.5               # ...que pega en este momento (ver RigIdle._hammer)
const KNOCK_DB := -17.0

var state := State.NONE
var hut: Hut
var _spot := 0
var _t := 0.0
var _hits := 0
var _cool := 0.0
var _check := 0.0

var v: Villager

func _init(villager: Villager) -> void:
	v = villager
	_check = randf_range(0.0, CHECK.y)

func busy() -> bool:
	return state != State.NONE

## Va para la obra (con el palo).
func carrying() -> bool:
	return state == State.GOING and _hits == 0

## Si hay una obra con lugar, va a la más cerca (lo llama Villager._walk_ai).
func seek(dt: float) -> void:
	_check -= dt
	if _check > 0.0 or state != State.NONE:
		return
	_check = randf_range(CHECK.x, CHECK.y)
	if _cool > 0.0 or v.is_child() or not _can_work() or not _calm() or v._idle.reacting() \
			or v._fish.busy() or v._grief.busy() or v._camp.busy() or v._farm.busy():
		return
	var best: Hut = null
	var best_d := INF
	for h: Hut in v.get_tree().get_nodes_in_group("hut"):
		var d := h.door().distance_to(v.global_position)
		if d < best_d and h.needs_work() and h.free_spot(v) >= 0:
			best = h
			best_d = d
	if best:
		start(best)

## Va a ayudar en la obra h. false si no hay lugar.
func start(h: Hut) -> bool:
	var i := h.free_spot(v)
	if i < 0:
		return false
	hut = h
	_spot = i
	h.take_spot(i, v)
	_hits = 0
	_t = 0.0
	state = State.GOING
	v._resting = false
	v._idle.stop()
	return true

## Lo deja (lo agarraron, se asustó, le dio hambre, se terminó...).
func cancel() -> void:
	if state == State.NONE:
		return
	if v._idle.act == VillagerIdle.Act.HAMMER:
		v._idle.stop()
	if is_instance_valid(hut):
		hut.leave_spot(v)
	hut = null
	state = State.NONE
	_cool = COOL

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
	if not is_instance_valid(hut) or not hut.needs_work() or not _can_work() or not _calm():
		cancel()
		return
	_t += dt
	if state == State.GOING:
		if _t > GIVE_UP or v._idle.busy():   # (Trabado, o se puso a festejar)
			cancel()
	elif v._idle.act != VillagerIdle.Act.HAMMER:
		cancel()   # Lo cortó algo
	elif v._idle.t >= _hits * CYCLE + HIT_AT:
		_hits += 1
		_hit()

func _hit() -> void:
	VillagerIdle.sound(v, VillagerSounds.knock(), KNOCK_DB, randf_range(0.85, 1.15))
	var h := hut
	h.hammer()
	if h.done():
		_finish(h)

## Terminada: los que ayudaron, contentos.
func _finish(h: Hut) -> void:
	for b in h.builders():
		b.add_mood(VillagerMood.MOOD_BUILT, "Ayudó a construir una choza")
		b._build.cancel()
		b.activity.react(VillagerIdle.Act.CHEER, randf_range(0.1, 0.4))

## Va hasta su lugar y se queda ahí (lo llama Villager._walk_ai). false si no está construyendo.
func walk(dt: float) -> bool:
	if state == State.NONE or not is_instance_valid(hut):
		return false
	var to := hut.stand_at(_spot, v) - v.global_position   # (La pueden mover)
	if state == State.HAMMERING:
		v._hold_still()
		if to.length() > PUSHED:
			v._idle.stop()
			state = State.GOING
			_t = 0.0
		return true
	if to.length() <= REACH:
		v.velocity = Vector2.ZERO
		v.rig.set_facing_left(Hut.SPOTS[_spot].x > 0.0)   # Mirando la obra
		v._idle.play(VillagerIdle.Act.HAMMER, INF)
		state = State.HAMMERING
		_hits = 0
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
