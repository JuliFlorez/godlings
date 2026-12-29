extends RefCounted
class_name VillagerGrief
## El duelo: cuando se muere alguien que quería (su pareja, un hijo, el papá o la mamá, un hermano o
## un amigo), le queda la tumba (ver Grave) y, cada tanto, en un rato libre, va a llorarlo. Camina
## despacio hasta la tumba, se arrodilla al costado, llora tapándose la cara y, antes de irse, le
## deja una flor. A la pareja la va a llorar más veces que a un amigo (ver Villager._mourn). De
## noche o con el diluvio no va, y si algo lo interrumpe (le da hambre, lo llaman, se asusta) lo
## deja para otro rato. Cómo se ve lo dibuja RigIdle; arrodillado es un rato libre más
## (VillagerIdle.Act.MOURN), así lo corta lo mismo que corta los demás.
## Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda (lo que le falta
## llorar a cada uno lo guarda la tumba).

enum State { NONE, GOING, MOURNING }

const VISITS_PARTNER := 3         # Las veces que va a llorar a su pareja...
const VISITS_FAMILY := 2          # ...a un hijo, al papá o a la mamá...
const VISITS_FRIEND := 1          # ...y a un amigo o a un hermano
const CHANCE := 0.6               # Al quedarse quieto, si tiene a quién llorar, lo que va
const COOL := Vector2(60.0, 120.0)   # Entre una vez y la otra
const COOL_FIRST := Vector2(8.0, 20.0)   # La primera, un ratito después de que aparece la tumba
const GIVE_UP := 25.0             # Si no llega en este tiempo (trabado), lo deja
const NIGHT_MAX := 0.6            # Con más noche que esto no va
const WALK_SPEED := 0.8           # Veces speed: va despacio, cabizbajo
const REACH := 4.0
const SOB_EVERY := Vector2(2.2, 3.4)   # Cada cuánto le sale la lágrima, llorando
const FLOWER_AT := 0.55           # Ya levantándose (ver VillagerIdle.OUTRO), deja la flor

var state := State.NONE
var grave: Grave                  # La que va a llorar
var _side := 1.0                  # De qué lado de la tumba se arrodilla
var _t := 0.0
var _cool := 0.0
var _sob := 0.0
var _laid := false                # Ya le dejó la flor

var v: Villager

func _init(villager: Villager) -> void:
	v = villager
	_cool = randf_range(COOL_FIRST.x, COOL_FIRST.y)

## Va a llorar a una tumba o está llorando.
func busy() -> bool:
	return state != State.NONE

## Se quedó quieto (ver VillagerIdle.start): si tiene a quién llorar, capaz que va. true si fue.
func try_go() -> bool:
	if _cool > 0.0 or state != State.NONE or v._night() > NIGHT_MAX or Storm.rain > 0.0 or v.is_zombie() \
			or v.spore_shows():
		return false
	var best: Grave
	var best_d := INF
	for g: Grave in v.get_tree().get_nodes_in_group("grave"):
		if not g.mourned_by(v) or g.free_side(v.global_position) == 0.0:
			continue
		var d := g.global_position.distance_to(v.global_position)
		if d < best_d:
			best_d = d
			best = g
	if best == null:
		return false
	if randf() >= CHANCE:
		_cool = randf_range(COOL_FIRST.x, COOL_FIRST.y)   # Ahora no: más tarde
		return false
	grave = best
	_side = best.free_side(v.global_position)
	best.visitors[v] = _side
	state = State.GOING
	_t = 0.0
	_laid = false
	v._resting = false
	v._idle.stop()
	return true

## Lo deja (lo agarraron, se fue a otra cosa...): vuelve otro rato.
func cancel() -> void:
	if state == State.MOURNING and v._idle.act == VillagerIdle.Act.MOURN:
		v._idle.stop()
	_leave()
	_cool = maxf(_cool, randf_range(COOL_FIRST.x, COOL_FIRST.y))

## Camina hasta la tumba (lo llama Villager._walk_ai). false si no va a ninguna.
func walk(dt: float) -> bool:
	if state != State.GOING:
		return false
	if not is_instance_valid(grave) or grave.sinking():
		cancel()
		return false
	_t += dt
	var spot := grave.stand_at(_side)
	var to := spot - v.global_position
	if to.length() <= REACH:
		v.velocity = Vector2.ZERO
		v.rig.set_facing_left(_side > 0.0)   # Mirando la tumba
		state = State.MOURNING
		_sob = 0.6
		v._idle.mourn()
		return false   # (Ya está quieto: lo sigue VillagerIdle)
	if _t > GIVE_UP or Storm.flooded_at(spot):
		cancel()
		return false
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

## Cada cuadro (lo llama el aldeano): llorando, la lágrima cada tanto y la flor al irse.
func update(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)
	match state:
		State.GOING:
			if not v.is_alive() or not v.is_idle() or v.chat_with != null or v.food != null or v.going_home \
					or v.on_fire or v.is_scared() or v.is_zombie() or v._flee > 0.0 or v._scram > 0.0 \
					or v._fish.busy() or v._farm.busy():
				cancel()
		State.MOURNING:
			var idle := v._idle
			if idle.act != VillagerIdle.Act.MOURN:
				# Terminó (o lo cortó algo, ver VillagerIdle._free)
				if _laid:
					_leave()
					_cool = randf_range(COOL.x, COOL.y)
				else:
					cancel()
				return
			if not is_instance_valid(grave):
				cancel()
				return
			if not idle.ending:
				_sob -= dt
				if _sob <= 0.0 and idle.t > 1.0:
					_sob = randf_range(SOB_EVERY.x, SOB_EVERY.y)
					v.say(Villager.Bubble.TEAR, 1.6, false)
			elif idle.end_t >= FLOWER_AT and not _laid:
				_laid = true
				grave.visited(v)
				v.add_mood(VillagerMood.MOOD_MOURNED, "Fue a llorar a una tumba")

## Ya no está en la tumba.
func _leave() -> void:
	if is_instance_valid(grave):
		grave.visitors.erase(v)
	grave = null
	state = State.NONE
