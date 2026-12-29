extends RefCounted
class_name VillagerFish
## Pescar: con hambre, si la orilla le queda más cerca que la comida (o no hay nada para comer),
## un grande agarra una lanza y va a una punta de la isla, donde el agua le queda al costado. Ahí
## se queda mirando el agua y cada tanto tira un lanzazo (salpica): a veces saca un pez, que
## coletea ensartado. Lo levanta contento, lo tira en la arena y se lo come (ver Fish; si alguien
## se lo saca, queda para cualquiera). No se va hasta que saca uno: lo que cuesta es el tiempo, que
## es a la suerte (en promedio unos 5 lanzazos, y a veces muchos más). De noche, con el diluvio o
## asustado, no pesca, y si se hace de noche o largó a llover mientras pesca, lo deja.
## Si en la isla hay una fogata, a la tarde, en un rato libre, algunos van a pescar para la noche
## aunque no tengan hambre: llevan el pez ensartado hasta la fogata y lo dejan al lado del fuego (ver
## Campfire.hang_fish).
## Cómo se ve (la lanza, los lanzazos) lo dibuja RigIdle; mientras pesca es un rato libre más
## (VillagerIdle.Act.FISH), así lo corta lo mismo que corta los demás.
## Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda.

enum State { NONE, GOING, FISHING, CARRYING }

const CYCLE := 2.6                # Segundos de un lanzazo al otro...
const STAB_AT := 1.75             # ...y en qué momento de cada uno entra la lanza al agua
const CATCH := 0.2                # Lo que sale un pez en cada lanzazo (pesca hasta que sale uno)
const SHOW_TIME := 1.3            # Lo que lo muestra en alto antes de tirarlo a la arena
const INSET := 7.0                # Se para así de adentro del borde de la isla
const SIDE_MIN := 0.7             # Solo en las puntas (donde el agua le queda al costado, ver _spot)
const SHORE_BIAS := 1.5           # Va a pescar si la orilla está así de más cerca que la comida
const GIVE_UP := 15.0             # Si no llega en este tiempo (trabado), lo deja
const COOL_DONE := 20.0           # Después de pescar (o de dejarlo), por un rato no vuelve
const NIGHT_MAX := 0.6            # Con más noche que esto no sale a pescar
const WALK_SPEED := 1.3           # Veces speed
const REACH := 5.0
const DROP := Vector2(15.0, 5.0)  # Dónde tira el pez: atrás (en la arena, no en el agua) y un poco más abajo
const SPLASH_DB := -12.0
const FIRE_CHANCE := 0.4          # Al quedarse quieto, lo que va a pescar para la fogata (si falta un pez)...
const FIRE_FROM := 0.3            # ...desde esta hora del día (0 amanece .. 1 se pone el sol)...
const FIRE_NIGHT := 0.3           # ...y hasta que oscurece así
const FIRE_SIDE := 46.0           # Para dejarlo se para así de al lado de la fogata
const CARRY_GIVE_UP := 25.0

var state := State.NONE
var stabs := 0                    # Los lanzazos que tiró
var caught := false               # Tiene un pez ensartado...
var caught_t := 0.0               # ...hace tanto
var fire: Campfire                # Pesca para esta fogata (null: para comérselo)
var _spot := Vector2.ZERO
var _left := false                # El agua le queda a la izquierda
var _t := 0.0
var _cool := 0.0

var v: Villager

func _init(villager: Villager) -> void:
	v = villager
	_cool = randf_range(0.0, COOL_DONE)

## Va a pescar o está pescando (lleva la lanza).
func busy() -> bool:
	return state != State.NONE

## Lleva el pez a la fogata.
func carrying() -> bool:
	return state == State.CARRYING

## Puede ir a pescar: grande, de día, con la isla sin inundar y sin pescar hace poco.
func can_fish() -> bool:
	return _cool <= 0.0 and state == State.NONE and not v.is_child() and v._night() < NIGHT_MAX \
			and Storm.rain <= 0.0 and v.flu != VillagerFlu.Stage.SICK and not v.spore_shows()

