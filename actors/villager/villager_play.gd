extends RefCounted
class_name VillagerPlay
## Los juegos de los chicos. Al quedarse quieto (ver VillagerIdle.start), un chico contento y sin
## nada que le apure hace algo:
## - La mancha, con los chicos que andan cerca: el que la tiene corre atrás de los otros y, cuando
##   toca a uno, se la pasa. Los que juegan juntos seguido se hacen amigos.
## - En la orilla: hace un castillo de arena (ver SandCastle; otro chico se puede sumar del otro
##   lado) o chapotea en una punta de la isla.
## - Perseguir un cangrejo de la orilla (ver Crab) hasta que se entierra.
## - Seguir a su mamá o a su papá: va atrás, imita lo que hace (se sienta, se estira, baila...) y,
##   si viven juntos, se mete en la choza cuando se mete.
## De noche, con el diluvio, con hambre o con sueño no juegan, y si algo los interrumpe (los
## agarrás, se asustan, los llaman) dejan el juego. Cómo se ve lo dibuja RigIdle: correr, hacer el
## castillo y chapotear son ratos libres (VillagerIdle.Act), así los corta lo mismo que a los demás.
## Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda.

enum State { NONE, TAG, GOING, SHORE, FOLLOW, CRAB }

## Una ronda de la mancha, compartida por todos los que juegan.
class Round:
	var players: Array = []       # Los aldeanos que siguen jugando
	var it: Villager              # El que la tiene
	var wait := 0.0               # Recién tocado, cuenta antes de salir a correr

const COOL := Vector2(12.0, 35.0)     # Entre un juego y otro
const COOL_FIRST := Vector2(2.0, 12.0)
const NIGHT_MAX := 0.6                # Con más noche que esto no juegan
const GIVE_UP := 15.0                 # Si no llega a la orilla en este tiempo (trabado), lo deja
const REACH := 4.0
const PLAY_MIN := 5.0                 # Jugando menos que esto no cuenta (ni ánimo ni amistad)
# La mancha
const TAG_RADIUS := 260.0             # Invita a los chicos que andan así de cerca...
const TAG_PLAYERS := 4                # ...hasta ser estos
const TAG_TIME := Vector2(14.0, 22.0)
const TAG_REACH := 20.0               # Lo toca de así de cerca
const TAG_WAIT := 0.8                 # El que recién la tiene cuenta un ratito antes de correr
const CHASE_SPEED := 1.8              # Veces speed: el que la tiene...
const RUN_SPEED := 1.6                # ...y los que se escapan (más despacio si está lejos)
const EASY_SPEED := 0.9
const EASY_DIST := 90.0
const STEER_AHEAD := 30.0             # Lo que mira adelante para no irse de la isla
const PLAY_AFFINITY := 10.0           # Lo que se quieren más después de jugar (ver Relations)
# La orilla
const BUILD_TIME := 12.0              # Lo que tarda un chico solo en hacer el castillo (dos, la mitad)
const SPLASH_TIME := Vector2(4.0, 7.0)
const SPLASH_EVERY := 0.75            # Un salto en el agua cada tanto (ver RigIdle._splash)
const SPLASH_DB := -18.0
const SIDE_GAP := 22.0                # Se agacha así de al costado del castillo
const MAX_CASTLES := 3
const GO_SPEED := 1.25
# Los cangrejos
const CRAB_RADIUS := 300.0             # Ve los cangrejos que andan así de cerca
const CRAB_TIME := Vector2(7.0, 11.0)  # Lo que lo persigue como mucho
const CRAB_SPEED := 1.6
const CRAB_REACH := 20.0              # Así de cerca ya no puede escapar: se entierra
# Seguir a los padres
const FOLLOW_RADIUS := 420.0
const FOLLOW_TIME := Vector2(18.0, 35.0)
const BEHIND := 20.0                  # Camina así de atrás
const COPY_NEAR := 50.0               # Así de cerca imita lo que hace
const COPY: Array[int] = [VillagerIdle.Act.SIT, VillagerIdle.Act.SULK, VillagerIdle.Act.STRETCH,
		VillagerIdle.Act.SCRATCH, VillagerIdle.Act.GAZE, VillagerIdle.Act.DANCE]

