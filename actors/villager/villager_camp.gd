extends RefCounted
class_name VillagerCamp
## La fogata (ver Campfire): cuando cae la noche, si en la isla hay una prendida con lugar, en vez de
## irse a dormir va, se sienta en la ronda mirando el fuego y se queda un rato. Lo que pasa ahí (las
## charlas, los bailes, los peces) lo lleva la fogata. Se va cuando se termina la reunión (ver
## Campfire.evening), si le agarra hambre de verdad, si se cae de sueño o si la fogata se apaga; y si
## lo interrumpe algo (se asusta, lo agarrás, le viene el agua) lo deja, y al rato capaz que vuelve.
## Los enfermos, los hambrientos y los que están muy cansados no van.
## Sentado es un rato libre más (VillagerIdle.Act.SIT), que dura hasta que se va.
## Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda.

enum State { NONE, GOING, SITTING, LEAVING }

const TOO_TIRED := 75.0           # Con este cansancio se va derecho a dormir
const WALK_SPEED := 1.2           # Veces speed
const REACH := 4.0
const PUSHED := 14.0              # Si lo corrieron más que esto de su lugar, vuelve
const GIVE_UP := 20.0             # Si no llega en este tiempo (trabado), lo deja
const COOL := 12.0                # Después de dejarlo, por este rato no vuelve
const ENJOYED := 15.0             # Si se quedó al menos esto, la pasó bien

var state := State.NONE
var fire: Campfire
var _seat := 0
var _t := 0.0                     # Desde que salió para allá, o que se sentó
var _cool := 0.0

var v: Villager

func _init(villager: Villager) -> void:
	v = villager

## Va a la fogata o está ahí.
func busy() -> bool:
	return state != State.NONE

## Está en la ronda (sentado, o bailando o comiendo en su lugar).
func sitting() -> bool:
	return state == State.SITTING

## Es la hora de la fogata: busca la más cerca con lugar y va (lo llama Villager._walk_ai). Se
## fija en cada cuadro: si no, al que se desocupa de noche le ganaría el sueño (ver VillagerSleep).
func seek() -> void:
	if state != State.NONE or not _wants():
		return
	var best: Campfire = null
	var best_seat := -1
	var best_d := INF
	for f: Campfire in v.get_tree().get_nodes_in_group("campfire"):
		var d := f.global_position.distance_to(v.global_position)
		if d >= best_d or not f.usable():
			continue
		var i := f.free_seat(v)
		if i >= 0:
			best = f
			best_seat = i
			best_d = d
	if best:
		_go(best, best_seat)

func _go(f: Campfire, seat: int) -> void:
	fire = f
	_seat = seat
	f.take_seat(seat, v)
	state = State.GOING
	_t = 0.0
	v.going_home = false
	v._resting = false
	v._idle.stop()

## Tiene ganas de ir: tranquilo, sano, sin hambre de verdad y no muy cansado.
func _wants() -> bool:
	return _cool <= 0.0 and _calm() and v.food == null and v.hunger < VillagerHunger.HUNGRY_AT \
			and v.tiredness < TOO_TIRED and v.flu != VillagerFlu.Stage.SICK and not v.spore_shows() \
			and not v._fish.busy() and not v._grief.busy() and not v._play.busy() \
			and not v._farm.busy() and Campfire.evening(_sky())

## En la isla, sin nada que lo apure.
func _calm() -> bool:
	return v.is_alive() and v.is_idle() and v.chat_with == null and not v.on_fire and not v.is_scared() \
			and v._flee <= 0.0 and v._scram <= 0.0 and not v.is_zombie() and v.rig != null

func _sky() -> Node:
	return v.get_tree().get_first_node_in_group("sky")

## Lo deja (lo agarraron, se asustó...).
func cancel() -> void:
	if sitting() and v._idle.act in [VillagerIdle.Act.SIT, VillagerIdle.Act.DANCE]:
		v._idle.stop()
	_done()
	_cool = COOL

func _done() -> void:
	if is_instance_valid(fire):
		fire.leave_seat(v)
	fire = null
	state = State.NONE

## Cada cuadro (lo llama el aldeano).
func update(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)
	if state != State.NONE and (not is_instance_valid(fire) or not _calm()):
		cancel()

## Va hasta su lugar y se queda ahí (lo llama Villager._walk_ai). false si no está en ninguna fogata.
func walk(dt: float) -> bool:
	if state == State.NONE:
		return false
	if not is_instance_valid(fire):
		cancel()
		return false
	_t += dt
	match state:
		State.GOING:
			return _going(dt)
		State.SITTING:
			_sitting()
			return true
	if v._idle.busy():
		v._hold_still()   # Levantándose
		return true
	_done()
	return false

func _going(dt: float) -> bool:
	if not _stays() or _t > GIVE_UP:
		cancel()
		return false
	var to := fire.seat_spot(_seat, v) - v.global_position
	if to.length() <= REACH:
		state = State.SITTING
		_t = 0.0
		_sit()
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

## En la ronda: sentado, salvo que esté bailando o festejando (y después se vuelve a sentar).
func _sitting() -> void:
	v._hold_still()
	if not _stays():
		_leave()
	elif v.global_position.distance_to(fire.seat_spot(_seat, v)) > PUSHED:
		v._idle.stop()
		state = State.GOING
		_t = 0.0
	elif not v._idle.busy():
		_sit()

func _sit() -> void:
	v.velocity = Vector2.ZERO
	v._idle.play(VillagerIdle.Act.SIT, INF)
	v.rig.set_facing_left(Campfire.SEATS[_seat].x > 0.0)   # Mirando el fuego

func _stays() -> bool:
	return fire.usable() and Campfire.evening(_sky()) and v.hunger < VillagerHunger.HUNGRY_AT \
			and v.tiredness < VillagerSleep.EXHAUSTED_AT

## Se terminó: se levanta y sigue con lo suyo (de noche, a dormir).
func _leave() -> void:
	if _t >= ENJOYED:
		v.add_mood(VillagerMood.MOOD_CAMP, "Estuvo en la fogata")
	if v._idle.act == VillagerIdle.Act.SIT:
		v._idle.length = v._idle.t   # Se levanta (ver VillagerIdle.OUTRO)
	elif v._idle.act == VillagerIdle.Act.DANCE:
		v._idle.stop()
	state = State.LEAVING
