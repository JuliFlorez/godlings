extends RefCounted
class_name VillagerStatue
## Lo que hace con la estatua del dios (ver Statue), en un rato libre (ver VillagerIdle.start): el que
## cree en vos va, se arrodilla y le reza (te cree más, y le limpia una escupida); el hereje va y la
## escupe. El aterrado ni se acerca. (Que con solo andar cerca suba la fe es cosa de Statue.aura.)
## De noche, con el diluvio, con hambre o enfermo no va, y si algo lo interrumpe lo deja. Escupiendo es
## un rato libre más (VillagerIdle.Act.SPIT); rezando está de rodillas, como con tu mano (ver
## VillagerFaith.worship). Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda.

enum State { NONE, GOING, PRAYING, SPITTING }

const CHANCE := 0.4               # Al quedarse quieto, si hay una estatua, lo que va
const CHANCE_SPIT := 0.6          # (Los herejes tienen más ganas)
const RADIUS := 420.0             # Desde así de lejos
const COOL := Vector2(45.0, 100.0)   # Entre una vez y la otra
const COOL_FIRST := Vector2(3.0, 20.0)
const NIGHT_MAX := 0.6
const REACH := 4.0
const GIVE_UP := 20.0             # Si no llega en este tiempo (trabado), lo deja
const PRAY_TIME := Vector2(4.0, 6.5)
const PRAY_FAITH := 3.0           # Lo que te cree de más después de rezarle
const SPIT_AT := 0.62             # La escupida sale en este momento (ver RigIdle._spit)
const MOUTH := Vector2(16.0, -12.0)   # De dónde sale, desde su centro y para el lado de la estatua

var state := State.NONE
var statue: Statue
var _spot := 0
var _t := 0.0
var _length := 0.0
var _spat := false
var _cool := 0.0

var v: Villager

func _init(villager: Villager) -> void:
	v = villager
	_cool = randf_range(COOL_FIRST.x, COOL_FIRST.y)

func busy() -> bool:
	return state != State.NONE

## Se quedó quieto (ver VillagerIdle.start): si hay una estatua cerca, capaz que va. true si fue.
func try_start() -> bool:
	if _cool > 0.0 or state != State.NONE or not _can_go() or not v._idle._free() or v._fish.busy() \
			or v._grief.busy() or v._camp.busy() or v._play.busy() or v.working():
		return false
	var c := v.creed()
	if c == VillagerFaith.Creed.TERRIFIED:
		return false
	var best: Statue = null
	var best_d := RADIUS
	for s: Statue in v.get_tree().get_nodes_in_group("statue"):
		var d := s.door().distance_to(v.global_position)
		if d < best_d and s.usable() and s.free_spot(v) >= 0:
			best = s
			best_d = d
	if best == null or randf() >= (CHANCE_SPIT if c == VillagerFaith.Creed.HERETIC else CHANCE):
		return false
	return start(best)

## Va hasta la estatua s. false si no hay lugar.
func start(s: Statue) -> bool:
	var i := s.free_spot(v)
	if i < 0:
		return false
	statue = s
	_spot = i
	s.take_spot(i, v)
	state = State.GOING
	_t = 0.0
	v._idle.stop()
	v._resting = false
	return true

## Lo deja (lo agarraron, se asustó, terminó...).
func cancel() -> void:
	if state == State.NONE:
		return
	if state == State.PRAYING:
		v._faith.worship(0.0, v.global_position)
	if v._idle.act == VillagerIdle.Act.SPIT:
		v._idle.stop()
	if is_instance_valid(statue):
		statue.leave_spot(v)
	statue = null
	state = State.NONE
	_cool = randf_range(COOL.x, COOL.y)

func _can_go() -> bool:
	return v._night() <= NIGHT_MAX and Storm.rain <= 0.0 and v.hunger < VillagerHunger.HUNGRY_AT \
			and v.flu != VillagerFlu.Stage.SICK and not v.spore_shows()

## (La pose no se mira: rezando está de rodillas.)
func _calm() -> bool:
	return v.is_alive() and v.is_idle() and v.chat_with == null and v.food == null and not v.going_home \
			and not v.on_fire and not v.is_scared() and v._flee <= 0.0 and v._scram <= 0.0 \
			and not v.is_zombie() and not v.is_fighting() and not v._idle.reacting() and v.rig != null

## Cada cuadro (lo llama el aldeano, después de los ratos libres).
func update(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)
	if state == State.NONE:
		return
	if not is_instance_valid(statue) or not statue.usable() or not _can_go() or not _calm():
		cancel()
		return
	_t += dt
	match state:
		State.GOING:
			if _t > GIVE_UP or v._idle.busy():
				cancel()
		State.PRAYING:
			if _t >= _length:
				v.add_faith(PRAY_FAITH)
				v.add_mood(VillagerMood.MOOD_STATUE, "Le rezó a tu estatua")
				statue.clean()
				_done()
		State.SPITTING:
			if v._idle.t >= SPIT_AT and not _spat:
				_spat = true
				statue.spit(v.global_position + Vector2(-signf(Statue.SPOTS[_spot].x) * MOUTH.x, MOUTH.y) * v.scale.y)
				VillagerIdle.sound(v, VillagerSounds.splash(), Statue.SPIT_DB, randf_range(2.0, 2.4))
			if v._idle.act != VillagerIdle.Act.SPIT:
				_done()

func _done() -> void:
	cancel()
	v._idle._done()   # Sigue paseando

## Camina hasta la estatua (lo llama Villager._walk_ai). false si no va a ninguna.
func walk(dt: float) -> bool:
	if state == State.NONE or not is_instance_valid(statue):
		return false
	if state != State.GOING:
		v._hold_still()
		return true
	var to := statue.stand_at(_spot, v) - v.global_position   # (La pueden mover)
	if to.length() <= REACH:
		_arrived()
		return true
	v.dir = to.normalized()
	v._update_sprite_flip()
	v.velocity = (v.dir * v.speed + v.shove_vel).limit_length(maxf(to.length() / dt, v.shove_vel.length()))
	var prev := v.global_position
	v.move_and_slide()
	if v.island_poly.size() > 0 and not Geometry2D.is_point_in_polygon(v.global_position, v.island_poly):
		if v.shove_timer > 0.0:
			v._fall_from_shove()
			return true
		v.global_position = prev
	return true

## Llegó: según lo que cree ahora, le reza o la escupe.
func _arrived() -> void:
	v.velocity = Vector2.ZERO
	v.rig.set_facing_left(Statue.SPOTS[_spot].x > 0.0)   # Mirando la estatua
	_t = 0.0
	if v.creed() == VillagerFaith.Creed.HERETIC:
		state = State.SPITTING
		_spat = false
		v._idle.play(VillagerIdle.Act.SPIT, VillagerIdle.TIME[VillagerIdle.Act.SPIT].x)
		v.say(Villager.Bubble.ANGER, 1.4, false)
		return
	state = State.PRAYING
	_length = randf_range(PRAY_TIME.x, PRAY_TIME.y)
	v._faith.worship(_length + 0.2, statue.door())