var state := State.NONE
var tag_round: Round                     # La mancha que está jugando
var castle: SandCastle
var crab: Crab                        # El cangrejo que persigue
var _parent: Villager                 # A quién sigue
var _cool := 0.0
var _t := 0.0                         # Desde que empezó el juego
var _length := 0.0
var _spot := Vector2.ZERO
var _side := 1.0                      # Para qué lado queda el castillo (o el agua)
var _shore_act := VillagerIdle.Act.BUILD
var _ending := false                  # Terminando lo de la orilla (ver VillagerIdle.OUTRO)
var _splashes := 0
var _dir := Vector2.RIGHT             # Para dónde corre
var _walking := false                 # Siguiendo, está caminando
var _copied := VillagerIdle.Act.NONE

var v: Villager

func _init(villager: Villager) -> void:
	v = villager
	_cool = randf_range(COOL_FIRST.x, COOL_FIRST.y)

## Está jugando (o yendo a jugar).
func busy() -> bool:
	return state != State.NONE

## Se quedó quieto (ver VillagerIdle.start): si es chico y puede, se pone a jugar. true si se puso.
func try_start() -> bool:
	if not v.is_child() or _cool > 0.0 or state != State.NONE or v._grief.busy() or not _calm():
		return false
	var options := {}
	var mates := _mates() if _fun() else []
	if not mates.is_empty():
		options["tag"] = 5.0
	if _fun():
		options["castle"] = 2.0
		options["splash"] = 1.5
	var prey := _find_crab() if _fun() else null
	if prey:
		options["crab"] = 2.5
	var parent := _find_parent()
	if parent:
		options["follow"] = 3.0
	if options.is_empty():
		return false
	var total := 0.0
	for k: String in options:
		total += options[k]
	var pick := randf() * total
	for k: String in options:
		pick -= options[k]
		if pick < 0.0:
			match k:
				"tag":
					start_tag(mates)
					return true
				"castle":
					return start_castle()
				"splash":
					return start_splash()
				"crab":
					chase(prey)
					return true
				"follow":
					follow(parent)
					return true
	return false

## Arranca una mancha con los mates: la tiene él.
func start_tag(mates: Array) -> void:
	var r := Round.new()
	r.it = v
	r.wait = TAG_WAIT
	var length := randf_range(TAG_TIME.x, TAG_TIME.y)
	mates.shuffle()
	for o: Villager in [v] + mates.slice(0, TAG_PLAYERS - 1):
		r.players.append(o)
		o._play._join_tag(r, length)
	v.say(Villager.Bubble.EXCLAIM, 1.0, false)

## Va a la orilla a hacer un castillo de arena (o a ayudar en el que está haciendo otro). false si
## no encontró dónde.
func start_castle() -> bool:
	for c: SandCastle in v.get_tree().get_nodes_in_group("sandcastle"):
		var side := c.free_side()
		if side != 0.0 and c.global_position.distance_to(v.global_position) < TAG_RADIUS:
			return _go_to_castle(c, side)
	if v.get_tree().get_nodes_in_group("sandcastle").size() >= MAX_CASTLES:
		return false
	var feet := (Villager.FEET - 2.0) * v.scale.y
	var side := 1.0 if randf() < 0.5 else -1.0
	var spot := find_beach(v.island_poly, v.global_position, Vector2(side * SIDE_GAP, feet), _taken())
	if spot == Vector2.INF:
		return false
	var c := SandCastle.new()
	v.get_parent().add_child(c)
	c.global_position = spot + Vector2(side * SIDE_GAP, feet + 1.0)
	return _go_to_castle(c, -side)

## Va a una punta de la isla a chapotear. false si no encontró dónde.
func start_splash() -> bool:
	var spot := VillagerFish.find_spot(v.island_poly, v.global_position)
	if spot.is_empty():
		return false
	_spot = spot[0]
	_side = -1.0 if spot[1] else 1.0
	_shore_act = VillagerIdle.Act.SPLASH
	_go()
	return true

## Se pone a seguir a p (su mamá o su papá).
func follow(p: Villager) -> void:
	_parent = p
	_begin(State.FOLLOW)
	_length = randf_range(FOLLOW_TIME.x, FOLLOW_TIME.y)
	_walking = true
	_copied = VillagerIdle.Act.NONE
	v._idle.stop()

## Sale corriendo atrás de un cangrejo.
func chase(c: Crab) -> void:
	v._idle.stop()
	_begin(State.CRAB)
	crab = c
	_length = randf_range(CRAB_TIME.x, CRAB_TIME.y)
	v.say(Villager.Bubble.EXCLAIM, 0.9, false)