## Con hambre (ver VillagerHunger.seek_food): si la orilla le queda bastante más cerca que la
## comida más cercana (a food_d; INF si no hay), va a pescar. true si fue.
func try_fish(food_d: float, reach: float) -> bool:
	if not can_fish():
		return false
	var spot := find_spot(v.island_poly, v.global_position)
	if spot.is_empty():
		return false
	var d: float = (spot[0] as Vector2).distance_to(v.global_position)
	if d > reach or d * SHORE_BIAS > food_d:
		return false
	_start(spot)
	return true

## Se quedó quieto (ver VillagerIdle.start): a la tarde, si a una fogata le falta algún pez para la
## noche, capaz que va a buscar uno. true si fue.
func try_fish_for_fire() -> bool:
	if v.rig == null or not v.is_inside_tree() or not can_fish() or v.hunger >= VillagerHunger.HUNGRY_AT:
		return false
	var sky := v.get_tree().get_first_node_in_group("sky")
	if sky == null or sky.is_night or sky.phase() < FIRE_FROM or sky.night > FIRE_NIGHT or randf() >= FIRE_CHANCE:
		return false
	for f: Campfire in v.get_tree().get_nodes_in_group("campfire"):
		if f.usable() and f.free_sticks() > 0:
			var spot := find_spot(v.island_poly, v.global_position)
			if spot.is_empty():
				return false
			_start(spot)
			fire = f
			return true
	return false

func _start(spot: Array) -> void:
	_spot = spot[0]
	_left = spot[1]
	fire = null
	state = State.GOING
	_t = 0.0
	stabs = 0
	caught = false
	v._resting = false
	v._idle.stop()

## Lo deja (lo agarraron, se fue a otra cosa...).
func cancel() -> void:
	if state == State.FISHING and v._idle.act == VillagerIdle.Act.FISH:
		v._idle.stop()
	if state == State.CARRYING and v.is_inside_tree():
		_drop_fish()   # Se le cae: queda para cualquiera
	state = State.NONE
	fire = null
	caught = false
	_cool = maxf(_cool, COOL_DONE)

## Camina hasta la orilla, o a la fogata con el pez (lo llama Villager._walk_ai). false si no va a pescar.
func walk(dt: float) -> bool:
	if state != State.GOING and state != State.CARRYING:
		return false
	_t += dt
	if state == State.CARRYING:
		if not _fire_ready():
			cancel()
			return false
		_spot = _fire_spot()   # (La pueden mover)
	var to := _spot - v.global_position
	if to.length() <= REACH:
		v.velocity = Vector2.ZERO
		if state == State.CARRYING:
			_hang_fish()
			return false
		v.rig.set_facing_left(_left)
		state = State.FISHING
		v._idle.fish()
		return false   # (Ya está quieto: lo sigue VillagerIdle)
	if _t > (CARRY_GIVE_UP if state == State.CARRYING else GIVE_UP) or Storm.flooded_at(_spot):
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

## Cada cuadro (lo llama el aldeano): mientras pesca, los lanzazos, el pez y tirarlo a la arena.
func update(dt: float) -> void:
	_cool = maxf(0.0, _cool - dt)
	match state:
		State.GOING, State.CARRYING:
			if not v.is_alive() or not v.is_idle() or v.chat_with != null or v.food != null or v.going_home \
					or v.on_fire or v.is_scared() or v.is_zombie() or v._flee > 0.0 or v._scram > 0.0:
				cancel()
		State.FISHING:
			if v._idle.act != VillagerIdle.Act.FISH:
				cancel()   # Lo cortó algo (ver VillagerIdle._free)
				return
			_fishing(dt)

## Los lanzazos: cada CYCLE segundos uno, que capaz que saca un pez.
func _fishing(dt: float) -> void:
	var t := v._idle.t
	if caught:
		caught_t += dt
		if caught_t >= SHOW_TIME:
			if _fire_ready():
				state = State.CARRYING
				_t = 0.0
				v._idle.stop()
				v._resting = false
			else:
				_land_fish()
		return
	if v._night() > NIGHT_MAX or Storm.rain > 0.0:
		# Se hizo de noche o largó el diluvio: lo deja como está y se va
		v._idle._done()
		state = State.NONE
		fire = null
		_cool = COOL_DONE
		v.say(Villager.Bubble.DOTS, 1.4, false)
		return
	if t >= stabs * CYCLE + STAB_AT:
		stabs += 1
		_splash()
		if randf() < CATCH:
			caught = true
			caught_t = 0.0
			v.say(Villager.Bubble.EXCLAIM, 1.2, false)