## Deja de jugar (lo agarraron, se fue a otra cosa...).
func cancel() -> void:
	if state == State.NONE:
		return
	_leave_round()
	_leave_castle()
	if v._idle.act in [VillagerIdle.Act.TAG_IT, VillagerIdle.Act.TAG_RUN, VillagerIdle.Act.BUILD,
			VillagerIdle.Act.SPLASH]:
		v._idle.stop()
	state = State.NONE
	_parent = null
	crab = null
	_cool = randf_range(COOL.x, COOL.y)

## Corre, camina a la orilla o atrás de sus padres (lo llama Villager._walk_ai). false si no.
func walk(dt: float) -> bool:
	if state != State.NONE and v._idle.act in [VillagerIdle.Act.CHEER, VillagerIdle.Act.DUCK]:
		cancel()   # Festejando o tirado al piso: se terminó el juego
		return false
	match state:
		State.TAG:
			_tag_walk(dt)
			return true
		State.GOING:
			return _go_walk(dt)
		State.CRAB:
			_chase_walk(dt)
			return true
		State.FOLLOW:
			return _follow_walk(dt)
	return false

## Cada cuadro (lo llama el aldeano, después de los ratos libres).
func update(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)
	if state == State.NONE:
		return
	if not _can_keep():
		cancel()
		return
	_t += dt
	match state:
		State.TAG:
			if v._idle.act != VillagerIdle.Act.TAG_IT and v._idle.act != VillagerIdle.Act.TAG_RUN:
				cancel()   # Lo cortó algo (ver VillagerIdle._free y react)
			elif _t >= _length or _others().is_empty():
				_finish_tag()
			elif tag_round.it == v:
				tag_round.wait = maxf(0.0, tag_round.wait - dt)
		State.GOING:
			if _t > GIVE_UP:
				cancel()
		State.CRAB:
			if not is_instance_valid(crab) or not crab.out() or _t >= _length:
				_finish_chase()
		State.SHORE:
			_shore(dt)
		State.FOLLOW:
			if _t >= _length:
				_stop_playing()

## Sin nada que le impida jugar (ni apuro, ni noche, ni hambre, ni sueño, ni enfermo).
func _calm() -> bool:
	return v._idle._free() and v._night() <= NIGHT_MAX and Storm.rain <= 0.0 and v.flu != VillagerFlu.Stage.SICK \
			and not v.spore_shows() and v.hunger < VillagerHunger.HUNGRY_AT and v.tiredness < VillagerSleep.SLEEPY_AT

## Con ganas de divertirse (triste solo sigue a sus padres).
func _fun() -> bool:
	return not v.is_sad()

## Puede seguir jugando.
func _can_keep() -> bool:
	return v.is_child() and v.is_alive() and v.is_idle() and v.chat_with == null and v.food == null \
			and not v.going_home and not v.on_fire and not v.is_scared() and not v.is_zombie() \
			and v._flee <= 0.0 and v._scram <= 0.0 and v.pose == VillagerFaith.Pose.NONE \
			and not v.is_fighting() and v.hunger < VillagerHunger.HUNGRY_AT \
			and v._night() <= NIGHT_MAX and Storm.rain <= 0.0

func _begin(s: State) -> void:
	state = s
	_t = 0.0
	v._resting = false
	v._walk = 0.0   # (Al terminar, arranca derecho para donde vaya)

## Terminó de jugar: sigue paseando.
func _stop_playing() -> void:
	cancel()
	v._idle._done()

# ---- La mancha ----
## Los chicos de cerca que pueden sumarse.
func _mates() -> Array:
	var out := []
	for o: Villager in v.get_tree().get_nodes_in_group("villager"):
		if o == v or not o.is_child() or not o.is_alive():
			continue
		if o.global_position.distance_to(v.global_position) > TAG_RADIUS:
			continue
		var p := o._play
		if p.state == State.NONE and p._cool <= 0.0 and not o._grief.busy() and p._calm() and p._fun():
			out.append(o)
	return out

func _join_tag(r: Round, length: float) -> void:
	v._idle.stop()
	_begin(State.TAG)
	tag_round = r
	_length = length
	_dir = Vector2.RIGHT.rotated(randf() * TAU)
	v._idle.play(VillagerIdle.Act.TAG_IT if r.it == v else VillagerIdle.Act.TAG_RUN, INF)

## Los otros que siguen en la ronda.
func _others() -> Array:
	var out := []
	if tag_round == null:
		return out
	for o in tag_round.players:
		if is_instance_valid(o) and o != v and o.is_alive():
			out.append(o)
	return out

func _tag_walk(dt: float) -> void:
	var others := _others()
	if others.is_empty():
		v._hold_still()
		return
	if not is_instance_valid(tag_round.it) or not tag_round.it in tag_round.players:
		tag_round.it = v   # El que la tenía se fue: la agarra el primero que pasa
	var chasing: bool = tag_round.it == v
	var want := VillagerIdle.Act.TAG_IT if chasing else VillagerIdle.Act.TAG_RUN
	if v._idle.act != want:
		v._idle.play(want, INF)
	var vel := Vector2.ZERO
	if chasing:
		var prey: Villager = others[0]
		for o: Villager in others:
			if o.global_position.distance_to(v.global_position) < prey.global_position.distance_to(v.global_position):
				prey = o
		var to := prey.global_position - v.global_position
		if tag_round.wait > 0.0:
			_face(to.normalized())
		elif to.length() <= TAG_REACH:
			_tag(prey)
		else:
			_dir = _turn(_steer(to.normalized()), dt)
			vel = _dir * v.speed * CHASE_SPEED
			_face(_dir)
	else:
		var from: Vector2 = v.global_position - tag_round.it.global_position
		var far := from.length() > EASY_DIST
		_dir = _turn(_steer(from.normalized()), dt)
		vel = _dir * v.speed * (EASY_SPEED if far else RUN_SPEED) + v._separation()
		_face(_dir)
	_move(vel, dt)

## Lo toca: ahora la tiene el otro.
func _tag(prey: Villager) -> void:
	tag_round.it = prey
	tag_round.wait = TAG_WAIT
	v.say(Villager.Bubble.LAUGH, 1.0, false)
	prey.say(Villager.Bubble.EXCLAIM, 0.8, false)
	if prey.rig:
		prey.rig.flinch(0.5)

## Para dónde correr si quiere ir hacia want: lo más parecido que no lo saque de la isla (y sin
## cambiar de golpe de lado).
func _steer(want: Vector2) -> Vector2:
	var best := (v.island_center - v.global_position).normalized()
	var best_score := -INF
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6]:
		var c := want.rotated(turn)
		if not _inside(v.global_position + c * STEER_AHEAD):
			continue
		var score := c.dot(want) + 0.6 * c.dot(_dir)
		if score > best_score:
			best_score = score
			best = c
	return best

func _turn(to: Vector2, dt: float) -> Vector2:
	var d := _dir.lerp(to, 1.0 - exp(-9.0 * dt))
	return d.normalized() if d.length() > 0.05 else to

## Se terminó la mancha: contentos, y los que jugaron se quieren más.
func _finish_tag() -> void:
	if _t >= PLAY_MIN:
		v.add_mood(VillagerMood.MOOD_PLAYED, "Jugó a la mancha")
		v.say(Villager.Bubble.LAUGH, 1.4, false)
		# Cada uno anota lo suyo con los que todavía no terminaron: así cada par cuenta una sola vez
		for o: Villager in _others():
			var news := Relations.news(Relations.change(v, o, PLAY_AFFINITY))
			if news[0] != "":
				Game.say(news[0], v.get_global_transform_with_canvas().origin + Vector2(0, -70), news[1])
	_stop_playing()

func _leave_round() -> void:
	if tag_round == null:
		return
	tag_round.players.erase(v)
	if tag_round.it == v and not tag_round.players.is_empty():
		tag_round.it = tag_round.players[0]
		tag_round.wait = TAG_WAIT
	tag_round = null

# ---- La orilla ----
func _go_to_castle(c: SandCastle, side: float) -> bool:
	castle = c
	c.builders[side] = v
	_side = -side   # El castillo le queda para el otro lado
	_spot = c.global_position + Vector2(side * SIDE_GAP, -(Villager.FEET - 2.0) * v.scale.y)
	if not _inside(_spot):
		_leave_castle()
		return false
	_shore_act = VillagerIdle.Act.BUILD
	_go()
	return true