## Lo tira a la arena, atrás (del lado de la isla), y se lo come.
func _land_fish() -> void:
	var back := 1.0 if _left else -1.0   # Para el lado contrario al agua
	var fish := _put_fish(v.global_position + Vector2(DROP.x * back, Villager.FEET + DROP.y))
	caught = false
	fire = null
	state = State.NONE
	_cool = COOL_DONE
	v._idle.stop()
	v._resting = false
	v.add_mood(VillagerMood.MOOD_FISH, "Pescó un pez")
	v.go_eat(fish)

func _put_fish(at: Vector2) -> Fish:
	var fish := Fish.new()
	v.get_parent().add_child(fish)
	fish.global_position = at
	return fish

## Lo interrumpieron llevándolo a la fogata: se le cae al lado (si está en la isla).
func _drop_fish() -> void:
	if Geometry2D.is_point_in_polygon(v.global_position, v.island_poly):
		_put_fish(v.global_position + Vector2(0, Villager.FEET))

## La fogata para la que pesca sigue ahí, prendida.
func _fire_ready() -> bool:
	return is_instance_valid(fire) and fire.usable()

## Al costado de la fogata, del lado de donde viene (o del otro, si ahí no hay isla).
func _fire_spot() -> Vector2:
	var base := fire.global_position + Vector2(0, Decoration.LIFT - (Villager.FEET - 2.0) * v.scale.y)
	var side := 1.0 if v.global_position.x >= base.x else -1.0
	var spot := base + Vector2(FIRE_SIDE * side, 0)
	return spot if Geometry2D.is_point_in_polygon(spot, v.island_poly) else base - Vector2(FIRE_SIDE * side, 0)

## Llegó: pone el pez al lado del fuego.
func _hang_fish() -> void:
	v.rig.set_facing_left(fire.global_position.x < v.global_position.x)
	fire.hang_fish()
	fire = null
	caught = false
	state = State.NONE
	_cool = COOL_DONE
	v.add_mood(VillagerMood.MOOD_FISH, "Pescó un pez")
	v.say(Villager.Bubble.SMILE, 1.4, false)

## Salpica donde entró la lanza.
func _splash() -> void:
	var at: Vector2 = v.rig.spear_tip() if v.rig else v.global_position
	splash_at(v, at, 14, SPLASH_DB, randf_range(0.9, 1.15))

## Gotas y ruido de agua en at (también los chicos chapoteando, ver VillagerPlay).
static func splash_at(who: Villager, at: Vector2, amount: int, db: float, pitch: float) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = amount
	p.lifetime = 0.55
	p.direction = Vector2.UP
	p.spread = 35.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, 420.0)
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.6
	p.color = Color(0.88, 0.96, 1.0, 0.9)
	p.z_index = 5
	who.get_parent().add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	var s := AudioStreamPlayer.new()
	s.stream = VillagerSounds.splash()
	s.volume_db = db
	s.pitch_scale = pitch
	who.add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


## El lugar de pescar más cerca: un punto del borde de la isla en una de las puntas (donde el borde
## mira para los costados), un poco para adentro. [posición, si el agua queda a la izquierda], o
## vacío si no hay isla.
static func find_spot(poly: PackedVector2Array, from: Vector2) -> Array:
	if poly.size() < 3:
		return []
	var best := []
	var best_d := INF
	var flip := _area(poly) < 0.0   # (El polígono puede venir en un sentido o en el otro)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var edge := b - a
		if edge.length() < 1.0:
			continue
		var out := Vector2(edge.y, -edge.x).normalized()   # Para afuera (según hacia dónde gira el polígono)
		if flip:
			out = -out
		if absf(out.x) < SIDE_MIN:
			continue
		var p := (a + b) * 0.5 - out * INSET
		if not Geometry2D.is_point_in_polygon(p, poly) or Storm.flooded_at(p):
			continue
		var d := p.distance_to(from)
		if d < best_d:
			best_d = d
			best = [p, out.x < 0.0]
	return best

static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5