func _go() -> void:
	v._idle.stop()
	_begin(State.GOING)

func _go_walk(dt: float) -> bool:
	var to := _spot - v.global_position
	if to.length() <= REACH:
		v.velocity = Vector2.ZERO
		if v.rig:
			v.rig.set_facing_left(_side < 0.0)
		_begin(State.SHORE)
		_ending = false
		_splashes = 0
		_length = INF if _shore_act == VillagerIdle.Act.BUILD else randf_range(SPLASH_TIME.x, SPLASH_TIME.y)
		v._idle.play(_shore_act, _length)
		return false   # (Ya está quieto: lo sigue VillagerIdle)
	if Storm.flooded_at(_spot) or (_shore_act == VillagerIdle.Act.BUILD and not is_instance_valid(castle)):
		cancel()
		return false
	var dir := to.normalized()
	_face(dir)
	_move(dir * minf(v.speed * GO_SPEED, to.length() / dt), dt)
	return true

func _shore(dt: float) -> void:
	var idle := v._idle
	if idle.act != _shore_act:
		# Terminó (o lo cortó algo, ver VillagerIdle._free)
		if _ending:
			_finish_shore()
		else:
			cancel()
		return
	if idle.ending:
		_ending = true
		return
	if _shore_act == VillagerIdle.Act.BUILD:
		if not is_instance_valid(castle) or castle.crumbling():
			cancel()
			return
		if idle.t > 0.8:   # (Ya agachado)
			castle.build(dt / BUILD_TIME)
		if castle.done():
			idle.length = minf(idle.length, idle.t)
	elif idle.t >= (_splashes + 1) * SPLASH_EVERY:
		_splashes += 1
		_splash()

func _finish_shore() -> void:
	if _shore_act == VillagerIdle.Act.BUILD:
		v.add_mood(VillagerMood.MOOD_PLAYED, "Hizo un castillo de arena")
		v.say(Villager.Bubble.SUN, 1.4, false)
	else:
		v.add_mood(VillagerMood.MOOD_PLAYED, "Chapoteó en la orilla")
		v.say(Villager.Bubble.LAUGH, 1.4, false)
	cancel()

## Cae el salto: salpica del lado del agua.
func _splash() -> void:
	var at := v.global_position + Vector2(_side * 14.0 * v.scale.y, Villager.FEET * v.scale.y)
	VillagerFish.splash_at(v, at, 10, SPLASH_DB, randf_range(1.2, 1.5))

func _leave_castle() -> void:
	if is_instance_valid(castle):
		castle.leave(v)
	castle = null

## Lo que ya hay en la arena, donde no se hace un castillo.
func _taken() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for c in v.get_parent().get_children():
		if c is Decoration or c is Grave or c is SandCastle:
			out.append((c as Node2D).global_position)
	return out

## Un lugar en la arena cerca del borde para hacer un castillo: el aldeano parado ahí y el castillo
## corrido offset, los dos sobre la isla y lejos de taken. Elige entre los más cercanos a from.
## Vector2.INF si no hay.
static func find_beach(poly: PackedVector2Array, from: Vector2, offset: Vector2, taken: Array[Vector2]) -> Vector2:
	if poly.size() < 3:
		return Vector2.INF
	var center := Vector2.ZERO
	for p in poly:
		center += p
	center /= float(poly.size())
	var found: Array[Vector2] = []
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := maxi(1, int(a.distance_to(b) / 40.0))   # Los lados largos, en varios lugares
		for k in n:
			var edge := a.lerp(b, (k + 0.5) / n)
			var inward := (center - edge).normalized()
			for step in range(1, 14):
				var p := edge + inward * (step * 6.0)
				var base := p + offset
				# Con un margen de arena alrededor del castillo
				if not (Geometry2D.is_point_in_polygon(p, poly) and Geometry2D.is_point_in_polygon(base + Vector2(0, 8), poly) \
						and Geometry2D.is_point_in_polygon(base + Vector2(-16, 0), poly) \
						and Geometry2D.is_point_in_polygon(base + Vector2(16, 0), poly)):
					continue
				if not Storm.flooded_at(p) and not taken.any(func(t: Vector2) -> bool: return t.distance_to(base) < 40.0):
					found.append(p)
				break
	if found.is_empty():
		return Vector2.INF
	found.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(from) < b.distance_to(from))
	return found[randi() % mini(3, found.size())]

# ---- Seguir a los padres ----
## Su mamá o su papá más cerca, si anda por la isla.
func _find_parent() -> Villager:
	var best: Villager
	var best_d := FOLLOW_RADIUS
	for o: Villager in v.get_tree().get_nodes_in_group("villager"):
		if o.id_number not in v.parents or not o.is_alive() or not o.is_idle() or o.is_zombie():
			continue
		var d := o.global_position.distance_to(v.global_position)
		if d < best_d:
			best_d = d
			best = o
	return best

func _follow_walk(dt: float) -> bool:
	var p := _parent
	if not is_instance_valid(p) or not p.is_alive() or p.is_zombie():
		cancel()
		return false
	# Se va a la choza (y viven juntos): va con él
	if (p.going_home or p.inside) and v.has_home() and v.home == p.home:
		cancel()
		if v.can_go_home():
			v.go_home()
		return false
	if not p.is_idle():
		cancel()
		return false
	if v._idle.busy():
		return false   # Imitándolo (o festejando...)
	var act := p._idle.act
	if act == VillagerIdle.Act.NONE:
		_copied = VillagerIdle.Act.NONE
	elif act != _copied and act in COPY and p._idle.t > 0.5 and not p._idle.ending \
			and p.global_position.distance_to(v.global_position) < COPY_NEAR:
		_copied = act
		v._idle.copy(p._idle)
		return false
	var facing := p.rig.facing() if p.rig else 1.0
	var spot := p.global_position + Vector2(-facing * BEHIND, 4.0)
	if not _inside(spot):
		spot = p.global_position
	var to := spot - v.global_position
	var d := to.length()
	if _walking and d < 6.0:
		_walking = false
	elif not _walking and d > 22.0:
		_walking = true
	if _walking:
		var dir := to / maxf(d, 0.01)
		var pace := v.speed * (CHASE_SPEED if d > 60.0 else 1.15)
		_face(dir)
		_move(dir * minf(pace, d / dt), dt)
	else:
		if v.rig:
			v.rig.set_facing_left(p.global_position.x < v.global_position.x)
		v._hold_still()
	return true

# ---- Moverse ----
func _inside(at: Vector2) -> bool:
	return v.island_poly.size() == 0 or (Geometry2D.is_point_in_polygon(at, v.island_poly) and not Storm.flooded_at(at))

func _face(dir: Vector2) -> void:
	if v.rig and absf(dir.x) > 0.25:
		v.rig.set_facing_left(dir.x < 0.0)

func _move(vel: Vector2, _dt: float) -> void:
	v.velocity = vel + v.shove_vel
	var prev := v.global_position
	v.move_and_slide()
	if v.island_poly.size() > 0 and not Geometry2D.is_point_in_polygon(v.global_position, v.island_poly):
		if v.shove_timer > 0.0:
			v._fall_from_shove()
		elif Geometry2D.is_point_in_polygon(prev, v.island_poly):
			v.global_position = prev

# ---- Los cangrejos ----
## Un cangrejo a la vista y cerca, o null.
func _find_crab() -> Crab:
	var best: Crab
	var best_d := CRAB_RADIUS
	for c: Crab in v.get_tree().get_nodes_in_group("crab"):
		var d := c.point().distance_to(v.ground_point())
		if c.out() and d < best_d:
			best_d = d
			best = c
	return best

func _chase_walk(dt: float) -> void:
	if not is_instance_valid(crab):
		v._hold_still()
		return
	var to := crab.point() - v.ground_point()
	if to.length() <= CRAB_REACH:
		crab.dig()
		v._hold_still()
		return
	_face(to.normalized())
	_move(to.normalized() * v.speed * CRAB_SPEED, dt)

## Se le enterró (o se cansó de correrlo): si fue un buen rato, contento; y si se le escondió ahí
## cerca, se rasca la cabeza.
func _finish_chase() -> void:
	var hid := is_instance_valid(crab) and not crab.out() and crab.point().distance_to(v.ground_point()) < 60.0
	if _t >= PLAY_MIN * 0.5:
		v.add_mood(VillagerMood.MOOD_PLAYED, "Persiguió un cangrejo")
		v.say(Villager.Bubble.LAUGH, 1.4, false)
	if hid:
		cancel()
		v._idle.play(VillagerIdle.Act.SCRATCH, 2.2)
	else:
		_stop_playing()
